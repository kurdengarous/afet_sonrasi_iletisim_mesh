# BLUETOOTH-MESH — flutter_blue_plus + nearby_connections + Multi-Hop

> Bu döküman uygulamanın **transport katmanını** (BLE central + peripheral, Nearby Connections), **multi-hop routing protokolünü**, **paket formatını** ve **şifrelemeyi** anlatır.

## 1. Transport Karşılaştırma

| Transport | Menzil | Hız | Gücü Tüketimi | iOS Destek | Android Destek | Kullanım Alanı |
|-----------|--------|-----|---------------|------------|----------------|-----------------|
| BLE (`flutter_blue_plus`) | 10-50 m | ~50 KB/s | Düşük | iOS 7+ | API 18+ | Sürekli mesh + küçük mesaj |
| WiFi Direct (Nearby) | 50-200 m | ~5 MB/s | Orta | iOS Multipeer | API 16+ | Büyük mesaj + medya |
| BLE Mesh (Bluetooth SIG) | 30 m + multihop | ~10 KB/s | Çok düşük | iOS 17+ | API 31+ | Sensor ağları |
| **Hibrit (BLE + Nearby)** | **adaptif** | **adaptif** | **dinamik** | **iOS 14+** | **API 21+** | **Bizim seçimimiz** |
| LoRa (V2) | 1-15 km | ~1 KB/s | Çok düşük | Modül lazım | Modül lazım | Uzun menzil |

**Hibrit strateji:**
- BLE: heartbeat, kısa mesajlar (≤256 byte), routing güncellemeleri
- Nearby: dosya transfer (V3), büyük gruplar, iOS Multipeer üzerinden 8 cihaza paralel
- LoRa (V2): cihazlar arası 1+ km mesafede

## 2. flutter_blue_plus Kurulum

```yaml
# pubspec.yaml
dependencies:
  flutter_blue_plus: ^1.32.0
  nearby_connections: ^4.2.0
```

```dart
// data/datasources/ble_central_ds.dart
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class BleCentralDataSource {
  static const Guid afetnetServiceUuid =
      Guid('0000a0a0-0000-1000-8000-00805f9b34fb');  // bizim hizmet UUID
  static const Guid messageCharUuid =
      Guid('0000a0a1-0000-1000-8000-00805f9b34fb');
  static const Guid heartbeatCharUuid =
      Guid('0000a0a2-0000-1000-8000-00805f9b34fb');

  Stream<List<ScanResult>> startScan({Duration? duration}) {
    FlutterBluePlus.startScan(
      withServices: [afetnetServiceUuid],          // sadece AfetNet cihazları
      timeout: duration ?? const Duration(seconds: 30),
      androidScanMode: AndroidScanMode.lowLatency,
    );
    return FlutterBluePlus.scanResults;
  }

  Future<BluetoothDevice> connect(String deviceId) async {
    final device = BluetoothDevice.fromId(deviceId);
    await device.connect(autoConnect: true);
    return device;
  }

  Future<void> sendPacket(BluetoothDevice device, MeshPacket packet) async {
    final services = await device.discoverServices();
    final svc = services.firstWhere((s) => s.uuid == afetnetServiceUuid);
    final char = svc.characteristics.firstWhere((c) => c.uuid == messageCharUuid);
    final bytes = PacketSerializer.serialize(packet);
    await char.write(bytes, withoutResponse: false);
  }

  Stream<MeshPacket> incomingPackets(BluetoothDevice device) async* {
    final services = await device.discoverServices();
    final svc = services.firstWhere((s) => s.uuid == afetnetServiceUuid);
    final char = svc.characteristics.firstWhere((c) => c.uuid == messageCharUuid);
    await char.setNotifyValue(true);
    yield* char.lastValueStream.map((bytes) => PacketSerializer.deserialize(Uint8List.fromList(bytes)));
  }
}
```

```dart
// data/datasources/ble_peripheral_ds.dart
class BlePeripheralDataSource {
  // Cihazımızı diğer cihazların görebilmesi için reklamlamak
  // flutter_blue_plus 1.32+ peripheral mode desteği var

  Future<void> startAdvertising(Identity ourIdentity) async {
    final manufacturerData = _buildManufacturerData(ourIdentity);
    await FlutterBluePlus.startAdvertising(
      AdvertiseSettings(
        advertiseMode: AdvertiseMode.advertiseModeBalanced,
        connectable: true,
        timeout: 0,                   // sınırsız
        txPowerLevel: AdvertiseTxPowerLevel.advertiseTxPowerHigh,
      ),
      AdvertiseData(
        serviceUuids: [BleCentralDataSource.afetnetServiceUuid],
        manufacturerData: manufacturerData,    // 8 byte fingerprint
        includeDeviceName: false,              // gizlilik — cihaz adı sızdırma
      ),
    );
  }

  Map<int, List<int>> _buildManufacturerData(Identity identity) {
    // Manufacturer ID: 0xFFFF (geçici — gerçek için Bluetooth SIG'den ID al)
    final fingerprint = hex.decode(identity.fingerprint);
    return {0xFFFF: fingerprint.take(8).toList()};
  }
}
```

## 3. Nearby Connections Kurulum

```dart
// data/datasources/nearby_connections_ds.dart
import 'package:nearby_connections/nearby_connections.dart';

class NearbyConnectionsDataSource {
  static const _strategy = Strategy.P2P_CLUSTER;   // çoklu eş zamanlı bağlantı

  final _peers = <String, ConnectionInfo>{};
  final _onPacket = StreamController<MeshPacket>.broadcast();

  Stream<MeshPacket> get incomingPackets => _onPacket.stream;

  Future<void> startAdvertising(Identity identity) async {
    await Nearby().startAdvertising(
      identity.fingerprint,
      _strategy,
      onConnectionInitiated: _onConnectionInitiated,
      onConnectionResult: (id, status) {
        logger.info('connection $id: $status');
      },
      onDisconnected: (id) {
        _peers.remove(id);
      },
      serviceId: 'com.bitliseren.afetnet',
    );
  }

  Future<void> startDiscovery() async {
    await Nearby().startDiscovery(
      'discoverer',
      _strategy,
      onEndpointFound: (id, name, serviceId) {
        Nearby().requestConnection(
          'me',
          id,
          onConnectionInitiated: _onConnectionInitiated,
          onConnectionResult: (id, status) {},
          onDisconnected: (id) => _peers.remove(id),
        );
      },
      onEndpointLost: (id) {
        _peers.remove(id ?? '');
      },
      serviceId: 'com.bitliseren.afetnet',
    );
  }

  void _onConnectionInitiated(String id, ConnectionInfo info) {
    Nearby().acceptConnection(
      id,
      onPayLoadRecieved: (epId, payload) {
        if (payload.type == PayloadType.BYTES) {
          final packet = PacketSerializer.deserialize(payload.bytes!);
          _onPacket.add(packet);
        }
      },
      onPayloadTransferUpdate: (epId, transfer) {},
    );
    _peers[id] = info;
  }

  Future<void> sendPacket(String peerId, MeshPacket packet) async {
    final bytes = PacketSerializer.serialize(packet);
    await Nearby().sendBytesPayload(peerId, bytes);
  }

  Future<void> stop() async {
    await Nearby().stopAdvertising();
    await Nearby().stopDiscovery();
    await Nearby().stopAllEndpoints();
  }
}
```

## 4. Transport Dispatcher — Hibrit Seçim

```dart
// data/services/transport_dispatcher.dart
class TransportDispatcher {
  TransportDispatcher({required this.ble, required this.nearby});

  final BleCentralDataSource ble;
  final NearbyConnectionsDataSource nearby;

  Future<void> sendPacket({
    required Peer peer,
    required MeshPacket packet,
  }) async {
    final transport = _pickTransport(peer, packet);
    switch (transport) {
      case DeviceTransport.ble:
        final device = await ble.connect(peer.id);
        await ble.sendPacket(device, packet);
        break;
      case DeviceTransport.nearby:
        await nearby.sendPacket(peer.id, packet);
        break;
      case DeviceTransport.lora:
        throw UnimplementedError('LoRa V2');
    }
  }

  DeviceTransport _pickTransport(Peer peer, MeshPacket packet) {
    final size = PacketSerializer.serializedSize(packet);
    // Büyük paket (> 256 byte) → Nearby varsa kullan, yoksa fragment + BLE
    if (size > 256 && peer.transports.contains(DeviceTransport.nearby)) {
      return DeviceTransport.nearby;
    }
    // Default: BLE (sürekli aktif, düşük güç)
    return peer.transports.contains(DeviceTransport.ble)
        ? DeviceTransport.ble
        : peer.transports.first;
  }
}
```

## 5. Multi-Hop Routing Detayı

> Routing engine kodu: ARCHITECTURE.md Bölüm 5

### 5.1 Algoritma Seçimi

**AODV (Ad-hoc On-Demand Distance Vector)** varyantı seçildi. Karar matrisi:

| Algoritma | Pros | Cons | Seçim |
|-----------|------|------|-------|
| **AODV** | Reaktif (sadece ihtiyaçta yol kur), düşük overhead | İlk paket gecikir (RREQ) | ✅ |
| DSR | Yol paketin başlığında — debug kolay | Header şişer (BLE MTU sıkıntı) | ❌ |
| OLSR | Proaktif, hızlı yol | Yüksek heartbeat trafiği | ❌ küçük mesh için |
| Flooding | En basit | Paket çakışması, batarya | ❌ ölçeklenmiyor |
| Bluetooth Mesh (SIG) | Standart | iOS 17+ sınır, sadece BLE | ❌ V1 dışı |

**Bizim AODV varyantı:**
1. **Heartbeat (her 30 sn):** komşulara "yaşıyorum + benden ulaşılabilir cihazların listesi" gönder
2. **Reactive RREQ:** Eğer dest yoksa flood RREQ — komşular kendi tablosunda bakar
3. **RREP:** Path bilen cihaz reply yapar
4. **Forward decision:** En düşük hop count + en iyi link quality

### 5.2 Paket Akış Kodu

```dart
// data/services/mesh_orchestrator.dart
class MeshOrchestrator {
  MeshOrchestrator({
    required this.routingEngine,
    required this.dispatcher,
    required this.outbox,
    required this.dedupFilter,
    required this.encryption,
  });

  final RoutingEngine routingEngine;
  final TransportDispatcher dispatcher;
  final OutboxRepository outbox;
  final DeduplicationFilter dedupFilter;
  final EncryptionService encryption;

  /// Yeni dış mesaj gönder
  Future<void> sendMessage({
    required String recipientFingerprint,
    required Uint8List recipientPublicKey,
    required String text,
    Priority priority = Priority.normal,
  }) async {
    // 1) Şifrele
    final packetId = Uuid().v4obj().toBytes();
    final plaintext = utf8.encode(text);
    final encrypted = await encryption.encrypt(
      plaintext: Uint8List.fromList(plaintext),
      recipientPublicKey: recipientPublicKey,
      packetId: packetId,
    );

    // 2) Paket oluştur
    final packet = MeshPacket(
      id: packetId.toString(),
      sourceId: ourId,
      destinationId: recipientFingerprint,
      hopCount: 0,
      maxHopCount: 8,
      ttlSeconds: 86400,
      createdAt: DateTime.now(),
      priority: priority,
      packetType: PacketType.message,
      encryptedPayload: encrypted.ciphertext,
      nonce: encrypted.nonce,
      mac: encrypted.mac,
      traversedPath: [ourId],
    );

    // 3) Outbox'a yaz (store-and-forward)
    await outbox.queue(packet);

    // 4) Hemen gönderim dene
    await _attemptForward(packet);
  }

  /// Komşudan gelen paket
  Future<void> onIncomingPacket(MeshPacket packet, Peer fromPeer) async {
    // Dedup
    if (dedupFilter.containsAndAdd(packet.id)) return;

    // Bizim için mi?
    if (packet.destinationId == ourId) {
      await _handleLocalDelivery(packet, fromPeer);
      return;
    }

    // Forward
    if (packet.hopCount >= packet.maxHopCount) {
      logger.info('drop packet ${packet.id}: TTL exhausted');
      return;
    }

    final forwarded = packet.copyWith(
      hopCount: packet.hopCount + 1,
      traversedPath: [...packet.traversedPath, ourId],
    );
    await _attemptForward(forwarded);
  }

  Future<void> _attemptForward(MeshPacket packet) async {
    final nextHop = routingEngine.pickNextHop(packet);
    if (nextHop == null) {
      // Yol yok — outbox'ta bekle
      logger.info('no route for ${packet.destinationId}, queued');
      return;
    }

    if (nextHop == 'BROADCAST') {
      // SOS — tüm komşulara gönder
      final peers = await peersRepository.allActive();
      for (final peer in peers) {
        await dispatcher.sendPacket(peer: peer, packet: packet);
      }
    } else {
      final peer = await peersRepository.findById(nextHop);
      if (peer != null) {
        await dispatcher.sendPacket(peer: peer, packet: packet);
      }
    }
  }

  Future<void> _handleLocalDelivery(MeshPacket packet, Peer fromPeer) async {
    // Şifreyi çöz
    final decrypted = await encryption.decrypt(
      ciphertext: packet.encryptedPayload,
      nonce: packet.nonce,
      mac: packet.mac,
      senderPublicKey: await peersRepository.publicKeyOf(packet.sourceId),
    );

    // Mesajı sakla
    final message = Message.fromPacket(packet, plaintext: utf8.decode(decrypted));
    await messagesRepository.save(message);

    // ACK gönder
    final ackPacket = _buildAck(packet);
    await _attemptForward(ackPacket);
  }
}
```

## 6. Heartbeat Protokolü

Her 30 saniyede bir, mesh içindeki cihaz **kendi tanıdığı destination'ları + hop count** komşularına yayar:

```dart
// Heartbeat payload (encrypted with broadcast key)
{
  "type": "heartbeat",
  "from": "abc123def456...",
  "version": 17,
  "destinations": {
    "fp1": 1,    // 1 hop uzakta
    "fp2": 2,
    "fp3": 1,
    "fp4": 3
  },
  "battery": 78,
  "timestamp": 1734567890
}
```

Komşular bu bilgiye dayanarak kendi routing tablosunu günceller (RoutingEngine.onHeartbeat).

**Optimizasyon:** Battery düşükse heartbeat interval 30 sn → 90 sn'ye uzatılır (mesh hayatta kalsın diye).

## 7. Dedup Filter (Replay Koruması)

```dart
// domain/services/deduplication_filter.dart — saf Dart
class DeduplicationFilter {
  DeduplicationFilter({this.maxSize = 10000});
  final int maxSize;

  final _seen = <String, DateTime>{};
  final _order = Queue<String>();

  bool containsAndAdd(String packetId) {
    if (_seen.containsKey(packetId)) {
      return true;  // duplicate
    }
    _seen[packetId] = DateTime.now();
    _order.add(packetId);
    if (_order.length > maxSize) {
      final removed = _order.removeFirst();
      _seen.remove(removed);
    }
    return false;
  }

  void purgeOlderThan(Duration age) {
    final threshold = DateTime.now().subtract(age);
    _seen.removeWhere((id, time) {
      if (time.isBefore(threshold)) {
        _order.remove(id);
        return true;
      }
      return false;
    });
  }
}
```

**10K paket cache** ortalama BLE bant genişliğinde **~1 saat** geçmişi tutar (paket başına 200 byte serialized = 2 MB). Replay attack saldırıları için yeterli.

## 8. Test Stratejisi

`test/features/mesh/routing_engine_test.dart`:

```dart
group('RoutingEngine — temel davranış', () {
  test('aynı paket iki kere gelirse drop', () {
    final engine = RoutingEngine(ourId: 'A', dedupFilter: DeduplicationFilter());
    final packet = _testPacket(id: 'p1', dest: 'C');
    engine.onHeartbeat(_peer('B'), {'C': 1});

    expect(engine.pickNextHop(packet), equals('B'));
    expect(engine.pickNextHop(packet), isNull);   // duplicate
  });

  test('hop count > maxHop → drop', () {
    final engine = RoutingEngine(ourId: 'A', dedupFilter: DeduplicationFilter());
    final packet = _testPacket(id: 'p1', dest: 'C', hopCount: 8, maxHop: 8);
    engine.onHeartbeat(_peer('B'), {'C': 1});

    expect(engine.pickNextHop(packet), isNull);
  });

  test('SOS broadcast — yol yoksa bile broadcast', () {
    final engine = RoutingEngine(ourId: 'A', dedupFilter: DeduplicationFilter());
    final packet = _testPacket(id: 'p1', dest: 'unknown', priority: Priority.sos);

    expect(engine.pickNextHop(packet), equals('BROADCAST'));
  });
});

group('RoutingEngine — fixture set', () {
  test('5 cihaz linear chain delivery ratio ≥ 0.95', () async {
    final topology = await loadFixture('linear_5_nodes.json');
    final simulator = MeshSimulator(topology);
    var delivered = 0;
    for (var i = 0; i < 100; i++) {
      final result = await simulator.send(from: 'A', to: 'E', message: 'msg_$i');
      if (result.delivered) delivered++;
    }
    expect(delivered / 100, greaterThanOrEqualTo(0.95));
  });

  test('5 cihaz linear chain ortalama gecikme < 5 sn', () async {
    final topology = await loadFixture('linear_5_nodes.json');
    final simulator = MeshSimulator(topology);
    final latencies = <Duration>[];
    for (var i = 0; i < 100; i++) {
      final result = await simulator.send(from: 'A', to: 'E', message: 'msg_$i');
      if (result.delivered) latencies.add(result.latency!);
    }
    final avg = latencies.reduce((a, b) => a + b) ~/ latencies.length;
    expect(avg, lessThan(const Duration(seconds: 5)));
  });

  test('Hostile environment %30 packet loss → delivery ratio ≥ 0.7', () async {
    final topology = await loadFixture('hostile_30pct_loss.json');
    final simulator = MeshSimulator(topology);
    var delivered = 0;
    for (var i = 0; i < 200; i++) {
      final r = await simulator.send(from: 'A', to: 'E', message: 'msg_$i');
      if (r.delivered) delivered++;
    }
    expect(delivered / 200, greaterThanOrEqualTo(0.7));
  });
});
```

## 9. Bilinen Sınırlamalar

- **iOS Background BLE:** Apple peripheral mode'u arka planda 30 dk sonra pause eder; foreground'a geri gelmek gerekir. Çözüm: Local notification ile "AfetNet aktif tutmak için açın" hatırlatması.
- **Android OEM kısıtlamaları:** Xiaomi MIUI, Samsung Adaptive Battery gibi mekanizmalar mesh'i kapatır. Onboarding'de detaylı rehber.
- **BLE MTU 512 byte:** Daha büyük mesajlar fragmentation gerektirir — V2'de fragment reassembly daha sağlam yapılacak.
- **WiFi Direct iOS:** Apple WiFi Direct destekleniyor sadece **Multipeer Connectivity** üzerinden ve aynı Wi-Fi ağında değil — peer-to-peer 802.11.
- **Düşman cihazlar (DoS):** Bir kötü niyetli cihaz routing tablosunu kirletebilir. V1'de blocklist; V2'de proof-of-work tabanlı rate limit.
