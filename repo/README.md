# afetnet/repo — Flutter Kaynak Kodu

AfetNet uygulamasının Flutter kaynak kodu. Üst klasördeki [README.md](../README.md) ve [PROJE-RAPORU.md](../PROJE-RAPORU.md) dosyaları proje sunum ve raporunu içerir; bu klasör **kod içindir**.

## Hızlı Başlangıç

```bash
cp ../.env.example ../.env       # Default değerler offline çalışır
flutter pub get
dart run build_runner build --delete-conflicting-outputs
cd ios && pod install && cd ..   # iOS için Multipeer Connectivity
flutter run --dart-define-from-file=../.env
# Test için 2-3 fiziksel cihazda paralel çalıştırın
```

## Klasör Yapısı (Clean Architecture — feature-first)

```
repo/
├── pubspec.yaml
├── analysis_options.yaml             # very_good_analysis lint
├── android/
│   ├── app/
│   │   ├── build.gradle
│   │   └── src/main/AndroidManifest.xml   # ⚠️ BLE+Nearby — docs/PERMISSIONS.md
│   └── key.properties                # ❌ COMMIT ETMEYİN
├── ios/
│   ├── Runner/Info.plist             # ⚠️ NSBluetoothAlways + Multipeer + LocalNetwork
│   └── Podfile
│
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── core/
│   │   ├── constants/
│   │   ├── errors/                   # Failure hiyerarşisi
│   │   ├── theme/
│   │   ├── router/                   # go_router
│   │   └── utils/
│   │       ├── permissions.dart      # BLE + Konum + Nearby kompleks akış
│   │       └── connectivity_watcher.dart  # internet kesilince mesh autostart
│   │
│   └── features/
│       ├── mesh/                     # ⭐ Bluetooth + Nearby + multi-hop routing
│       │   ├── domain/
│       │   │   ├── entities/peer.dart                # cihaz kimlik + son görülme
│       │   │   ├── entities/mesh_packet.dart         # header + payload
│       │   │   ├── entities/route_entry.dart         # routing table satırı
│       │   │   ├── entities/link_quality.dart        # RSSI + paket kayıp
│       │   │   ├── repositories/mesh_repository.dart
│       │   │   └── services/
│       │   │       ├── routing_engine.dart            # ⭐ ANA ALGORİTMA — saf Dart
│       │   │       ├── packet_serializer.dart         # binary protokol
│       │   │       └── deduplication_filter.dart      # bloom filter benzeri
│       │   ├── data/
│       │   │   ├── datasources/
│       │   │   │   ├── ble_central_ds.dart            # flutter_blue_plus scan + connect
│       │   │   │   ├── ble_peripheral_ds.dart         # cihazımızı reklamlama
│       │   │   │   └── nearby_connections_ds.dart     # WiFi Direct + BLE hibrit
│       │   │   ├── services/
│       │   │   │   ├── transport_dispatcher.dart      # BLE vs Nearby seçimi
│       │   │   │   └── mesh_orchestrator.dart         # tüm parçaları birleştirir
│       │   │   └── repositories/mesh_repository_impl.dart
│       │   └── presentation/
│       │       ├── providers/mesh_state_notifier.dart
│       │       ├── screens/mesh_status_screen.dart
│       │       └── widgets/peer_list_tile.dart
│       │
│       ├── messaging/                # Mesaj CRUD + sohbet + grup
│       │   ├── domain/
│       │   │   ├── entities/message.dart
│       │   │   ├── entities/conversation.dart
│       │   │   └── entities/group.dart
│       │   ├── data/
│       │   │   ├── datasources/messages_local_ds.dart       # Hive
│       │   │   └── repositories/messages_repository_impl.dart
│       │   └── presentation/...
│       │
│       ├── crypto/                   # X25519 + ChaCha20-Poly1305 + identity
│       │   ├── domain/
│       │   │   ├── entities/identity.dart                   # public/private keypair
│       │   │   ├── entities/encrypted_payload.dart
│       │   │   └── services/encryption_service.dart         # abstract
│       │   ├── data/
│       │   │   ├── datasources/secure_keystore_ds.dart      # flutter_secure_storage
│       │   │   └── services/
│       │   │       ├── x25519_key_exchange.dart
│       │   │       ├── chacha20_poly1305_cipher.dart
│       │   │       └── encryption_service_impl.dart
│       │   └── presentation/...
│       │
│       ├── emergency/                # SOS butonu + priority routing
│       │   ├── domain/
│       │   │   ├── entities/sos_signal.dart
│       │   │   └── services/emergency_broadcaster.dart
│       │   ├── data/services/
│       │   │   └── auto_mesh_trigger.dart                    # internet kaybında start
│       │   └── presentation/...
│       │
│       └── topology/                 # Mesh görselleştirme + harita
│           ├── domain/
│           │   ├── entities/mesh_topology.dart
│           │   └── services/topology_builder.dart
│           ├── data/datasources/topology_local_ds.dart
│           └── presentation/
│               ├── screens/topology_screen.dart              # graphview
│               └── widgets/mesh_map_overlay.dart             # flutter_map
│
├── test/
│   ├── features/
│   │   ├── mesh/
│   │   │   ├── routing_engine_test.dart                      # 100% coverage
│   │   │   ├── deduplication_filter_test.dart
│   │   │   └── packet_serializer_test.dart
│   │   ├── crypto/
│   │   │   ├── x25519_key_exchange_test.dart                 # NaCl test vektörleri
│   │   │   └── chacha20_poly1305_cipher_test.dart            # RFC 7539 vektörleri
│   │   └── messaging/
│   │       └── messages_repository_impl_test.dart
│   ├── fixtures/
│   │   ├── mesh_topologies/
│   │   │   ├── linear_5_nodes.json                           # A-B-C-D-E
│   │   │   ├── star_1_center_4_leaves.json
│   │   │   ├── cluster_partial.json                          # parçalı cluster
│   │   │   ├── hostile_30pct_loss.json                       # paket kaybı
│   │   │   └── mobile_nodes.json                             # hareketli cihazlar
│   │   ├── packets/
│   │   │   └── valid_packet_examples.bin
│   │   └── crypto/
│   │       └── rfc7539_vectors.json
│   └── flows/
│       ├── 3device_relay.yaml                                 # Maestro 3 cihaz E2E
│       └── sos_priority.yaml
│
├── assets/
│   ├── offline_maps/                                          # önceden indirilmiş OSM tile
│   │   ├── istanbul_zoom8-12.mbtiles
│   │   └── bitlis_zoom8-12.mbtiles
│   └── i18n/
│       ├── intl_tr.arb
│       ├── intl_en.arb
│       ├── intl_ar.arb
│       └── intl_ku.arb                                        # Kürtçe (Kurmanci)
│
└── docs/
    ├── ARCHITECTURE.md
    ├── DATA-MODEL.md
    ├── PERMISSIONS.md
    ├── BLUETOOTH-MESH.md         # ⭐ flutter_blue_plus + nearby_connections + multi-hop
    ├── OFFLINE-PROTOCOL.md       # ⭐ Mesaj formatı + store-and-forward + LoRa V2
    └── diagrams/
```

## Clean Architecture Kontrol Listesi

**Katman Ayrışımı (+1p):**
- [x] `lib/features/` altında 5 feature: mesh, messaging, crypto, emergency, topology
- [x] Her feature'da `domain/`, `data/`, `presentation/` alt klasörleri mevcut
- [x] `domain/` içinde Flutter/Dio/Hive import'u **yok** (saf Dart — `routing_engine.dart` örnek)
- [x] `presentation/` widget'ları doğrudan `data/` katmanına erişmiyor

**Dependency Inversion + DI (+1p):**
- [x] `domain/services/` altında abstract servis sınıfları (Routing, Encryption, Transport)
- [x] Riverpod `Provider` abstract servise bağımlı
- [x] DI: `ProviderScope` overrides — test'te BLE mock'lanır (gerçek donanım gerekmez)

## Önerilen Ekran Görüntüleri (rapora eklenecek)

1. Onboarding — disclaimer + tüm izinler (5 sayfa, BLE+Nearby+Konum karmaşık)
2. Mesh ana ekran — yakındaki cihazlar listesi + bağlantı kalitesi (RSSI bar)
3. Sohbet ekranı — şifrelenmiş mesaj görünümü (✓ teslim, ✓✓ okundu, hop sayısı)
4. SOS aktif — büyük kırmızı + konum yayını + öncelikli paket bilgisi
5. Topoloji ekranı — graphview ile mesh ağı + flutter_map ile coğrafi konum
6. Kimlik ekranı — kendi public key fingerprint + QR (yüz yüze key exchange)
7. Engelleme listesi — kötü niyetli cihazları engelle
8. Ayarlar — BLE scan modu, transmit power, otomatik tetik, batarya optimizasyonu

## Hata Ayıklama İpuçları

- **iOS'ta peripheral mode çalışmıyor:** iOS 14+ ve Background Modes açık olmalı; ayrıca `flutter_blue_plus` 1.32+ peripheral desteği için `core_bluetooth` Cocoa pod gerekli.
- **Android 12+ scan başarısız:** `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, `BLUETOOTH_ADVERTISE` ayrı izinler. `usesPermissionFlags="neverForLocation"` set edilince konum sormak gerekmez ama bazı OEM'ler hâlâ konum istiyor.
- **Nearby Connections "STATUS_BLUETOOTH_OFF":** GMS Core eski sürümde olabilir (Huawei AppGallery). Try-catch + manuel BLE fallback'a geçin.
- **Pakettler kaybolan paket dengeleme yapamıyor:** Linear chain'de 3+ cihaz arasında paket kaybı %30 olunca routing tabloları stale kalır. Heartbeat interval'ı 30 sn'den 15 sn'ye düşürün.
- **Şifreleme hatası "InvalidMacException":** ChaCha20-Poly1305 nonce reuse riski — paket ID'nin nonce olarak doğrudan kullanılmadığından emin olun (`derivePerMessageNonce(seed, packetId)`).
- **iOS Background BLE çok kısa kalıyor:** OS 30 dk pause; `bluetooth-central` modu açık olmalı, `[CBCentralManager scanForPeripheralsWithServices:options:]` `CBCentralManagerScanOptionAllowDuplicatesKey: NO`.
- **Android BLE peripheral bazen çalışmıyor:** `BluetoothGattServerCallback.onConnectionStateChange` race condition; `flutter_blue_plus` 1.32 işaret etti, geçici çözüm 100 ms `Future.delayed`.

## Performans Hedefleri

| Metrik | Hedef | Ölçüm |
|--------|-------|-------|
| 5 cihaz linear chain delivery ratio | ≥ %95 | Test fixture topology |
| 5 cihaz linear chain ortalama gecikme | < 5 sn | Stopwatch içinde routing engine |
| Şifreleme overhead (256 byte mesaj) | < 50 ms | Crypto service benchmark |
| Cold start → mesh aktif | < 3 sn | Flutter DevTools timeline |
| Batarya tüketimi (24 saat mesh aktif) | < %15 | Android Battery Historian |
| Memory idle (mesh + 50 sohbet) | < 180 MB | Android Profiler |
| BLE keşif → ilk peer | < 10 sn | Internal log |
| Routing tablosu güncelleme | < 200 ms | Bench |
| APK size (split per ABI) | < 32 MB | Build artifact |
