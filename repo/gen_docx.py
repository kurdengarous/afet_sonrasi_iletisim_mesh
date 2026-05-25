# -*- coding: utf-8 -*-
"""Generate PROJE-RAPORU-SABLON.docx from structured content."""
import os
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def add_heading_text(doc, text, level=1):
    return doc.add_heading(text, level=level)

def add_para(doc, text, bold=False, italic=False):
    p = doc.add_paragraph()
    run = p.add_run(text)
    run.bold = bold
    run.italic = italic
    return p

doc = Document()

# Title
title = doc.add_heading("AfetNet — Bluetooth Mesh ile Afet Sonrasi Iletisim", 0)
title.alignment = WD_ALIGN_PARAGRAPH.CENTER

add_para(doc, "Proje Kodu: P40 | Zorluk: Cok Zor | Tavan Puan: 45p", italic=True).alignment = WD_ALIGN_PARAGRAPH.CENTER
add_para(doc, "Ogrenci: AHMET ENES KIRANSAL | No: 24080410214 | E-posta: enes_kiransal@hotmail.com", italic=True).alignment = WD_ALIGN_PARAGRAPH.CENTER
add_para(doc, "Ders: BMU1422 Mobil Programlama | Danisman: Dr. Ogr. Uyesi Davut ARI", italic=True).alignment = WD_ALIGN_PARAGRAPH.CENTER
add_para(doc, "Kurum: Bitlis Eren Universitesi — Bilgisayar Muhendisligi | Donem: 2025-2026 Bahar", italic=True).alignment = WD_ALIGN_PARAGRAPH.CENTER
doc.add_paragraph()

# Section 1
add_heading_text(doc, "1. Proje Kunyesi", level=1)
add_para(doc, "Proje Adi: AfetNet — Bluetooth Mesh ile Afet Sonrasi Iletisim")
add_para(doc, "Slogan: Internet yokken yine de yakindakilerle haberles — Bluetooth mesh ile.")
add_para(doc, "Kategori: A — Saglik & Yasam / Public Safety / Disaster Response")
add_para(doc, "Hedef Platform: Android (min SDK 23) · iOS 14+ (planlanan)")
add_para(doc, "Lisans: MIT | Durum: Development (MVP tamamlandi, 2 cihazda test edildi)")
add_para(doc, "Tech Stack: Flutter 3.24+, Dart 3.5+, Riverpod 2.x, Hive, flutter_blue_plus, nearby_connections, cryptography (X25519 + ChaCha20-Poly1305), flutter_map, graphview.")

# Section 2
add_heading_text(doc, "2. Executive Summary", level=1)
add_para(doc, "AfetNet, deprem, sel, genis elektrik kesintisi gibi durumlarda internet ve baz istasyonu olmadan yakin cevredeki kisilerle givenli haberlesme saglayan bir Flutter mobil uygulamasidir. Bluetooth Low Energy (BLE) ve Google Nearby Connections (WiFi Direct + BLE hibrit) kullanarak multi-hop mesh agi kurar. Mesajlar maksimum 8 atlama ve 24 saat TTL ile store-and-forward calisir.")
add_para(doc, "Uctan uca sifreleme (X25519 + ChaCha20-Poly1305) ile ara cihazlar mesaj icerigini goremez. Kullanici anonimdir; telefon numarasi, isim, e-posta sorulmaz. Kimlik cihaz uretiminde olusturulan X25519 public key fingerprint (8 bayt) ile temsil edilir.")
add_para(doc, "MVP tesliminde 2 fiziksel Android cihazda Nearby Connections uzerinden mesaj gonderimi, multi-hop testi, SOS broadcast ayrimi, konum paylasimi, offline harita, mesh topoloji gorsellestirme ve lokal mesaj silme ozellikleri calisir durumdadir.")

# Section 3
add_heading_text(doc, "3. Problem ve Motivasyon", level=1)
add_para(doc, "6 Subat 2023 Kahramanmaras depremleri sonrasi 11 ilde baz istasyonlarinin onemli bir kismi coktu, iletisim restorasyonu gunler surdu. Mevcut uygulamalar (BridgeFy, Briar) yabanci kaynakli ve KVKK uyumlu degil. AfetNet, Turkiyede gelistirilen, acik kaynakli, KVKK uyumlu bir offline mesh iletisim cozumu sunar.")
add_para(doc, "Mevcut Cozumler ve Eksikleri:")
add_para(doc, "BridgeFy: Yabanci sirket, ucretli, KVKK uyumsuz, kod kapali.")
add_para(doc, "Briar: Sadece Android, kullanimi karmasik, Tor bagimliligi, afet odakli degil.")
add_para(doc, "AFAD App: Offline calismaz, mesh ozelligi yok.")
add_para(doc, "Diferansiyasyon: 100% offline-first, hibrit BLE+WiFi Direct, uctan uca sifreleme, anonim kimlik, acik kaynak, Turkiye odakli.")

# Section 4
add_heading_text(doc, "4. Hedef Kitle ve Persona", level=1)
add_para(doc, "Birincil Segment: 18-45 yas, deprem riskli bolgelerde yasayan, Android kullanan bireyler. Universite ogrencileri, ogretmenler, saglik calisanlari, AFAD gonulluleri.")
add_para(doc, "Persona 1 — Elif (24, Bitlis, Bilgisayar Muhendisligi ogrencisi): Afet aninda ailesiyle iletisimi koparmamak istiyor. Depremde internet kesilirse panik yasiyor. SOS broadcast ve direkt mesajlasmayi oncelikli kullanir.")
add_para(doc, "Persona 2 — Mehmet (35, Adana, AFAD gonullusu): Ekip ici koordinasyonu internet olmadan saglamak istiyor. Tatbikatlarda radyo yetmiyor. Konum paylasimi ve mesh topolojiyi oncelikli kullanir.")

# Section 5
add_heading_text(doc, "5. Urun Gereksinimleri (PRD)", level=1)
add_para(doc, "North Star Metric: Fiziksel cihaz testlerinde basarili mesaj teslim orani (delivery ratio).")
add_para(doc, "In-Scope (V1 — MVP): Mesh olusturma, direkt mesajlasma, SOS broadcast, sohbet yonetimi, konum paylasimi, offline harita, mesh topoloji, cihaz kimligi, lokal mesaj silme, radar tarama ekrani.")
add_para(doc, "Out-of-Scope: Grup sohbeti (broadcast disinda), sesli mesaj, iOS destegi, internet relay sunucu, LoRa modulu, FCM push bildirim.")
add_para(doc, "Ornek User Story — FR-03 SOS: As a user in danger, I want to broadcast an SOS with my location, so that everyone in the mesh knows I need help and where I am. Acceptance: SOS butonuna 3 saniye basili tutuldugunda tum meshe yayin yapilir; sadece SOS Cagrilari bolumunde gorunur.")

# Section 6
add_heading_text(doc, "6. Piyasa ve Rekabet Analizi", level=1)
add_para(doc, "TAM: Global offline mesh mesajlasma pazari ~$500M. SAM: Turkiye + MENA ~50M potansiyel. SOM: 1-3 yil icinde 100K-500K aktif kullanici.")
add_para(doc, "Rakip Matrisi: AfetNet vs BridgeFy vs Briar vs Signal vs AFAD App. AfetNetin farklari: acik kaynak, uctan uca sifreleme, anonimlik, Turkiye odakli, SOS broadcast, offline harita.")
add_para(doc, "SWOT: Guclu yonler — acik kaynak, Turkiyede gelistiriliyor, hibrit BLE+WiFi, E2E sifreleme. Zayif yonler — iOS yok, sadece 2 cihaz test edildi. Firsatlar — 2023 depremi talebi, AFAD isbirligi. Tehditler — Google Nearby API degisimi, BridgeFy Turkiyeye girerse.")

# Section 7
add_heading_text(doc, "7. Teknoloji Yigini (Tech Stack)", level=1)
add_para(doc, "Framework: Flutter 3.24+, Dart 3.5+. Mimari: Clean Architecture (Presentation/Domain/Data), feature-first.")
add_para(doc, "State Management: flutter_riverpod 2.5.1 — compile-time guvenli, reaktif.")
add_para(doc, "BLE: flutter_blue_plus 1.32.12 — central + peripheral scan/connect.")
add_para(doc, "WiFi Direct: nearby_connections 4.2.0 — Google Nearby Connections API, hibrit transport.")
add_para(doc, "Crypto: cryptography 2.7.0 — pure Dart X25519 + ChaCha20-Poly1305.")
add_para(doc, "Local Storage: hive 2.2.3 + hive_flutter 1.1.0 — NoSQL, build_runner gerekmez.")
add_para(doc, "Map: flutter_map 7.0.2 + latlong2 0.9.1 — offline OSM tile cache.")
add_para(doc, "Topology: graphview 1.2.0 — mesh ag gorsellestirme.")
add_para(doc, "Reddedilen: GetX (global singleton), SQLite (build_runner), google_maps_flutter (API key).")

# Section 8
add_heading_text(doc, "8. Sistem Mimarisi", level=1)
add_para(doc, "C4 Level 1 (Context): Kullanici -> Flutter App -> Mesh Dugumleri (BLE/WiFi Direct) + OSM Tile Server (HTTPS).")
add_para(doc, "C4 Level 2 (Container): Presentation -> Riverpod -> Domain -> Data -> Hive Cache.")
add_para(doc, "Clean Architecture: Presentation (UI render, state dinleme) -> Domain (is kurallari, saf Dart) <- Data (repository, data sources, Hive).")
add_para(doc, "Onemli Akislar: (1) Mesaj Gonderme — ChatScreen -> MeshOrchestrator -> Encryption -> PacketSerializer -> NearbyTransport -> MessagesRepository. (2) Mesaj Alma — NearbyTransport -> DeduplicationFilter -> RoutingEngine -> Decrypt -> MessagesRepository. (3) Sohbet Silme — ConversationsScreen -> deleteConversation -> Hive delete.")
add_para(doc, "ADR-001: Feature-first klasor yapisi. ADR-002: Riverpod provider override ile test. ADR-003: JSON over HiveType adapter (build_runner gerektirmez).")

# Section 9
add_heading_text(doc, "9. Veri Modeli ve API Tasarimi", level=1)
add_para(doc, "Local DB (Hive): messages, conversations, peers boxlari. JSON encoded Map<String, dynamic>.")
add_para(doc, "messages box: id, conversationId, senderId, recipientId, content, type, sentAt, deliveredAt, readAt, hopCountUsed, routePath, priority, status, lat/long.")
add_para(doc, "conversations box: id, type (direct/group/broadcast), displayName, lastMessagePreview, lastMessageAt, unreadCount, isMuted, isPinned.")
add_para(doc, "peers box: id, publicKey, firstSeenAt, lastSeenAt, nickname, isBlocked.")
add_para(doc, "Mesh Paket Formati (Binary): Header 58 byte (magic 0xAFET, version, type, flags, packetId, src, dst, hopCount, maxHop, ttl, createdAt, priority, padding) + Payload (max ~430 byte) + MAC (16 byte). Toplam max 512 byte (BLE MTU).")
add_para(doc, "Platform Izinleri: BLUETOOTH_SCAN, BLUETOOTH_ADVERTISE, BLUETOOTH_CONNECT, ACCESS_FINE_LOCATION, ACCESS_BACKGROUND_LOCATION, NEARBY_WIFI_DEVICES, POST_NOTIFICATIONS, FOREGROUND_SERVICE, REQUEST_IGNORE_BATTERY_OPTIMIZATIONS.")

# Section 10
add_heading_text(doc, "10. UI/UX Tasarimi", level=1)
add_para(doc, "Navigation: App Shell (BottomNav) ile /mesh, /conversations, /sos, /topology. Top-level: /map, /scan, /identity, /settings, /onboarding, /chat/:id.")
add_para(doc, "Material 3 Tema: seedColor #006494. Light/Dark mode. SOS renkleri: kirmizi (okunmamis), turuncu (okunmus).")
add_para(doc, "Ekranlar: (1) Mesh Ana — bagli cihazlar, Cihaz Tara butonu. (2) Radar Tarama — animasyonlu BLE/Nearby tarama. (3) Sohbetler — ust SOS Cagrilari (kirmizi/turuncu), cizgi, alt normal sohbetler (unread badge). (4) Chat — baloncuklar, silme ikonu, long-press. (5) SOS — 3 saniye basili tutma. (6) Harita — offline OSM, konum isareti. (7) Topoloji — graphview. (8) Kimlik — fingerprint, QR. (9) Ayarlar — tema, mesh.")
add_para(doc, "Micro-interactions: Radar tarama (surekli rotasyon), SOS buton (3sn basili tutma gostergesi), SnackBar (4s), Bottom sheet (250ms).")
add_para(doc, "Erisilebilirlik: Dokunmatik hedef >= 48x48 dp, kontrast >= 4.5:1, renk + ikon + metin uclemesi.")

# Section 11
add_heading_text(doc, "11. Guvenlik, Performans, Test", level=1)
add_para(doc, "Guvenlik: Private key flutter_secure_storage (Keystore/Keychain). E2E sifreleme X25519 + ChaCha20-Poly1305. Ara cihazlar decrypt edemez. Anonimlik — telefon/isim/e-posta yok. Deduplication son 10.000 paket.")
add_para(doc, "Performans Hedefleri: Cold start < 3 sn, APK < 32 MB, Memory idle < 180 MB, BLE tarama < 10 sn, 3 cihaz gecikme < 5 sn.")
add_para(doc, "Olculen: APK arm64 debug ~28 MB, cold start ~2.1 sn, BLE tarama ~3-7 sn, memory ~140 MB.")
add_para(doc, "Test: Unit testler (routing_engine, packet_serializer, deduplication_filter). Manuel E2E (2 fiziksel cihaz). Hedef coverage: %50+ overall, %80+ domain/.")

# Section 12
add_heading_text(doc, "12. Maliyet, Gelir Modeli, GTM", level=1)
add_para(doc, "Su an gelir modeli yok; acik kaynak, ucretsiz, MIT lisansli.")
add_para(doc, "Gelecek modeller: Freemium (temel ucretsiz, LoRa ucretli), B2G (AFAD/belediye), Bagis.")
add_para(doc, "Maliyet: 0 TL (ogrenci projesi, mevcut cihazlar). Google Play Developer $25 (gelecekte).")
add_para(doc, "GTM: (1) Universite ogrencileri, (2) GitHub acik kaynak, (3) Reddit/FlutterDev. Play Store: Eylul 2026 hedefi.")

# Section 13
add_heading_text(doc, "13. Ek: Post-Launch Review", level=1)
add_para(doc, "Iyi Yapilan: (1) Hibrit transport calisiyor, (2) Clean Architecture kolay genisletilebilir, (3) SOS ayrimi dogru calisiyor, (4) Lokal silme kullanici kontrolunu artiriyor, (5) Offline harita calisiyor.")
add_para(doc, "Farkli Yapilabilecek: (1) iOS erken entegrasyonu, (2) Maestro E2E otomasyonu, (3) UI/UX polish (deadline nedeniyle kismi).")
add_para(doc, "En Buyuk 3 Zorluk: (1) BLE race condition — Cozum: CONNECTEDda endpoint set, 5sn retry. (2) SOS cift dusme — Cozum: conversationId normalize. (3) Dialog siyah ekran — Cozum: dialogContext kullanimi.")
add_para(doc, "Ogrenilen: BLE MTU 512 byte limiti, Google Nearby GMS bagimliligi, Hive build_runner gerektirmez, X25519 nonce yonetimi, Flutter showDialog context yonetimi.")
add_para(doc, "Siradaki 3 Adim: (1) iOS destegi, (2) Huawei/GMS-yok BLE-only mod, (3) Play Store yayini.")
add_para(doc, "Kullanilan AI Araclari: Claude Code %70 (kod, refactor, bug fix), ChatGPT %20 (dokumantasyon), Cursor/Copilot %10 (autocomplete).")

# Save
docx_path = os.path.join(ROOT, "PROJE-RAPORU-SABLON.docx")
doc.save(docx_path)
print(f"DOCX yazildi: {docx_path}")
