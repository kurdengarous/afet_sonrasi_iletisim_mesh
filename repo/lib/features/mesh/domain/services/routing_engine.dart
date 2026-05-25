import '../../../../core/constants/app_constants.dart';
import '../entities/link_quality.dart';
import '../entities/mesh_packet.dart';
import '../entities/peer.dart';
import '../entities/route_entry.dart';
import 'deduplication_filter.dart';

/// AODV varyantı multi-hop routing motoru — saf Dart, test edilebilir.
///
/// Sorumluluklar:
/// - Heartbeat'lerle routing tablosunu güncelle
/// - Bir paket için en iyi sonraki hop'u seç
/// - Hop limit, TTL, dedup, blocked peer kontrolleri
/// - SOS için broadcast yolu
class RoutingEngine {
  RoutingEngine({
    required this.ourId,
    DeduplicationFilter? dedupFilter,
    Duration routeMaxAge = const Duration(minutes: 5),
  })  : dedupFilter = dedupFilter ?? DeduplicationFilter(),
        _routeMaxAge = routeMaxAge;

  final String ourId;
  final DeduplicationFilter dedupFilter;
  final Duration _routeMaxAge;

  /// destinationId → en iyi RouteEntry
  final Map<String, RouteEntry> _routingTable = {};

  /// Doğrudan menzilde olan komşular (1-hop).
  final Map<String, Peer> _neighbors = {};

  /// Engellenen peer ID'leri (kötü niyetli).
  final Set<String> _blocked = {};

  // --- Public API ---

  Map<String, RouteEntry> get routingTable => Map.unmodifiable(_routingTable);
  Map<String, Peer> get neighbors => Map.unmodifiable(_neighbors);

  void addNeighbor(Peer peer, {LinkQuality? linkQuality}) {
    if (_blocked.contains(peer.id)) return;
    _neighbors[peer.id] = peer;
    // 1-hop kendisi için route ekle
    _routingTable[peer.id] = RouteEntry(
      destinationId: peer.id,
      nextHopId: peer.id,
      hopCount: 1,
      linkQuality: linkQuality ?? LinkQuality.unknown(),
      lastUpdatedAt: DateTime.now(),
    );
  }

  void removeNeighbor(String peerId) {
    _neighbors.remove(peerId);
    _routingTable.removeWhere((_, r) => r.nextHopId == peerId);
  }

  void block(String peerId) {
    _blocked.add(peerId);
    removeNeighbor(peerId);
  }

  void unblock(String peerId) => _blocked.remove(peerId);

  bool isBlocked(String peerId) => _blocked.contains(peerId);

  /// Komşudan gelen heartbeat: o komşunun ulaşabildiği destinationları
  /// (dest → o komşunun açısından hop count) kaydeder.
  void onHeartbeat(
    Peer fromNeighbor,
    Map<String, int> reachableDestinations, {
    LinkQuality? linkQuality,
  }) {
    if (_blocked.contains(fromNeighbor.id)) return;
    addNeighbor(fromNeighbor, linkQuality: linkQuality);

    final lq = linkQuality ?? LinkQuality.unknown();
    final now = DateTime.now();

    reachableDestinations.forEach((destId, neighborHopToDest) {
      if (destId == ourId) return;
      // Bizim açımızdan dest'e mesafe = 1 (komşuya) + komşunun mesafesi
      final ourHop = neighborHopToDest + 1;
      if (ourHop > 255) return;

      final candidate = RouteEntry(
        destinationId: destId,
        nextHopId: fromNeighbor.id,
        hopCount: ourHop,
        linkQuality: lq,
        lastUpdatedAt: now,
      );

      final existing = _routingTable[destId];
      if (existing == null || candidate.cost < existing.cost) {
        _routingTable[destId] = candidate;
      }
    });
  }

  /// Bir paket için sonraki hop'u seç.
  ///
  /// Döndüğü değerler:
  /// - `null` → paketi düşür (TTL bitti, dedup, hop tükendi, yol yok)
  /// - `'BROADCAST'` → SOS, tüm komşulara gönder
  /// - peerId → o peer'a yönlendir
  String? pickNextHop(MeshPacket packet) {
    if (packet.isExpired) return null;
    if (packet.isHopExhausted) return null;
    if (dedupFilter.containsAndAdd(packet.id)) return null;

    // Doğrudan menzilde mi?
    if (_neighbors.containsKey(packet.destinationId)) {
      return packet.destinationId;
    }

    // SOS: yol bilinmiyorsa flood (broadcast)
    if (packet.priority == Priority.sos ||
        packet.packetType == PacketType.sosBroadcast) {
      final route = _routingTable[packet.destinationId];
      if (route != null && !route.isStale(_routeMaxAge)) {
        return route.nextHopId;
      }
      return AppConstants.broadcastDestination;
    }

    final route = _routingTable[packet.destinationId];
    if (route == null || route.isStale(_routeMaxAge)) {
      return null; // outbox'ta beklesin
    }
    if (_blocked.contains(route.nextHopId)) return null;
    return route.nextHopId;
  }

  /// Komşu listesinden rastgele/seri broadcast için tüm komşu ID'leri.
  List<String> broadcastTargets({String? excludeId}) =>
      _neighbors.keys.where((id) => id != excludeId).toList();

  /// Stale rotaları temizle (manuel ya da timer ile çağrılır).
  void purgeStaleRoutes() {
    _routingTable
        .removeWhere((_, route) => route.isStale(_routeMaxAge));
  }

  /// Heartbeat yayını için bizim açımızdan ulaşılabilir destinationlar.
  Map<String, int> exportReachableDestinations() {
    final out = <String, int>{};
    _routingTable.forEach((dest, route) {
      if (!route.isStale(_routeMaxAge)) {
        out[dest] = route.hopCount;
      }
    });
    return out;
  }
}
