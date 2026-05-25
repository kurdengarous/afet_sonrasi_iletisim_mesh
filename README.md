# AfetNet — Bluetooth Mesh ile Afet Sonrasi Iletisim

> **Internet ve baz istasyonu yokken bile yakinindaki insanlarla mesajlas, konum paylas, yardim cagrisi yap.**

![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20(planned)-blue)
![Flutter](https://img.shields.io/badge/Flutter-3.24%2B-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.5%2B-0175C2?logo=dart)
![Zorluk](https://img.shields.io/badge/Zorluk-%E2%AD%90%E2%AD%90%E2%AD%90%E2%AD%90%E2%AD%90-darkred)
![Puan](https://img.shields.io/badge/Puan-Tavan%2045p-blue)
![Hafta](https://img.shields.io/badge/Hafta-13-gray)
![Lisans](https://img.shields.io/badge/License-MIT-green)
![Durum](https://img.shields.io/badge/Durum-Development-yellow)

## Ozet

**AfetNet**, deprem, sel, genis elektrik kesintisi veya diger altyapi cokusu durumlarinda **internet ve baz istasyonu olmadan** yakin cevredeki kisilerle givenli haberlesme saglayan bir Flutter mobil uygulamasidir. Bluetooth Low Energy (BLE) ve Google Nearby Connections (WiFi Direct + BLE hibrit) kullanarak **multi-hop mesh agi** kurar.

Mesajlar, alici dogrudan menzil dahilinde degilse, ara cihazlar uzerinden iletilir; maksimum **8 atlama** ve **24 saat TTL** ile **store-and-forward** calisir. **Uctan uca sifreleme** (X25519 + ChaCha20-Poly1305) ile ara cihazlar mesaj icerigini goremez. Kullanici **anonimdir** — telefon numarasi, isim veya e-posta sorulmaz.

## Demo

**APK Indir (Debug):** `repo/build/app/outputs/flutter-apk/app-arm64-v8a-debug.apk`

**Test Cihazi:** Android 8+ (BLE 4.2+) · iOS 14+ (planlanan)

**Demo Hesap:** Hesap **gerekmez** — anonim, cihaz bazli kimlik (X25519 public key fingerprint)

## Ana Ozellikler

- **Tamamen offline** — Internet ve baz istasyonu **gerektirmez**; airplane mode + Bluetooth acik yeterli
- **Multi-hop mesh** — Mesaj 8 atlamaya kadar cihazdan cihaza ilerler
- **Hibrit aktarim** — Bluetooth LE (dusuk guc) + WiFi Direct (hizli, buyuk veri)
- **Uctan uca sifreleme** — X25519 anahtar degisimi + ChaCha20-Poly1305; ara cihazlar mesaji **goremez**
- **Store-and-forward** — Alici menzilde degilse mesaj 24 saate kadar bekler
- **SOS broadcast** — Tum mesh'e acil yardim cagrisi (kirmizi oncelikli routing)
- **Konum paylasimi** — SOS ile birlikte otomatik konum (lat/long) ekleme
- **Offline harita** — OpenStreetMap tile cache ile internet olmadan harita
- **Mesh topoloji** — graphview ile ag gorsellestirme
- **Anonim kimlik** — Telefon numarasi veya isim **gerektirmez**
- **Lokal mesaj silme** — Kullanici istedigi sohbeti sadece kendi cihazindan siler
- **Radar tarama** — Modern animasyonlu BLE/Nearby cihaz tarama ekrani
- **Dark/Light tema** — Material 3, system default

## Tech Stack

| Katman | Teknoloji | Versiyon |
|--------|-----------|----------|
| Framework | Flutter | 3.24+ |
| Dil | Dart | 3.5+ |
| State Management | flutter_riverpod | 2.5.1 |
| BLE | flutter_blue_plus | 1.32.12 |
| WiFi Direct | nearby_connections | 4.2.0 |
| Crypto | cryptography | 2.7.0 |
| Local Storage | hive + hive_flutter | 2.2.3 / 1.1.0 |
| Secure Storage | flutter_secure_storage | 9.2.2 |
| Routing | go_router | 14.2.7 |
| Map | flutter_map + latlong2 | 7.0.2 / 0.9.1 |
| Topology | graphview | 1.2.0 |
| Location | geolocator | 13.0.1 |
| Permissions | permission_handler | 11.3.1 |
| Background | flutter_background_service | 5.0.10 |
| Testing | flutter_test + mocktail | SDK / 1.0.4 |

> Detayli teknoloji gerekceleri: [PROJE-RAPORU.md · Bolum 7](PROJE-RAPORU.md)

## Mimari

**Flutter Clean Architecture**, feature-first organizasyon:

```
lib/
├── main.dart
├── app.dart
├── app/
│   ├── providers.dart          # Riverpod provider'lar
│   ├── router.dart             # go_router rotalari
│   └── shell.dart              # BottomNavigationBar shell
├── core/
│   ├── constants/
│   │   └── app_constants.dart  # Mesh protokol, Hive box isimleri
│   └── theme/
│       └── app_theme.dart      # Light/Dark Material 3 temasi
└── features/
    ├── crypto/                 # X25519 + ChaCha20-Poly1305
    ├── emergency/              # SOS ekrani
    ├── map/                    # Offline harita
    ├── mesh/                   # BLE + Nearby + multi-hop routing
    ├── messaging/              # Mesajlasma + sohbet
    └── topology/               # Mesh ag gorsellestirme
```

**Mesh paket akisi:**

```
Mesaj yaz -> Encrypt (X25519 + ChaCha20-Poly1305)
  -> Fragment + Header (58 byte) -> Outbound Queue
  -> Routing Engine (next hop secimi)
  -> NearbyTransport send (BLE/WiFi Direct)
  -> Ara cihaz: sadece forward (decrypt edemez)
  -> Alici: decrypt + MessagesRepository.save()
```

## Kurulum

### Gereksinimler

- Flutter >= 3.24 ([flutter.dev](https://flutter.dev/docs/get-started/install))
- Dart >= 3.5
- Android Studio
- **Android SDK 34, min SDK 23** — BLE central+peripheral icin
- **2-3 fiziksel Android cihaz** (emulatörde BLE calismaz)

### Adim Adim

```bash
# 1) Repo'yu klonla
git clone https://github.com/KULLANICI_ADI/afetnet.git
cd afetnet/repo

# 2) Environment dosyasi (varsayilan degerler offline calisir)
cp ../.env.example ../.env

# 3) Bagimliliklari yukle
flutter pub get

# 4) Calistir (2 cihazda paralel — gercek BLE testi)
flutter run
# veya
flutter run --dart-define-from-file=../.env

# Release APK
flutter build apk --release --split-per-abi
```

### Ilk Acilis Izinleri

Uygulama acildiginda sirasiyla ister:

1. **Bluetooth tarama, baglan, reklamla** (Android 12+ ayrı izinler)
2. **Konum** (BLE scan icin zorunlu)
3. **Yakindaki cihazlar** (WiFi Direct icin)
4. **Bildirim** (yeni mesaj uyarıları)
5. **Arkaplan calisma** (ekran kapaliyken mesh)
6. **Pil optimizasyonu disi** (mesh surekli aktif)

## Test

```bash
# Unit testler
flutter test

# Coverage
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html

# Routing engine
flutter test test/features/mesh/routing_engine_test.dart

# Packet serializer
flutter test test/features/mesh/packet_serializer_test.dart

# Deduplication
flutter test test/features/mesh/deduplication_filter_test.dart
```

**E2E (manuel, 2 fiziksel cihaz):**

1. Cihaz A ac -> mesh baslat -> izin ver.
2. Cihaz B ac -> mesh baslat.
3. Cihaz A'dan B'ye mesaj gonder.
4. Cihaz B'de mesaj gorunmeli.
5. Cihaz A'dan SOS broadcast gonder.
6. Cihaz B'de sadece "SOS Cagrilari" bolumunde gorunmeli.
7. Cihaz A sohbeti sil -> lokal silinir, B etkilenmez.

## Son Guncellemeler (Mayis 2026)

- **SOS ayrimi:** SOS mesajlari artik sadece "SOS Cagrilari" bolumunde; normal sohbetlere dusmuyor.
- **Lokal sohbet silme:** Her sohbet kutucuguna silme ikonu eklendi; onay dialogu ile sadece bu cihazdan silinir.
- **Radar tarama ekrani:** Modern animasyonlu BLE/Nearby cihaz tarama (`/scan` rotasi).
- **Harita:** Offline OSM tile cache, mevcut konum, SOS konum isaretleme.
- **Mesh topoloji:** graphview ile ag gorsellestirme.
- **Konum paylasimi:** Mesajlara otomatik lat/long ekleme.
- **Race condition fix:** BLE baglanti kopma sorunu cozuldu (5sn retry, duplicate engelleme).
- **Packet serializer:** Binary protokol, 512 byte BLE MTU limiti, 58 byte header.

## Klasor Yapisi

```
.
├── README.md                    (bu dosya)
├── PROJE-RAPORU.md              (uzun form final raporu)
├── PROJE-RAPORU-SABLON.docx     (uzun form rapor — Word)
├── LICENSE                      (MIT)
├── .env.example                 (ortam degiskenleri sablonu)
└── repo/                        (Flutter kaynak kod)
    ├── README.md                (kod odakli README)
    ├── pubspec.yaml
    ├── lib/                     (Clean Architecture — feature-first)
    ├── android/                 (manifest — BLE + Nearby izinleri)
    ├── test/                    (unit testler)
    └── docs/                    (mimari, izinler, veri modeli)
```

## Roadmap

- [x] V1 — MVP (Mayis 2026): mesh, mesajlasma, E2E sifreleme, SOS, store-and-forward, harita, topoloji
- [ ] V2 — iOS destegi + Huawei (GMS-yok) BLE-only mod
- [ ] V3 — Grup sohbeti + sesli mesaj (WiFi Direct ile)
- [ ] V4 — Internet relay sunucu + LoRa modul entegrasyonu
- [ ] V5 — AFAD resmi entegrasyonu + Play Store yayini

## Yasal & Etik Uyari

Bu uygulama **resmi acil durum hizmetinin yerini almaz**. **112 her zaman birincil cagridir**. AfetNet sadece **112'nin ulasilmadigi durumlar** (internet yok, baz istasyonu cokmus) icin tasarlanmistir.

**Saldiri vektorleri:** BLE/WiFi mesh **fiziksel yakinlik** gerektirir; uzaktan saldiri zordur. V1'de **identity blocklist** yoktur (V2'de eklenecek).

**Sifreleme:** X25519 + ChaCha20-Poly1305 modern kriptografi standardidir. Ancak **3. taraf bagimsiz denetim** henuz yapilmamistir.

**KVKK:** Konum bilgisi varsayilan olarak **paylasilmaz**, kullanici SOS bastiginda veya **paylas** sectiginde mesh'e gonderilir. Anonim cihaz kimligi (public key fingerprint) tek tanimlayicidir.

## Katki

Bu proje **BMU1422 Mobil Programlama** dersi kapsaminda **Bitlis Eren Universitesi** — **Bilgisayar Muhendisligi** bolumunde bir final odevi olarak gelistirilmistir.

Ders yurutucusu: **Dr. Ogr. Uyesi Davut ARI**

Kod katkisi beklenmez; ancak fikir ve geri bildirim icin issue acilabilir.

## Lisans

MIT © 2026 **AHMET ENES KIRANSAL** — Tam metin icin [LICENSE](LICENSE).

## Iletisim

- **Ogrenci:** AHMET ENES KIRANSAL
- **Ogrenci No:** 24080410214
- **E-posta:** enes_kiransal@hotmail.com
- **Ders:** BMU1422 · Mobil Programlama
- **Kurum:** Bitlis Eren Universitesi — Muhendislik-Mimarlik Fakultesi

---

<sub>Bu projede [Claude Code](https://claude.com/claude-code) ve [ChatGPT](https://chatgpt.com) gibi AI asistanlari kullanilmistir. Tum mimari kararlar ve kullanim tercihleri ogrenci tarafindan yapilmistir.</sub>
