import 'package:hive_flutter/hive_flutter.dart';

import '../../../../core/constants/app_constants.dart';
import '../../domain/entities/peer.dart';

/// Tanışılan cihazlar dizini (Hive).
class PeersRepository {
  PeersRepository({Box<dynamic>? box})
      : _box = box ?? Hive.box(AppConstants.boxPeers);

  final Box<dynamic> _box;

  Future<void> upsert(Peer peer) async {
    await _box.put(peer.id, peer.toJson());
  }

  Future<Peer?> findById(String id) async {
    final raw = _box.get(id);
    if (raw == null) return null;
    return Peer.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<List<Peer>> allActive({Duration within = const Duration(minutes: 5)}) async {
    final cutoff = DateTime.now().subtract(within);
    return _box.values
        .map((e) => Peer.fromJson(Map<String, dynamic>.from(e as Map)))
        .where((p) =>
            p.lastSeenAt.isAfter(cutoff) && p.trustLevel != TrustLevel.blocked)
        .toList();
  }

  Future<List<Peer>> all() async {
    return _box.values
        .map((e) => Peer.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> block(String id) async {
    final peer = await findById(id);
    if (peer == null) return;
    await upsert(peer.copyWith(trustLevel: TrustLevel.blocked));
  }
}
