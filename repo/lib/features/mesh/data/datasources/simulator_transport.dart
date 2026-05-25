import 'dart:async';
import 'dart:math';

import '../../domain/entities/link_quality.dart';
import '../../domain/entities/mesh_packet.dart';
import '../../domain/entities/peer.dart';
import 'transport.dart';

/// Bellek-içi mesh simülatörü.
///
/// Aynı [SimulatorBus]'a bağlı tüm `SimulatorTransport`'lar birbirini
/// "yakında" görür. Birim test ve UI demo için kullanılır.
/// Gerçek BLE/Nearby olmadan multi-hop akışı doğrulamak için ideal.
class SimulatorBus {
  SimulatorBus({this.packetLossRatio = 0.0, this.latencyMs = 50, int? seed})
      : _rand = Random(seed);

  final double packetLossRatio;
  final int latencyMs;
  final Random _rand;

  final Map<String, _Node> _nodes = {};
  final Map<String, Set<String>> _adjacency = {};

  void register(String id, _Node node) {
    _nodes[id] = node;
    _adjacency.putIfAbsent(id, () => <String>{});
  }

  void unregister(String id) {
    _nodes.remove(id);
    _adjacency.remove(id);
    for (final s in _adjacency.values) {
      s.remove(id);
    }
  }

  /// İki düğüm artık doğrudan menzilde — komşu olarak bilsinler.
  void connect(String a, String b) {
    _adjacency.putIfAbsent(a, () => <String>{}).add(b);
    _adjacency.putIfAbsent(b, () => <String>{}).add(a);
    final na = _nodes[a];
    final nb = _nodes[b];
    if (na != null && nb != null) {
      na.peerEvents.add(TransportPeerEvent.discovered(nb.selfPeer));
      nb.peerEvents.add(TransportPeerEvent.discovered(na.selfPeer));
    }
  }

  void disconnect(String a, String b) {
    _adjacency[a]?.remove(b);
    _adjacency[b]?.remove(a);
    final na = _nodes[a];
    final nb = _nodes[b];
    if (na != null && nb != null) {
      na.peerEvents.add(TransportPeerEvent.lost(nb.selfPeer));
      nb.peerEvents.add(TransportPeerEvent.lost(na.selfPeer));
    }
  }

  Set<String> neighborsOf(String id) => _adjacency[id] ?? const <String>{};

  Future<void> deliver({
    required String fromId,
    required String toId,
    required MeshPacket packet,
  }) async {
    if (!neighborsOf(fromId).contains(toId)) return; // menzil dışı
    if (_rand.nextDouble() < packetLossRatio) return; // paket kaybı
    await Future<void>.delayed(Duration(milliseconds: latencyMs));
    final to = _nodes[toId];
    final from = _nodes[fromId];
    if (to != null && from != null) {
      to.packetEvents
          .add(TransportPacketEvent(packet: packet, fromPeer: from.selfPeer));
    }
  }
}

class _Node {
  _Node(this.selfPeer);
  final Peer selfPeer;
  final StreamController<TransportPeerEvent> peerEvents =
      StreamController.broadcast();
  final StreamController<TransportPacketEvent> packetEvents =
      StreamController.broadcast();
}

class SimulatorTransport implements MeshTransport {
  SimulatorTransport({required this.bus, required this.selfPeer})
      : _node = _Node(selfPeer);

  final SimulatorBus bus;
  final Peer selfPeer;
  final _Node _node;
  bool _started = false;

  @override
  Future<void> startAdvertising({required String ourId}) async {
    if (!_started) {
      bus.register(ourId, _node);
      _started = true;
    }
  }

  @override
  Future<void> startScanning() async {
    // Simulator: keşif zaten bus.connect() ile manuel yapılır.
    // Gerçek modda BLE central tarama burada başlar.
  }

  @override
  Future<void> forceRescan() async {/* simülatörde no-op */}

  @override
  Future<void> stop() async {
    bus.unregister(selfPeer.id);
    await _node.peerEvents.close();
    await _node.packetEvents.close();
    _started = false;
  }

  @override
  Future<void> sendPacket(
      {required Peer peer, required MeshPacket packet}) async {
    await bus.deliver(fromId: selfPeer.id, toId: peer.id, packet: packet);
  }

  @override
  Future<void> broadcast({required MeshPacket packet}) async {
    final neighbors = bus.neighborsOf(selfPeer.id);
    for (final n in neighbors) {
      await bus.deliver(fromId: selfPeer.id, toId: n, packet: packet);
    }
  }

  @override
  Stream<TransportPeerEvent> get peerEvents => _node.peerEvents.stream;

  @override
  Stream<TransportPacketEvent> get packetEvents => _node.packetEvents.stream;
}

/// Test/demo amaçlı varsayılan link kalitesi.
LinkQuality simulatedQuality() => LinkQuality(
      rssi: -55,
      packetLossRatio: 0.0,
      avgLatencyMs: 60,
      measuredAt: DateTime.now(),
    );
