import 'package:equatable/equatable.dart';
import 'link_quality.dart';

class RouteEntry extends Equatable {
  const RouteEntry({
    required this.destinationId,
    required this.nextHopId,
    required this.hopCount,
    required this.linkQuality,
    required this.lastUpdatedAt,
  });

  final String destinationId;
  final String nextHopId;
  final int hopCount;
  final LinkQuality linkQuality;
  final DateTime lastUpdatedAt;

  /// Daha düşük = daha iyi tercih edilen yol.
  /// hop * 100 - linkScore*100  (hop dominant, link ince ayar)
  double get cost => hopCount * 100 - linkQuality.score * 100;

  bool isStale(Duration maxAge) =>
      DateTime.now().difference(lastUpdatedAt) > maxAge;

  @override
  List<Object?> get props =>
      [destinationId, nextHopId, hopCount, lastUpdatedAt];
}
