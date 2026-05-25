# OFFLINE-PROTOCOL — Mesaj Formatı, Store-and-Forward, TTL ve LoRa Entegrasyonu

> Bu döküman uygulamanın **wire protokolünü**, **store-and-forward** mantığını, **TTL/hop count** politikalarını ve **LoRa V2 entegrasyonu** planını anlatır.

## 1. Wire Protocol — Binary Paket Formatı

BLE MTU 512 byte sınırına sığacak **kompakt** binary format. JSON / MessagePack tercih edilmedi (size overhead yüksek).

### 1.1 Paket Yapısı

```
                    Toplam: max 512 byte
   ┌──────────────────────────────────────────────────────────┐
   │  Header (32 byte sabit)                                  │
   ├──────────┬──────────┬──────────┬──────────┬──────────────┤
   │ Magic    │ Version  │ Type     │ Flags    │ Reserved     │
   │ 4 byte   │ 1 byte   │ 1 byte   │ 1 byte   │ 1 byte       │
   │ "AFNT"   │ 0x01     │ 0x01-0x06│ bitmap   │ 0x00         │
   ├──────────┴──────────┴──────────┴──────────┴──────────────┤
   │ Packet ID (16 byte UUID v4 binary)                       │
   ├──────────────────────────────────────────────────────────┤
   │ Source Fingerprint (8 byte) │ Dest Fingerprint (8 byte)  │
   ├──────────────────────────────────────────────────────────┤
   │ Hop (1) │ MaxHop (1) │ TTL seconds (4)                   │
   ├──────────────────────────────────────────────────────────┤
   │ Created At (8 byte unix milliseconds)                    │
   ├──────────────────────────────────────────────────────────┤
   │ Priority (1) │ Reserved (3 byte padding)                 │
   ├──────────────────────────────────────────────────────────┤
   │  Encrypted Payload                                       │
   ├─────────────┬─────────────┬────────────────────────────────┤
   │ Nonce (12)  │ MAC (16)    │ Ciphertext (var, max 452)     │
   └─────────────┴─────────────┴────────────────────────────────┘
   Toplam: 32 + 12 + 16 + ciphertext ≤ 512 byte
```

### 1.2 Type Enum

```
0x01: MESSAGE         - Kullanıcı mesajı (text/location/file ref)
0x02: ACK             - Teslim onayı (no payload, sadece header)
0x03: HEARTBEAT       - Routing güncelleme
0x04: ROUTE_REQUEST   - AODV RREQ (V2)
0x05: ROUTE_REPLY     - AODV RREP (V2)
0x06: SOS_BROADCAST   - Acil yardım çağrısı (priority routing)
0x07: KEY_EXCHANGE    - X25519 anahtar değişimi (handshake)
0x08: GROUP_UPDATE    - Grup üye listesi güncellemesi
```

### 1.3 Flags Bitmap

```
Bit 0: encrypted (1 = ciphertext, 0 = clear text — sadece HEARTBEAT için)
Bit 1: fragmented (1 = bu paket fragment'in parçası)
Bit 2: ack_required
Bit 3: priority_sos (Type=MESSAGE iken bile SOS bayrak)
Bit 4-7: reserved
```

### 1.4 Serializer

```dart
// domain/services/packet_serializer.dart — saf Dart
class PacketSerializer {
  static const int _magicSize = 4;
  static const int _headerSize = 32;
  static const Uint8List _magic = Uint8List.fromList([0x41, 0x46, 0x4E, 0x54]);  // "AFNT"
  static const int _version = 0x01;

  static Uint8List serialize(MeshPacket packet) {
    final buffer = ByteData(_headerSize + 12 + 16 + packet.encryptedPayload.length);
    var offset = 0;

    // Magic
    for (var i = 0; i < _magicSize; i++) {
      buffer.setUint8(offset++, _magic[i]);
    }
    // Version
    buffer.setUint8(offset++, _version);
    // Type
    buffer.setUint8(offset++, _typeToInt(packet.packetType));
    // Flags
    buffer.setUint8(offset++, _buildFlags(packet));
    // Reserved
    buffer.setUint8(offset++, 0);
    // Packet ID (16 byte)
    final idBytes = _hexToBytes(packet.id);
    for (var i = 0; i < 16; i++) {
      buffer.setUint8(offset++, idBytes[i]);
    }
    // Source FP (8 byte)
    final srcBytes = _hexToBytes(packet.sourceId);
    for (var i = 0; i < 8; i++) {
      buffer.setUint8(offset++, srcBytes[i]);
    }
    // Dest FP (8 byte)
    final dstBytes = _hexToBytes(packet.destinationId);
    for (var i = 0; i < 8; i++) {
      buffer.setUint8(offset++, dstBytes[i]);
    }
    // Hop, MaxHop, TTL
    buffer.setUint8(offset++, packet.hopCount);
    buffer.setUint8(offset++, packet.maxHopCount);
    buffer.setUint32(offset, packet.ttlSeconds, Endian.big);
    offset += 4;
    // Created at (unix ms, 8 byte)
    buffer.setInt64(offset, packet.createdAt.millisecondsSinceEpoch, Endian.big);
    offset += 8;
    // Priority (1 byte) + reserved (3 byte)
    buffer.setUint8(offset++, _priorityToInt(packet.priority));
    offset += 3;
    // Nonce (12 byte)
    for (var i = 0; i < 12; i++) {
      buffer.setUint8(offset++, packet.nonce[i]);
    }
    // MAC (16 byte)
    for (var i = 0; i < 16; i++) {
      buffer.setUint8(offset++, packet.mac[i]);
    }
    // Ciphertext (rest)
    for (var i = 0; i < packet.encryptedPayload.length; i++) {
      buffer.setUint8(offset++, packet.encryptedPayload[i]);
    }

    return buffer.buffer.asUint8List();
  }

  static MeshPacket deserialize(Uint8List bytes) {
    if (bytes.length < _headerSize + 12 + 16) {
      throw FormatException('Paket çok kısa: ${bytes.length} byte');
    }
    final buffer = ByteData.view(bytes.buffer, bytes.offsetInBytes, bytes.lengthInBytes);
    var offset = 0;

    // Magic kontrolü
    for (var i = 0; i < _magicSize; i++) {
      if (buffer.getUint8(offset++) != _magic[i]) {
        throw FormatException('Geçersiz magic byte');
      }
    }
    final version = buffer.getUint8(offset++);
    if (version != _version) {
      throw FormatException('Desteklenmeyen versiyon: $version');
    }
    final type = _intToType(buffer.getUint8(offset++));
    final flags = buffer.getUint8(offset++);
    offset++;  // reserved

    // Packet ID
    final id = _bytesToHex(bytes.sublist(offset, offset + 16));
    offset += 16;
    final src = _bytesToHex(bytes.sublist(offset, offset + 8));
    offset += 8;
    final dst = _bytesToHex(bytes.sublist(offset, offset + 8));
    offset += 8;

    final hopCount = buffer.getUint8(offset++);
    final maxHopCount = buffer.getUint8(offset++);
    final ttlSeconds = buffer.getUint32(offset, Endian.big);
    offset += 4;
    final createdAtMs = buffer.getInt64(offset, Endian.big);
    offset += 8;
    final priority = _intToPriority(buffer.getUint8(offset++));
    offset += 3;  // reserved

    final nonce = bytes.sublist(offset, offset + 12);
    offset += 12;
    final mac = bytes.sublist(offset, offset + 16);
    offset += 16;
    final ciphertext = bytes.sublist(offset);

    return MeshPacket(
      id: id,
      sourceId: src,
      destinationId: dst,
      hopCount: hopCount,
      maxHopCount: maxHopCount,
      ttlSeconds: ttlSeconds,
      createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtMs),
      priority: priority,
      packetType: type,
      encryptedPayload: ciphertext,
      nonce: nonce,
      mac: mac,
      traversedPath: [],   // forward sırasında doldurulur
    );
  }

  static int serializedSize(MeshPacket packet) =>
      _headerSize + 12 + 16 + packet.encryptedPayload.length;

  static int _typeToInt(PacketType type) => type.index + 1;
  static PacketType _intToType(int v) => PacketType.values[v - 1];
  static int _priorityToInt(Priority p) => p.index;
  static Priority _intToPriority(int v) => Priority.values[v];
  static int _buildFlags(MeshPacket p) {
    var flags = 0x01;  // encrypted = 1 (always for messages)
    if (p.priority == Priority.sos) flags |= 0x08;
    return flags;
  }
  static List<int> _hexToBytes(String hex) {
    final bytes = <int>[];
    for (var i = 0; i < hex.length; i += 2) {
      bytes.add(int.parse(hex.substring(i, i + 2), radix: 16));
    }
    return bytes;
  }
  static String _bytesToHex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
```

## 2. Store-and-Forward

Mesaj alıcısı menzilde değilse, paket cihazda **24 saat** beklenir; alıcı görüş alanına girince teslim edilir.

```dart
// data/services/outbox_dispatcher.dart
class OutboxDispatcher {
  OutboxDispatcher({required this.outbox, required this.routingEngine, required this.transport});

  final OutboxRepository outbox;
  final RoutingEngine routingEngine;
  final TransportDispatcher transport;
  Timer? _periodicTimer;

  void start() {
    _periodicTimer = Timer.periodic(const Duration(seconds: 30), (_) async {
      await _attemptDispatch();
    });
  }

  Future<void> _attemptDispatch() async {
    final pending = await outbox.findPending();
    final now = DateTime.now();

    for (final entry in pending) {
      final packet = entry.packet;

      // TTL doldu mu?
      final age = now.difference(packet.createdAt).inSeconds;
      if (age > packet.ttlSeconds) {
        await outbox.markExpired(entry);
        logger.info('outbox expired ${packet.id}');
        continue;
      }

      // Alıcı için yol var mı?
      final nextHop = routingEngine.pickNextHop(packet);
      if (nextHop == null) {
        // Hâlâ yol yok, sıradaki periodda tekrar dene
        continue;
      }

      // Gönder
      try {
        if (nextHop == 'BROADCAST') {
          // SOS — tüm komşulara
          final peers = await peersRepository.allActive();
          for (final peer in peers) {
            await transport.sendPacket(peer: peer, packet: packet);
          }
        } else {
          final peer = await peersRepository.findById(nextHop);
          if (peer != null) {
            await transport.sendPacket(peer: peer, packet: packet);
          }
        }
        await outbox.markAttempted(entry);
      } catch (e) {
        await outbox.incrementRetry(entry);
        if (entry.retryCount > 10) {
          await outbox.markFailed(entry, error: '$e');
        }
      }
    }
  }
}
```

### 2.1 Outbox Politikaları

| Durum | Davranış |
|-------|----------|
| Yeni komşu görüldü | İlgili paketler için outbox tetik (queue dispatch) |
| Pil < %15 | Outbox dispatcher pause; sadece SOS paketler iletilir |
| 24 saat geçti | Mesaj expired olarak işaretlenir, kullanıcıya "teslim edilemedi" |
| 10 retry başarısız | Permanent fail; kullanıcıya bilgi |
| ACK alındı | Outbox'tan sil |

## 3. ACK Mekanizması

Mesajın teslim onayı **reverse path** üzerinden gönderilir:

```
A → B → C: msg "p1"
                  │
                  ▼ C decrypts
                  ▼ creates ACK packet (id: p1-ack, dest: A)
A ◄─ B ◄─ C: ack "p1-ack"
```

ACK paketi düz mesaj gibi mesh'te akar; kaybolma ihtimaline karşı **3 sn timeout** ile A tarafında **resend** mantığı yok (mesh düz gönderim) — ama A 60 sn içinde ACK görmezse mesajı "delivery uncertain" olarak işaretler.

## 4. Fragmentation

>512 byte mesajlar için (V3'te dosya transfer):

```
Original: 1500 byte
              ▼
Fragment 1: [frag_id: x, total: 4, idx: 0, payload: 380 byte]
Fragment 2: [frag_id: x, total: 4, idx: 1, payload: 380 byte]
Fragment 3: [frag_id: x, total: 4, idx: 2, payload: 380 byte]
Fragment 4: [frag_id: x, total: 4, idx: 3, payload: 360 byte]
              ▼
Recipient assembles by frag_id; if any missing within 60 sn → drop
```

Fragment header 4 byte, payload başına 380 byte (32 hdr + 12 nonce + 16 mac + 4 frag = 64 overhead, 512-64-byte = ~444 byte düz; -64 frag overhead = 380 byte plaintext kapasitesi).

## 5. SOS Priority Routing

SOS paketleri öncelikli işlem görür:

```dart
// domain/services/routing_engine.dart — SOS işlemi
String? _broadcastFallback(MeshPacket packet) {
  if (packet.priority == Priority.sos) {
    return 'BROADCAST';  // tüm komşulara gönder
  }
  return null;  // diğer mesajlar drop
}
```

SOS davranışı:
1. **Routing tablosuna bakılmaz** — direkt tüm komşulara broadcast
2. **maxHopCount 12** (normal 8) — daha uzağa ulaşsın
3. **TTL 24 saat** (normal aynı)
4. **Konum eki** zorunlu — kurtarma için
5. **Şifreleme yok**, OPSİYONEL — SOS ortak güvenlik anahtarı (afet senaryosu için tüm AfetNet kullanıcıları aynı broadcast key'e sahip)

```dart
// features/emergency/data/services/sos_broadcaster.dart
Future<void> sendSos({String? message, required Position position}) async {
  final payload = jsonEncode({
    'message': message ?? 'YARDIM EDİN',
    'lat': position.latitude,
    'lng': position.longitude,
    'accuracy': position.accuracy,
    'sender_fingerprint': identity.fingerprint,
    'sent_at': DateTime.now().toIso8601String(),
  });

  // SOS şifrelemesi: tüm AfetNet kullanıcıları için aynı broadcast key
  // (KVKK riski — V2'de kurtarma ekibi aşkın özel key)
  final encrypted = await encryption.encryptForBroadcast(
    plaintext: utf8.encode(payload),
  );

  final packet = MeshPacket(
    id: const Uuid().v4(),
    sourceId: identity.fingerprint,
    destinationId: 'BROADCAST',
    hopCount: 0,
    maxHopCount: 12,                  // SOS için yüksek
    ttlSeconds: 86400,
    createdAt: DateTime.now(),
    priority: Priority.sos,
    packetType: PacketType.sosBroadcast,
    encryptedPayload: encrypted.ciphertext,
    nonce: encrypted.nonce,
    mac: encrypted.mac,
    traversedPath: [identity.fingerprint],
  );

  await outbox.queueWithPriority(packet);
}
```

## 6. LoRa Entegrasyonu (V2)

LoRa modülü ile **uzak menzilli mesh** mümkün:

| Özellik | Bluetooth | LoRa |
|---------|-----------|------|
| Menzil | 10-50 m | 1-15 km (görüş hattı) |
| Hız | ~50 KB/s | ~1 KB/s (SF10) |
| Frekans | 2.4 GHz | 868 MHz (AB), 915 MHz (ABD) |
| Modülasyon | GFSK / DSSS | Chirp Spread Spectrum |
| Donanım | Yerleşik | Harici modül (~$10) |

### 6.1 Donanım

- **SX1276/8 chip** (Semtech) — 868 MHz Avrupa
- **ESP32 + LoRa breakout** veya **TTGO LoRa32** (geliştirme kartı)
- **USB-C bağlı LoRa dongle** (Heltec, Adafruit)

### 6.2 Bağlantı

iOS / Android telefon → USB OTG → LoRa modül → mesh'e ek transport.

```dart
// V2 — data/datasources/lora_serial_ds.dart
class LoraSerialDataSource {
  // USB serial port üzerinden LoRa modülüne komut gönder
  Future<void> sendPacket(MeshPacket packet) async {
    final bytes = PacketSerializer.serialize(packet);
    if (bytes.length > 256) {
      throw LoraPacketTooLarge('LoRa max 256 byte');
    }
    await _serial.write(bytes);
  }

  Stream<MeshPacket> incomingPackets() async* {
    yield* _serial.byteStream
        .bufferUntil(eventByte: 0x0A)
        .map((bytes) => PacketSerializer.deserialize(bytes));
  }
}
```

### 6.3 Yasal

868 MHz Avrupa'da **lisanssız** ama **duty cycle** sınırı var (saatte %1 kullanım). LoRa cihazları otomatik uyumluluk sağlar.

## 7. Network Simulator — Test İçin

Donanımsız routing engine'i test etmek için yazılım simulator:

```dart
// test/utils/mesh_simulator.dart
class MeshSimulator {
  MeshSimulator(this.topology);
  final MeshTopology topology;
  final Map<String, MeshOrchestrator> _nodes = {};

  Future<void> setUp() async {
    for (final node in topology.nodes) {
      _nodes[node.id] = _buildOrchestrator(node);
    }
    // Heartbeat simulation
    for (final edge in topology.edges) {
      await _nodes[edge.from]!.routingEngine.onHeartbeat(
        _peer(edge.to),
        topology.routingTableFor(edge.to),
      );
    }
  }

  Future<DeliveryResult> send({
    required String from,
    required String to,
    required String message,
  }) async {
    final stopwatch = Stopwatch()..start();
    final orchestrator = _nodes[from]!;
    final completer = Completer<bool>();

    _nodes[to]!.onMessageDelivered = () => completer.complete(true);
    Timer(const Duration(seconds: 30), () {
      if (!completer.isCompleted) completer.complete(false);
    });

    await orchestrator.sendMessage(
      recipientFingerprint: to,
      recipientPublicKey: _publicKeyOf(to),
      text: message,
    );

    final delivered = await completer.future;
    stopwatch.stop();

    return DeliveryResult(
      delivered: delivered,
      latency: stopwatch.elapsed,
      hopsUsed: _nodes[to]!.lastDeliveredHopCount,
    );
  }
}
```

Bu simulator sayesinde **gerçek BLE donanımı olmadan** routing engine + protokol logic test edilir; donanım bağımlı testler ayrı E2E'de Maestro ile yapılır.
