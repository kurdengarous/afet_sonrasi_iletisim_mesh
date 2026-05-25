import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/providers.dart';
import '../../mesh/domain/entities/route_entry.dart';

class TopologyScreen extends ConsumerStatefulWidget {
  const TopologyScreen({super.key});

  @override
  ConsumerState<TopologyScreen> createState() => _TopologyScreenState();
}

class _TopologyScreenState extends ConsumerState<TopologyScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final routing = ref.watch(routingEngineProvider);
    final me = ref.watch(identityProvider).fingerprint;
    final scheme = Theme.of(context).colorScheme;

    final directIds = routing.neighbors.keys.toSet();
    final routeMap = Map<String, RouteEntry>.fromEntries(
      routing.routingTable.entries.where(
        (e) => !e.value.isStale(const Duration(minutes: 5)),
      ),
    );
    final multiHopIds =
        routeMap.keys.where((id) => !directIds.contains(id) && id != me).toSet();
    final allIds = <String>{me, ...directIds, ...multiHopIds};

    int hopOf(String id) {
      if (id == me) return 0;
      if (directIds.contains(id)) return 1;
      return routeMap[id]?.hopCount ?? 99;
    }

    final maxHop = allIds.map(hopOf).fold(0, math.max);

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.hub_outlined, color: scheme.primary, size: 20),
          const SizedBox(width: 8),
          const Text('Ağ Topolojisi'),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Rotaları temizle',
            onPressed: () {
              routing.purgeStaleRoutes();
              setState(() {});
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // --- İstatistik şeridi ---
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: scheme.primaryContainer.withOpacity(0.25),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _StatChip(
                    icon: Icons.devices,
                    value: '${allIds.length}',
                    label: 'Cihaz',
                    color: scheme.primary),
                _StatChip(
                    icon: Icons.wifi,
                    value: '${directIds.length}',
                    label: 'Direkt',
                    color: Colors.green),
                _StatChip(
                    icon: Icons.route,
                    value: '${routeMap.length}',
                    label: 'Yol',
                    color: scheme.secondary),
                _StatChip(
                    icon: Icons.timeline,
                    value: '$maxHop',
                    label: 'Max Hop',
                    color: maxHop > 4 ? Colors.red : Colors.orange),
              ],
            ),
          ),
          // --- Graf alanı ---
          Expanded(
            child: allIds.length <= 1
                ? _EmptyTopology(scheme: scheme)
                : AnimatedBuilder(
                    animation: _pulse,
                    builder: (ctx, _) => CustomPaint(
                      painter: _TopologyPainter(
                        me: me,
                        directIds: directIds,
                        multiHopIds: multiHopIds,
                        routeMap: routeMap,
                        pulseValue: _pulse.value,
                        scheme: scheme,
                        hopOf: hopOf,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
          ),
          // --- Lejant ---
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: [
                _LegendDot(color: scheme.primary, label: 'Ben'),
                _LegendDot(color: Colors.green, label: '1-Hop (direkt)'),
                _LegendDot(color: Colors.orange, label: '2-Hop'),
                _LegendDot(color: Colors.redAccent, label: '3+ Hop'),
                _LegendLine(dashed: false, label: 'Direkt bağlantı'),
                _LegendLine(dashed: true, label: 'Multi-hop yol'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Custom Painter ──────────────────────────────────────────────────────────

class _TopologyPainter extends CustomPainter {
  _TopologyPainter({
    required this.me,
    required this.directIds,
    required this.multiHopIds,
    required this.routeMap,
    required this.pulseValue,
    required this.scheme,
    required this.hopOf,
  });

  final String me;
  final Set<String> directIds;
  final Set<String> multiHopIds;
  final Map<String, RouteEntry> routeMap;
  final double pulseValue;
  final ColorScheme scheme;
  final int Function(String) hopOf;

  Color _nodeColor(String id) {
    if (id == me) return scheme.primary;
    final h = hopOf(id);
    if (h == 1) return Colors.green;
    if (h == 2) return Colors.orange;
    return Colors.redAccent;
  }

  double _nodeRadius(String id) {
    if (id == me) return 32;
    return hopOf(id) == 1 ? 22 : 16;
  }

  Color _edgeColor(RouteEntry r) {
    final s = r.linkQuality.score;
    if (s > 0.65) return Colors.green.withOpacity(0.75);
    if (s > 0.35) return Colors.orange.withOpacity(0.75);
    return Colors.redAccent.withOpacity(0.6);
  }

  Map<String, Offset> _layout(Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final maxR = math.min(cx, cy) - 52;
    final pos = <String, Offset>{me: Offset(cx, cy)};

    final dList = directIds.toList();
    if (dList.isNotEmpty) {
      final r1 = maxR * 0.46;
      for (var i = 0; i < dList.length; i++) {
        final a = (i / dList.length) * 2 * math.pi - math.pi / 2;
        pos[dList[i]] = Offset(cx + r1 * math.cos(a), cy + r1 * math.sin(a));
      }
    }

    final mList = multiHopIds.toList();
    if (mList.isNotEmpty) {
      final r2 = maxR * 0.88;
      final offset = dList.isEmpty ? 0.0 : math.pi / mList.length;
      for (var i = 0; i < mList.length; i++) {
        final a = (i / mList.length) * 2 * math.pi - math.pi / 2 + offset;
        pos[mList[i]] = Offset(cx + r2 * math.cos(a), cy + r2 * math.sin(a));
      }
    }
    return pos;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final pos = _layout(size);

    // Pulse ring on self
    final selfPos = pos[me]!;
    for (var i = 0; i < 2; i++) {
      final frac = (pulseValue + i * 0.5) % 1.0;
      canvas.drawCircle(
        selfPos,
        32 + 28 * frac,
        Paint()
          ..color = scheme.primary.withOpacity(0.25 * (1 - frac))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Edges: self → direct
    for (final id in directIds) {
      final to = pos[id];
      if (to == null) continue;
      final r = routeMap[id];
      final c = r != null ? _edgeColor(r) : Colors.green.withOpacity(0.6);
      _drawSolidEdge(canvas, selfPos, to, c);
    }

    // Edges: nextHop → dest (multi-hop)
    for (final entry in routeMap.values) {
      final from = pos[entry.nextHopId];
      final to = pos[entry.destinationId];
      if (from == null || to == null || from == to) continue;
      if (directIds.contains(entry.destinationId) &&
          entry.nextHopId == me) continue; // zaten solid çizildi
      _drawDashedEdge(canvas, from, to, _edgeColor(entry));
    }

    // Nodes
    for (final e in pos.entries) {
      _drawNode(canvas, e.key, e.value);
    }
  }

  void _drawSolidEdge(Canvas canvas, Offset a, Offset b, Color c) {
    final paint = Paint()
      ..color = c
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(a, b, paint);
    _drawArrow(canvas, a, b, c);
  }

  void _drawDashedEdge(Canvas canvas, Offset a, Offset b, Color c) {
    final paint = Paint()
      ..color = c
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final dist = (b - a).distance;
    if (dist < 1) return;
    final dir = (b - a) / dist;
    var d = 0.0;
    var on = true;
    while (d < dist) {
      final end = math.min(d + (on ? 7.0 : 4.0), dist);
      if (on) canvas.drawLine(a + dir * d, a + dir * end, paint);
      d = end;
      on = !on;
    }
  }

  void _drawArrow(Canvas canvas, Offset a, Offset b, Color c) {
    final mid = (a + b) / 2;
    final dist = (b - a).distance;
    if (dist < 1) return;
    final dir = (b - a) / dist;
    final perp = Offset(-dir.dy, dir.dx);
    const s = 6.0;
    final p = Path()
      ..moveTo((mid + dir * s).dx, (mid + dir * s).dy)
      ..lineTo((mid - dir * (s / 2) + perp * s).dx,
          (mid - dir * (s / 2) + perp * s).dy)
      ..lineTo((mid - dir * (s / 2) - perp * s).dx,
          (mid - dir * (s / 2) - perp * s).dy)
      ..close();
    canvas.drawPath(p, Paint()..color = c..style = PaintingStyle.fill);
  }

  void _drawNode(Canvas canvas, String id, Offset pos) {
    final col = _nodeColor(id);
    final r = _nodeRadius(id);
    final isMe = id == me;

    // Glow
    canvas.drawCircle(
      pos,
      r + 6,
      Paint()
        ..color = col.withOpacity(0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    // Fill
    canvas.drawCircle(pos, r, Paint()..color = col);
    // White border
    canvas.drawCircle(
      pos,
      r,
      Paint()
        ..color = Colors.white.withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Label
    final label = isMe ? 'BEN' : id.substring(0, math.min(5, id.length));
    _text(canvas, label, pos, Colors.white, isMe ? 11 : 9, bold: true);

    // Hop badge (multi-hop)
    if (!isMe && hopOf(id) > 1) {
      final bp = pos + Offset(r * 0.72, -r * 0.72);
      canvas.drawCircle(bp, 10, Paint()..color = Colors.white);
      canvas.drawCircle(
        bp,
        10,
        Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _text(canvas, '${hopOf(id)}', bp, col, 9, bold: true);
    }
  }

  void _text(Canvas canvas, String t, Offset pos, Color color, double fs,
      {bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(
          color: color,
          fontSize: fs,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_TopologyPainter old) =>
      old.pulseValue != pulseValue ||
      old.directIds.length != directIds.length ||
      old.multiHopIds.length != multiHopIds.length;
}

// ─── Yardımcı widget'lar ─────────────────────────────────────────────────────

class _EmptyTopology extends StatelessWidget {
  const _EmptyTopology({required this.scheme});
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.hub_outlined, size: 72, color: scheme.outlineVariant),
        const SizedBox(height: 16),
        Text('Ağda başka cihaz yok',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(
          'Yakındaki AfetNet cihazları bağlandıkça\ntopoloji burada canlanır.',
          textAlign: TextAlign.center,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
      ]),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip(
      {required this.icon,
      required this.value,
      required this.label,
      required this.color});
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.bold, color: color, fontSize: 18)),
      ]),
      Text(label,
          style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant)),
    ]);
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 11)),
    ]);
  }
}

class _LegendLine extends StatelessWidget {
  const _LegendLine({required this.dashed, required this.label});
  final bool dashed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 20,
        height: 12,
        child: CustomPaint(
          painter: _LinePainter(
              dashed: dashed,
              color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 11)),
    ]);
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter({required this.dashed, required this.color});
  final bool dashed;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    final y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    } else {
      var x = 0.0;
      var on = true;
      while (x < size.width) {
        final end = math.min(x + (on ? 4.0 : 3.0), size.width);
        if (on) canvas.drawLine(Offset(x, y), Offset(end, y), paint);
        x = end;
        on = !on;
      }
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
