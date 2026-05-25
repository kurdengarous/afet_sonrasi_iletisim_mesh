import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:logger/logger.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../crypto/domain/services/encryption_service.dart';
import '../../../messaging/data/repositories/messages_repository.dart';
import '../../../messaging/domain/entities/message.dart';
import '../../domain/entities/mesh_packet.dart';
import '../../domain/entities/peer.dart';
import '../../domain/services/routing_engine.dart';
import '../datasources/simulator_transport.dart';
import '../datasources/transport.dart';
import '../repositories/peers_repository.dart';

/// Mesh akışını orkestre eder: keşif → şifreleme → routing → forward → ack.
/// docs/BLUETOOTH-MESH.md §5
class MeshOrchestrator {
  MeshOrchestrator({
    required this.ourId,
    required this.routingEngine,
    required this.transport,
    required this.encryption,
    required this.messages,
    required this.peers,
    Logger? logger,
  }) : _log = logger ?? Logger();

  final String ourId;
  final RoutingEngine routingEngine;
  final MeshTransport transport;
  final EncryptionService encryption;
  final MessagesRepository messages;
  final PeersRepository peers;
  final Logger _log;
  final _uuid = const Uuid();

  StreamSubscription<TransportPeerEvent>? _peerSub;
  StreamSubscription<TransportPacketEvent>? _packetSub;
  Timer? _heartbeatTimer;
  Timer? _fastHeartbeatTimer;

  Future<void> start() async {
    await transport.startAdvertising(ourId: ourId);
    await transport.startScanning();

    _peerSub = transport.peerEvents.listen(_onPeerEvent);
    _packetSub = transport.packetEvents.listen(_onPacketEvent);

    // Normal periyodik heartbeat (30s).
    _heartbeatTimer = Timer.periodic(
      AppConstants.meshHeartbeatInterval,
      (_) => _broadcastHeartbeat(),
    );
  }

  /// Yeni peer bağlandığında: 5s'de bir 4 kez hızlı heartbeat (routing
  /// tablosunun hızlı dolması için), sonra normal 30s ritmine döner.
  void _startFastHeartbeat() {
    _fastHeartbeatTimer?.cancel();
    var count = 0;
    _fastHeartbeatTimer = Timer.periodic(const Duration(seconds: 5), (t) {
      _broadcastHeartbeat();
      if (++count >= 4) t.cancel();
    });
  }

  Future<void> stop() async {
    _heartbeatTimer?.cancel();
    _fastHeartbeatTimer?.cancel();
    await _peerSub?.cancel();
    await _packetSub?.cancel();
    await transport.stop();
  }

  /// Discovery + advertising'i yeniden başlatır.
  Future<void> forceRescan() async {
    await transport.forceRescan();
  }

  void _onPeerEvent(TransportPeerEvent ev) {
    switch (ev.type) {
      case TransportPeerEventType.discovered:
        _log.i('Peer discovered: ${ev.peer.id}');
        routingEngine.addNeighbor(ev.peer, linkQuality: simulatedQuality());
        peers.upsert(ev.peer);
        // Anlık heartbeat + hızlı mod: routing tablosu hızla dolsun
        _broadcastHeartbeat();
        _startFastHeartbeat();
      case TransportPeerEventType.lost:
        _log.i('Peer lost: ${ev.peer.id}');
        routingEngine.removeNeighbor(ev.peer.id);
    }
  }

  Future<void> _onPacketEvent(TransportPacketEvent ev) async {
    final packet = ev.packet;
    _log.d('IN ${packet.packetType.name} ${packet.id} '
        'src=${packet.sourceId} dst=${packet.destinationId} hop=${packet.hopCount}');

    // HEARTBEAT — tüm komşulardan kabul, forward ETME (her cihaz kendi
    // heartbeat'ini yayınlar; flood gerekmez)
    if (packet.packetType == PacketType.heartbeat) {
      _handleHeartbeat(packet, ev.fromPeer);
      return;
    }

    // Bizim için mi? (veya broadcast SOS)
    final isBroadcast =
        packet.destinationId == AppConstants.broadcastDestination ||
            packet.packetType == PacketType.sosBroadcast;
    if (packet.destinationId == ourId || isBroadcast) {
      await _handleLocalDelivery(packet, ev.fromPeer);
      if (!isBroadcast) return; // unicast'te forward yok
      // SOS broadcast: hem teslim aldık hem de hop limiti varsa forward et
    }

    // Forward
    if (packet.isHopExhausted) {
      _log.w('Drop ${packet.id}: hop tükendi');
      return;
    }
    if (packet.isExpired) {
      _log.w('Drop ${packet.id}: TTL bitti');
      return;
    }
    final forwarded = packet.copyWith(
      hopCount: packet.hopCount + 1,
      traversedPath: [...packet.traversedPath, ourId],
    );
    await _attemptForward(forwarded);
  }

  Future<void> _handleLocalDelivery(MeshPacket packet, Peer fromPeer) async {
    // ACK: bizim gönderdiğimiz mesajın teslim onayı
    if (packet.packetType == PacketType.ack) {
      await messages.updateStatus(
        packet.id, // ACK'in id'si orijinal mesajın id'si değil; doc'a göre
        MessageStatus.delivered,
        deliveredAt: DateTime.now(),
      );
      // Not: gerçek implementasyonda ACK'in payload'ında ack edilen mesajın
      // id'si taşınır. V1'de basitleştirme: ACK paketi `sourceId` olarak
      // alıcıyı, `destinationId` olarak göndereni taşır; mesajı bulmak için
      // conversation üzerinden son `sent` mesajı `delivered`'a çek.
      await _markLatestSentDelivered(packet.sourceId);
      return;
    }

    try {
      final senderPeer = await peers.findById(packet.sourceId);
      final senderPubKey = senderPeer?.publicKey ?? fromPeer.publicKey;

      String text;
      if (packet.packetType == PacketType.sosBroadcast) {
        // SOS broadcast clear-text — herkes okuyabilmeli
        text = utf8.decode(packet.encryptedPayload);
      } else {
        final clear = await encryption.decrypt(
          ciphertext: packet.encryptedPayload,
          nonce: packet.nonce,
          mac: packet.mac,
          senderPublicKey: senderPubKey,
        );
        text = utf8.decode(clear);
      }

      final msg = Message(
        id: packet.id,
        conversationId: packet.packetType == PacketType.sosBroadcast
            ? 'sos-broadcast'
            : packet.sourceId,
        senderId: packet.sourceId,
        recipientId: ourId,
        content: text,
        type: packet.packetType == PacketType.sosBroadcast
            ? MessageType.sos
            : MessageType.text,
        sentAt: packet.createdAt,
        deliveredAt: DateTime.now(),
        hopCountUsed: packet.hopCount,
        routePath: packet.traversedPath,
        priority: packet.priority,
        status: MessageStatus.delivered,
      );
      await messages.save(msg);

      // ACK gönder (sadece unicast mesajlar için)
      if (packet.packetType == PacketType.message) {
        final ack = MeshPacket(
          id: packet.id, // aynı id → karşı taraf bizim mesajı bulup delivered yapar
          sourceId: ourId,
          destinationId: packet.sourceId,
          hopCount: 0,
          maxHopCount: AppConstants.meshMaxHopCount,
          ttlSeconds: 60,
          createdAt: DateTime.now(),
          priority: Priority.high,
          packetType: PacketType.ack,
          encryptedPayload: Uint8List(0),
          nonce: Uint8List(12),
          mac: Uint8List(16),
          traversedPath: [ourId],
        );
        await _attemptForward(ack);
      }
    } catch (e, st) {
      _log.e('Decrypt failed for ${packet.id}', error: e, stackTrace: st);
    }
  }

  Future<void> _markLatestSentDelivered(String fromSender) async {
    // ACK'in sourceId'si bize ACK gönderen, yani mesajın orijinal alıcısı.
    // O alıcıya bizim gönderdiğimiz son `sent` mesajı bul ve `delivered` yap.
    try {
      final convoMessages = await messages.byConversation(fromSender);
      for (var i = convoMessages.length - 1; i >= 0; i--) {
        final m = convoMessages[i];
        if (m.senderId == ourId && m.status == MessageStatus.sent) {
          await messages.updateStatus(
            m.id,
            MessageStatus.delivered,
            deliveredAt: DateTime.now(),
          );
          break;
        }
      }
    } catch (_) {}
  }

  void _handleHeartbeat(MeshPacket packet, Peer fromPeer) {
    try {
      final json = utf8.decode(packet.encryptedPayload);
      final reachable = (jsonDecode(json) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toInt()));
      routingEngine.onHeartbeat(fromPeer, reachable);
      _log.d('HEARTBEAT from ${fromPeer.id}: ${reachable.length} routes');
    } catch (e) {
      _log.w('Heartbeat parse fail: $e');
    }
  }

  Future<void> _broadcastHeartbeat() async {
    final reachable = routingEngine.exportReachableDestinations();
    if (reachable.isEmpty && routingEngine.neighbors.isEmpty) return;
    final payload = utf8.encode(jsonEncode(reachable));
    final hb = MeshPacket(
      id: _uuid.v4().replaceAll('-', ''),
      sourceId: ourId,
      destinationId: AppConstants.broadcastDestination,
      hopCount: 0,
      maxHopCount: 1, // heartbeat sadece 1-hop, forward edilmez
      ttlSeconds: AppConstants.meshHeartbeatInterval.inSeconds * 2,
      createdAt: DateTime.now(),
      priority: Priority.normal,
      packetType: PacketType.heartbeat,
      encryptedPayload: Uint8List.fromList(payload),
      nonce: Uint8List(12),
      mac: Uint8List(16),
      traversedPath: [ourId],
    );
    await transport.broadcast(packet: hb);
  }

  Future<void> sendMessage({
    required String recipientFingerprint,
    required Uint8List recipientPublicKey,
    required String text,
    Priority priority = Priority.normal,
  }) async {
    final packetId = _uuid.v4().replaceAll('-', '');
    final isSos = priority == Priority.sos;

    // SOS broadcast clear-text; unicast mesajlar X25519+ChaCha20-Poly1305 ile şifreli
    Uint8List ciphertext;
    Uint8List nonce;
    Uint8List mac;
    if (isSos) {
      ciphertext = Uint8List.fromList(utf8.encode(text));
      nonce = Uint8List(12);
      mac = Uint8List(16);
    } else {
      final encrypted = await encryption.encrypt(
        plaintext: Uint8List.fromList(utf8.encode(text)),
        recipientPublicKey: recipientPublicKey,
        packetId: packetId,
      );
      ciphertext = encrypted.ciphertext;
      nonce = encrypted.nonce;
      mac = encrypted.mac;
    }

    final packet = MeshPacket(
      id: packetId,
      sourceId: ourId,
      destinationId:
          isSos ? AppConstants.broadcastDestination : recipientFingerprint,
      hopCount: 0,
      maxHopCount: AppConstants.meshMaxHopCount,
      ttlSeconds: AppConstants.meshTtlSeconds,
      createdAt: DateTime.now(),
      priority: priority,
      packetType: isSos ? PacketType.sosBroadcast : PacketType.message,
      encryptedPayload: ciphertext,
      nonce: nonce,
      mac: mac,
      traversedPath: [ourId],
    );

    final localMessage = Message(
      id: packetId,
      conversationId: isSos ? 'sos-broadcast' : recipientFingerprint,
      senderId: ourId,
      recipientId: isSos ? AppConstants.broadcastDestination : recipientFingerprint,
      content: text,
      type: priority == Priority.sos ? MessageType.sos : MessageType.text,
      sentAt: DateTime.now(),
      priority: priority,
      status: MessageStatus.sending,
    );
    await messages.save(localMessage);

    try {
      await _attemptForward(packet);
      await messages.updateStatus(packetId, MessageStatus.sent);
    } catch (e, st) {
      _log.e('sendMessage _attemptForward failed: $e', stackTrace: st);
      await messages.updateStatus(packetId, MessageStatus.failed);
      rethrow;
    }
  }

  Future<void> _attemptForward(MeshPacket packet) async {
    final nextHop = routingEngine.pickNextHop(packet);
    if (nextHop == null) {
      // Yol bilinmiyor — direkt komşu varsa broadcast ile son deneme
      if (routingEngine.neighbors.isNotEmpty) {
        _log.i('No route for ${packet.id}, flooding neighbors');
        await transport.broadcast(packet: packet);
      } else {
        _log.i('No route & no neighbors, dropping ${packet.id}');
      }
      return;
    }
    if (nextHop == AppConstants.broadcastDestination ||
        packet.packetType == PacketType.sosBroadcast) {
      await transport.broadcast(packet: packet);
      return;
    }
    // Önce in-memory routing engine neighbors (Hive'dan çok daha hızlı)
    final neighbor = routingEngine.neighbors[nextHop];
    if (neighbor != null) {
      await transport.sendPacket(peer: neighbor, packet: packet);
      return;
    }
    // Hive fallback (peer artık direkt komşu değil ama kayıtlı)
    final peer = await peers.findById(nextHop);
    if (peer != null) {
      await transport.sendPacket(peer: peer, packet: packet);
    } else {
      _log.w('No peer for nextHop $nextHop — broadcast fallback');
      await transport.broadcast(packet: packet);
    }
  }
}
