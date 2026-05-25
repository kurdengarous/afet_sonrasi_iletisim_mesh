import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/providers.dart';
import '../domain/entities/peer.dart';

/// Modern, animasyonlu radar tarama ekranı.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final AnimationController _sweepCtrl;
  late final AnimationController _fadeCtrl;

  bool _scanning = true;
  Timer? _scanTimer;
  final List<_BlipData> _blips = [];
  int _lastPeerCount = 0;

  static const _scanDuration = Duration(seconds: 15);

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _sweepCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();

    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();

    // Taramayı tetikle
    Future.microtask(() async {
      await ref.read(meshOrchestratorProvider).forceRescan();
    });

    // Tarama süresi bitti → durdu
    _scanTimer = Timer(_scanDuration, () {
      if (mounted) setState(() => _scanning = false);
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _sweepCtrl.dispose();
    _fadeCtrl.dispose();
    _scanTimer?.cancel();
    super.dispose();
  }

  void _updateBlips(List<Peer> peers) {
    if (peers.length == _lastPeerCount) return;
    _lastPeerCount = peers.length;
    final rng = Random();
    _blips.clear();
    for (int i = 0; i < peers.length; i++) {
      final angle = (i / max(peers.length, 1)) * 2 * pi + rng.nextDouble() * 0.4;
      final dist = 0.35 + rng.nextDouble() * 0.45;
      _blips.add(_BlipData(angle: angle, distance: dist, peer: peers[i]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final peers = ref.watch(neighborsProvider).maybeWhen(
          data: (n) => n,
          orElse: () => const <Peer>[],
        );
    _updateBlips(peers);

    final accent = scheme.primary;

    return Scaffold(
      backgroundColor: const Color(0xFF050D1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white70),
          onPressed: () => context.pop(),
        ),
        title: Text(
          _scanning ? 'Cihazlar aranıyor…' : '${peers.length} cihaz bulundu',
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
        actions: [
          if (!_scanning)
            TextButton.icon(
              onPressed: () async {
                setState(() {
                  _scanning = true;
                  _blips.clear();
                  _lastPeerCount = 0;
                });
                _scanTimer?.cancel();
                _scanTimer = Timer(_scanDuration, () {
                  if (mounted) setState(() => _scanning = false);
                });
                await ref.read(meshOrchestratorProvider).forceRescan();
              },
              icon: const Icon(Icons.refresh, color: Colors.white70, size: 18),
              label: const Text('Yeniden Tara',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
            ),
        ],
      ),
      body: FadeTransition(
        opacity: _fadeCtrl,
        child: Column(
          children: [
            // --- Radar ---
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AnimatedBuilder(
                  animation: Listenable.merge([_pulseCtrl, _sweepCtrl]),
                  builder: (_, __) {
                    return CustomPaint(
                      painter: _RadarPainter(
                        pulseValue: _pulseCtrl.value,
                        sweepValue: _sweepCtrl.value,
                        blips: _blips,
                        color: accent,
                        scanning: _scanning,
                      ),
                      child: const SizedBox.expand(),
                    );
                  },
                ),
              ),
            ),
            // --- Durum şeridi ---
            _StatusBar(scanning: _scanning, peerCount: peers.length, accent: accent),
            // --- Cihaz listesi ---
            Expanded(
              flex: 2,
              child: peers.isEmpty
                  ? _EmptyHint(scanning: _scanning)
                  : _PeerList(peers: peers),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Radar CustomPainter
// ─────────────────────────────────────────────────────────────

class _BlipData {
  const _BlipData({
    required this.angle,
    required this.distance,
    required this.peer,
  });
  final double angle;
  final double distance; // 0..1 relative to radar radius
  final Peer peer;
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({
    required this.pulseValue,
    required this.sweepValue,
    required this.blips,
    required this.color,
    required this.scanning,
  });

  final double pulseValue;
  final double sweepValue;
  final List<_BlipData> blips;
  final Color color;
  final bool scanning;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final center = Offset(cx, cy);
    final R = min(cx, cy) - 8.0;

    // --- Outer circle clip ---
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: R)));

    // Background
    canvas.drawCircle(
      center,
      R,
      Paint()..color = const Color(0xFF060F20),
    );

    // Concentric rings
    for (int i = 1; i <= 4; i++) {
      final r = R * i / 4;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = color.withOpacity(0.12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    // Cross lines
    final crossPaint = Paint()
      ..color = color.withOpacity(0.08)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(cx - R, cy), Offset(cx + R, cy), crossPaint);
    canvas.drawLine(Offset(cx, cy - R), Offset(cx, cy + R), crossPaint);

    // Sweep gradient (only while scanning)
    if (scanning) {
      final sweepAngle = sweepValue * 2 * pi - pi / 2;
      final sweepLen = pi * 0.9; // ~160° sweep trail
      final rect = Rect.fromCircle(center: center, radius: R);
      final sweepShader = SweepGradient(
        center: Alignment.center,
        startAngle: sweepAngle - sweepLen,
        endAngle: sweepAngle,
        colors: [
          Colors.transparent,
          color.withOpacity(0.0),
          color.withOpacity(0.18),
        ],
        stops: const [0.0, 0.4, 1.0],
      ).createShader(rect);

      canvas.drawArc(
        rect,
        sweepAngle - sweepLen,
        sweepLen,
        true,
        Paint()..shader = sweepShader,
      );

      // Sweep line
      canvas.drawLine(
        center,
        Offset(cx + R * cos(sweepAngle), cy + R * sin(sweepAngle)),
        Paint()
          ..color = color.withOpacity(0.8)
          ..strokeWidth = 1.5,
      );
    }

    // Pulse rings
    for (int i = 0; i < 3; i++) {
      final offset = (pulseValue + i / 3.0) % 1.0;
      final r = R * offset;
      final opacity = (1.0 - offset) * (scanning ? 0.35 : 0.15);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = color.withOpacity(opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    canvas.restore();

    // Blips (outside clip so glow can overflow slightly)
    for (final b in blips) {
      final bx = cx + R * b.distance * cos(b.angle - pi / 2);
      final by = cy + R * b.distance * sin(b.angle - pi / 2);
      final bOffset = Offset(bx, by);

      // Glow
      canvas.drawCircle(
        bOffset,
        10,
        Paint()
          ..color = color.withOpacity(0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      // Core
      canvas.drawCircle(bOffset, 5, Paint()..color = color);
      // Ring
      canvas.drawCircle(
        bOffset,
        8,
        Paint()
          ..color = color.withOpacity(0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Center dot
    canvas.drawCircle(
      center,
      5,
      Paint()
        ..color = color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(center, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_RadarPainter old) => true;
}

// ─────────────────────────────────────────────────────────────
// Status bar
// ─────────────────────────────────────────────────────────────

class _StatusBar extends StatelessWidget {
  const _StatusBar({
    required this.scanning,
    required this.peerCount,
    required this.accent,
  });
  final bool scanning;
  final int peerCount;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          if (scanning)
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(accent),
              ),
            )
          else
            Icon(Icons.check_circle_outline, color: accent, size: 16),
          const SizedBox(width: 10),
          Text(
            scanning
                ? 'Bluetooth + WiFi Direct üzerinden taranıyor…'
                : peerCount == 0
                    ? 'Yakında AfetNet cihazı bulunamadı'
                    : '$peerCount cihaz bulundu',
            style: TextStyle(color: accent, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Peer list
// ─────────────────────────────────────────────────────────────

class _PeerList extends StatelessWidget {
  const _PeerList({required this.peers});
  final List<Peer> peers;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
          child: Text(
            'BULUNAN CİHAZLAR',
            style: TextStyle(
              color: scheme.primary.withOpacity(0.6),
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: peers.length,
            itemBuilder: (_, i) => _PeerCard(peer: peers[i]),
          ),
        ),
      ],
    );
  }
}

class _PeerCard extends StatelessWidget {
  const _PeerCard({required this.peer});
  final Peer peer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1B2A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.primary.withOpacity(0.2)),
      ),
      child: ListTile(
        dense: true,
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.primary.withOpacity(0.15),
            border: Border.all(color: scheme.primary.withOpacity(0.4)),
          ),
          child: Icon(Icons.wifi_tethering, color: scheme.primary, size: 18),
        ),
        title: Text(
          peer.nickname ?? peer.id,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          peer.id,
          style: TextStyle(
            color: Colors.white.withOpacity(0.4),
            fontSize: 11,
            fontFamily: 'monospace',
          ),
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'BAĞLI',
            style: TextStyle(
              color: Colors.green,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        onTap: () => context.push('/chat/${peer.id}'),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.scanning});
  final bool scanning;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          scanning
              ? 'Yakındaki AfetNet cihazları\naranıyor…'
              : 'Yakında hiç cihaz bulunamadı.\nBluetooth ve Konum açık mı?',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withOpacity(0.35),
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
