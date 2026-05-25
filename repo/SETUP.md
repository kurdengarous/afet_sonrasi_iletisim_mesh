# SETUP — AfetNet Bootstrap

Bu repo Flutter `lib/`, `test/`, `assets/` ve `android/app/src/main/AndroidManifest.xml`
içerir. Platform Gradle/Pod skeleton'ları için bir kez `flutter create` çalıştırın.

## 1. Flutter platform iskeleti

```bash
cd repo
flutter create . \
  --platforms=android,ios \
  --org=tr.edu.beu \
  --project-name=afetnet
```

> Bu komut mevcut `lib/`, `test/`, `pubspec.yaml`, `AndroidManifest.xml`
> dosyalarını **bozmaz**, sadece eksik platform dosyalarını oluşturur.

İlk çağrı sonrası `android/app/build.gradle` içinde:
- `minSdkVersion 23` (BLE central+peripheral için)
- `compileSdkVersion 34`
ayarlandığını doğrulayın. Gerekirse elle düzenleyin.

## 2. Bağımlılıklar

```bash
flutter pub get
```

## 3. Çalıştır

```bash
flutter run
```

İlk açılışta uygulama:
1. Cihaz başına X25519 keypair üretir (`flutter_secure_storage`)
2. Hive box'larını açar
3. `SimulatorTransport`'u kurar — gerçek BLE/Nearby implementasyonu hazır
   olduğunda `ProviderScope` override ile değiştirilir.

## 4. Testler

```bash
flutter test
```

Üç temel test paketi:
- `test/features/mesh/routing_engine_test.dart` — AODV multi-hop, dedup, SOS broadcast
- `test/features/mesh/deduplication_filter_test.dart` — FIFO eviction
- `test/features/mesh/packet_serializer_test.dart` — wire format round-trip

## 5. Gerçek BLE/Nearby implementasyonu (V1.1 — sonraki adım)

`lib/features/mesh/data/datasources/transport.dart` `MeshTransport` arayüzü
hazır. Gerçek implementasyon için:

- `BleTransport` → `flutter_blue_plus` (central + peripheral, scan/advertise)
- `NearbyTransport` → `nearby_connections` (WiFi Direct + BLE hibrit)
- `TransportDispatcher` → paket boyutuna göre BLE/Nearby seçimi
  (docs/BLUETOOTH-MESH.md §4)

`ProviderScope` içinde `meshTransportProvider`'ı override ederek
swap edebilirsiniz; UI ve orchestrator değişmez (Clean Architecture).

## 6. Demo modu (tek cihazda mesh simülasyonu)

`SimulatorBus`'a aynı süreçte birden fazla cihaz ekleyip `connect()`
ile bağlayarak multi-hop akışı tek emülatörde gösterebilirsiniz.
Test fixture'ları `test/fixtures/mesh_topologies/` altında planlanmıştır
(linear chain, star, hostile-30%-loss).
