# DATA-MODEL — AfetNet

> Local Hive boxes — backend **yoktur** (mesh standalone). Hassas alanlar (private key, identity) `flutter_secure_storage` ile saklanır.

## 1. Yerel Veri (Hive 4)

### 1.1 Box Listesi

| Box | Type | Encrypted | Açıklama |
|-----|------|-----------|----------|
| `messages` | `Message` | ✅ | Sohbet geçmişi (Hive AES) |
| `conversations` | `Conversation` | ❌ | Sohbet meta — son mesaj, okunmayan sayısı |
| `groups` | `Group` | ❌ | Grup tanımları (üye public key listesi) |
| `peers` | `Peer` | ❌ | Tanışılan cihazlar dizini |
| `routing_table` | `RouteEntry` | ❌ | Multi-hop yol bilgisi (her dest için) |
| `outbox` | `OutboundPacket` | ❌ | Store-and-forward bekleyen paketler |
| `inbox_dedup` | `DedupRecord` | ❌ | Son 10K msg ID (replay koruması) |
| `link_quality_history` | `LinkQualityRecord` | ❌ | RSSI + paket kayıp zamansal |
| `app_settings` | `AppSettings` | ❌ | Tema, transmit power, scan modu |
| `identity` | (raw, secure) | ✅ | Private key, public key fingerprint |

### 1.2 Entity Tanımları

```dart
// domain/entities/identity.dart
@HiveType(typeId: 1)
class Identity extends Equatable {
  @HiveField(0) final Uint8List publicKey;       // 32 byte X25519
  @HiveField(1) final String fingerprint;        // SHA-256 ilk 8 byte hex (kullanıcı görür)
  @HiveField(2) final String? nickname;          // opsiyonel — kullanıcı kendine isim verir
  @HiveField(3) final DateTime createdAt;
  @HiveField(4) final DateTime? rotatedAt;       // key rotate edildiyse eski versiyonun tarihi
}
// PrivateKey ayrı tutulur (flutter_secure_storage), Identity sadece public bilgi
```

```dart
// domain/entities/peer.dart
@HiveType(typeId: 2)
class Peer extends Equatable {
  @HiveField(0)  final String id;                // public key fingerprint
  @HiveField(1)  final Uint8List publicKey;
  @HiveField(2)  final String? nickname;         // peer kendi söylüyor (doğrulanmamış)
  @HiveField(3)  final DateTime firstSeenAt;
  @HiveField(4)  final DateTime lastSeenAt;
  @HiveField(5)  final int contactCount;         // kaç kez bağlanıldı
  @HiveField(6)  final TrustLevel trustLevel;    // unknown | known | trusted | blocked
  @HiveField(7)  final Set<String> commonGroups; // hangi gruplarda ortak
  @HiveField(8)  final List<DeviceTransport> transports;  // BLE | Nearby | LoRa
  @HiveField(9)  final double? lastKnownLatitude;
  @HiveField(10) final double? lastKnownLongitude;
}

@HiveType(typeId: 3)
enum TrustLevel { unknown, known, trusted, blocked }

@HiveType(typeId: 4)
enum DeviceTransport { ble, nearby, lora }
```

```dart
// domain/entities/message.dart
@HiveType(typeId: 5)
class Message extends Equatable {
  @HiveField(0)  final String id;                // uuid v4 (paket ID ile aynı)
  @HiveField(1)  final String conversationId;
  @HiveField(2)  final String senderId;          // public key fingerprint
  @HiveField(3)  final String? recipientId;      // 1-1 sohbet (group ise null)
  @HiveField(4)  final String? groupId;          // grup ise dolu
  @HiveField(5)  final String content;           // şifre çözüldükten sonraki düz metin
  @HiveField(6)  final MessageType type;         // text | location | sos | file
  @HiveField(7)  final DateTime sentAt;
  @HiveField(8)  final DateTime? deliveredAt;
  @HiveField(9)  final DateTime? readAt;
  @HiveField(10) final int hopCountUsed;         // teslimde kaç hop geçti
  @HiveField(11) final List<String> routePath;   // izlenen yol fingerprint listesi
  @HiveField(12) final Priority priority;
  @HiveField(13) final MessageStatus status;
  @HiveField(14) final double? attachedLatitude;
  @HiveField(15) final double? attachedLongitude;
  @HiveField(16) final String? attachedFilePath;
}

@HiveType(typeId: 6)
enum MessageType { text, location, sos, file, system }

@HiveType(typeId: 7)
enum Priority { normal, high, sos }

@HiveType(typeId: 8)
enum MessageStatus { queued, sending, sent, delivered, read, failed }
```

```dart
// domain/entities/conversation.dart
@HiveType(typeId: 9)
class Conversation extends Equatable {
  @HiveField(0) final String id;                  // 1-1 ise: peer fingerprint, grup ise: groupId
  @HiveField(1) final ConversationType type;
  @HiveField(2) final String displayName;
  @HiveField(3) final String? lastMessagePreview;
  @HiveField(4) final DateTime? lastMessageAt;
  @HiveField(5) final int unreadCount;
  @HiveField(6) final bool isMuted;
  @HiveField(7) final bool isPinned;
}

@HiveType(typeId: 10)
enum ConversationType { direct, group, broadcast }
```

```dart
// domain/entities/group.dart
@HiveType(typeId: 11)
class Group extends Equatable {
  @HiveField(0) final String id;
  @HiveField(1) final String name;                // "Aile", "Mahalle Komitesi"
  @HiveField(2) final List<String> memberIds;     // public key fingerprint listesi
  @HiveField(3) final List<String> adminIds;
  @HiveField(4) final DateTime createdAt;
  @HiveField(5) final String? description;
  @HiveField(6) final int maxMembers;             // 50 default (mesh broadcast verimi)
}
```

```dart
// domain/entities/mesh_packet.dart
@HiveType(typeId: 12)
class MeshPacket extends Equatable {
  @HiveField(0)  final String id;                 // 16 byte uuid v4 (binary)
  @HiveField(1)  final String sourceId;           // gönderen fingerprint
  @HiveField(2)  final String destinationId;      // alıcı fingerprint (broadcast: 'BROADCAST')
  @HiveField(3)  final int hopCount;              // 0-255, her atlama +1
  @HiveField(4)  final int maxHopCount;           // 8 default
  @HiveField(5)  final int ttlSeconds;            // 86400 default
  @HiveField(6)  final DateTime createdAt;
  @HiveField(7)  final Priority priority;
  @HiveField(8)  final PacketType packetType;
  @HiveField(9)  final Uint8List encryptedPayload;  // ChaCha20-Poly1305
  @HiveField(10) final Uint8List nonce;             // 12 byte
  @HiveField(11) final Uint8List mac;               // 16 byte (Poly1305 tag)
  @HiveField(12) final List<String> traversedPath;  // ACK için izlenen yol
}

@HiveType(typeId: 13)
enum PacketType {
  message,           // user mesajı
  ack,               // teslim onayı
  heartbeat,         // routing güncelleme
  routeRequest,      // AODV RREQ (V2)
  routeReply,        // AODV RREP (V2)
  sosBroadcast,      // priority routing
}
```

```dart
// domain/entities/route_entry.dart
@HiveType(typeId: 14)
class RouteEntry extends Equatable {
  @HiveField(0) final String destinationId;
  @HiveField(1) final String nextHopId;
  @HiveField(2) final int hopCount;
  @HiveField(3) final LinkQuality linkQuality;
  @HiveField(4) final DateTime lastUpdatedAt;
}

@HiveType(typeId: 15)
class LinkQuality extends Equatable {
  @HiveField(0) final int rssi;                   // dBm, -90 to -30
  @HiveField(1) final double packetLossRatio;    // 0-1, son 100 paketten
  @HiveField(2) final double avgLatencyMs;        // ortalama gecikme
  @HiveField(3) final DateTime measuredAt;

  /// Higher score = better link
  double get score {
    final rssiScore = ((rssi + 90) / 60).clamp(0.0, 1.0);  // -90 dBm → 0, -30 dBm → 1
    final lossScore = 1.0 - packetLossRatio;
    final latencyScore = (1000 - avgLatencyMs.clamp(0, 1000)) / 1000;
    return (rssiScore * 0.4 + lossScore * 0.4 + latencyScore * 0.2);
  }
}
```

```dart
// domain/entities/outbound_packet.dart
@HiveType(typeId: 16)
class OutboundPacket extends Equatable {
  @HiveField(0) final MeshPacket packet;
  @HiveField(1) final DateTime queuedAt;
  @HiveField(2) final int retryCount;
  @HiveField(3) final DateTime? lastAttemptAt;
  @HiveField(4) final OutboundStatus status;
}

@HiveType(typeId: 17)
enum OutboundStatus { queued, attempting, sent, ackReceived, failed, expired }
```

```dart
// domain/entities/dedup_record.dart
@HiveType(typeId: 18)
class DedupRecord extends Equatable {
  @HiveField(0) final String packetId;
  @HiveField(1) final DateTime seenAt;
  @HiveField(2) final String fromPeerId;          // hangi komşudan geldi
}
```

```dart
// domain/entities/app_settings.dart
@HiveType(typeId: 19)
class AppSettings extends Equatable {
  @HiveField(0)  final ThemeMode themeMode;
  @HiveField(1)  final String locale;             // 'tr' | 'en' | 'ar' | 'ku'
  @HiveField(2)  final bool meshEnabled;
  @HiveField(3)  final bool autoTriggerOnNoInternet;
  @HiveField(4)  final BleScanMode scanMode;
  @HiveField(5)  final BleAdvertiseMode advertiseMode;
  @HiveField(6)  final BleTransmitPower txPower;
  @HiveField(7)  final int maxHopCount;           // 8 default
  @HiveField(8)  final int heartbeatIntervalSec;  // 30 default
  @HiveField(9)  final bool shareLocationOnSos;
  @HiveField(10) final bool joinGroupBroadcasts;
  @HiveField(11) final List<String> blockedPeerIds;
  @HiveField(12) final bool relayServerEnabled;
  @HiveField(13) final bool telemetryAnonymous;
}

@HiveType(typeId: 20)
enum BleScanMode { lowPower, balanced, lowLatency }

@HiveType(typeId: 21)
enum BleAdvertiseMode { lowPower, balanced, lowLatency }

@HiveType(typeId: 22)
enum BleTransmitPower { ultraLow, low, medium, high }
```

## 2. Şema Dönüşüm Diyagramı (ER)

```
┌──────────────┐                    ┌──────────────┐
│  Identity    │                    │   Peer       │
│  · pubKey    │                    │  · id (FP)   │
│  · privKey   │                    │  · pubKey    │
│  · fingerprt │                    │  · trustLvl  │
└──────────────┘                    └──────┬───────┘
                                            │ N..N
            ┌───────────────────────────────┤
            ▼                                │
   ┌──────────────────┐               ┌──────┴───────┐
   │ Conversation     │               │   Group      │
   │  · type (1-1/g)  │               │  · members[] │
   │  · lastMsg       │               │  · admins[]  │
   └──────┬───────────┘               └──────────────┘
          │ 1..N
          ▼
   ┌──────────────────┐               ┌──────────────────┐
   │   Message        │               │ MeshPacket       │
   │  · sender        │               │  · sourceId      │
   │  · recipient     │ ─── inside ──►│  · destination   │
   │  · content       │   encrypted   │  · hopCount      │
   │  · routePath[]   │   payload     │  · payload(enc)  │
   └──────────────────┘               └──────┬───────────┘
                                              │ N..1
                                              ▼
                                       ┌──────────────────┐
                                       │ RouteEntry       │
                                       │  · dest          │
                                       │  · nextHop       │
                                       │  · linkQuality   │
                                       └──────────────────┘
```

## 3. Veri Yaşam Döngüsü

| Veri | Konum | Saklama Süresi | Silme Tetikleyici |
|------|-------|----------------|-------------------|
| Mesajlar | Yerel Hive (şifreli) | Süresiz | Kullanıcı silme veya 90 gün otomatik |
| Sohbet meta | Yerel Hive | Süresiz | Konuşma silinince |
| Peers dizini | Yerel Hive | 30 gün son görülmediyse | Otomatik temizlik |
| Routing table | Yerel Hive | 5 dk stale entry | Auto-prune |
| Outbox | Yerel Hive | Teslim edilince veya 24 saat TTL | Auto-prune |
| Dedup filter | Yerel Hive (RAM cache) | 10K paket FIFO | LRU |
| Identity | Secure Storage | Süresiz (rotate edebilir) | Hesap silme |
| Konum | RAM (mesaj eki olarak gönderilirse) | Mesajla birlikte | — |

## 4. Hive Migrations

```dart
await Hive.initFlutter();
Hive
  ..registerAdapter(IdentityAdapter())            // typeId 1
  ..registerAdapter(PeerAdapter())                // typeId 2
  ..registerAdapter(TrustLevelAdapter())          // typeId 3
  ..registerAdapter(DeviceTransportAdapter())     // typeId 4
  ..registerAdapter(MessageAdapter())             // typeId 5
  ..registerAdapter(MessageTypeAdapter())         // typeId 6
  ..registerAdapter(PriorityAdapter())            // typeId 7
  ..registerAdapter(MessageStatusAdapter())       // typeId 8
  ..registerAdapter(ConversationAdapter())        // typeId 9
  ..registerAdapter(ConversationTypeAdapter())    // typeId 10
  ..registerAdapter(GroupAdapter())               // typeId 11
  ..registerAdapter(MeshPacketAdapter())          // typeId 12
  ..registerAdapter(PacketTypeAdapter())          // typeId 13
  ..registerAdapter(RouteEntryAdapter())          // typeId 14
  ..registerAdapter(LinkQualityAdapter())         // typeId 15
  ..registerAdapter(OutboundPacketAdapter())      // typeId 16
  ..registerAdapter(OutboundStatusAdapter())      // typeId 17
  ..registerAdapter(DedupRecordAdapter())         // typeId 18
  ..registerAdapter(AppSettingsAdapter())         // typeId 19
  ..registerAdapter(BleScanModeAdapter())         // typeId 20
  ..registerAdapter(BleAdvertiseModeAdapter())    // typeId 21
  ..registerAdapter(BleTransmitPowerAdapter());   // typeId 22

final encryptionKey = await SecureStorage.getOrCreateHiveKey();
await Hive.openBox<Message>(
  'messages',
  encryptionCipher: HiveAesCipher(encryptionKey),
);
```

## 5. Binary Paket Formatı (Wire Protocol)

BLE MTU 512 byte sınırına sığacak binary format:

```
┌─────────────────────────────────────────────────────────────┐
│  Header (32 byte)                                           │
├──────────┬──────────┬──────────┬──────────┬─────────────────┤
│ Magic    │ Version  │ Type     │ Flags    │ Reserved        │
│ 4 byte   │ 1 byte   │ 1 byte   │ 1 byte   │ 1 byte          │
├──────────┼──────────┼──────────┴──────────┴─────────────────┤
│ Packet ID (16 byte UUID v4)                                 │
├─────────────────────────────────────────────────────────────┤
│ Source FP (8 byte) │ Dest FP (8 byte)                       │
├─────────────────────────────────────────────────────────────┤
│ Hop / MaxHop / TTL (4 byte)                                 │
├─────────────────────────────────────────────────────────────┤
│ Created At (8 byte unix ms)                                 │
├─────────────────────────────────────────────────────────────┤
│ Priority (1 byte) │ Reserved (3 byte)                       │
├─────────────────────────────────────────────────────────────┤
│  Payload (max 480 byte)                                     │
├─────────────────────────────────────────────────────────────┤
│ Nonce (12 byte) │ MAC (16 byte) │ Ciphertext (var)          │
└─────────────────────────────────────────────────────────────┘

Total: 32 (hdr) + 12 (nonce) + 16 (mac) + ciphertext ≤ 512 byte
       → ciphertext max ≈ 452 byte
       → plaintext max ≈ 436 byte (10-15 byte overhead)
```

Daha büyük mesajlar için **fragmentation**: payload başına 4 byte fragment header (frag_id, total_frags, frag_idx). 1 mesaj = 1-N paket.
