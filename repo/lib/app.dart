import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/providers.dart';
import 'app/router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/permissions.dart';

class AfetNetApp extends ConsumerStatefulWidget {
  const AfetNetApp({super.key});

  @override
  ConsumerState<AfetNetApp> createState() => _AfetNetAppState();
}

class _AfetNetAppState extends ConsumerState<AfetNetApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_bootstrap);
  }

  Future<void> _bootstrap() async {
    // Runtime izinleri iste (BLE/Nearby/Konum/Bildirim).
    // Reddedilirse Mesh ekranında uyarı görür.
    await _requestPermissions();
    if (!mounted) return;
    await ref.read(meshOrchestratorProvider).start();
  }

  Future<void> _requestPermissions() async {
    try {
      await AppPermissions.requestAllForMesh();
    } catch (_) {/* sessizce yut */}
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'AfetNet',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: appRouter,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('tr'),
        Locale('en'),
        Locale('ar'),
        Locale('ku'),
      ],
    );
  }
}
