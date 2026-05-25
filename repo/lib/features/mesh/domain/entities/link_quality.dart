import 'package:equatable/equatable.dart';

class LinkQuality extends Equatable {
  const LinkQuality({
    required this.rssi,
    required this.packetLossRatio,
    required this.avgLatencyMs,
    required this.measuredAt,
  });

  /// dBm, tipik aralık -90..-30
  final int rssi;

  /// 0.0..1.0 (son 100 paketten kayıp oranı)
  final double packetLossRatio;
  final double avgLatencyMs;
  final DateTime measuredAt;

  /// Yüksek = iyi link.
  /// rssi 0.4, paket kaybı 0.4, gecikme 0.2 ağırlıkla harmanlanır.
  double get score {
    final rssiScore = ((rssi + 90) / 60).clamp(0.0, 1.0);
    final lossScore = 1.0 - packetLossRatio.clamp(0.0, 1.0);
    final latencyScore = (1000 - avgLatencyMs.clamp(0, 1000)) / 1000;
    return rssiScore * 0.4 + lossScore * 0.4 + latencyScore * 0.2;
  }

  Map<String, dynamic> toJson() => {
        'rssi': rssi,
        'packetLossRatio': packetLossRatio,
        'avgLatencyMs': avgLatencyMs,
        'measuredAt': measuredAt.toIso8601String(),
      };

  factory LinkQuality.fromJson(Map<String, dynamic> j) => LinkQuality(
        rssi: j['rssi'] as int,
        packetLossRatio: (j['packetLossRatio'] as num).toDouble(),
        avgLatencyMs: (j['avgLatencyMs'] as num).toDouble(),
        measuredAt: DateTime.parse(j['measuredAt'] as String),
      );

  static LinkQuality unknown() => LinkQuality(
        rssi: -70,
        packetLossRatio: 0.0,
        avgLatencyMs: 200,
        measuredAt: DateTime.now(),
      );

  @override
  List<Object?> get props => [rssi, packetLossRatio, avgLatencyMs, measuredAt];
}
