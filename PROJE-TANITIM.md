# AfetNet — Proje Tanitimi

## AfetNet Nedir?

AfetNet, **deprem, sel veya genis capli elektrik kesintisi** gibi durumlarda **internet ve baz istasyonu olmadan** yakin cevredeki kisilerle givenli mesajlasma saglayan bir **Flutter mobil uygulamasidir**.

Cihazlar Bluetooth Low Energy (BLE) ve WiFi Direct uzerinden birbirine baglanarak **cihazdan cihaza (multi-hop mesh) agi** kurar. Mesajlar dogrudan menzilde degilse, ara cihazlar uzerinden iletilir.

## Temel Ozellikler

- **Tamamen Offline:** Internet, GSM veya sunucu gerektirmez.
- **Multi-Hop Mesh:** Mesaj en fazla 8 atlamayla ilerler, 24 saate kadar bekleyip iletilir (store-and-forward).
- **Uctan Uca Sifreleme:** X25519 + ChaCha20-Poly1305 ile sadece alici mesaji cozebilir; ara cihazlar icerigi goremez.
- **Anonim Kimlik:** Telefon numarasi veya isim istenmez; cihaz uretilen bir anahtarla taninir.
- **SOS Broadcast:** Tek dokunusla tum yakin cihazlara acil yardim cagrisi ve konum gonderilir.
- **Offline Harita:** OpenStreetMap tile onbellegi ile internet olmadan harita goruntuleme.
- **Lokal Mesaj Yonetimi:** Kullanici istedigi sohbeti sadece kendi cihazindan silebilir.

## Kullanilan Teknolojiler

| Alan | Teknoloji |
|------|-----------|
| Framework | **Flutter 3.24+**, Dart 3.5+ |
| Mimari | Clean Architecture (Presentation / Domain / Data) |
| State Yonetimi | **Riverpod 2.x** |
| Yerel Veritabani | **Hive** (NoSQL, build-runner gerektirmez) |
| Bluetooth | **flutter_blue_plus** (BLE tarama/baglanti) |
| WiFi Direct | **nearby_connections** (Google Nearby Connections API) |
| Sifreleme | **cryptography** — X25519 + ChaCha20-Poly1305 |
| Harita | **flutter_map** + latlong2 (offline tile cache) |
| Ag Gorsellestirme | **graphview** (mesh topoloji) |
| Konum | **geolocator** |
| Navigasyon | **go_router** |

## Ne Hedefliyoruz?

- Afet anlarinda bireylerin aileleri ve kurtarma ekipleriyle iletisimi koparmasini onlemek.
- Teknolojinin **fiziksel yakinlik** uzerinden calismasiyla internet altyapisina bagimliligi ortadan kaldirmak.
- Acik kaynak ve KVKK uyumlu bir **Turkiye-odakli** cozum sunmak.

## Proje Durumu

- **Durum:** MVP tamamlandi
- **Test:** 2 fiziksel Android cihazda (Xiaomi/Redmi) mesajlasma, SOS broadcast ve mesh iletisim test edildi.
- **Sonraki Adimlar:** iOS destegi, Huawei cihazlarda BLE-only mod, Play Store yayini.

## Bizi Kim Kullanir?

- Deprem riskli bolgelerde yasayan bireyler
- AFAD gonulluleri ve arama-kurtarma ekipleri
- Universite ogrencileri ve teknoloji kullanicilari

---

**Proje:** AfetNet — Bluetooth Mesh ile Afet Sonrasi Iletisim  
**Ogrenci:** AHMET ENES KIRANSAL | **No:** 24080410214  
**Ders:** BMU1422 Mobil Programlama | **Danisman:** Dr. Ogr. Uyesi Davut ARI  
**Kurum:** Bitlis Eren Universitesi — Bilgisayar Muhendisligi
