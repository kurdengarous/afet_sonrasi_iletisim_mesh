import 'package:permission_handler/permission_handler.dart';

/// BLE + Nearby + Konum kompleks izin akışı.
/// Android 12+ ayrı `BLUETOOTH_SCAN/CONNECT/ADVERTISE` izinleri ister.
class AppPermissions {
  AppPermissions._();

  /// Mesh için gereken tüm izinleri ister.
  /// İptal edilirse hangi iznin reddedildiğini döner.
  static Future<PermissionResult> requestAllForMesh() async {
    final permissions = <Permission>[
      Permission.bluetoothScan,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
      Permission.nearbyWifiDevices,
      Permission.notification,
    ];

    final statuses = await permissions.request();
    final denied = <Permission>[];
    statuses.forEach((perm, status) {
      if (!status.isGranted && !status.isLimited) {
        denied.add(perm);
      }
    });

    return PermissionResult(
      allGranted: denied.isEmpty,
      deniedPermissions: denied,
    );
  }

  static Future<bool> ensureLocation() async {
    final status = await Permission.locationWhenInUse.request();
    return status.isGranted;
  }
}

class PermissionResult {
  const PermissionResult({
    required this.allGranted,
    required this.deniedPermissions,
  });
  final bool allGranted;
  final List<Permission> deniedPermissions;
}
