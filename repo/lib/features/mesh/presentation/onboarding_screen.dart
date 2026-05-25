import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/permissions.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _requesting = false;
  String? _error;

  Future<void> _request() async {
    setState(() {
      _requesting = true;
      _error = null;
    });
    final result = await AppPermissions.requestAllForMesh();
    if (!mounted) return;
    if (result.allGranted) {
      context.go('/mesh');
    } else {
      setState(() {
        _error =
            'Şu izinler reddedildi: ${result.deniedPermissions.map((p) => p.toString().split('.').last).join(', ')}';
        _requesting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Icon(Icons.bluetooth_searching,
                  size: 96,
                  color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 24),
              Text('AfetNet',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 8),
              const Text(
                'İnternet ve baz istasyonu olmadan yakındaki insanlarla mesajlaş.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              const _Bullet(
                icon: Icons.bluetooth,
                title: 'Bluetooth + WiFi Direct',
                desc:
                    'Yakındaki cihazları keşfetmek ve mesh ağı kurmak için.',
              ),
              const _Bullet(
                icon: Icons.location_on,
                title: 'Konum',
                desc:
                    'BLE tarama ve afet sonrası kurtarma için (KVKK: paylaşılmaz).',
              ),
              const _Bullet(
                icon: Icons.notifications_active,
                title: 'Bildirim',
                desc: 'Yeni mesaj ve SOS uyarıları için.',
              ),
              const Spacer(),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(_error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                ),
              FilledButton(
                onPressed: _requesting ? null : _request,
                child: _requesting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('İzinleri Ver ve Devam Et'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.go('/mesh'),
                child: const Text('Atla (sadece simülatör modu)'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.icon, required this.title, required this.desc});
  final IconData icon;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style:
                        Theme.of(context).textTheme.titleMedium),
                Text(desc,
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
