# ARCHITECTURE — AfetNet

> Bu döküman uygulamanın **mimari kararlarını**, **katman sorumluluklarını** ve **mesh ağ akışlarını** anlatır. Yeni bir geliştirici 30 dakikada (mesh karmaşıklığı nedeniyle) bütün resmi anlamalı.

## 1. Mimari Hedefler

| Hedef | Karar | Gerekçe |
|------|------|---------|
| Tamamen offline | **Hiç internet bağımlılığı yok** (relay opsiyonel) | Afet senaryosu = baz istasyonu yok |
| Cross-platform mesh | **Hibrit BLE + Nearby Connections** | iOS Multipeer + Android Nearby tek API |
| Test edilebilir routing | **Clean Architecture** (Pres / Dom / Data) | Routing engine saf Dart, donanımsız test |
| Düşük güç | **BLE scan modunu adapt et** + duty cycle | Sürekli aktif → bataryayı bitirmemeli |
| Güvenli mesajlaşma | **X25519 + ChaCha20-Poly1305** uçtan uca | Ara cihazlar mesajı görmemeli |
| Replay attack koruması | **Dedup filter (10K msg ID cache)** | Aynı paket sonsuz dolaşmamalı |

## 2. Sistem Bağlam Diyagramı (C4 — Level 1)

```
                  ┌──────────────────────────────────┐
                  │           AfetNet                │
                  │       (Mobile App)               │
                  └─────┬────────────────┬───────────┘
                        │                │
        ┌───────────────┼────────────────┼────────────────┐
        │               │                │                │
        ▼               ▼                ▼                ▼
   ┌─────────┐    ┌─────────────┐  ┌──────────────┐  ┌──────────┐
   │ Diğer   │    │ Bluetooth   │  │  WiFi Direct │  │ Optional │
   │ AfetNet │    │  LE Stack   │  │  (Nearby)    │  │ Internet │
   │ Cihazlar│    │  (Radio)    │  │              │  │ Relay    │
   └─────────┘    └─────────────┘  └──────────────┘  │ Server   │
                                                     └──────────┘
                  ┌─────────────┐
                  │  GPS        │ <- konum (SOS için)
                  └─────────────┘
                  ┌─────────────┐
                  │ LoRa Modül  │ <- V2'de uzun menzil
                  └─────────────┘
```

## 3. Container Diyagramı (C4 — Level 2)

```
┌──────────────────────────────────────────────────────────────────────┐
│ Mobil Cihaz                                                          │
│                                                                      │
│  ┌────────────────────────────────────────────────────────────────┐  │
│  │ Flutter UI Process (lib/)                                      │  │
│  │                                                                │  │
│  │  ┌────────────┐  ┌────────────┐  ┌────────────┐  ┌──────────┐  │  │
│  │  │ Presentation│ │  Domain    │  │   Data     │  │ Native   │  │  │
│  │  │ (Riverpod  ◄─┤ (entities, │ ◄─┤(impl, DS, │  │ BLE +    │  │  │
│  │  │  + Widgets)│  │  abstract) │  │ Hive,     │  │ Nearby   │  │  │
│  │  │            │  │  routing)  │  │ Crypto)    │  │ APIs     │  │  │
│  │  └─────┬──────┘  └────────────┘  └─────┬──────┘  └────┬─────┘  │  │
│  │        │                              │              │        │  │
│  │        └──────────────────────────────┴──Streams─────┘        │  │
│  └────────────────────────┬───────────────────────────────────────┘  │
│                           │                                          │
│  ┌────────────────────────▼─────────────────────────────────────────┐│
│  │ Background Isolate (flutter_background_service + WorkManager)    ││
│  │  · BLE scan duty cycle (5 sn aktif / 25 sn pasif düşük güç)      ││
│  │  · Mesh orchestrator (paket dispatch + routing güncelleme)       ││
│  │  · Outbox dispatcher (store-and-forward)                         ││
│  │  · Heartbeat (her 30 sn "yaşıyorum" sinyali)                     ││
│  │  · Auto-mesh trigger (internet kesilince otomatik)               ││
│  └──────────────────────────────────────────────────────────────────┘│
│                                                                      │
│  ┌──────────────────────────────────────────────────────────────────┐│
│  │ Local Storage                                                    ││
│  │   · messages (Hive, encrypted)                                   ││
│  │   · routing_table (Hive)                                         ││
│  │   · peer_directory (Hive)                                        ││
│  │   · dedup_filter (RAM + 10K cache)                               ││
│  │   · identity (flutter_secure_storage — private key)              ││
│  └──────────────────────────────────────────────────────────────────┘│
└──────────────────────────────────────────────────────────────────────┘
```

## 4. Katman Sorumlulukları

### 4.1 Presentation
- Sadece **UI + state**; mesh iş mantığı **yok**.
- `MeshStateNotifier` Repository abstract'ına bağımlı (Impl'e değil).
- Widget testleri burada — `pumpWidget` + `ProviderScope.overrides`.

### 4.2 Domain
- **Saf Dart**, hiçbir Flutter / BLE / Hive importu yok.
- `entities/` — `Peer`, `MeshPacket`, `RouteEntry`, `LinkQuality`, `Identity`.
- `services/routing_engine.dart` — **ANA ALGORİTMA** (saf Dart, 100% unit test coverage hedefi).
- `services/packet_serializer.dart` — Binary format, BLE MTU friendly.
- `services/deduplication_filter.dart` — Replay attack + döngü koruması.

### 4.3 Data
- DataSource (BLE/Nearby/Hive/Crypto) → Model → ServiceImpl/RepositoryImpl.
- Failure haritalama: `BluetoothNotEnabled`, `LocationDenied`, `NearbyNotAvailable`, `EncryptionFailed`, `RoutingTableStale`.

## 5. Routing Engine (Saf Dart Özet)

> Tam algoritma + alternatif algoritmaların karşılaştırması: [BLUETOOTH-MESH.md](BLUETOOTH-MESH.md)

```dart
// domain/services/routing_engine.dart — saf Dart
class RoutingEngine {
  RoutingEngine({required this.ourId, required this.dedupFilter});

  final String ourId;
  final DeduplicationFilter dedupFilter;

  /// Routing table: dest → list<RouteEntry>
  /// Her dest için en iyi 3 yol tutulur (failover).
  final Map<String, List<RouteEntry>> _table = {};

  /// Komşulardan gelen heartbeat'lerden tabloyu günceller.
  void onHeartbeat(Peer neighbor, Map<String, int> theirHopCounts) {
    for (final entry in theirHopCounts.entries) {
      final dest = entry.key;
      if (dest == ourId) continue;
      final hopViaNeighbor = entry.value + 1;
      _updateRoute(dest, neighbor.id, hopViaNeighbor, neighbor.linkQuality);
    }
    _pruneStaleEntries();
  }

  /// Bir paket için en iyi yolu seç (next hop).
  String? pickNextHop(MeshPacket packet) {
    if (dedupFilter.containsAndAdd(packet.id)) {
      return null;  // bu paketi daha önce gördük → drop
    }
    if (packet.hopCount >= packet.maxHopCount) {
      return null;  // TTL doldu
    }
    if (packet.destinationId == ourId) {
      return ourId;  // bize geldi
    }

    final candidates = _table[packet.destinationId];
    if (candidates == null || candidates.isEmpty) {
      return _broadcastFallback(packet);
    }

    // Sıralama: hop count ↑ × link quality ↓
    candidates.sort((a, b) {
      final hopDiff = a.hopCount.compareTo(b.hopCount);
      if (hopDiff != 0) return hopDiff;
      return b.linkQuality.score.compareTo(a.linkQuality.score);
    });

    // En iyi yol
    final best = candidates.first;

    // Aynı dest için son 5 sn'de bu next hop'u kullandıysak alternatif dene (load balance)
    if (_recentlyUsed(packet.destinationId, best.nextHopId)) {
      return candidates.length > 1 ? candidates[1].nextHopId : best.nextHopId;
    }

    _markUsed(packet.destinationId, best.nextHopId);
    return best.nextHopId;
  }

  String? _broadcastFallback(MeshPacket packet) {
    // Yol yoksa ve paket SOS değilse drop; SOS için broadcast (tüm komşulara)
    if (packet.priority == Priority.sos) return 'BROADCAST';
    return null;
  }

  void _updateRoute(String dest, String nextHop, int hopCount, LinkQuality lq) {
    final list = _table.putIfAbsent(dest, () => []);
    final existing = list.indexWhere((r) => r.nextHopId == nextHop);
    final entry = RouteEntry(
      destinationId: dest,
      nextHopId: nextHop,
      hopCount: hopCount,
      linkQuality: lq,
      lastUpdatedAt: DateTime.now(),
    );
    if (existing >= 0) {
      list[existing] = entry;
    } else {
      list.add(entry);
    }
    list.sort((a, b) => a.hopCount.compareTo(b.hopCount));
    if (list.length > 3) list.removeRange(3, list.length);
  }

  void _pruneStaleEntries() {
    final threshold = DateTime.now().subtract(const Duration(minutes: 5));
    _table.removeWhere((_, list) {
      list.removeWhere((r) => r.lastUpdatedAt.isBefore(threshold));
      return list.isEmpty;
    });
  }
}
```

**Algoritma seçimi:** Klasik **AODV** (Ad-hoc On-Demand Distance Vector) varyantı. Alternatifler:
- **DSR** (Dynamic Source Routing): paketin başlığında tam yol → BLE MTU sınırını zorlar
- **OLSR** (Optimized Link State): daha karmaşık, küçük ağlarda overhead fazla
- **Flooding**: basit ama paket çakışması ve batarya tüketimi yüksek

AODV varyantımız: heartbeat ile **proactive** routing tablosu kurar; paket gönderirken **on-demand** alternatif yol arar.

## 6. Mesaj Gönderim Senaryosu (Sequence — A → C, B aracı)

```
Cihaz A                Cihaz B                Cihaz C
  │                       │                       │
  │ message Compose       │                       │
  ├──────────────────────►│                       │
  │  (UI)                  │                       │
  │ encrypt(C.pubkey)      │                       │
  ├──── E2E payload ─────► (görmüyor → forward)    │
  │ packet.dest=C          │                       │
  │ hop=0, ttl=24h         │                       │
  │ Routing.pickNextHop()  │                       │
  │  → B (en iyi yol)      │                       │
  │ BLE.send(B, packet)    │                       │
  │ ─────────────────────► │                       │
  │                        │ recv()                │
  │                        │ dedup.contains?       │
  │                        │   no → add           │
  │                        │ packet.dest == B?     │
  │                        │   no                  │
  │                        │ Routing.pickNextHop() │
  │                        │   → C                 │
  │                        │ packet.hop++          │
  │                        │ BLE.send(C, packet)   │
  │                        │ ─────────────────────►│
  │                        │                       │ recv()
  │                        │                       │ dedup OK
  │                        │                       │ packet.dest == C ✓
  │                        │                       │ decrypt(privkey) → text
  │                        │                       │ saveMessage()
  │                        │                       │ buildAck()
  │                        │                       │ ◄─ ACK ─────────
  │                        │ ◄─── ACK forward ─────│
  │ ◄──── ACK ─────────────│                       │
  │ UI: ✓✓ (delivered)     │                       │
```

## 7. Şifreleme Akışı (X25519 + ChaCha20-Poly1305)

```
Sender (A)                                Recipient (C)
─────────────────                         ─────────────────
private_A   public_A                      private_C   public_C
                                                            │
            public_C ◄──────  paylaş (ilk eşleştirme) ◄────┘
            │                 (yüz yüze QR veya mesh)
            ▼
    ┌─────────────────┐
    │ X25519:         │
    │ shared_secret = │
    │ x25519(priv_A,  │
    │        pub_C)   │   (recipient: shared_secret = x25519(priv_C, pub_A))
    │  → 32 byte      │   → AYNI değer (matematiksel)
    └────────┬────────┘
             │
             ▼
    ┌─────────────────┐
    │ HKDF derive     │
    │  key_enc (32B)  │
    │  key_mac (varsa)│
    └────────┬────────┘
             │
             ▼
    ┌─────────────────┐         ┌─────────────────┐
    │ ChaCha20-       │         │ ChaCha20-       │
    │ Poly1305 enc:   │         │ Poly1305 dec:   │
    │   ciphertext +  │ ──────► │   plaintext OR  │
    │   auth tag      │         │   InvalidMAC    │
    │   nonce per msg │         │                 │
    └─────────────────┘         └─────────────────┘
```

```dart
// data/services/encryption_service_impl.dart
class EncryptionServiceImpl implements EncryptionService {
  EncryptionServiceImpl({required this.keystore});
  final SecureKeystoreDataSource keystore;

  @override
  Future<EncryptedPayload> encrypt({
    required Uint8List plaintext,
    required Uint8List recipientPublicKey,
    required Uint8List packetId,
  }) async {
    final myPriv = await keystore.readMyPrivateKey();
    final algorithm = X25519();
    final shared = await algorithm.sharedSecretKey(
      keyPair: SimpleKeyPairData(myPriv, publicKey: SimplePublicKey(recipientPublicKey, type: KeyPairType.x25519), type: KeyPairType.x25519),
      remotePublicKey: SimplePublicKey(recipientPublicKey, type: KeyPairType.x25519),
    );
    final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
    final encKey = await hkdf.deriveKey(secretKey: shared, info: utf8.encode('afetnet-msg-enc'));

    final cipher = Chacha20.poly1305Aead();
    final nonce = _derivePerMessageNonce(packetId);  // 12 byte unique
    final secretBox = await cipher.encrypt(plaintext, secretKey: encKey, nonce: nonce);

    return EncryptedPayload(
      ciphertext: secretBox.cipherText,
      mac: secretBox.mac.bytes,
      nonce: nonce,
    );
  }

  Uint8List _derivePerMessageNonce(Uint8List packetId) {
    // packetId 16 byte → 12 byte nonce için sıkıştır
    final hash = sha256.convert(packetId);
    return Uint8List.fromList(hash.bytes.sublist(0, 12));
  }
}
```

## 8. Architecture Decision Records (ADR)

| # | Karar | Tarih | Durum |
|---|-------|-------|-------|
| ADR-001 | State management: Riverpod (Bloc değil) | 2026-04-15 | ✅ Accepted |
| ADR-002 | Hibrit transport: BLE + Nearby (sadece BLE değil) | 2026-04-15 | ✅ Accepted |
| ADR-003 | Routing: AODV varyantı (DSR/OLSR/flooding değil) | 2026-04-18 | ✅ Accepted |
| ADR-004 | Cipher: ChaCha20-Poly1305 (AES-GCM yerine, mobil performans) | 2026-04-20 | ✅ Accepted |
| ADR-005 | Key exchange: X25519 (RSA-2048 yerine, paket boyutu) | 2026-04-20 | ✅ Accepted |
| ADR-006 | Identity: Public key fingerprint (telefon numarası YOK) | 2026-04-22 | ✅ Accepted |
| ADR-007 | Offline maps: önceden indir (network çağrısı YOK) | 2026-04-25 | ✅ Accepted |
| ADR-008 | LoRa entegrasyonu: V1 dışı (V2'de) | 2026-04-25 | ✅ Accepted |

## 9. Performans Hedefleri

| Metrik | Hedef | Ölçüm |
|--------|-------|-------|
| 5 cihaz linear chain delivery ratio | ≥ %95 | Test fixture topology |
| 5 cihaz linear chain ortalama gecikme | < 5 sn | Stopwatch |
| Şifreleme overhead (256 byte mesaj) | < 50 ms | Crypto bench |
| Routing tablosu güncelleme | < 200 ms | Bench |
| BLE keşif → ilk peer | < 10 sn | Internal log |
| Cold start → mesh aktif | < 3 sn | Flutter DevTools |
| Batarya tüketimi (24 saat) | < %15 | Battery Historian |
| Memory idle | < 180 MB | Profiler |
| Paket boyutu (256 byte payload + header) | ≤ 512 byte | Serialization bench |
| APK size | < 32 MB | Build artifact |

## 10. Güvenlik Notları

- **X25519 + ChaCha20-Poly1305:** Modern endüstri standardı (Signal, WireGuard'ın temeli). RFC 7539 + RFC 7748.
- **Private key** `flutter_secure_storage` ile saklanır (Android Keystore + iOS Keychain).
- **Nonce reuse riski:** Her paketin nonce'u packet ID'den deterministik türetilir (replay attack'i önlemek için packet ID dedup filter ile takip edilir).
- **Key compromise:** Kullanıcı identity rotate edebilir (yeni keypair üret, eski mesajlar artık eski key ile şifreli kalır).
- **Sybil attack:** Mesh protokolü identity rate-limit yapar; aynı IP/cihaz yetkilisi başına dakikada en fazla 10 yeni public key kabul edilir.
- **Black hole attack:** Komşunun forward etmediği paketler tespit edilir (ACK gelmiyor → link quality düşer → routing tablosundan çıkar).
- **Bağımsız kripto denetimi:** V4'te planlanıyor (Trail of Bits, NCC Group); kritik kullanım için **Signal** gibi denetlenmiş alternatifler tercih edilmeli (internet varsa).

> Detay: [PROJE-RAPORU.md · Bölüm 11](../../PROJE-RAPORU.md#11-güvenlik-performans-test)
