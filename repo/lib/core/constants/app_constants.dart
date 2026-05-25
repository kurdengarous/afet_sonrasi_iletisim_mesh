/// Tüm uygulama genelinde sabit değerler.
class AppConstants {
  AppConstants._();

  static const String appName = 'AfetNet';
  static const String appVersion = '1.0.0';

  // Mesh protokol sabitleri (.env varsayılanlarına paralel)
  static const int meshMaxHopCount = 8;
  static const int meshTtlSeconds = 86400; // 24 saat
  static const int meshPacketMaxBytes = 512; // BLE MTU
  static const int meshDedupCacheSize = 10000;
  static const Duration meshHeartbeatInterval = Duration(seconds: 30);
  static const Duration meshDiscoveryDuration = Duration(seconds: 10);

  // Hive box isimleri
  static const String boxMessages = 'messages';
  static const String boxConversations = 'conversations';
  static const String boxGroups = 'groups';
  static const String boxPeers = 'peers';
  static const String boxRoutingTable = 'routing_table';
  static const String boxOutbox = 'outbox';
  static const String boxInboxDedup = 'inbox_dedup';
  static const String boxAppSettings = 'app_settings';
  static const String boxIdentity = 'identity_meta';

  // Secure storage anahtarları
  static const String secureKeyPrivateKey = 'afetnet_private_key';
  static const String secureKeyPublicKey = 'afetnet_public_key';

  // Acil durum
  static const Duration sosHoldDuration = Duration(seconds: 3);
  static const Duration emergencyLocationInterval = Duration(minutes: 15);

  // Broadcast destination
  static const String broadcastDestination = 'ffffffffffffffff';
}
