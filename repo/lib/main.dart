import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app.dart';
import 'app/providers.dart';
import 'core/constants/app_constants.dart';
import 'features/crypto/data/services/encryption_service_impl.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Hive
  await Hive.initFlutter();
  await Future.wait([
    Hive.openBox<dynamic>(AppConstants.boxMessages),
    Hive.openBox<dynamic>(AppConstants.boxConversations),
    Hive.openBox<dynamic>(AppConstants.boxPeers),
    Hive.openBox<dynamic>(AppConstants.boxRoutingTable),
    Hive.openBox<dynamic>(AppConstants.boxOutbox),
    Hive.openBox<dynamic>(AppConstants.boxAppSettings),
  ]);

  // Identity boot
  final encryption = EncryptionServiceImpl();
  final identity = await encryption.getOrCreateIdentity();

  runApp(
    ProviderScope(
      overrides: [
        encryptionServiceProvider.overrideWithValue(encryption),
        identityProvider.overrideWithValue(identity),
      ],
      child: const AfetNetApp(),
    ),
  );
}
