import 'dart:async';
import 'dart:typed_data';

import 'package:logger/logger.dart';
import 'package:nearby_connections/nearby_connections.dart';

import '../../../../core/utils/hex.dart';
import '../../domain/entities/mesh_packet.dart';
import '../../domain/entities/peer.dart';
import '../../domain/services/packet_serializer.dart';
import 'transport.dart';

/// Google Nearby Connections (BLE + WiFi Direct hibrit) tabanlı `MeshTransport`.
///
/// Strateji `P2P_CLUSTER` kullanır — her cihaz hem advertise hem discover
/// eder, çoklu eşzamanlı bağlantı kurabilir (tam mesh).
///
/// Wire format: `PacketSerializer` ile binary `MeshPacket` → `sendBytesPayload`.
///
/// Endpoint adı format: `<fingerprint>|<publicKeyHex>` (≤ 131 char).
class NearbyTransport implements MeshTransport {
  NearbyTransport({
    required this.ourFingerprint,
    required this.ourPublicKey,
    Logger? logger,
    String? serviceId,
  })  : _log = logger ?? Logger(),
        _serviceId = serviceId ?? 'tr.edu.beu.afetnet';

  static const _strategy = Strategy.P2P_CLUSTER;

  final String ourFingerprint;
  final Uint8List ourPublicKey;
  final Logger _log;
  final String _serviceId;

  final _peerEvents = StreamController<TransportPeerEvent>.broadcast();
  final _packetEvents = StreamController<TransportPacketEvent>.broadcast();

  /// endpointId → Peer (bağlanmış / bağlanıyor)
  final Map<String, Peer> _knownEndpoints = {};

  /// fingerprint → endpointId  (sendPacket için reverse lookup)
  /// SADECE Status.CONNECTED onayından sonra eklenir.
  final Map<String, String> _fingerprintToEndpoint = {};

  /// Bağlantı isteği gönderilmiş ama henüz sonuçlanmamış endpointler.
  final Set<String> _pendingConnect = {};

  bool _advertising = false;
  bool _discovering = false;
  bool _stopped = false;

  /// Bağlantı yoksa periyodik olarak yeniden advertise+scan dener.
  Timer? _retryTimer;

  @override
  Stream<TransportPeerEvent> get peerEvents => _peerEvents.stream;

  @override
  Stream<TransportPacketEvent> get packetEvents => _packetEvents.stream;

  String get _endpointName =>
      '$ourFingerprint|${HexCodec.encode(ourPublicKey)}';

  @override
  Future<void> startAdvertising({required String ourId}) async {
    _stopped = false;
    await _startAdvertisingInternal();
    // Retry timer: 15s'de bir bağlantı yok ise yeniden dene
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (_stopped) return;
      if (_fingerprintToEndpoint.isEmpty && _pendingConnect.isEmpty) {
        _log.i('Retry: bağlantı yok, yeniden başlatılıyor');
        await _restartAll();
      } else if (!_discovering) {
        // Discovery bir şekilde durmuşsa yeniden başlat
        await _startScanningInternal();
      }
    });
  }

  Future<void> _startAdvertisingInternal() async {
    if (_advertising) return;
    try {
      await Nearby().startAdvertising(
        _endpointName,
        _strategy,
        onConnectionInitiated: _onConnectionInitiated,
        onConnectionResult: _onConnectionResult,
        onDisconnected: _onDisconnected,
        serviceId: _serviceId,
      );
      _advertising = true;
      _log.i('Nearby advertising başladı ($ourFingerprint)');
    } catch (e, st) {
      _advertising = false;
      _log.e('startAdvertising hata', error: e, stackTrace: st);
    }
  }

  @override
  Future<void> startScanning() async {
    await _startScanningInternal();
  }

  Future<void> _startScanningInternal() async {
    if (_discovering) return;
    try {
      await Nearby().startDiscovery(
        _endpointName,
        _strategy,
        onEndpointFound: _onEndpointFound,
        onEndpointLost: _onEndpointLost,
        serviceId: _serviceId,
      );
      _discovering = true;
      _log.i('Nearby discovery başladı');
    } catch (e, st) {
      _discovering = false;
      _log.e('startDiscovery hata', error: e, stackTrace: st);
    }
  }

  Future<void> _restartAll() async {
    try {
      await Nearby().stopAdvertising();
      await Nearby().stopDiscovery();
    } catch (_) {}
    _advertising = false;
    _discovering = false;
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await _startAdvertisingInternal();
    await _startScanningInternal();
  }

  @override
  Future<void> stop() async {
    _stopped = true;
    _retryTimer?.cancel();
    try {
      await Nearby().stopAdvertising();
      await Nearby().stopDiscovery();
      await Nearby().stopAllEndpoints();
    } catch (_) {}
    await _peerEvents.close();
    await _packetEvents.close();
    _advertising = false;
    _discovering = false;
  }

  @override
  Future<void> sendPacket({
    required Peer peer,
    required MeshPacket packet,
  }) async {
    final endpointId = _fingerprintToEndpoint[peer.id];
    if (endpointId == null) {
      _log.w('sendPacket: ${peer.id} bağlı değil');
      return;
    }
    try {
      final bytes = PacketSerializer.serialize(packet);
      await Nearby().sendBytesPayload(endpointId, bytes);
    } catch (e) {
      _log.w('sendPacket hatası ${peer.id}: $e');
    }
  }

  @override
  Future<void> broadcast({required MeshPacket packet}) async {
    Uint8List bytes;
    try {
      bytes = PacketSerializer.serialize(packet);
    } catch (e) {
      _log.w('broadcast serialize hatası: $e');
      return;
    }
    for (final endpointId in _fingerprintToEndpoint.values) {
      try {
        await Nearby().sendBytesPayload(endpointId, bytes);
      } catch (e) {
        _log.w('broadcast → $endpointId fail: $e');
      }
    }
  }

  // ---------- Nearby callback'leri ----------

  void _onEndpointFound(String endpointId, String userName, String svcId) {
    _log.i('Endpoint bulundu: $endpointId ($userName)');
    final peer = _parseEndpointName(endpointId, userName);
    if (peer == null) return;

    // Sadece _knownEndpoints'e ekle — _fingerprintToEndpoint CONNECTED'da set edilir
    _knownEndpoints[endpointId] = peer;

    // Zaten bağlı veya bağlantı bekliyor ise tekrar istek gönderme
    if (_pendingConnect.contains(endpointId) ||
        _fingerprintToEndpoint.containsKey(peer.id)) return;

    _pendingConnect.add(endpointId);
    Nearby()
        .requestConnection(
      _endpointName,
      endpointId,
      onConnectionInitiated: _onConnectionInitiated,
      onConnectionResult: _onConnectionResult,
      onDisconnected: _onDisconnected,
    )
        .catchError((Object e) {
      _log.w('requestConnection hata: $e');
      _pendingConnect.remove(endpointId);
      return false;
    });
  }

  void _onEndpointLost(String? endpointId) {
    if (endpointId == null) return;
    final peer = _knownEndpoints.remove(endpointId);
    if (peer != null) {
      _fingerprintToEndpoint.remove(peer.id);
      _peerEvents.add(TransportPeerEvent.lost(peer));
    }
  }

  void _onConnectionInitiated(String endpointId, ConnectionInfo info) {
    final peer = _parseEndpointName(endpointId, info.endpointName);
    if (peer != null) {
      _knownEndpoints[endpointId] = peer;
      _fingerprintToEndpoint[peer.id] = endpointId;
    }
    // Otomatik kabul (kimlik doğrulaması zaten X25519 keypair üzerinden)
    Nearby()
        .acceptConnection(
      endpointId,
      onPayLoadRecieved: _onPayloadReceived,
    )
        .catchError((Object e) {
      _log.w('acceptConnection hata: $e');
      return false;
    });
  }

  void _onConnectionResult(String endpointId, Status status) {
    _pendingConnect.remove(endpointId);
    if (status == Status.CONNECTED) {
      final peer = _knownEndpoints[endpointId];
      if (peer != null) {
        // Bağlantı onaylandı → şimdi _fingerprintToEndpoint'e ekle
        _fingerprintToEndpoint[peer.id] = endpointId;
        _peerEvents.add(TransportPeerEvent.discovered(peer));
        _log.i('CONNECTED: ${peer.id}');
      }
    } else {
      _log.w('Connection fail $endpointId: $status');
      final peer = _knownEndpoints.remove(endpointId);
      if (peer != null && _fingerprintToEndpoint[peer.id] == endpointId) {
        _fingerprintToEndpoint.remove(peer.id);
      }
      // Bağlantı başarısız olduysa discovery'yi hızla yeniden dene
      if (!_stopped && _fingerprintToEndpoint.isEmpty) {
        Future<void>.delayed(const Duration(milliseconds: 800), _restartAll);
      }
    }
  }

  void _onDisconnected(String endpointId) {
    _pendingConnect.remove(endpointId);
    final peer = _knownEndpoints.remove(endpointId);
    if (peer != null) {
      if (_fingerprintToEndpoint[peer.id] == endpointId) {
        _fingerprintToEndpoint.remove(peer.id);
      }
      _peerEvents.add(TransportPeerEvent.lost(peer));
      _log.i('DISCONNECTED: ${peer.id}');
    }
    // Bağlantı koptuysa discovery'yi canlı tut / yeniden başlat
    if (!_stopped) {
      Future<void>.delayed(const Duration(milliseconds: 500), _startScanningInternal);
    }
  }

  /// Tüm servisleri durdurur ve yeniden başlatır (UI'dan tetiklenebilir).
  Future<void> forceRescan() async {
    if (_stopped) return;
    _log.i('forceRescan tetiklendi');
    await _restartAll();
  }

  void _onPayloadReceived(String endpointId, Payload payload) {
    if (payload.type != PayloadType.BYTES) return;
    final peer = _knownEndpoints[endpointId];
    if (peer == null) return;
    final bytes = payload.bytes;
    if (bytes == null) return;
    try {
      final packet = PacketSerializer.deserialize(Uint8List.fromList(bytes));
      _packetEvents
          .add(TransportPacketEvent(packet: packet, fromPeer: peer));
    } catch (e) {
      _log.w('Paket çözümlenemedi from $endpointId: $e');
    }
  }

  Peer? _parseEndpointName(String endpointId, String name) {
    try {
      final parts = name.split('|');
      if (parts.length != 2) return null;
      final fingerprint = parts[0];
      final pubKey = HexCodec.decode(parts[1]);
      if (pubKey.length != 32 || fingerprint.length != 16) return null;
      return Peer(
        id: fingerprint,
        publicKey: pubKey,
        firstSeenAt: DateTime.now(),
        lastSeenAt: DateTime.now(),
        transports: const [DeviceTransport.nearby],
      );
    } catch (_) {
      return null;
    }
  }
}
