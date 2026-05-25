# PERMISSIONS — Android & iOS İzin Listesi

> Bu uygulama BLE mesh için **çok karmaşık izin matrisi** ister. Android 12+ Bluetooth izin yapısı tamamen değişti; iOS Bluetooth + Local Network ayrı diyaloglar açar. Onboarding'de adım adım ve detaylı gerekçe sunulmalı.

## 1. İzin Listesi (Özet)

| İzin | Android | iOS | Zorunlu | Ne için? |
|------|---------|-----|---------|----------|
| Bluetooth tara | `BLUETOOTH_SCAN` (API 31+) | `NSBluetoothAlwaysUsageDescription` | ✅ | Yakındaki AfetNet cihazlarını bul |
| Bluetooth bağlan | `BLUETOOTH_CONNECT` (API 31+) | _(otomatik)_ | ✅ | Cihazlarla bağlantı kur |
| Bluetooth reklamla | `BLUETOOTH_ADVERTISE` (API 31+) | _(otomatik, peripheral mode)_ | ✅ | Cihazımızı keşfedilebilir yap |
| Konum (kaba) | `ACCESS_COARSE_LOCATION` | `NSLocationWhenInUseUsageDescription` | ✅ Android'de | Android 11- BLE scan zorunlu, SOS için konum |
| Konum (kesin) | `ACCESS_FINE_LOCATION` | `NSLocationAlwaysAndWhenInUseUsageDescription` | ❌ Opsiyonel | Daha hassas SOS konum + harita |
| Konum (background) | `ACCESS_BACKGROUND_LOCATION` | _(Always tier ile)_ | ❌ Opsiyonel | Ekran kapalı SOS gönderimi |
| Yakındaki cihazlar | _(BLUETOOTH_SCAN ile gelir)_ | `NSLocalNetworkUsageDescription` | ✅ Multipeer için | iOS Multipeer Connectivity için zorunlu |
| Bildirim | `POST_NOTIFICATIONS` (API 33+) | UNAuthorizationOptions | ✅ | Yeni mesaj uyarıları |
| Foreground service | `FOREGROUND_SERVICE` + `FOREGROUND_SERVICE_CONNECTED_DEVICE` | _(Background Modes)_ | ✅ Android'de | Mesh sürekli aktif |
| Pil optimizasyon hariç | `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS` | _(yok)_ | ✅ Android'de | Mesh durmasın |
| Boot tetik | `RECEIVE_BOOT_COMPLETED` | _(BGTaskScheduler)_ | ❌ Opsiyonel | Telefon yeniden başlayınca mesh otomatik başlar |
| Wake lock | `WAKE_LOCK` | _(yok)_ | ✅ Android'de | Heartbeat sırasında CPU uyumasın |

## 2. Android — `AndroidManifest.xml`

`repo/android/app/src/main/AndroidManifest.xml`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
          xmlns:tools="http://schemas.android.com/tools">

    <!-- Bluetooth (Android 12+ — yeni izin yapısı) -->
    <uses-permission android:name="android.permission.BLUETOOTH_SCAN"
                     android:usesPermissionFlags="neverForLocation"
                     tools:targetApi="s" />
    <uses-permission android:name="android.permission.BLUETOOTH_CONNECT"
                     tools:targetApi="s" />
    <uses-permission android:name="android.permission.BLUETOOTH_ADVERTISE"
                     tools:targetApi="s" />

    <!-- Eski Android için (API 30 ve altı) -->
    <uses-permission android:name="android.permission.BLUETOOTH"
                     android:maxSdkVersion="30" />
    <uses-permission android:name="android.permission.BLUETOOTH_ADMIN"
                     android:maxSdkVersion="30" />

    <!-- BLE donanım (zorunlu — bu olmadan app işlevsiz) -->
    <uses-feature android:name="android.hardware.bluetooth_le" android:required="true" />

    <!-- Konum (Android 11- BLE scan için zorunlu, 12+'da neverForLocation flag ile gerekmez) -->
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"
                     android:maxSdkVersion="30" />
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />

    <!-- WiFi Direct (Nearby Connections için) -->
    <uses-permission android:name="android.permission.ACCESS_WIFI_STATE" />
    <uses-permission android:name="android.permission.CHANGE_WIFI_STATE" />
    <uses-permission android:name="android.permission.NEARBY_WIFI_DEVICES"
                     android:usesPermissionFlags="neverForLocation"
                     tools:targetApi="t" />

    <!-- Bildirim (Android 13+) -->
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />

    <!-- Foreground service -->
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_CONNECTED_DEVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_LOCATION" />

    <!-- Pil tasarrufu hariç -->
    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS"
                     tools:ignore="BatteryLife" />

    <!-- Wake lock (heartbeat sırasında CPU uyumasın) -->
    <uses-permission android:name="android.permission.WAKE_LOCK" />

    <!-- Boot tetik (telefon yeniden başlayınca mesh otomatik) -->
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />

    <application
        android:label="AfetNet"
        android:icon="@mipmap/ic_launcher">

        <!-- Foreground service — mesh için kritik -->
        <service
            android:name="com.afetnet.mesh.MeshForegroundService"
            android:foregroundServiceType="connectedDevice|location"
            android:exported="false" />

        <!-- Boot receiver — telefon yeniden başlayınca mesh -->
        <receiver
            android:name=".MeshBootReceiver"
            android:enabled="true"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
            </intent-filter>
        </receiver>
    </application>
</manifest>
```

## 3. iOS — `Info.plist`

`repo/ios/Runner/Info.plist` içine ekleyin:

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Yakındaki AfetNet cihazlarıyla mesh ağı kurmak için Bluetooth erişimi gerekir. Mesajlarınız uçtan uca şifreli, ara cihazlar içeriği göremez. Afet senaryosunda internet olmadan haberleşebilmeniz için kritiktir.</string>

<key>NSBluetoothPeripheralUsageDescription</key>
<string>Cihazınızı diğer AfetNet kullanıcılarına görünür kılmak için Bluetooth peripheral mode gerekir.</string>

<key>NSLocalNetworkUsageDescription</key>
<string>Yakındaki cihazlarla WiFi Direct üzerinden hızlı dosya aktarımı için yerel ağ erişimi gerekir. Bu sadece yan yanaki cihazlarla iletişim içindir; internete bilgi gönderilmez.</string>

<key>NSLocationWhenInUseUsageDescription</key>
<string>Acil yardım çağrısı (SOS) yaparken konumunuzu kurtarma ekiplerine paylaşmak için konum erişimi gerekir.</string>

<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>Telefon ekranı kapalıyken bile SOS sırasında konumunuzu otomatik gönderebilmek için her zaman konum izni gerekir.</string>

<!-- Background modes — mesh sürekli aktif kalmalı -->
<key>UIBackgroundModes</key>
<array>
    <string>bluetooth-central</string>
    <string>bluetooth-peripheral</string>
    <string>location</string>
    <string>fetch</string>
    <string>processing</string>
    <string>remote-notification</string>
</array>

<!-- BGTaskScheduler — periodik mesh dispatcher -->
<key>BGTaskSchedulerPermittedIdentifiers</key>
<array>
    <string>com.bitliseren.afetnet.mesh_dispatcher</string>
    <string>com.bitliseren.afetnet.outbox_dispatcher</string>
    <string>com.bitliseren.afetnet.heartbeat</string>
</array>

<!-- Multipeer Connectivity için hizmet tipi -->
<key>NSBonjourServices</key>
<array>
    <string>_afetnet-mc._tcp</string>
    <string>_afetnet-mc._udp</string>
</array>
```

## 4. Runtime İzin Akışı (Karmaşık)

Mesh için izinler tek tek bağlamsal istenmeli — tek dialog'da hepsini istemek paniğe sebep olur (afet uygulaması zaten gergin bağlam).

```dart
// core/utils/permissions.dart
Future<bool> requestEssentialPermissions() async {
  // Adım 1: Bluetooth — kritik
  final btScan = await Permission.bluetoothScan.request();
  final btConnect = await Permission.bluetoothConnect.request();
  final btAdvertise = await Permission.bluetoothAdvertise.request();

  if (!btScan.isGranted || !btConnect.isGranted || !btAdvertise.isGranted) {
    showCritical(
      'AfetNet Bluetooth olmadan çalışamaz',
      'Bluetooth, internet olmadan iletişim için TEK yoldur. '
      'Reddederseniz uygulama hiçbir afet senaryosunda işe yaramaz.',
    );
    return false;
  }

  // Adım 2: Konum — Android'de BLE scan zorunlu (API 30 ve altı)
  if (Platform.isAndroid && (await deviceInfo.androidSdk) <= 30) {
    final loc = await Permission.locationWhenInUse.request();
    if (!loc.isGranted) {
      showRationale(
        'Android 11 ve öncesinde Bluetooth tarama için Google sınırı '
        'konum izni isteme zorunluluğu getiriyor. AfetNet konumunuzu KAYIT ETMEZ; '
        'sadece BLE tarama açılabilsin diye gerekli.',
      );
      return false;
    }
  }

  // Adım 3: Konum — Always (background SOS için)
  if (await _userWantsBackgroundSos()) {
    final bgLoc = await Permission.locationAlways.request();
    if (!bgLoc.isGranted) {
      // Çalışmaya devam et; sadece foreground SOS aktif
      logger.info('background location denied');
    }
  }

  // Adım 4: Bildirim
  final notif = await Permission.notification.request();
  if (!notif.isGranted) {
    showRationale(
      'Yeni mesaj geldiğinde uygulamayı açıp kontrol etmenize gerek '
      'kalmaması için bildirim izni öneriyoruz. Reddederseniz uygulama '
      'çalışır, ama sadece açık tutarken mesaj görürsünüz.',
    );
  }

  // Adım 5: Foreground service izinleri (otomatik gelir Manifest'ten)

  // Adım 6: Pil optimizasyonu (Android — kritik)
  if (Platform.isAndroid) {
    final battery = await Permission.ignoreBatteryOptimizations.request();
    if (!battery.isGranted) {
      // Üretici özel ayarlar (Xiaomi MIUI, Samsung One UI)
      await _showVendorSpecificGuide();
    }
  }

  // Adım 7: Yakındaki cihazlar (Multipeer Connectivity için iOS yerel ağ)
  if (Platform.isIOS) {
    // iOS yerel ağ izni ilk Bonjour discovery sırasında otomatik açılır
    // Manuel istek yok
  }

  return true;
}
```

## 5. Üretici-Özel Tuzakları (Android)

| Üretici | Sorun | Çözüm |
|---------|-------|-------|
| **Xiaomi (MIUI)** | "Auto-start" kapalı, mesh ölür | Settings → Permissions → Auto-start ekranını aç |
| **Samsung (One UI)** | "Adaptive battery" mesh'i durdurur | Settings → Battery → Background usage limits → AfetNet |
| **Huawei (EMUI)** | GMS olmayabilir, Nearby Connections çalışmaz | Sadece BLE'ye düş — kullanıcıya uyar |
| **OnePlus** | "Doze mode" exact alarm cancel ediyor | Battery → Battery optimization → "Don't optimize" |
| **Realme** | "App auto-launch" kapalı | Phone Manager → Auto-launch enable |
| **Vivo** | "Background app refresh" kapalı | Settings → Battery → Background app refresh |
| **iQOO** | iManager mesh foreground service'i öldürüyor | iManager → App Manager → Background usage → "No restrictions" |

`device_info_plus` paketi ile cihaz markası tespit edilip kullanıcıya **özel rehber** sayfası gösterilir. Bu rehber **kritik** — afet anında mesh ölmesin.

## 6. EXIF / Metadata Sızıntısı

Mesh paketleri kendi binary formatımız — EXIF problemi yok. Ama dosya paylaşımı (V3'te) için fotoğraflar EXIF'i sıfırlanmış olarak gönderilmeli.

```dart
// data/services/file_sanitizer.dart
Future<File> sanitizeBeforeMeshSend(File source) async {
  if (source.path.endsWith('.jpg') || source.path.endsWith('.jpeg')) {
    return await stripExif(source);
  }
  return source;
}
```

## 7. Test Senaryoları

`test/integration/permissions_test.dart`:

```dart
testWidgets('Android 12+ BLE_SCAN+CONNECT+ADVERTISE üçü gerekli', (tester) async {
  when(() => MockPermission.bluetoothScan.request())
    .thenAnswer((_) async => PermissionStatus.granted);
  when(() => MockPermission.bluetoothConnect.request())
    .thenAnswer((_) async => PermissionStatus.denied);

  await tester.pumpWidget(buildApp());
  await tester.tap(find.text('Devam Et'));
  await tester.pumpAndSettle();

  expect(find.text('AfetNet Bluetooth olmadan çalışamaz'), findsOneWidget);
});

testWidgets('iOS multipeer için NSLocalNetwork izni otomatik', (tester) async {
  // iOS yerel ağ izni Bonjour discovery sırasında otomatik açılır
  // Manuel istek YOK — bu yüzden mock'lanmaz
  when(() => MockPlatform.isIOS).thenReturn(true);
  await tester.pumpWidget(buildApp());
  expect(find.byKey(const Key('manual-localnetwork-request')), findsNothing);
});

test('battery optimization reddedilince üretici rehberi açılır', () async {
  when(() => MockPermission.ignoreBatteryOptimizations.request())
    .thenAnswer((_) async => PermissionStatus.denied);
  when(() => mockDeviceInfo.brand).thenReturn('Xiaomi');

  await requestEssentialPermissions();

  verify(() => mockNavigator.push(any(predicate: (route) =>
    route.settings.name == '/vendor-guide-xiaomi',
  ))).called(1);
});
```

## 8. KVKK Aydınlatma

İlk açılışta gösterilen aydınlatma metni:

> "AfetNet **internet ve sunucu kullanmaz**. Cihazınız diğer AfetNet kullanıcılarının cihazlarıyla doğrudan Bluetooth üzerinden konuşur. Mesajlarınız **uçtan uca şifrelidir** — ara cihazlar içeriği göremez.
>
> Konum bilginiz **VARSAYILAN OLARAK PAYLAŞILMAZ**. SOS bastığınızda veya 'konum paylaş' seçtiğinizde mesh ağına gider; aksi halde konumunuz hiç bir yere gitmez.
>
> Cihaz kimliğiniz şifreleme anahtarınızın **fingerprint'idir** (8 karakter hex) — adınız, telefonunuz, e-postanız sorulmaz. İstediğiniz zaman 'Ayarlar → Kimliği Yenile' ile yeni bir kimlik üretebilir, eski mesajlardan bağlantınızı koparabilirsiniz."

Reddedilirse uygulama kapanır. Detay: PROJE-RAPORU.md Bölüm 11.
