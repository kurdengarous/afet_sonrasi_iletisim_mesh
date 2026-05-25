import 'dart:collection';

/// Replay korunması için son N paket ID'sini hatırlar.
/// Kapsam: docs/BLUETOOTH-MESH.md §7
class DeduplicationFilter {
  DeduplicationFilter({this.maxSize = 10000});

  final int maxSize;
  final Map<String, DateTime> _seen = {};
  final Queue<String> _order = Queue<String>();

  /// `packetId` daha önce görüldüyse `true` döner ve eklemez.
  /// Yeniyse `false` döner ve cache'e ekler.
  bool containsAndAdd(String packetId) {
    if (_seen.containsKey(packetId)) return true;
    _seen[packetId] = DateTime.now();
    _order.add(packetId);
    if (_order.length > maxSize) {
      final removed = _order.removeFirst();
      _seen.remove(removed);
    }
    return false;
  }

  bool contains(String packetId) => _seen.containsKey(packetId);

  void purgeOlderThan(Duration age) {
    final threshold = DateTime.now().subtract(age);
    final toRemove = <String>[];
    _seen.forEach((id, ts) {
      if (ts.isBefore(threshold)) toRemove.add(id);
    });
    for (final id in toRemove) {
      _seen.remove(id);
      _order.remove(id);
    }
  }

  int get size => _seen.length;

  void clear() {
    _seen.clear();
    _order.clear();
  }
}
