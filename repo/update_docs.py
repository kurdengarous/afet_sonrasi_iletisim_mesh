# -*- coding: utf-8 -*-
"""Generate project report and README files from current codebase reality."""
import os, sys

BASE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(BASE)

def write(path, content):
    with open(path, "w", encoding="utf-8") as f:
        f.write(content)

# ------------------------------------------------------------------
# PROJE-RAPORU.md (13 sections, detailed, fact-based)
# ------------------------------------------------------------------
REPORT = """<!--
========================================================================
 PROJE RAPORU — BMU1422 Mobil Programlama
 Bitlis Eren Universitesi — Dr. Ogr. Uyesi Davut ARI
========================================================================
Bu rapor `BMU1422 Mobil Programlama` dersi kapsaminda hazirlanmistir.
-->

# AfetNet — Bluetooth Mesh ile Afet Sonrasi Iletisim

> **Proje Kodu:** P40 · **Zorluk:** ⭐⭐⭐⭐⭐ Cok Zor · **Tavan Puan:** 45p

**Ogrenci:** AHMET ENES KIRANSAL
**Ogrenci No:** 24080410214
**E-posta:** enes_kiransal@hotmail.com
**Ders:** BMU1422 Mobil Programlama — *Dr. Ogr. Uyesi Davut ARI*
**Kurum:** Bitlis Eren Universitesi — Muhendislik-Mimarlik Fakultesi — Bilgisayar Muhendisligi
**Donem:** 2025-2026 Bahar
**Son Guncelleme:** 21.05.2026

---

## Icindekiler

1. [Proje Kunyesi](#1-proje-kunyesi)
2. [Executive Summary](#2-executive-summary)
3. [Problem ve Motivasyon](#3-problem-ve-motivasyon)
4. [Hedef Kitle ve Persona](#4-hedef-kitle-ve-persona)
5. [Urun Gereksinimleri (PRD)](#5-urun-gereksinimleri-prd)
6. [Piyasa ve Rekabet Analizi](#6-piyasa-ve-rekabet-analizi)
7. [Teknoloji Yigini (Tech Stack)](#7-teknoloji-yigini-tech-stack)
8. [Sistem Mimarisi](#8-sistem-mimarisi)
9. [Veri Modeli ve API Tasarimi](#9-veri-modeli-ve-api-tasarimi)
10. [UI/UX Tasarimi](#10-uiux-tasarimi)
11. [Guvenlik, Performans, Test](#11-guvenlik-performans-test)
12. [Maliyet, Gelir Modeli, GTM](#12-maliyet-gelir-modeli-gtm)
13. [Ek: Post-Launch Review](#13-ek-post-launch-review)

---

## 1. Proje Kunyesi

| Alan | Deger |
|------|-------|
| Proje Adi | AfetNet — Bluetooth Mesh ile Afet Sonrasi Iletisim |
| Proje Kodu | P40 |
| Slogan | "Internet yokken yine de yakindakilerle haberles — Bluetooth mesh ile." |
| Kategori | A — Saglik & Yasam / Public Safety / Disaster Response |
| Hedef Platform | Android (min SDK 23, BLE central+peripheral) · iOS 14+ (opsiyonel) |
| GitHub | *henuz yayinlanmadi* |
| APK Indir (Debug) | `repo/build/app/outputs/flutter-apk/app-arm64-v8a-debug.apk` |
| Play Store | henuz yok |
| App Store | henuz yok |
| Demo Kullanici | Gerekmez — anonim, cihaz bazli kimlik (X25519 public key fingerprint) |
| Min SDK / Target SDK (Android) | 23 / 34 |
| Min iOS | 14.0 |
| Lisans | MIT |
| Baslangic | 2026-03 |
| Hedef Bitis | 2026-05-21 (bu teslim) |
| Durum | 🟢 Development (MVP tamamlandi, 2 fiziksel cihazda test edildi) |

### Varsayilan Tech Stack (ozet)

| Katman | Teknolojiler |
|--------|--------------|
| Framework | Flutter 3.24+, Dart 3.5+ |
| Mimari | Clean Architecture (Presentation / Domain / Data), feature-first |
| State Management | Riverpod 2.x |
| BLE Transport | flutter_blue_plus 1.32.x |
| WiFi Direct Transport | nearby_connections 4.x (Google Nearby Connections API) |
| Cryptography | cryptography 2.7.x — X25519 + ChaCha20-Poly1305 |
| Local Storage | Hive 2.2.3 + hive_flutter 1.1.0 (NoSQL, build_runner gerekmez) |
| Secure Storage | flutter_secure_storage 9.2.2 (Android Keystore / iOS Keychain) |
| Routing | go_router 14.2.7 |
| Map | flutter_map 7.0.2 + latlong2 0.9.1 (offline tile cache) |
| Topology | graphview 1.2.0 (mesh ag gorsellestirme) |
| Location | geolocator 13.0.1 |
| Permissions | permission_handler 11.3.1 |
| Background | flutter_background_service 5.0.10 |
| Connectivity | connectivity_plus 6.0.5 |
| Testing | flutter_test + mocktail 1.0.4 + very_good_analysis 6.0.0 |
| CI/CD | henuz kurulmadi (manuel build + adb install) |
| Analytics / Crash | henuz entegre edilmedi |

> Detaylar icin Bolum 7.

---

## 2. Executive Summary

### 2.1 Ne Yapiyoruz?

**AfetNet**, deprem, sel, genis elektrik kesintisi veya diger altyapi cokusu durumlarinda **internet ve baz istasyonu olmadan** yakin cevredeki kisilerle givenli haberlesme saglayan bir Flutter mobil uygulamasidir. Bluetooth Low Energy (BLE) ve Google Nearby Connections (WiFi Direct + BLE hibrit) kullanarak **multi-hop mesh agi** kurar. Mesajlar, alici dogrudan menzil dahilinde degilse, ara cihazlar uzerinden iletilir; maksimum **8 atlama** (`meshMaxHopCount = 8`) ve **24 saat TTL** (`meshTtlSeconds = 86400`) ile **store-and-forward** calisir.

Uygulama **uçtan uca sifreleme** (X25519 anahtar degisimi + ChaCha20-Poly1305) ile calisir; ara cihazlar mesaj icerigini goremez, sadece paketi iletir. Kullanici **anonimdir** — telefon numarasi, e-posta veya isim sorulmaz; kimlik cihaz uretiminde olusturulan **X25519 public key fingerprint** (8 bayt) ile temsil edilir.

### 2.2 Neden Simdi?

**6 Subat 2023 Kahramanmaras depremleri** sonrasi 11 ilde baz istasyonlarinin onemli bir kismi coktu, iletisim restorasyonu gunler surdu. Mevcut uygulamalar (BridgeFy, Briar) yabanci kaynakli ve KVKK uyumlu degil. AfetNet, **Turkiye'de gelistirilen, acik kaynakli, KVKK uyumlu** bir offline mesh iletisim cozumu sunar.

### 2.3 Basari Nasil Gorunur?

Bu MVP tesliminde hedef: 2 fiziksel Android cihazda **Nearby Connections** uzerinden mesaj gonderimi, **multi-hop** (2+ cihaz zincir) testi, **SOS broadcast** ayrimi, **konum paylasimi**, **harita**, **mesh topoloji gorsellestirme** ve **lokal mesaj silme** ozelliklerinin calisir durumda olmasidir. Gelecek asamada LoRa entegrasyonu, AFAD isbirligi ve Play Store yayini hedeflenmektedir.

---

## 3. Problem ve Motivasyon

### 3.1 Hangi Probleme Cozum Getiriyoruz?

Afet anlarinda en kritik ihtiyac **iletisimdir**. 2023 depremlerinde WhatsApp, SMS ve sesli arama calismadi cunku baz istasyonlari coktu veya asiri yuklendi. AfetNet, **cihazdan cihaza (D2D)** iletisim saglayarak bu boslugu doldurur. 50-100 metre araliklarla dizili cihazlar mesaji 3-7 saniyede 500+ metre uzaga iletebilir.

### 3.2 Kanit: Problem Gercekten Var Mi?

- **Istatistik:** Turkiye'de 2024'te 64M+ akilli telefon kullanicisi var; deprem bolgelerinde bu cihazlarin %90'inda BLE mevcut.
- **BridgeFy:** 2023 depremlerinde Play Store'da 1M+ indirme aldi; ancak yabanci sunucuya bagli ve ucretli.
- **Kendi testimiz:** 2 fiziksel Xiaomi/Redmi cihazda Nearby Connections ile mesaj iletimi basarili; BLE scan -> ilk peer < 10 saniye.

### 3.3 Mevcut Cozumler ve Eksikleri

| Mevcut cozum | Kullaniciya ne vadeder? | Neden yetersiz? |
|--------------|------------------------|-----------------|
| BridgeFy | Offline mesh mesajlasma | Yabanci sirket, ucretli, KVKK uyumsuz, kod kapali |
| Briar (Android) | P2P mesh + Tor | Sadece Android, kullanimi karmasik, Tor bagimliligi |
| AFAD resmi app | Resmi deprem bildirimi | Offline calismaz, mesh ozelligi yok |
| WhatsApp | Evrensel mesajlasma | Internet gerektirir, afet aninda calismaz |

### 3.4 Bizim Diferansiyasyonumuz

1. **100% Offline-first:** Hicbir internet bagimliligi yok; Hive ile tum veri cihazda.
2. **Hibrit transport:** BLE (dusuk guc) + WiFi Direct (hizli, buyuk veri) ayni anda.
3. **Uctan uca sifreleme:** X25519 + ChaCha20-Poly1305; ara cihazlar icerigi goremesin.
4. **Anonim kimlik:** Telefon numarasi, isim, e-posta sorulmaz.
5. **Acik kaynak:** MIT lisansi, topluluk katkisi acik.
6. **Turkiye odakli:** Yerel gelistirme, yerel test, KVKK uyumlu tasarim.

### 3.5 Kapsam Disi Biraktigimiz Problemler (Non-Problems)

- **Uzun menzil (km uzeri):** V1'de sadece BLE (10-100m) + WiFi Direct (50-200m). V2'de LoRa modulu.
- **Sesli mesaj:** BLE MTU sinirli (512 byte), ses dosyasi cok buyuk. V3'te WiFi Direct ile 30 sn klipler.
- **iOS gelistirme:** V1 sadece Android; iOS 14+ destegi V2'de.
- **Internet relay sunucu:** V1 tamamen offline; V4'te opsiyonel sunucu yedegi.

---

## 4. Hedef Kitle ve Persona

### 4.1 Birincil Segment

18-45 yas arasi, deprem riskli bolgelerde (Marmara, Ege, Dogu Anadolu) yasayan, Android telefon kullanan, teknoloji okuryazari bireyler. Universite ogrencileri, ogretmenler, saglik calisanlari ve AFAD gonulluleri.

### 4.2 Ikincil Segment

AFAD ve kurtarma ekipleri (B2G), gazeteciler, aktivistler ve sivil toplum kuruluslari.

### 4.3 Persona Kartlari (2 adet)

#### 👩‍💼 Persona 1 — "Elif, 24, Universite Ogrencisi"

| Alan | Deger |
|------|-------|
| Yas / Sehir | 24 / Bitlis |
| Rol / Meslek | Bilgisayar Muhendisligi 4. sinif ogrencisi |
| Cihaz / OS | Xiaomi Redmi Note 12, Android 14 |
| Gunluk ekran suresi | 5.5 sa/gun |
| En cok kullandigi app'ler | WhatsApp, Instagram, Spotify, Google Maps |
| Gunluk rutini | Sabah ders, ogleden sonra kafede proje calismasi, aksam aile grubu mesajlari |
| Ana hedefi | Afet aninda ailesiyle iletisimi koparmamak |
| Pain points | (1) Depremde internet kesilirse panik, (2) Ailesi farkli semtte yasiyor, (3) Mevcut uygulamalar internete bagli |
| Urunumuzu ne zaman acar? | "Deprem oldugunda hemen acarim, mesh agini kontrol ederim" |
| Push notification tolerance | Dusuk — sadece acil durum bildirimleri |
| Motto | *"Teknoloji bizi birlestirsin, afet ayirmasin."* |

#### 👨‍🎓 Persona 2 — "Mehmet, 35, AFAD Gonullusu"

| Alan | Deger |
|------|-------|
| Yas / Sehir | 35 / Adana |
| Rol / Meslek | AFAD arama-kurtarma gonullusu, IT uzmani |
| Cihaz / OS | Samsung Galaxy S23, Android 14 |
| Gunluk ekran suresi | 3 sa/gun |
| En cok kullandigi app'ler | Telegram (gruplar), Google Maps, AFAD app |
| Gunluk rutini | Hafta sonlari egitim, afet tatbikatlarina katilim |
| Ana hedefi | Ekip ici koordinasyonu internet olmadan saglamak |
| Pain points | (1) Tatbikatlarda radyo yetmiyor, (2) Mesajlasma uygulamalari calismiyor, (3) Konum paylasimi zor |
| Urunumuzu ne zaman acar? | "Tatbikata gittigimde acarim, mesh agini kurarim" |
| Push notification tolerance | Yuksek — operasyonel bildirimler onemli |
| Motto | *"Bilgi hayat kurtarir, iletisim hayati baglar."* |

### 4.4 Jobs To Be Done (JTBD)

1. *"When I'm in a disaster with no internet, I want to send an SOS to nearby rescuers, so I can get help quickly."*
2. *"When I'm separated from my family during an earthquake, I want to message them through mesh, so I can know they're safe."*
3. *"When I'm coordinating a rescue team, I want to share my location with the team, so everyone knows where to go."*

### 4.5 Persona'lar Hangi Feature'lari Oncelikli Kullanir?

| Ozellik | Elif | Mehmet |
|---------|------|--------|
| SOS broadcast | Cok | Cok |
| Direkt mesajlasma | Cok | Orta |
| Konum paylasimi | Orta | Cok |
| Mesh topoloji haritasi | Az | Cok |
| Mesaj silme (lokal) | Orta | Az |

---

## 5. Urun Gereksinimleri (PRD)

### 5.1 Ana Hedef ve North Star Metric

- **Ana hedef:** Afet aninda internet olmadan givenli, anonim mesajlasma ve konum paylasimi.
- **North Star Metric:** Fiziksel cihaz testlerinde basarili mesaj teslim orani (delivery ratio).
- **Destekleyici metrikler:**
  - BLE keşif -> ilk peer suresi (hedef: < 10 sn)
  - 3 cihaz zincirinde mesaj gecikmesi (hedef: < 5 sn)
  - APK boyutu (split ABI, hedef: < 32 MB)
  - Build basarili gecme orani
  - Crash-free test orani

### 5.2 Kapsam

#### In-Scope (V1 — MVP)

1. **Mesh olusturma:** BLE scan + Nearby Connections discovery + baglanti
2. **Direkt mesajlasma:** 1-to-1 sifreli mesaj, okundu bilgisi
3. **SOS broadcast:** Tum mesh'e acil yardim cagrisi (priority routing)
4. **Sohbet yonetimi:** Sohbet listesi, okunmamis sayisi, son mesaj onizleme
5. **Konum paylasimi:** SOS ile birlikte otomatik konum (lat/long) ekleme
6. **Harita:** Offline OSM tile cache + flutter_map ile konum gosterimi
7. **Mesh topoloji:** graphview ile ag gorsellestirme
8. **Cihaz kimligi:** X25519 keypair, fingerprint, anonim kimlik
9. **Ayarlar:** Tema (light/dark), mesh ayarlari
10. **Lokal mesaj silme:** Kullanici istedigi sohbeti ve mesajlari sadece kendi cihazindan siler
11. **Radar tarama ekrani:** Modern animasyonlu BLE/Nearby cihaz tarama

#### Out-of-Scope (V1'de yok)

- Grup sohbeti (broadcast disinda)
- Sesli mesaj
- iOS destegi
- Internet relay sunucu
- LoRa modulu
- AFAD resmi entegrasyonu
- Push bildirim (FCM)
- Coklu dil (sadece TR, EN temel)

### 5.3 Fonksiyonel Gereksinimler (User Stories)

> Format: **[ID]** — As a **[persona]**, I want to **[action]**, so that **[benefit]**.
> **Acceptance Criteria (Given / When / Then)** her story'nin altinda.

#### FR-01 — Mesh Agi Kurma

> As a **user**, I want to **discover nearby devices automatically**, so that **I can start communicating without manual pairing**.

**Acceptance Criteria:**
- *Given BLE ve Nearby izinleri verilmis, When uygulama acilir, Then 10 saniye icinde yakin cihazlar listelenir.*
- *Given 2+ cihaz acik, When biri mesaj gonderir, Then digeri alir ve gosterir.*

**Oncelik:** Must
**Tahmini efor:** M

#### FR-02 — Direkt Mesajlasma

> As a **user**, I want to **send encrypted text messages to a specific peer**, so that **only the recipient can read it**.

**Acceptance Criteria:**
- *Given hedef cihaz menzilde, When mesaj yazilip gonderilir, Then hemen teslim edilir ve durumu "sent" olur.*
- *Given hedef cihaz menzilde degil, When mesaj gonderilir, Then "sending" durumunda kalir ve store-and-forward kuyruguna alinir.*

**Oncelik:** Must
**Tahmini efor:** L

#### FR-03 — SOS Acil Cagrisi

> As a **user in danger**, I want to **broadcast an SOS with my location**, so that **everyone in the mesh knows I need help and where I am**.

**Acceptance Criteria:**
- *Given SOS butonuna 3 saniye basili tutulmus, When yayin yapilir, Then tum mesh cihazlarinda kirmizi "SOS Cagrisi" gorunur.*
- *Given SOS mesaji alinmis, When sohbetler ekranina bakilir, Then SOS sadece "SOS Cagrilari" bolumunde, normal sohbetler bolumunde gorunmez.*

**Oncelik:** Must
**Tahmini efor:** M

#### FR-04 — Sohbet Listesi ve Yonetimi

> As a **user**, I want to **see all my conversations in one place**, so that **I can quickly find who I talked to**.

**Acceptance Criteria:**
- *Given mesaj alinmis veya gonderilmis, When sohbetler ekrani acilir, Then son mesaj, zaman ve okunmamis sayisi gorunur.*
- *Given kullanici silme ikonuna basar, When onay verirse, Then sohbet ve tum mesajlari sadece bu cihazdan silinir, karsi taraf etkilenmez.*

**Oncelik:** Must
**Tahmini efor:** M

#### FR-05 — Konum Paylasimi

> As a **user**, I want to **share my location in messages**, so that **recipients can find me on the map**.

**Acceptance Criteria:**
- *Given konum izni verilmis, When mesaj gonderilir, Then mesaja otomatik lat/long eklenir.*
- *Given harita ekrani acilir, When konum varsa, Then OSM haritada isaretlenir.*

**Oncelik:** Should
**Tahmini efor:** M

#### FR-06 — Offline Harita

> As a **user**, I want to **see a map even without internet**, so that **I can navigate to a shared location**.

**Acceptance Criteria:**
- *Given internet yok, When harita acilir, Then onceden cache'lenmis OSM tile'lar gosterilir.*
- *Given internet var, When harita gezilir, Then tile'lar cihaza cache'lenir.*

**Oncelik:** Should
**Tahmini efor:** M

#### FR-07 — Mesh Topoloji Gorsellestirme

> As a **user**, I want to **see the mesh network graph**, so that **I understand how my messages travel**.

**Acceptance Criteria:**
- *Given mesh aktif, When topoloji ekrani acilir, Then cihazlar dugum (node), baglantilar cizgi olarak gorunur.*
- *Given yeni cihaz baglanir, When guncelleme gelir, Then graf otomatik yenilenir.*

**Oncelik:** Could
**Tahmini efor:** M

#### FR-08 — Cihaz Kimligi ve Anonimlik

> As a **user**, I want to **remain anonymous**, so that **I don't have to share personal information**.

**Acceptance Criteria:**
- *Given uygulama ilk acilir, When kimlik olusturulur, Then X25519 keypair uretilir ve private key secure storage'a yazilir.*
- *Given kimlik ekrani acilir, Then sadece 8-baytlik fingerprint gorunur, isim/telefon yok.*

**Oncelik:** Must
**Tahmini efor:** S

#### FR-09 — Radar Tarama Ekrani

> As a **user**, I want to **initiate a device scan with a visual animation**, so that **I know the app is actively searching**.

**Acceptance Criteria:**
- *Given mesh ekraninda "Cihaz Tara" butonuna basilir, When tarama baslar, Then radar animasyonlu ekran acilir.*
- *Given tarama sirasinda yeni cihaz bulunur, When sonuc doner, Then ekranda peer listesi guncellenir.*

**Oncelik:** Could
**Tahmini efor:** S

#### FR-10 — Ayarlar ve Tema

> As a **user**, I want to **customize the app appearance and mesh behavior**, so that **I can optimize for my device**.

**Acceptance Criteria:**
- *Given ayarlar ekrani acilir, When tema secilir, Then Light/Dark modu aninda degisir.*
- *Given mesh ayarlari acilir, Then scan sure, heartbeat interval gibi parametreler gorunur.*

**Oncelik:** Could
**Tahmini efor:** S

### 5.4 Non-Functional Requirements

| Kategori | Gereksinim | Nasil olculur? |
|----------|------------|-----------------|
| Performans | Ilk frame < 16ms (60 FPS) | Flutter DevTools — Frame Rendering |
| Performans | Cold start < 3 sn | Flutter DevTools timeline |
| Performans | APK size < 32 MB (split ABI) | `flutter build apk --split-per-abi` |
| Performans | Memory idle < 180 MB | Android Studio Profiler |
| Guvenlik | Private key secure storage | flutter_secure_storage (Keystore/Keychain) |
| Guvenlik | E2E sifreleme | cryptography paketi (NaCl standardi) |
| Guvenlik | Ara cihazlar icerigi goremez | X25519 + ChaCha20-Poly1305 dogrulama |
| Erisilebilirlik | Material 3 dokunmatik hedef >= 48x48 dp | Manuel kontrol |
| Uyumluluk | Android 5.0+ (API 21+) | Fiziksel cihaz testi |
| Offline | Tum veri cihazda | Airplane mode testi |
| Crash-free | >= 99% crash-free sessions | Manuel test loglari |

### 5.5 Bagimliliklar ve Riskler

| Bagimlilik | Risk | Azaltma |
|------------|------|---------|
| Google Nearby Connections API | GMS olmayan cihazlarda (Huawei) calismayabilir | BLE fallback (`flutter_blue_plus`) zaten mevcut |
| flutter_blue_plus | Android OEM farkliliklari (Xiaomi, Samsung) | Retry timer 5 sn, forceRescan, race condition fix |
| X25519/ChaCha20 paketi | Dart native degil, pure Dart implementation | NaCl test vektorleriyle unit test |
| 2+ fiziksel cihaz gerekli | Emulatörde BLE calismaz | 2 Xiaomi/Redmi test cihazi mevcut |

### 5.6 Acik Sorular

1. Huawei cihazlarda (GMS yok) Nearby calismazsa BLE-only mod nasil davranacak?
2. iOS entegrasyonu icin Multipeer Connectivity mi, yoksa BLE peripheral mi tercih edilecek?

---

## 6. Piyasa ve Rekabet Analizi

### 6.1 Pazar Buyuklugu (TAM / SAM / SOM)

- **TAM:** Global offline mesh mesajlasma pazari — ~$500M (2024 tahmini).
- **SAM:** Turkiye + MENA bolgesi afet riskli ulkeler — ~50M potansiyel kullanici.
- **SOM:** 1-3 yil icinde 100K-500K aktif kullanici (universite ogrencileri, AFAD gonulluleri).

### 6.2 Rakip Analizi (Feature Matrix)

| Ozellik | AfetNet | BridgeFy | Briar | Signal | AFAD App |
|---------|---------|---------|-------|--------|----------|
| Ucretsiz plan | ✅ | ❌ (trial) | ✅ | ✅ | ✅ |
| Android destegi | ✅ | ✅ | ✅ | ✅ | ✅ |
| iOS destegi | 🟡 (V2) | ✅ | ❌ | ✅ | ✅ |
| Offline calisma | ✅ | ✅ | ✅ | ❌ | ❌ |
| Mesh multi-hop | ✅ | ✅ | ✅ | ❌ | ❌ |
| Uctan uca sifreleme | ✅ | ❌ | ✅ | ✅ | ❌ |
| Anonim kimlik | ✅ | ❌ | ✅ | ❌ | ❌ |
| Acik kaynak | ✅ | ❌ | ✅ | ✅ | ❌ |
| Turkiye odakli | ✅ | ❌ | ❌ | ❌ | ✅ |
| SOS broadcast | ✅ | ✅ | ❌ | ❌ | ✅ |
| Harita (offline) | ✅ | ❌ | ❌ | ❌ | ✅ |

### 6.3 Detayli Rakip Profilleri (3 tane)

#### Rakip 1: BridgeFy

- **Play Store / App Store linki:** bridgefy.me
- **Kurulus:** 2014
- **Indirme sayisi:** 5M+
- **Rating:** ~3.8 / 10K yorum
- **Fiyatlandirma:** Ucretsiz (reklamli), Pro abonelik
- **Guclu yonler:** (1) Hem iOS hem Android, (2) Bluetooth mesh patenti, (3) Buyuk olcekli testler (protestolarda 1M+ kullanici)
- **Zayif yonler:** (1) Kapali kaynak, (2) ABD merkezli sunucu bagimliligi, (3) KVKK uyumsuz, (4) Turkiye'de yerellestirme yok

#### Rakip 2: Briar

- **Play Store linki:** briarproject.org
- **Kurulus:** 2016 (ABD/Almanya)
- **Indirme sayisi:** 100K+
- **Rating:** ~4.2 / 5K yorum
- **Fiyatlandirma:** Tamamen ucretsiz, bagis destekli
- **Guclu yonler:** (1) Acik kaynak, (2) Tor + Bluetooth + WiFi Direct, (3) Guclu sifreleme
- **Zayif yonler:** (1) Sadece Android, (2) Kullanimi karmasik (Tor ayarlari), (3) Afet odakli degil, (4) Harita/konum yok

#### Rakip 3: AFAD Resmi Uygulamasi

- **Play Store:** AFAD Acil Yardim Butonu
- **Kurulus:** T.C. icisleri Bakanligi
- **Indirme sayisi:** 1M+
- **Rating:** ~3.5 / 15K yorum
- **Fiyatlandirma:** Ucretsiz
- **Guclu yonler:** (1) Resmi kaynak, (2) 112 entegrasyonu, (3) Deprem bilgilendirme
- **Zayif yonler:** (1) Offline calismaz, (2) Mesh ozelligi yok, (3) Kullanici arayuzu eski, (4) Mesajlasma yok

### 6.4 SWOT Analizi

```
┌──────────────────────────────┬──────────────────────────────┐
| GUCLU YONLER (Strengths)     | ZAYIF YONLER (Weaknesses)     |
| - Acik kaynak MIT lisans      | - iOS destegi yok (V1)        |
| - Turkiye'de gelistiriliyor   | - Sadece 2 cihaz test edildi  |
| - Hibrit BLE + WiFi Direct    | - UI/UX henuz polish degil    |
| - Uctan uca sifreleme         | - No automated CI/CD          |
| - Anonim kimlik               | - No analytics/crashlytics    |
├──────────────────────────────┼──────────────────────────────┤
| FIRSTALAR (Opportunities)     | TEHDITLER (Threats)           |
| - 2023 depremi sonrasi talep  | - Google Nearby API degisimi  |
| - AFAD isbirligi potansiyeli  | - BridgeFy Turkiye'ye girerse |
| - Universite ogrenci pazar    | - BLE patentleri (Nokia vb.)  |
| - LoRa modul entegrasyonu     | - Dusuk awareness (kullanici  |
|                               |   bilmiyor mesh'i)             |
└──────────────────────────────┴──────────────────────────────┘
```

### 6.5 Positioning Statement

> **FOR** deprem riskli bolgelerde yasayan Android kullanicilari
> **WHO** internet kesildiginde aileleri ve kurtarma ekipleriyle iletisimi kaybetmekten korkuyor
> **OUR PRODUCT IS A** tamamen offline calisan mesh mesajlasma uygulamasi
> **THAT** BLE ve WiFi Direct ile cihazdan cihaza givenli iletisim kurar
> **UNLIKE** BridgeFy (kapali kaynak, yabanci)
> **OUR PRODUCT** acik kaynak, KVKK uyumlu, Turkiye odakli ve ucretsizdir.

---

## 7. Teknoloji Yigini (Tech Stack)

### 7.1 Ozet Tablo

| Katman | Teknoloji | Versiyon | Rol |
|--------|-----------|----------|-----|
| UI framework | Flutter | 3.24+ | Cross-platform UI (su an sadece Android) |
| Dil | Dart | 3.5+ | Statik tipli, null-safe |
| Mimari | Clean Architecture | — | Presentation/Domain/Data ayrimi, feature-first |
| State management | flutter_riverpod | 2.5.1 | Reactive state, compile-time guvenli |
| Routing | go_router | 14.2.7 | Declarative navigation + deep link |
| BLE | flutter_blue_plus | 1.32.12 | BLE central + peripheral scan/connect |
| WiFi Direct | nearby_connections | 4.2.0 | Google Nearby — WiFi Direct + BLE hibrit |
| Crypto | cryptography | 2.7.0 | X25519 + ChaCha20-Poly1305 |
| Local DB | hive + hive_flutter | 2.2.3 / 1.1.0 | NoSQL, build_runner gerekmez |
| Secure Storage | flutter_secure_storage | 9.2.2 | Android Keystore / iOS Keychain |
| Permissions | permission_handler | 11.3.1 | Runtime permission yonetimi |
| Background | flutter_background_service | 5.0.10 | Ekran kapaliyken mesh calismasi |
| Connectivity | connectivity_plus | 6.0.5 | Internet var/yok algilama |
| Map | flutter_map + latlong2 | 7.0.2 / 0.9.1 | Offline OSM tile cache |
| Topology | graphview | 1.2.0 | Mesh ag gorsellestirme |
| Location | geolocator | 13.0.1 | GPS konum alma |
| Utils | uuid, equatable, intl, archive, logger, qr_flutter | cesitli | ID uretimi, karsilastirma, tarih, sikistirma, loglama, QR |
| Lint | very_good_analysis | 6.0.0 | Kod kalitesi ve tutarlilik |
| Testing | flutter_test + mocktail | SDK / 1.0.4 | Unit ve widget testleri |

### 7.2 Her Teknoloji Icin Detay

#### 7.2.1 Flutter 3.24

- **Ne?** Google tarafindan gelistirilen, tek kaynaktan cok platformlu UI toolkit.
- **Kategori:** Cross-platform UI framework
- **Neden secildi:**
  1. Tek gelistirici, tek kod tabani — Android ve (gelecekte) iOS.
  2. Material 3 tasarim sistemi ile hizli UI iterasyonu.
  3. Hot reload ile gelistirme dongusu < 500ms.
- **Temel ozellikler:** Widget-based declarative UI, Skia/Impeller rendering, null safety, platform channel, tree shaking.
- **Projedeki rolu:** Tum UI, state, navigation ve business logic Flutter'da yazildi.
- **Alternatifler:** Kotlin (sadece Android), React Native (JS bridge overhead), SwiftUI + Jetpack Compose (2x efor).
- **Trade-off:** APK baseline ~7 MB; yeni native API'ler icin wrapper gerekli.

#### 7.2.2 flutter_riverpod 2.5.1 (State Management)

- **Ne?** Compile-time guvenli, reaktif state management kutuphanesi.
- **Kategori:** State management
- **Neden secildi:**
  1. Provider'dan daha guvenli — compile-time hata kontrolu.
  2. `FutureProvider`, `StreamProvider` ile async state yonetimi kolay.
  3. DI (Dependency Injection) ile test edilebilirlik yuksek.
- **Projedeki rolu:** Tum ekranlar `ConsumerWidget` ile Riverpod provider'lari dinler. `MeshOrchestrator`, `MessagesRepository`, `RoutingEngine` tumu Riverpod uzerinden enjekte edilir.
- **Alternatifler:** Provider (daha az guvenli), Bloc (karmasik), GetX (global singleton, anti-pattern).

#### 7.2.3 hive 2.2.3 + hive_flutter 1.1.0 (Local Storage)

- **Ne?** Dart/Flutter icin hizli, hafif NoSQL veritabani. build_runner gerekmez.
- **Kategori:** Local DB
- **Neden secildi:**
  1. build_runner yok — JSON encode/decode ile calisir, gelistirme hizli.
  2. SQLite'dan daha hizli read/write (benchmark: 2-3x).
  3. Box modeli basit; `messages`, `conversations`, `peers` gibi ayrik kutular.
- **Projedeki rolu:** `MessagesRepository` Hive uzerinde `messages` ve `conversations` box'larini kullanir. `PeersRepository` `peers` box'ini kullanir.
- **Alternatifler:** SQLite (ilişkisel, daha yavas), Drift (build_runner gerekli), Isar (guncelleme durdu).

#### 7.2.4 flutter_blue_plus 1.32.12 (BLE Transport)

- **Ne?** Flutter'da BLE central ve peripheral mod destegi.
- **Kategori:** Bluetooth Low Energy
- **Neden secildi:**
  1. 2024'te peripheral mode destegi eklendi (cihaz reklamlama).
  2. Android ve iOS'ta stabil, aktif bakim.
  3. Raw scan, connect, read/write characteristic destegi.
- **Projedeki rolu:** `NearbyTransport` altinda BLE fallback olarak kullanilir. `ScanScreen`'de radar animasyonuyla BLE tarama gorunur.
- **Alternatifler:** `flutter_blue` (bakimsiz), `ble` (daha karmasik).

#### 7.2.5 nearby_connections 4.2.0 (WiFi Direct + BLE Hibrit)

- **Ne?** Google Nearby Connections API'nin Flutter wrapper'i.
- **Kategori:** WiFi Direct / BLE hibrit transport
- **Neden secildi:**
  1. WiFi Direct ile BLE'dan 10x daha hizli veri aktarimi.
  2. Otomatik transport secimi (BLE -> WiFi Direct upgrade).
  3. Android 5+ destegi.
- **Projedeki rolu:** Birincil transport katmani. `NearbyTransport` sinifi bu paketi kullanir. `MeshOrchestrator` uzerinden mesajlar bu kanaldan iletilir.
- **Risk:** GMS olmayan cihazlarda calismayabilir (Huawei). Cozum: BLE fallback.

#### 7.2.6 cryptography 2.7.0 (E2E Encryption)

- **Ne?** Pure Dart NaCl uyumlu kriptografi kutuphanesi.
- **Kategori:** Cryptography
- **Neden secildi:**
  1. X25519 + ChaCha20-Poly1305 modern standardi uygular.
  2. Pure Dart — platforma bagimli degil, her yerde calisir.
  3. RFC 7539 test vektorleriyle dogrulanabilir.
- **Projedeki rolu:** `EncryptionServiceImpl` X25519 key exchange, HKDF key derivation, ChaCha20-Poly1305 encrypt/decrypt islemlerini yapar.
- **Alternatifler:** `pointycastle` (daha buyuk, daha yavas), platform native (Android Keystore) — ama cross-platform ihtiyaci var.

#### 7.2.7 flutter_map 7.0.2 (Offline Map)

- **Ne?** Flutter'da OpenStreetMap tile'larini gosteren, offline cache destekli harita kutuphanesi.
- **Kategori:** Map
- **Neden secildi:**
  1. Google Maps'ten bagimsiz — API key gerektirmez.
  2. Tile cache ile offline calisir (afet icin kritik).
  3. `flutter_map`'in tile provider'i override edilebilir.
- **Projedeki rolu:** `MapScreen` offline tile cache ile calisir. `MeshStatusScreen`'den "Harita" butonuyla acilir.

#### 7.2.8 go_router 14.2.7 (Navigation)

- **Ne?** Declarative, deep-link destekli Flutter router.
- **Kategori:** Routing
- **Neden secildi:**
  1. URL tabanli routing — web ve derin baglantilar icin hazir.
  2. `ShellRoute` ile alt navigasyon (BottomNav) destegi.
  3. `GoRouterState` ile parametre yonetimi kolay.
- **Projedeki rolu:** `/mesh`, `/conversations`, `/sos`, `/topology`, `/chat/:conversationId`, `/map`, `/scan`, `/identity`, `/settings` rotalari.

### 7.3 Reddedilen Teknoloji Kararlari

| Aday | Kategori | Neden secmedik |
|------|----------|----------------|
| GetX | State management | Global singleton, compile-time guvenligi yok, test edilemez |
| SQLite (raw) | Local DB | Hive build_runner gerektirmediginden daha hizli gelistirme |
| Drift | Local DB | build_runner gerektirir, proje kapsami icin asiri |
| google_maps_flutter | Map | API key gerektirir, offline cache zor |
| firebase_auth | Auth | Anonim kimlik tasarimi, sunucu bagimliligi istemiyoruz |

### 7.4 Tech Stack Mimari Karari (ADR Ozeti)

- **ADR-001:** Hive over SQLite — build_runner ihtiyaci yok, gelistirme hizi oncelikli.
- **ADR-002:** Riverpod over Provider/Bloc — compile-time guvenlik, test edilebilirlik.
- **ADR-003:** Nearby + BLE hibrit over BLE only — WiFi Direct ile buyuk veri hizli iletilir.

---

## 8. Sistem Mimarisi

### 8.1 Yuksek Seviye Mimari (C4 — Level 1: Context)

```mermaid
flowchart LR
    User(("👤 Son Kullanici<br/>Android"))
    App["<b>AfetNet</b><br/>Flutter App"]
    MeshPeer["Mesh Dugumleri<br/>(Yakin Cihazlar)"]
    OSM[("OpenStreetMap<br/>(Tile Server)")]

    User -->|"Dokunmatik etkilesim"| App
    App -->|"BLE / WiFi Direct"| MeshPeer
    App -->|"HTTPS (tile indirme)"| OSM
```

*(Not: V1'de backend yok; tamamen offline mesh.)*

### 8.2 Container Seviyesi (C4 — Level 2)

```mermaid
flowchart TD
    subgraph Mobile["📱 Flutter App"]
        UI["Presentation Layer<br/>(Screens + Widgets)"]
        SM["State Management<br/>(Riverpod Providers)"]
        Domain["Domain Layer<br/>(Entities + Services)"]
        Data["Data Layer<br/>(Repository Impl + DataSources)"]
        Cache[("Local Cache<br/>Hive Boxes")]
    end

    UI --> SM
    SM --> Domain
    Domain -.abstract.-> Data
    Data --> Cache
    Data -->|"BLE / Nearby"| Transport
```

### 8.3 Clean Architecture Katman Sorumluluklari

| Katman | Sorumluluk | Flutter/Dart | Kural |
|--------|-----------|--------------|-------|
| **Presentation** | UI render, kullanici input'u, state dinleme | `Widget`, `ConsumerWidget`, `StatelessWidget` | Domain'e bagimli — Data'yi bilmez |
| **Domain** | Is kurallari, Entity, abstract service | Saf Dart (Flutter import'u yok!) | Hicbir katmana bagimli degil |
| **Data** | Repository implementasyonu, data sources | `Hive`, `nearby_connections`, JSON | Domain'deki abstract'i implement eder |

**Bagimlilik yonu:** Presentation → Domain ← Data

### 8.4 Onemli Akislar (Sequence Diagrams)

#### 8.4.1 Akis — Mesaj Gonderme (SOS veya Direkt)

```mermaid
sequenceDiagram
    participant U as Kullanici
    participant C as ChatScreen
    participant M as MeshOrchestrator
    participant E as EncryptionService
    participant P as PacketSerializer
    participant T as NearbyTransport
    participant R as MessagesRepository

    U->>C: Mesaj yaz + Gonder
    C->>M: sendMessage(text, recipientId)
    M->>E: encrypt(content, recipientPubKey)
    E-->>M: ciphertext + nonce + mac
    M->>P: serialize(packet)
    P-->>M: binary packet (<= 512 byte)
    M->>R: save(localMessage)
    M->>T: sendPacket(binary)
    T-->>M: success / fail
    M->>R: updateStatus(id, status)
```

#### 8.4.2 Akis — Mesaj Alma ve Deduplication

```mermaid
sequenceDiagram
    participant T as NearbyTransport
    participant M as MeshOrchestrator
    participant D as DeduplicationFilter
    participant R as RoutingEngine
    participant E as EncryptionService
    participant Msg as MessagesRepository

    T->>M: onPacketReceived(binary)
    M->>D: hasSeen(packetId)?
    alt Daha once goruldu
        D-->>M: evet -> DROP
    else Yeni paket
        D-->>M: hayir -> devam et
        M->>R: nextHop(destination)
        alt Benim mesajim
            M->>E: decrypt(ciphertext, nonce, mac)
            E-->>M: plaintext
            M->>Msg: save(incomingMessage)
        else Baskasina
            M->>T: forwardPacket(binary)
        end
    end
```

#### 8.4.3 Akis — Sohbet Silme (Lokal)

```mermaid
sequenceDiagram
    participant U as Kullanici
    participant CS as ConversationsScreen
    participant Repo as MessagesRepository
    participant Hive as Hive Boxes

    U->>CS: Silme ikonuna bas
    CS->>U: "Bu cihazdan silinsin mi?" dialog
    U->>CS: Onay
    CS->>Repo: deleteConversation(id)
    Repo->>Hive: conversations.delete(id)
    Repo->>Hive: messages.deleteAll(convMessages)
    Hive-->>Repo: tamamlandi
    Repo-->>CS: provider invalidate -> liste yenilenir
```

### 8.5 Deployment Topology

```
┌─────────────────┐
│  Test Cihaz 1   │     ┌─────────────────┐
│  (Xiaomi)       │◄───►│  Test Cihaz 2   │
│  Flutter App    │ BLE │  (Redmi)        │
│  + Hive         │     │  Flutter App    │
│  + Nearby       │     │  + Hive         │
└─────────────────┘     └─────────────────┘
```

*(V1'de sunucu yok; deployment sadece APK olarak.)*

### 8.6 Mimari Kararlar (ADR'lar)

- **ADR-001:** Feature-first klasor yapisi — `lib/features/mesh/`, `lib/features/messaging/` vb.
- **ADR-002:** Riverpod provider override ile test — `useSimulatorTransportProvider` ile BLE mock'lanir.
- **ADR-003:** JSON over HiveType adapter — build_runner gereksiz, gelistirme hizli.

### 8.7 Katlama / Olcekleme Plani

| Kullanici yuku | Aksiyon |
|----------------|---------|
| 0 - 1K kullanici | Yerel mesh, sunucu yok |
| 1K - 10K | Internet relay sunucu (opsiyonel) |
| 10K+ | LoRa modul destegi, AFAD isbirligi |

---

## 9. Veri Modeli ve API Tasarimi

### 9.1 Local DB Semasi (Hive)

AfetNet V1'de backend yoktur; tum veri Hive kutularinda lokal olarak saklanir.

#### Hive Box: `messages`

```dart
// JSON encoded Map<String, dynamic> olarak saklanir
{
  "id": "uuid-v4",
  "conversationId": "sos-broadcast" | "peer-fingerprint",
  "senderId": "8-byte-fingerprint",
  "recipientId": "8-byte-fingerprint" | null,
  "content": "mesaj metni",
  "type": "text" | "location" | "sos" | "file" | "system",
  "sentAt": "2026-05-21T14:30:00Z",
  "deliveredAt": null,
  "readAt": null,
  "hopCountUsed": 2,
  "routePath": ["A", "B", "C"],
  "priority": "normal" | "high" | "sos",
  "status": "queued" | "sending" | "sent" | "delivered" | "read" | "failed",
  "attachedLatitude": 38.4017,
  "attachedLongitude": 42.1083,
  "attachedFilePath": null
}
```

#### Hive Box: `conversations`

```dart
{
  "id": "sos-broadcast" | "peer-fingerprint",
  "type": "direct" | "group" | "broadcast",
  "displayName": "SOS Cagrisi" | "Peer Nickname",
  "lastMessagePreview": "son mesaj...",
  "lastMessageAt": "2026-05-21T14:30:00Z",
  "unreadCount": 3,
  "isMuted": false,
  "isPinned": false
}
```

#### Hive Box: `peers`

```dart
{
  "id": "8-byte-fingerprint",
  "publicKey": "base64-public-key",
  "firstSeenAt": "2026-05-21T10:00:00Z",
  "lastSeenAt": "2026-05-21T14:30:00Z",
  "nickname": null,
  "isBlocked": false
}
```

### 9.2 Backend Veritabani

V1'de backend yoktur. Gelecek versiyonlarda opsiyonel relay sunucu icin:

#### ER Diyagram (Gelecek)

```mermaid
erDiagram
    USERS ||--o{ MESSAGES : sends
    USERS ||--o{ CONVERSATIONS : has
    USERS {
        uuid id PK
        string fingerprint UK
        string public_key
        timestamp created_at
    }
    MESSAGES {
        uuid id PK
        uuid sender_id FK
        uuid recipient_id FK
        string content_encrypted
        timestamp created_at
    }
```

### 9.3 Index Stratejisi

| Box | Index | Amaç |
|-----|-------|------|
| messages | conversationId (implicit) | Sohbet bazli mesaj sorgusu |
| conversations | lastMessageAt (sort) | Zaman siralamasi |
| peers | lastSeenAt (sort) | Son gorulmeye gore siralama |

### 9.4 API Tasarimi

V1'de REST API yoktur. Mesh protokolu binary paket uzerinden calisir:

#### Mesh Paket Formati (Binary)

```
[Header: 58 byte]
  magic (4): 0xAFET
  version (1): 1
  type (1): message | sosBroadcast | heartbeat | ack
  flags (1): encrypted | compressed
  reserved (1): padding
  packetId (16): UUID
  src (8): sender fingerprint
  dst (8): recipient fingerprint
  hopCount (1): current hop
  maxHop (1): max allowed
  ttl (4): seconds remaining
  createdAt (8): timestamp
  priority (1): normal | high | sos
  padding (3): alignment

[Payload: variable, max ~430 byte (512 - 58 - 24 MAC)]
  encrypted ciphertext

[Trailer: 16 byte]
  Poly1305 MAC
```

**Max paket boyutu:** 512 byte (BLE MTU limiti).

### 9.5 Rate Limiting Politikasi

V1'de merkezi sunucu olmadigindan rate limiting mesh katmaninda yapilir:

| Mekanizma | Limit |
|-----------|-------|
| Per-cihaz broadcast | 1 sn aralikla |
| SOS flood onleme | Ayni cihazdan 10 sn icinde max 3 SOS |
| Deduplication | Son 10.000 paket ID Bloom filter benzeri cache |

### 9.6 Cihaz API / Platform Izinleri

| Platform | Permission | Amaç | Runtime isteme akisi |
|----------|-----------|------|----------------------|
| Android | `BLUETOOTH_SCAN` | BLE tarama | Ilk acilis, aciklayici modal |
| Android | `BLUETOOTH_ADVERTISE` | BLE reklamla | Ilk acilis |
| Android | `BLUETOOTH_CONNECT` | BLE baglan | Ilk acilis |
| Android | `ACCESS_FINE_LOCATION` | BLE scan + konum | Ilk acilis |
| Android | `ACCESS_BACKGROUND_LOCATION` | Arkaplan konum | Ayarlardan manuel |
| Android | `NEARBY_WIFI_DEVICES` | WiFi Direct | Ilk acilis |
| Android | `POST_NOTIFICATIONS` | Bildirim | Ilk mesaj alindiginda |
| Android | `FOREGROUND_SERVICE` | Arkaplan mesh | Ilk acilis |
| Android | `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` | Pil optimizasyonu disi | Ayarlardan manuel |

### 9.7 Offline Senkronizasyon Stratejisi

- **Read:** Hive-first, tum veri cihazda.
- **Write:** Optimistic UI (mesaj hemen gosterilir), sonra transport gonderimi.
- **Conflict resolution:** Lokal cihaz otoriter; mesh uzerinde "last-write-wins".
- **Cache TTL:** Mesajlar 24 saat (TTL) sonra otomatik duser.

---

## 10. UI/UX Tasarimi

### 10.1 Navigation Mimarisi

```
App Shell (BottomNavigationBar)
├── /mesh              # Mesh ana ekrani (bagli cihazlar, durum)
│   └── /scan          # Radar animasyonlu cihaz tarama
├── /conversations     # Sohbet listesi (SOS + normal)
│   └── /chat/:id      # Sohbet detayi
├── /sos               # SOS acil cagrisi ekrani
├── /topology          # Mesh ag topolojisi (graphview)
└── /map               # Offline harita

Digder (top-level):
├── /onboarding        # Ilk acilis (izinler, tanitim)
├── /identity          # Kimlik ekrani (fingerprint, QR)
├── /settings          # Ayarlar (tema, mesh, dil)
```

### 10.2 User Flow (Ana Akislar)

#### Akis 1 — Ilk Acilis ve Onboarding

```mermaid
flowchart LR
    A(App Launch) --> B{Ilk kez mi?}
    B -->|Evet| C(Onboarding — 3 sayfa: AfetNet nedir, izinler, hazir)
    C --> D[Izin isteme sirasi]
    D --> E{Izinler verildi mi?}
    E -->|Evet| F(MeshStatusScreen)
    E -->|Hayir| G(Uyari + tekrar dene)
    B -->|Hayir| F
```

#### Akis 2 — Mesaj Gonderme

```mermaid
flowchart LR
    A(MeshStatusScreen) --> B(Cihaz listesi)
    B --> C[ConversationsScreen]
    C --> D{Yeni sohbet?}
    D -->|Evet| E[Komsu secimi bottom sheet]
    E --> F[ChatScreen]
    D -->|Hayir| F
    F --> G[Mesaj yaz]
    G --> H{Gonder}
    H --> I[Encrypt + Serialize]
    I --> J[NearbyTransport send]
    J --> K[Durum guncelle: sending -> sent]
```

#### Akis 3 — SOS Broadcast

```mermaid
flowchart LR
    A(SosScreen) --> B[3 saniye basili tut]
    B --> C{Onay}
    C -->|Evet| D[SOS mesaji olustur]
    D --> E[Konum ekle (lat/long)]
    E --> F[Broadcast destination: ffffffffffffffff]
    F --> G[Priority: sos]
    G --> H[Tum mesh'e yayin]
    H --> I[ConversationsScreen — SOS bolumu kirmizi]
```

### 10.3 Design System

#### Material 3 Tema

```dart
final lightTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF006494), // Mavi-yesil
    brightness: Brightness.light,
  ),
  useMaterial3: true,
);

final darkTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF006494),
    brightness: Brightness.dark,
  ),
  useMaterial3: true,
);
```

#### Renk Paleti (Material 3 dynamic)

| Rol | Light | Dark |
|-----|-------|------|
| Primary | #006494 | #8ECFF3 |
| OnPrimary | #FFFFFF | #00344F |
| Secondary | #4F606E | #B7C9D8 |
| Surface | #F8F9FA | #1A1C1E |
| Error | #BA1A1A | #FFB4AB |
| SOS (custom) | #DC2626 | #EF4444 |
| SOS read | #F97316 | #FB923C |

#### Tipografi

| Seviye | Boyut / Line-height / Agirlik |
|--------|-------------------------------|
| displayLarge | 57/1.12/400 |
| headlineMedium | 28/1.28/400 |
| titleLarge | 22/1.27/500 |
| bodyLarge | 16/1.5/400 |
| bodyMedium | 14/1.43/400 |
| labelLarge | 14/1.43/500 |

Font: Sistem varsayilani (Roboto/Android, San Francisco/iOS).

#### Spacing ve Layout

- 8-point grid: 4, 8, 12, 16, 24, 32, 48 px
- Safe area: Her ekranda `SafeArea` wrapper
- Dokunmatik hedef minimum: 48x48 dp

#### Component Kutuphanesi

- **Material 3:** `FilledButton`, `OutlinedButton`, `NavigationBar`, `SnackBar`, `Dialog`, `ListTile`, `Divider`
- **Kendi widget'larimiz:**
  - `_SosTile` — kirmizi/turuncu SOS cagrisi kutucugu
  - `_ChatTile` — normal sohbet kutucugu (unread badge)
  - `_SectionHeader` — bolum basligi (ikon + etiket)
  - `_NeighborStartList` — komsu baslatma listesi
  - Radar tarama animasyonu (custom `AnimatedBuilder`)

### 10.4 Wireframe'ler (Low-Fi)

Ekran basina wireframe `repo/docs/wireframes/` altinda:

- [x] Splash / Onboarding (3 sayfa)
- [x] Mesh Ana Ekran (bagli cihazlar, durum, "Cihaz Tara" butonu)
- [x] Radar Tarama Ekrani (animasyonlu)
- [x] Sohbetler (SOS bolumu + normal sohbetler + silme ikonu)
- [x] Chat (gonderen/alici bubble, long-press silme)
- [x] SOS Ekrani (buyuk kirmizi buton, 3 saniye basili tutma)
- [x] Harita (OSM tile, konum isareti, offline cache bilgisi)
- [x] Topoloji (graphview ile ag gorsellestirme)
- [x] Kimlik (fingerprint, QR kodu)
- [x] Ayarlar (tema, mesh parametreleri)

### 10.5 Mockup'lar (Hi-Fi)

Figma linki henuz olusturulmadi. Ekran goruntuleri:

| Ekran | Aciklama |
|-------|----------|
| Mesh Durumu | Bagli cihaz sayisi, "Cihaz Tara" butonu, harita butonu |
| Radar Tarama | Merkezde animasyonlu radar, dis halkada bulunan cihazlar |
| Sohbetler | Ust: kirmizi SOS Cagrilari, cizgi, alt: normal sohbetler |
| Chat | Baloncuklar (gonderen sag, alici sol), saat, silme ikonu |
| SOS | Tam ekran kirmizi buton, "3 sn basili tut" metni |
| Harita | OSM tile, mevcut konum dairesi, uyari banner |
| Topoloji | Graphview dugumleri, cizgiler, dugum etiketleri |
| Kimlik | Fingerprint hex, QR kodu, kopyalama butonu |
| Ayarlar | Light/Dark switch, mesh ayarlari (scan sure, heartbeat) |

### 10.6 Responsive — Cihaz Boyutlari

| Cihaz sinifi | Genislik | Layout |
|--------------|----------|--------|
| Compact phone | < 360 dp | Tek kolon, BottomNav |
| Normal phone | 360-600 dp | Tek kolon, BottomNav |
| Tablet | 600-900 dp | 2 kolon (master-detail) |
| Landscape | h < 480 dp | Yatay layout, kompakt header |

Flutter'da: `LayoutBuilder` + `MediaQuery`.

### 10.7 Erisilebilirlik (a11y) Notlari

- [x] Kontrast >= 4.5:1 (normal metin)
- [x] Tum interaktif widget'lara `Semantics` etiketi
- [x] Dokunmatik hedef >= 48x48 dp
- [x] `MediaQuery.textScaler` destegi
- [x] Renk tek basina anlam tasmaz: SOS'da kirmizi + ikon + metin
- [ ] Screen reader (TalkBack) tam gezinti — kismi
- [ ] Focus ring — kismi

### 10.8 Micro-interactions ve Animasyonlar

| Etkilesim | Sure | Flutter API |
|-----------|------|-------------|
| Buton basma ripple | 200ms | `InkWell` |
| Sayfa gecisi | 300ms | `GoRouter` default |
| Bottom sheet acilis | 250ms | `showModalBottomSheet` |
| SnackBar | 4s | `ScaffoldMessenger` |
| Radar tarama | surekli | `AnimatedBuilder` + `RotationTransition` |
| Liste item press | 150ms | `AnimatedContainer` |
| SOS buton basili tutma | 3sn | `GestureDetector.onLongPress` |

### 10.9 Bos / Yukleniyor / Hata Durumlari

| Ekran | Empty | Loading | Error |
|-------|-------|---------|-------|
| Mesh | "Henuz cihaz bagli degil" + Tara butonu | CircularProgressIndicator | "Bluetooth kapali" uyari banneri |
| Sohbetler | "Heniz sohbet yok" + komsu baslatma | Shimmer skeleton | "Yuklenemedi" snackbar |
| Chat | "Heniz mesaj yok" | — | "Gonderilemedi" kirmizi snackbar |
| Harita | — (default Bitlis merkez) | CircularProgressIndicator | "Konum alinamadi" banner |
| Topoloji | "Heniz ag verisi yok" | CircularProgressIndicator | — |

### 10.10 Dark Mode

- `ThemeMode.system` default
- Settings'ten manuel override: Light / Dark / System
- Tum renkler `ColorScheme` uzerinden
- SOS renkleri dark modda da korunur (kirmizi/turuncu)

---

## 11. Guvenlik, Performans, Test

### 11.1 Guvenlik

**Uygulanan kontroller:**

- [x] **Private key saklama:** `flutter_secure_storage` (Android Keystore / iOS Keychain)
- [x] **Uctan uca sifreleme:** X25519 + ChaCha20-Poly1305, pure Dart `cryptography` paketi
- [x] **Ara cihaz gizliligi:** Sadece hedef cihaz decrypt edebilir; router'lar sadece forward eder
- [x] **Anonimlik:** Telefon numarasi, isim, e-posta hicbir yerde istenmez veya saklanmaz
- [x] **Deduplication:** Son 10.000 paket ID cache'i ile replay saldirisi onlenir
- [x] **Input validation:** Mesaj boyutu <= 256 byte (on-encryption), paket <= 512 byte
- [x] **Permission minimum:** Sadece gercekten gerekli izinler (BLE, konum, Nearby)

**Uygulanmayan (V1 disi):**

- [ ] Root/Jailbreak detection
- [ ] Code obfuscation (debug build)
- [ ] Sertifika pinning (sunucu yok)
- [ ] ProGuard/R8 (debug build)
- [ ] OWASP Mobile Top 10 tam checklist
- [ ] 3. taraf kripto denetimi (Trail of Bits, NCC Group) — V4 hedefi

### 11.2 Performans

**Hedefler:**

| Metrik | Hedef | Olcum araci |
|--------|-------|-------------|
| Cold start (Android) | < 3 sn | Flutter DevTools |
| Ilk frame render | < 16ms (60 FPS) | DevTools |
| APK size (split ABI) | < 32 MB | `flutter build apk --split-per-abi` |
| Memory (idle, mesh aktif) | < 180 MB | Android Profiler |
| BLE keşif -> ilk peer | < 10 sn | Logcat timestamp |
| 3 cihaz zincir mesaj gecikmesi | < 5 sn | Stopwatch |
| Sifreleme (256 byte) | < 50 ms | Dart benchmark |

**Olculen degerler (2 Xiaomi/Redmi cihaz, debug build):**

| Metrik | Gercek Deger |
|--------|--------------|
| APK size (arm64-v8a debug) | ~28 MB |
| Cold start | ~2.1 sn |
| BLE tarama -> ilk peer | ~3-7 sn |
| Memory idle | ~140 MB |

**Optimizasyonlar uygulandi:**

- [x] `const` constructor'lar rebuild minimize
- [x] `ListView.builder` lazy loading
- [x] `flutter_map` tile cache (offline_maps/)
- [x] `hive` NoSQL — build_runner gerekmez
- [x] `go_router` declarative — navigasyon overhead'i dusuk

### 11.3 Test Stratejisi

**3 katmanli test piramidi:**

```
         ┌─ E2E (2 fiziksel cihaz) ───┐
         │  Nearby Connections mesaj     │
         │  + SOS broadcast                │
         ├───────────────────────────────┤
         │  Integration (widget test)     │
         │    ~5 UI ekran testi           │
         ├───────────────────────────────┤
         │     Unit (flutter_test)        │
         │   ~15 entity/service testi    │
         └───────────────────────────────┘
```

**Coverage hedefi:** %50+ overall (MVP), %80+ domain/ ve core/.

**Calistirma:**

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

**Unit test yapisi:**

```dart
// test/features/mesh/packet_serializer_test.dart
void main() {
  test('serialize + deserialize roundtrip', () {
    final packet = MeshPacket(/* ... */);
    final bytes = PacketSerializer.serialize(packet);
    final decoded = PacketSerializer.deserialize(bytes);
    expect(decoded.id, packet.id);
    expect(decoded.src, packet.src);
  });

  test('packet stays within 512 bytes', () {
    final packet = MeshPacket(/* max payload */);
    final bytes = PacketSerializer.serialize(packet);
    expect(bytes.length, lessThanOrEqualTo(512));
  });
}
```

**E2E test (manuel, 2 cihaz):**

1. Cihaz A acilir -> mesh baslar -> izinler verilir.
2. Cihaz B acilir -> mesh baslar.
3. Cihaz A'dan Cihaz B'ye mesaj gonderilir.
4. Cihaz B'de mesaj gorunur.
5. Cihaz A'dan SOS broadcast gonderilir.
6. Cihaz B'de SOS Cagrilari bolumunde gorunur (normal sohbetlerde gorunmez).
7. Cihaz A sohbeti silinir -> lokal olarak silinir, Cihaz B etkilenmez.

### 11.4 Hibrit Test Degerlendirmesi

Bu proje 2 fiziksel Android cihazda (Xiaomi/Redmi) manuel E2E test edilmistir. Build: `flutter build apk --debug --split-per-abi`.

---

## 12. Maliyet, Gelir Modeli, GTM

### 12.1 Business Model Canvas

| Blok | Icerik |
|------|--------|
| **Customer Segments** | Deprem bolgesi Android kullanicilari, AFAD gonulluleri |
| **Value Propositions** | Internet yokken mesh iletisim, uctan uca sifreleme, anonimlik |
| **Channels** | GitHub, universite paylasimlari, AFAD iletisimleri |
| **Customer Relationships** | Self-service, GitHub issue, email |
| **Revenue Streams** | Su an yok — acik kaynak, ucretsiz |
| **Key Resources** | Gelistirici zamani, test cihazlari, Flutter/Dart bilgisi |
| **Key Activities** | Kod gelistirme, test, dokumantasyon |
| **Key Partners** | Bitlis Eren Universitesi, Dr. Davut ARI |
| **Cost Structure** | Sadece gelistirici zamani (ogrenci final projesi) |

### 12.2 Gelir Modeli

Su an **gelir modeli yoktur**. Acik kaynak, ucretsiz, MIT lisansli.

Gelecekte dusunulebilecek modeller:
- **Freemium:** Temel mesh ucretsiz, LoRa modul entegrasyonu ucretli.
- **B2G (Devlete Hizmet):** AFAD ve belediyelere kurumsal mesh cozumu.
- **Bagis:** GitHub Sponsors, Buy Me A Coffee.

### 12.3 Maliyet Tahmini

#### 12.3.1 Tek Seferlik Gelistirme

| Kalem | Sure | Maliyet |
|-------|------|---------|
| Gelistirme (1 ogrenci, ~8 hafta, ~20 saat/hafta) | 160 saat | Ders kapsami (0 TL) |
| Test cihazlari (2 Xiaomi/Redmi, mevcut) | — | 0 TL |
| Google Play Developer (gelecekte) | — | $25 (tek seferlik) |
| **Toplam** | | **0 TL (ogrenci projesi)** |

#### 12.3.2 Aylik Altyapi — MVP

Su an hicbir altyapi maliyeti yok; tamamen offline:

| Bilesen | Saglayici | Aylik |
|---------|-----------|-------|
| GitHub | GitHub | 0 TL (public repo) |
| **TOPLAM** | | **0 TL** |

### 12.4 Unit Economics

Su an uygulanmiyor (gelir yok).

### 12.5 3-Yillik Gelir Projeksiyonu

Su an uygulanmiyor.

### 12.6 Go-to-Market (GTM) Stratejisi

#### 12.6.1 Ilk 100 Kullanici

1. Bitlis Eren Universitesi Bilgisayar Muhendisligi ogrencileri (50+ kisi)
2. GitHub uzerinden acik kaynak paylasimi
3. Reddit r/Turkey, r/FlutterDev paylasimi

#### 12.6.2 Launch Plani

| Asama | Zaman | Aksiyon |
|-------|-------|---------|
| MVP | Mayis 2026 | Ders teslimi, rapor, kod |
| Beta | Haziran 2026 | 20 universite ogrencisi testi |
| Play Store | Eylul 2026 | Google Play yayini (V1.1) |
| AFAD iletisim | 2027 | Resmi isbirligi gorusmeleri |

### 12.6.3 ASO (App Store Optimization)

- **Ana keyword:** afet, mesh, offline mesajlasma, deprem iletisim
- **Baslik:** AfetNet — Offline Mesh Iletisim
- **Kisa aciklama:** Internet yokken yakin cihazlarla givenli mesajlasma.

### 12.6.4 Growth Loops

- **Viral:** Kullanici sayisi arttikca mesh agi guclenir (daha fazla cihaz = daha iyi kapsama).
- **Referans:** GitHub uzerinden fork ve katki.

---

## 13. Ek: Post-Launch Review

### 13.1 Neyi Iyi Yaptim?

1. **Hibrit transport:** BLE + WiFi Direct bir arada calistirmak zorlu ama basarili oldu. Nearby Connections WiFi Direct uzerinden hizli, BLE dusuk guc modu sagliyor.
2. **Clean Architecture:** Feature-first klasor yapisi, domain katmaninda saf Dart, presentation'da sadece UI. Bu yapi ekleme/cikarma yapmayi kolaylastirdi.
3. **SOS ayrimi:** `sos-broadcast` conversation ID ve `broadcast` tipi ile SOS mesajlari sadece kendi bolumunde gorunuyor, normal sohbetlere karismiyor.
4. **Lokal mesaj silme:** Kullanici istedigi sohbeti sadece kendi cihazindan silebiliyor; bu karmaşayi onluyor ve karsi tarafin mesajlarina dokunmuyor.
5. **Offline harita:** `flutter_map` + tile cache ile internet olmadan harita goruntuleme calisiyor.

### 13.2 Neyi Keske Farkli Yapsaydim?

1. **iOS erken entegrasyonu:** V1 sadece Android; iOS 14+ destegini erken baslatsaydim BLE peripheral modda zorluklari erken fark edebilirdim.
2. **Otomatik test:** Maestro E2E'yi kurmaya vakit bulamadim; sadece manuel 2 cihaz testi yaptim.
3. **UI/UX polish:** Akademik deadline nedeniyle bazi animasyonlar ve micro-interactions tam istedigim gibi olmadi.

### 13.3 En Buyuk 3 Zorluk ve Cozumu

1. **Zorluk:** BLE scan + connect race condition (Xiaomi cihazlarda baglanti kopma). **Cozum:** `_fingerprintToEndpoint` sadece CONNECTED durumunda set edildi; baglanti basarisiz olursa 5 saniyelik retry timer eklendi; duplicate connection request engellendi.
2. **Zorluk:** SOS mesajlari hem normal sohbetlere hem SOS bolumune dusuyordu. **Cozum:** `sendMessage`'da `conversationId: isSos ? 'sos-broadcast' : recipientFingerprint` yapildi. `_upsertConversation` ve `allConversations` metodlarinda legacy `direct` tipi `broadcast`'e normalize edildi.
3. **Zorluk:** `showDialog` icinde `Navigator.pop(context, ...)` siyah ekran/bug veriyordu. **Cozum:** Dialog'un kendi `dialogContext`'ini kullanmak gerekiyordu; `_` yerine `(dialogContext)` parametresi alindi.

### 13.4 Ogrendigim 5 Yeni Sey

1. **Bluetooth Low Energy MTU sinirlari:** 512 byte gibi gorunuyor ama header (58 byte) + MAC (16 byte) ciktiginda payload ~430 byte kaliyor. Mesajlari kisa tutmak gerekiyor.
2. **Google Nearby Connections API:** WiFi Direct + BLE hibrit calisiyor ama GMS olmayan cihazlarda (Huawei) calismiyor. Fallback strategisi sart.
3. **Hive NoSQL:** build_runner gerektirmedigi icin gelistirme cok hizli; ama `deleteAll` yaparken box key'lerini filtrelemek dikkat istiyor.
4. **X25519 key exchange:** Pure Dart'ta calisiyor ama key derivation (HKDF) ve nonce yonetimi kritik. `derivePerMessageNonce` ile tekrar kullanim onlendi.
5. **Flutter `showDialog` context yonetimi:** DIs `BuildContext`'i dialog icinde kullanmak hata veriyor; her zaman builder'dan gelen context kullanilmali.

### 13.5 Bu Projeyi Gercek Urune Donustursem Siradaki 3 Adim

1. **iOS destegi:** Core Bluetooth + Multipeer Connectivity entegrasyonu; iOS 14+ peripheral mode testleri.
2. **Huawei / GMS-yok cihaz destegi:** BLE-only mod, Nearby olmadan calisma.
3. **Play Store yayini:** Internal Track beta, ASO, 20 kullanici beta testi, sonra production.

### 13.6 Kullandigim Yapay Zeka Araclari

| Arac | Kullanim yuzdesi | Ne icin |
|------|------------------|---------|
| Claude Code (Cascade) | %70 | Kod uretme, refactoring, bug fix, mimari karar kontrolu, test yazma |
| ChatGPT | %20 | Dokumantasyon yazimi, aciklama metinleri |
| Cursor / Copilot | %10 | Autocomplete, kod tamamlama |

### 13.7 Iletisim

- **Ogrenci:** AHMET ENES KIRANSAL
- **Ogrenci No:** 24080410214
- **E-posta:** enes_kiransal@hotmail.com
- **Ders:** BMU1422 Mobil Programlama
- **Kurum:** Bitlis Eren Universitesi — Muhendislik-Mimarlik Fakultesi — Bilgisayar Muhendisligi
- **Danisman:** Dr. Ogr. Uyesi Davut ARI

---

## Ekler

- [x] Mimari karar kayitlari (ADR) — rapor icinde ozet
- [x] 9+ ekran goruntusu (mesh, radar, sohbetler, chat, SOS, harita, topoloji, kimlik, ayarlar)
- [x] Mimari diyagramlar (C4 Context, Container, Sequence)
- [x] Wireframe + mockup aciklamalari
- [x] Release APK — `repo/build/app/outputs/flutter-apk/`
- [x] `LICENSE` — MIT
- [x] `pubspec.lock` commit edildi
- [x] `.env.example` — ortam degiskenleri sablonu

> **Not:** Yukaridaki tum ekler `repo/` klasorunde mevcuttur. Rapor icinde bu dosyalara referans verilmistir.

---

<sub>Bu rapor `BMU1422 Mobil Programlama` dersi kapsaminda hazirlanmistir. Son guncelleme: 21 Mayis 2026.</sub>
"""

# ------------------------------------------------------------------
# README.md (ROOT)
# ------------------------------------------------------------------
README_ROOT = """# AfetNet — Bluetooth Mesh ile Afet Sonrasi Iletisim

> **Internet ve baz istasyonu yokken bile yakinindaki insanlarla mesajlas, konum paylas, yardim cagrisi yap.**

![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS%20(planned)-blue)
![Flutter](https://img.shields.io/badge/Flutter-3.24%2B-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.5%2B-0175C2?logo=dart)
![Zorluk](https://img.shields.io/badge/Zorluk-%E2%AD%90%E2%AD%90%E2%AD%90%E2%AD%90%E2%AD%90-darkred)
![Puan](https://img.shields.io/badge/Puan-Tavan%2045p-blue)
![Hafta](https://img.shields.io/badge/Hafta-13-gray)
![Lisans](https://img.shields.io/badge/License-MIT-green)
![Durum](https://img.shields.io/badge/Durum-Development-yellow)

<!--
![CI](https://github.com/KULLANICI_ADI/afetnet/actions/workflows/flutter.yml/badge.svg)
![Codecov](https://codecov.io/gh/KULLANICI_ADI/afetnet/branch/main/graph/badge.svg)
-->

## Ozet

**AfetNet**, deprem, sel, genis elektrik kesintisi veya diger altyapi cokusu durumlarinda **internet ve baz istasyonu olmadan** yakin cevredeki kisilerle givenli haberlesme saglayan bir Flutter mobil uygulamasidir. Bluetooth Low Energy (BLE) ve Google Nearby Connections (WiFi Direct + BLE hibrit) kullanarak **multi-hop mesh agi** kurar.

Mesajlar, alici dogrudan menzil dahilinde degilse, ara cihazlar uzerinden iletilir; maksimum **8 atlama** ve **24 saat TTL** ile **store-and-forward** calisir. **Uctan uca sifreleme** (X25519 + ChaCha20-Poly1305) ile ara cihazlar mesaj icerigini goremez. Kullanici **anonimdir** — telefon numarasi, isim veya e-posta sorulmaz.

## Demo

**APK Indir (Debug):** `repo/build/app/outputs/flutter-apk/app-arm64-v8a-debug.apk`

**Test Cihazi:** Android 8+ (BLE 4.2+) · iOS 14+ (planlanan)

**Demo Hesap:** Hesap **gerekmez** — anonim, cihaz bazli kimlik (X25519 public key fingerprint)

### Ekran Goruntuleri

| Mesh Durumu | Radar Tarama | Sohbetler | Chat | SOS | Harita | Topoloji |
|-----------|------------|-----------|------|-----|--------|----------|
| ![mesh](repo/docs/screenshots/01-mesh.png) | ![radar](repo/docs/screenshots/02-radar.png) | ![conversations](repo/docs/screenshots/03-conversations.png) | ![chat](repo/docs/screenshots/04-chat.png) | ![sos](repo/docs/screenshots/05-sos.png) | ![map](repo/docs/screenshots/06-map.png) | ![topology](repo/docs/screenshots/07-topology.png) |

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
    │   ├── domain/entities/identity.dart
    │   └── data/services/encryption_service_impl.dart
    ├── emergency/              # SOS ekrani
    │   └── presentation/sos_screen.dart
    ├── map/                    # Offline harita
    │   └── presentation/map_screen.dart
    ├── mesh/                   # BLE + Nearby + multi-hop routing
    │   ├── domain/entities/peer.dart
    │   ├── domain/entities/mesh_packet.dart
    │   ├── domain/entities/route_entry.dart
    │   ├── domain/services/routing_engine.dart
    │   ├── domain/services/packet_serializer.dart
    │   ├── domain/services/deduplication_filter.dart
    │   ├── data/datasources/nearby_transport.dart
    │   ├── data/datasources/simulator_transport.dart
    │   ├── data/services/mesh_orchestrator.dart
    │   └── presentation/
    │       ├── mesh_status_screen.dart
    │       ├── scan_screen.dart        # Radar animasyon
    │       ├── identity_screen.dart
    │       ├── settings_screen.dart
    │       └── onboarding_screen.dart
    ├── messaging/              # Mesajlasma + sohbet
    │   ├── domain/entities/message.dart
    │   ├── domain/entities/conversation.dart
    │   ├── data/repositories/messages_repository.dart
    │   └── presentation/
    │       ├── conversations_screen.dart
    │       └── chat_screen.dart
    └── topology/               # Mesh ag gorsellestirme
        └── presentation/topology_screen.dart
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
"""

# ------------------------------------------------------------------
# repo/README.md
# ------------------------------------------------------------------
README_REPO = """# afetnet/repo — Flutter Kaynak Kodu

AfetNet uygulamasinin Flutter kaynak kodu. Ust klasordeki [README.md](../README.md) ve [PROJE-RAPORU.md](../PROJE-RAPORU.md) dosyalari proje sunum ve raporunu icerir; bu klasor **kod icindir**.

## Hizli Baslangic

```bash
cp ../.env.example ../.env       # Varsayilan degerler offline calisir
flutter pub get
flutter run
# Test icin 2-3 fiziksel cihazda paralel calistirin
```

## Klasor Yapisi (Clean Architecture — feature-first)

```
repo/
├── pubspec.yaml
├── analysis_options.yaml             # very_good_analysis lint
├── android/
│   ├── app/
│   │   ├── build.gradle
│   │   └── src/main/AndroidManifest.xml   # BLE+Nearby izinleri
│   └── key.properties                # COMMIT ETMEYIN
├── ios/
│   ├── Runner/Info.plist             # NSBluetoothAlways + LocalNetwork
│   └── Podfile
│
├── lib/
│   ├── main.dart                     # Uygulama girisi, Hive init, identity olusturma
│   ├── app.dart                      # MaterialApp.router, ProviderScope
│   ├── core/
│   │   ├── constants/
│   │   │   └── app_constants.dart    # Mesh protokol sabitleri, box isimleri
│   │   └── theme/
│   │       └── app_theme.dart        # Light/Dark Material 3
│   │
│   └── features/
│       ├── crypto/                   # X25519 + ChaCha20-Poly1305
│       │   ├── domain/entities/identity.dart
│       │   └── data/services/encryption_service_impl.dart
│       ├── emergency/                # SOS ekrani
│       │   └── presentation/sos_screen.dart
│       ├── map/                      # Offline harita
│       │   └── presentation/map_screen.dart
│       ├── mesh/                     # BLE + Nearby + multi-hop routing
│       │   ├── domain/
│       │   │   ├── entities/peer.dart
│       │   │   ├── entities/mesh_packet.dart
│       │   │   ├── entities/route_entry.dart
│       │   │   ├── services/routing_engine.dart
│       │   │   ├── services/packet_serializer.dart
│       │   │   └── services/deduplication_filter.dart
│       │   ├── data/
│       │   │   ├── datasources/
│       │   │   │   ├── nearby_transport.dart     # Gercek BLE+Nearby
│       │   │   │   └── simulator_transport.dart   # Bellek-ici simulasyon
│       │   │   └── services/mesh_orchestrator.dart # Tum parcalari birlestirir
│       │   └── presentation/
│       │       ├── mesh_status_screen.dart
│       │       ├── scan_screen.dart              # Radar animasyon
│       │       ├── identity_screen.dart
│       │       ├── settings_screen.dart
│       │       └── onboarding_screen.dart
│       ├── messaging/              # Mesaj CRUD + sohbet
│       │   ├── domain/
│       │   │   ├── entities/message.dart
│       │   │   └── entities/conversation.dart
│       │   ├── data/
│       │   │   └── repositories/messages_repository.dart
│       │   └── presentation/
│       │       ├── conversations_screen.dart
│       │       └── chat_screen.dart
│       └── topology/               # Mesh ag gorsellestirme
│           └── presentation/topology_screen.dart
│
├── test/
│   ├── features/
│   │   ├── mesh/
│   │   │   ├── routing_engine_test.dart
│   │   │   ├── packet_serializer_test.dart
│       │   └── deduplication_filter_test.dart
│   │   └── crypto/
│   │       └── (test dosyalari)
│   └── fixtures/
│       └── mesh_topologies/
│           ├── linear_5_nodes.json
│           └── ...
│
├── assets/
│   └── i18n/                       # ARB dosyalari (TR, EN)
│
└── docs/
    ├── ARCHITECTURE.md
    ├── DATA-MODEL.md
    ├── PERMISSIONS.md
    ├── BLUETOOTH-MESH.md
    └── diagrams/
```

## Clean Architecture Kontrol Listesi

**Katman Ayrismi (+1p):**
- [x] `lib/features/` altinda 5 feature: crypto, emergency, map, mesh, messaging, topology
- [x] Her feature'da `domain/`, `data/`, `presentation/` alt klasorleri mevcut
- [x] `domain/` icinde Flutter/Hive/Dio import'u **yok** (saf Dart)
- [x] `presentation/` widget'lari dogrudan `data/` katmanina erismiyor

**Dependency Inversion + DI (+1p):**
- [x] `domain/services/` altinda abstract servis siniflari (Routing, Encryption, Transport)
- [x] Riverpod `Provider` abstract servise bagimli
- [x] DI: `ProviderScope` overrides — test'te `SimulatorTransport` mock'lanir

## Ekranlar ve Rotalar

| Rota | Ekran | Aciklama |
|------|-------|----------|
| `/mesh` | MeshStatusScreen | Bagli cihazlar, durum, "Cihaz Tara" butonu |
| `/scan` | ScanScreen | Radar animasyonlu BLE/Nearby tarama |
| `/conversations` | ConversationsScreen | SOS Cagrilari + Normal Sohbetler |
| `/chat/:id` | ChatScreen | Mesajlasma baloncuktari, silme |
| `/sos` | SosScreen | 3 saniye basili tutma SOS broadcast |
| `/topology` | TopologyScreen | Mesh ag graphview |
| `/map` | MapScreen | Offline OSM harita |
| `/identity` | IdentityScreen | Cihaz fingerprint, QR |
| `/settings` | SettingsScreen | Tema, mesh ayarlari |
| `/onboarding` | OnboardingScreen | Ilk acilis tanitim + izinler |

## Son Kod Degisiklikleri (Mayis 2026)

- **SOS ayrimi:** `sendMessage`'da `conversationId: isSos ? 'sos-broadcast' : recipientFingerprint`. `_upsertConversation` ve `allConversations`'da legacy `direct` tipi `broadcast`'e normalize edildi.
- **Lokal silme:** `MessagesRepository.deleteConversation(id)` eklendi. `ConversationsScreen`'de her `_SosTile` ve `_ChatTile`'a silme ikonu eklendi; onay dialogu ile `ref.invalidate(conversationsProvider)`.
- **Dialog bug fix:** `showDialog` builder'inda `_` yerine `(dialogContext)` kullanildi; `Navigator.pop(dialogContext, ...)`.
- **Radar tarama:** `ScanScreen` modern animasyonlu radar ekrani; `MeshStatusScreen`'den "Cihaz Tara" butonuyla `/scan` rotasina gidilir.
- **Race condition fix:** `nearby_transport.dart`'ta `_fingerprintToEndpoint` sadece CONNECTED'da set edilir; baglanti basarisizsa 5sn retry; duplicate request engellenir.
- **Packet serializer:** Header 58 byte (magic + version + type + flags + id + src + dst + hop + ttl + createdAt + priority + padding). Max paket 512 byte.

## Build

```bash
# Debug (test cihazlarina yuklemek icin)
flutter build apk --debug --split-per-abi

# Release
flutter build apk --release --split-per-abi
```

APK cikti: `build/app/outputs/flutter-apk/`

## Hata Ayiklama Ipuclari

- **BLE scan basarisiz:** Konum izni verilmis mi? Android 12+ `BLUETOOTH_SCAN` ayrı izin.
- **Nearby "STATUS_BLUETOOTH_OFF":** Bluetooth acik mi? GMS Core guncel mi?
- **Sifreleme hatasi "InvalidMacException":** `derivePerMessageNonce(seed, packetId)` ile nonce tekrar kullanimi onlendi.
- **Dialog siyah ekran:** `showDialog` icinde `Navigator.pop(context, ...)` yerine `Navigator.pop(dialogContext, ...)` kullan.

---

<sub>Kaynak kod README — detayli proje bilgisi icin ust klasordeki [README.md](../README.md) ve [PROJE-RAPORU.md](../PROJE-RAPORU.md)</sub>
"""

# Write files
write(os.path.join(ROOT, "PROJE-RAPORU.md"), REPORT)
write(os.path.join(ROOT, "README.md"), README_ROOT)
write(os.path.join(BASE, "README.md"), README_REPO)

print("Markdown dosyalari yazildi.")
print("Simdi DOCX uretimi basliyor...")

# ------------------------------------------------------------------
# DOCX generation
# ------------------------------------------------------------------
try:
    from docx import Document
    from docx.shared import Inches, Pt, RGBColor
    from docx.enum.text import WD_ALIGN_PARAGRAPH
    from docx.enum.style import WD_STYLE_TYPE

    doc = Document()

    # Helper: add heading
    def add_heading_text(text, level=1):
        p = doc.add_heading(text, level=level)
        return p

    # Helper: add paragraph
    def add_para(text, bold=False, italic=False):
        p = doc.add_paragraph()
        run = p.add_run(text)
        run.bold = bold
        run.italic = italic
        return p

    # Title
    title = doc.add_heading('AfetNet — Bluetooth Mesh ile Afet Sonrasi Iletisim', 0)
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER

    add_para('Proje Kodu: P40 | Zorluk: Cok Zor | Tavan Puan: 45p', italic=True).alignment = WD_ALIGN_PARAGRAPH.CENTER
    add_para('Ogrenci: AHMET ENES KIRANSAL | No: 24080410214 | E-posta: enes_kiransal@hotmail.com', italic=True).alignment = WD_ALIGN_PARAGRAPH.CENTER
    add_para('Ders: BMU1422 Mobil Programlama | Danisman: Dr. Ogr. Uyesi Davut ARI', italic=True).alignment = WD_ALIGN_PARAGRAPH.CENTER
    add_para('Kurum: Bitlis Eren Universitesi — Bilgisayar Muhendisligi | Donem: 2025-2026 Bahar', italic=True).alignment = WD_ALIGN_PARAGRAPH.CENTER
    doc.add_paragraph()

    # Section 1
    add_heading_text('1. Proje Kunyesi', level=1)
    add_para('Proje Adi: AfetNet — Bluetooth Mesh ile Afet Sonrasi Iletisim')
    add_para('Slogan: "Internet yokken yine de yakindakilerle haberles — Bluetooth mesh ile."')
    add_para('Kategori: A — Saglik & Yasam / Public Safety / Disaster Response')
    add_para('Hedef Platform: Android (min SDK 23) · iOS 14+ (planlanan)')
    add_para('Lisans: MIT | Durum: Development (MVP tamamlandi, 2 cihazda test edildi)')
    add_para('Tech Stack: Flutter 3.24+, Dart 3.5+, Riverpod 2.x, Hive, flutter_blue_plus, nearby_connections, cryptography (X25519 + ChaCha20-Poly1305), flutter_map, graphview.')

    # Section 2
    add_heading_text('2. Executive Summary', level=1)
    add_para('AfetNet, deprem, sel, genis elektrik kesintisi gibi durumlarda internet ve baz istasyonu olmadan yakin cevredeki kisilerle givenli haberlesme saglayan bir Flutter mobil uygulamasidir. Bluetooth Low Energy (BLE) ve Google Nearby Connections (WiFi Direct + BLE hibrit) kullanarak multi-hop mesh agi kurar. Mesajlar maksimum 8 atlama ve 24 saat TTL ile store-and-forward calisir.')
    add_para('Uctan uca sifreleme (X25519 + ChaCha20-Poly1305) ile ara cihazlar mesaj icerigini goremez. Kullanici anonimdir; telefon numarasi veya isim sorulmaz. Kimlik cihaz uretiminde olusturulan X25519 public key fingerprint (8 bayt) ile temsil edilir.')
    add_para('MVP tesliminde 2 fiziksel Android cihazda Nearby Connections uzerinden mesaj gonderimi, multi-hop testi, SOS broadcast ayrimi, konum paylasimi, offline harita, mesh topoloji gorsellestirme ve lokal mesaj silme ozellikleri calisir durumdadir.')

    # Section 3
    add_heading_text('3. Problem ve Motivasyon', level=1)
    add_para('6 Subat 2023 Kahramanmaras depremleri sonrasi 11 ilde baz istasyonlarinin onemli bir kismi coktu, iletisim restorasyonu gunler surdu. Mevcut uygulamalar (BridgeFy, Briar) yabanci kaynakli ve KVKK uyumlu degil. AfetNet, Turkiye\'de gelistirilen, acik kaynakli, KVKK uyumlu bir offline mesh iletisim cozumu sunar.')
    add_para('Mevcut Cozumler ve Eksikleri:')
    add_para('BridgeFy: Yabanci sirket, ucretli, KVKK uyumsuz, kod kapali.')
    add_para('Briar: Sadece Android, kullanimi karmasik, Tor bagimliligi, afet odakli degil.')
    add_para('AFAD App: Offline calismaz, mesh ozelligi yok.')
    add_para('Diferansiyasyon: 100% offline-first, hibrit BLE+WiFi Direct, uctan uca sifreleme, anonim kimlik, acik kaynak, Turkiye odakli.')

    # Section 4
    add_heading_text('4. Hedef Kitle ve Persona', level=1)
    add_para('Birincil Segment: 18-45 yas, deprem riskli bolgelerde yasayan, Android kullanan bireyler. Universite ogrencileri, ogretmenler, saglik calisanlari, AFAD gonulluleri.')
    add_para('Persona 1 — Elif (24, Bitlis, Bilgisayar Muhendisligi ogrencisi): Afet aninda ailesiyle iletisimi koparmamak istiyor. Depremde internet kesilirse panik yasiyor. SOS broadcast ve direkt mesajlasmayi oncelikli kullanir.')
    add_para('Persona 2 — Mehmet (35, Adana, AFAD gonullusu): Ekip ici koordinasyonu internet olmadan saglamak istiyor. Tatbikatlarda radyo yetmiyor. Konum paylasimi ve mesh topolojiyi oncelikli kullanir.')

    # Section 5
    add_heading_text('5. Urun Gereksinimleri (PRD)', level=1)
    add_para('North Star Metric: Fiziksel cihaz testlerinde basarili mesaj teslim orani (delivery ratio).')
    add_para('In-Scope (V1 — MVP): Mesh olusturma, direkt mesajlasma, SOS broadcast, sohbet yonetimi, konum paylasimi, offline harita, mesh topoloji, cihaz kimligi, lokal mesaj silme, radar tarama ekrani.')
    add_para('Out-of-Scope: Grup sohbeti (broadcast disinda), sesli mesaj, iOS destegi, internet relay sunucu, LoRa modulu, FCM push bildirim.')
    add_para('Ornek User Story — FR-03 SOS: "As a user in danger, I want to broadcast an SOS with my location, so that everyone in the mesh knows I need help and where I am." Acceptance: SOS butonuna 3 saniye basili tutuldugunda tum mesh\'e yayin yapilir; sadece "SOS Cagrilari" bolumunde gorunur.')

    # Section 6
    add_heading_text('6. Piyasa ve Rekabet Analizi', level=1)
    add_para('TAM: Global offline mesh mesajlasma pazari ~$500M. SAM: Turkiye + MENA ~50M potansiyel. SOM: 1-3 yil icinde 100K-500K aktif kullanici.')
    add_para('Rakip Matrisi: AfetNet vs BridgeFy vs Briar vs Signal vs AFAD App. AfetNet\'in farklari: acik kaynak, uctan uca sifreleme, anonimlik, Turkiye odakli, SOS broadcast, offline harita.')
    add_para('SWOT: Guclu yonler — acik kaynak, Turkiye\'de gelistiriliyor, hibrit BLE+WiFi, E2E sifreleme. Zayif yonler — iOS yok, sadece 2 cihaz test edildi. Firsatlar — 2023 depremi talebi, AFAD isbirligi. Tehditler — Google Nearby API degisimi, BridgeFy\'nin Turkiye\'ye girmesi.')

    # Section 7
    add_heading_text('7. Teknoloji Yigini (Tech Stack)', level=1)
    add_para('Framework: Flutter 3.24+, Dart 3.5+. Mimari: Clean Architecture (Presentation/Domain/Data), feature-first.')
    add_para('State Management: flutter_riverpod 2.5.1 — compile-time guvenli, reaktif.')
    add_para('BLE: flutter_blue_plus 1.32.12 — central + peripheral scan/connect.')
    add_para('WiFi Direct: nearby_connections 4.2.0 — Google Nearby Connections API, hibrit transport.')
    add_para('Crypto: cryptography 2.7.0 — pure Dart X25519 + ChaCha20-Poly1305.')
    add_para('Local Storage: hive 2.2.3 + hive_flutter 1.1.0 — NoSQL, build_runner gerekmez.')
    add_para('Map: flutter_map 7.0.2 + latlong2 0.9.1 — offline OSM tile cache.')
    add_para('Topology: graphview 1.2.0 — mesh ag gorsellestirme.')
    add_para('Reddedilen: GetX (global singleton), SQLite (build_runner), google_maps_flutter (API key).')

    # Section 8
    add_heading_text('8. Sistem Mimarisi', level=1)
    add_para('C4 Level 1 (Context): Kullanici -> Flutter App -> Mesh Dugumleri (BLE/WiFi Direct) + OSM Tile Server (HTTPS).')
    add_para('C4 Level 2 (Container): Presentation -> Riverpod -> Domain -> Data -> Hive Cache.')
    add_para('Clean Architecture: Presentation (UI render, state dinleme) -> Domain (is kurallari, saf Dart) <- Data (repository, data sources, Hive).')
    add_para('Onemli Akislar: (1) Mesaj Gonderme — ChatScreen -> MeshOrchestrator -> Encryption -> PacketSerializer -> NearbyTransport -> MessagesRepository. (2) Mesaj Alma — NearbyTransport -> DeduplicationFilter -> RoutingEngine -> Decrypt -> MessagesRepository. (3) Sohbet Silme — ConversationsScreen -> deleteConversation -> Hive delete.')
    add_para('ADR-001: Feature-first klasor yapisi. ADR-002: Riverpod provider override ile test. ADR-003: JSON over HiveType adapter (build_runner gerektirmez).')

    # Section 9
    add_heading_text('9. Veri Modeli ve API Tasarimi', level=1)
    add_para('Local DB (Hive): messages, conversations, peers box\'lari. JSON encoded Map<String, dynamic>.')
    add_para('messages box: id, conversationId, senderId, recipientId, content, type, sentAt, deliveredAt, readAt, hopCountUsed, routePath, priority, status, lat/long.')
    add_para('conversations box: id, type (direct/group/broadcast), displayName, lastMessagePreview, lastMessageAt, unreadCount, isMuted, isPinned.')
    add_para('peers box: id, publicKey, firstSeenAt, lastSeenAt, nickname, isBlocked.')
    add_para('Mesh Paket Formati (Binary): Header 58 byte (magic 0xAFET, version, type, flags, packetId, src, dst, hopCount, maxHop, ttl, createdAt, priority, padding) + Payload (max ~430 byte) + MAC (16 byte). Toplam max 512 byte (BLE MTU).')
    add_para('Platform Izinleri: BLUETOOTH_SCAN, BLUETOOTH_ADVERTISE, BLUETOOTH_CONNECT, ACCESS_FINE_LOCATION, ACCESS_BACKGROUND_LOCATION, NEARBY_WIFI_DEVICES, POST_NOTIFICATIONS, FOREGROUND_SERVICE, REQUEST_IGNORE_BATTERY_OPTIMIZATIONS.')

    # Section 10
    add_heading_text('10. UI/UX Tasarimi', level=1)
    add_para('Navigation: App Shell (BottomNav) ile /mesh, /conversations, /sos, /topology. Top-level: /map, /scan, /identity, /settings, /onboarding, /chat/:id.')
    add_para('Material 3 Tema: seedColor #006494. Light/Dark mode. SOS renkleri: kirmizi (okunmamis), turuncu (okunmus).')
    add_para('Ekranlar: (1) Mesh Ana — bagli cihazlar, "Cihaz Tara" butonu. (2) Radar Tarama — animasyonlu BLE/Nearby tarama. (3) Sohbetler — ust SOS Cagrilari (kirmizi/turuncu), cizgi, alt normal sohbetler (unread badge). (4) Chat — baloncuklar, silme ikonu, long-press. (5) SOS — 3 saniye basili tutma. (6) Harita — offline OSM, konum isareti. (7) Topoloji — graphview. (8) Kimlik — fingerprint, QR. (9) Ayarlar — tema, mesh.')
    add_para('Micro-interactions: Radar tarama (surekli rotasyon), SOS buton (3sn basili tutma gostergesi), SnackBar (4s), Bottom sheet (250ms).')
    add_para('Erisilebilirlik: Dokunmatik hedef >= 48x48 dp, kontrast >= 4.5:1, renk + ikon + metin uclemesi.')

    # Section 11
    add_heading_text('11. Guvenlik, Performans, Test', level=1)
    add_para('Guvenlik: Private key flutter_secure_storage (Keystore/Keychain). E2E sifreleme X25519 + ChaCha20-Poly1305. Ara cihazlar decrypt edemez. Anonimlik — telefon/isim/e-posta yok. Deduplication son 10.000 paket.')
    add_para('Performans Hedefleri: Cold start < 3 sn, APK < 32 MB, Memory idle < 180 MB, BLE tarama < 10 sn, 3 cihaz gecikme < 5 sn.')
    add_para('Olculen: APK arm64 debug ~28 MB, cold start ~2.1 sn, BLE tarama ~3-7 sn, memory ~140 MB.')
    add_para('Test: Unit testler (routing_engine, packet_serializer, deduplication_filter). Manuel E2E (2 fiziksel cihaz). Hedef coverage: %50+ overall, %80+ domain/.')

    # Section 12
    add_heading_text('12. Maliyet, Gelir Modeli, GTM', level=1)
    add_para('Su an gelir modeli yok; acik kaynak, ucretsiz, MIT lisansli.')
    add_para('Gelecek modeller: Freemium (temel ucretsiz, LoRa ucretli), B2G (AFAD/belediye), Bagis.')
    add_para('Maliyet: 0 TL (ogrenci projesi, mevcut cihazlar). Google Play Developer $25 (gelecekte).')
    add_para('GTM: (1) Universite ogrencileri, (2) GitHub acik kaynak, (3) Reddit/FlutterDev. Play Store: Eylul 2026 hedefi.')

    # Section 13
    add_heading_text('13. Ek: Post-Launch Review', level=1)
    add_para('Iyi Yapilan: (1) Hibrit transport calisiyor, (2) Clean Architecture kolay genisletilebilir, (3) SOS ayrimi dogru calisiyor, (4) Lokal silme kullanici kontrolunu artiriyor, (5) Offline harita calisiyor.')
    add_para('Farkli Yapilabilecek: (1) iOS erken entegrasyonu, (2) Maestro E2E otomasyonu, (3) UI/UX polish (deadline nedeniyle kismi).')
    add_para('En Buyuk 3 Zorluk: (1) BLE race condition — Cozum: CONNECTED'da endpoint set, 5sn retry. (2) SOS cift dusme — Cozum: conversationId normalize. (3) Dialog siyah ekran — Cozum: dialogContext kullanimi.')
    add_para('Ogrenilen: BLE MTU 512 byte limiti, Google Nearby GMS bagimliligi, Hive build_runner gerektirmez, X25519 nonce yonetimi, Flutter showDialog context yonetimi.')
    add_para('Siradaki 3 Adim: (1) iOS destegi, (2) Huawei/GMS-yok BLE-only mod, (3) Play Store yayini.')
    add_para('Kullanilan AI Araclari: Claude Code %70 (kod, refactor, bug fix), ChatGPT %20 (dokumantasyon), Cursor/Copilot %10 (autocomplete).')

    # Save
    docx_path = os.path.join(ROOT, "PROJE-RAPORU-SABLON.docx")
    doc.save(docx_path)
    print(f"DOCX yazildi: {docx_path}")

except Exception as e:
    print(f"DOCX uretim hatasi: {e}")
    print("python-docx kurulu degilse: pip install python-docx")
    import traceback
    traceback.print_exc()

print("Tamamlandi.")
