import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../app/providers.dart';
import '../../../../core/constants/app_constants.dart';
import '../../mesh/domain/entities/mesh_packet.dart';

class SosScreen extends ConsumerStatefulWidget {
  const SosScreen({super.key});

  @override
  ConsumerState<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends ConsumerState<SosScreen> {
  Timer? _holdTimer;
  double _progress = 0;
  bool _active = false;
  String? _lastResult;

  void _startHold() {
    _holdTimer?.cancel();
    setState(() => _progress = 0);
    final tick = AppConstants.sosHoldDuration.inMilliseconds ~/ 30;
    _holdTimer = Timer.periodic(Duration(milliseconds: tick), (t) {
      setState(() => _progress = (t.tick / 30).clamp(0.0, 1.0));
      if (_progress >= 1.0) {
        t.cancel();
        _trigger();
      }
    });
  }

  void _cancelHold() {
    _holdTimer?.cancel();
    setState(() => _progress = 0);
  }

  Future<void> _trigger() async {
    setState(() {
      _active = true;
      _lastResult = 'Konum alınıyor…';
    });
    final orchestrator = ref.read(meshOrchestratorProvider);
    final identity = ref.read(identityProvider);

    String locText = '';
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      locText =
          ' Konum: ${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)} (±${pos.accuracy.toInt()}m)';
    } catch (_) {
      locText = ' (Konum alınamadı)';
    }

    setState(() => _lastResult = 'SOS yayınlanıyor…');

    try {
      await orchestrator.sendMessage(
        recipientFingerprint: AppConstants.broadcastDestination,
        recipientPublicKey: identity.publicKey,
        text: 'SOS — yardım gerekiyor.$locText',
        priority: Priority.sos,
      );
      setState(() => _lastResult =
          'SOS yayınlandı. ${ref.read(routingEngineProvider).neighbors.length} komşuya iletildi.$locText');
    } catch (e) {
      setState(() => _lastResult = 'Hata: $e');
    }
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('SOS — Acil Yardım')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '⚠ Bu uygulama 112\'nin yerini almaz. Önce 112\'yi arayın.\n'
                'Baz istasyonu yoksa, SOS düğmesi yakındaki tüm AfetNet '
                'cihazlarına yardım çağrısı + konumunuzu yayınlar.',
                style: TextStyle(color: scheme.onErrorContainer),
              ),
            ),
            const Spacer(),
            Center(
              child: GestureDetector(
                onLongPressStart: (_) => _startHold(),
                onLongPressEnd: (_) => _cancelHold(),
                onLongPressCancel: _cancelHold,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      height: 220,
                      width: 220,
                      child: CircularProgressIndicator(
                        value: _progress,
                        strokeWidth: 10,
                        backgroundColor: scheme.errorContainer,
                        valueColor: AlwaysStoppedAnimation(scheme.error),
                      ),
                    ),
                    Container(
                      height: 180,
                      width: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _active ? scheme.error : scheme.errorContainer,
                      ),
                      child: Center(
                        child: Text(
                          _active ? 'AKTİF' : 'SOS\n3 sn basılı tut',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _active
                                ? scheme.onError
                                : scheme.onErrorContainer,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(),
            if (_lastResult != null)
              Text(_lastResult!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
