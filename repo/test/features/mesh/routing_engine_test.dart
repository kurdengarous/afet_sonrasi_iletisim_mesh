import 'dart:typed_data';

import 'package:afetnet/features/mesh/domain/entities/mesh_packet.dart';
import 'package:afetnet/features/mesh/domain/entities/peer.dart';
import 'package:afetnet/features/mesh/domain/services/deduplication_filter.dart';
import 'package:afetnet/features/mesh/domain/services/routing_engine.dart';
import 'package:flutter_test/flutter_test.dart';

Peer _peer(String id) => Peer(
      id: id,
      publicKey: Uint8List(32),
      firstSeenAt: DateTime.now(),
      lastSeenAt: DateTime.now(),
    );

MeshPacket _testPacket({
  required String id,
  required String dest,
  int hopCount = 0,
  int maxHop = 8,
  Priority priority = Priority.normal,
}) =>
    MeshPacket(
      id: id,
      sourceId: 'A',
      destinationId: dest,
      hopCount: hopCount,
      maxHopCount: maxHop,
      ttlSeconds: 86400,
      createdAt: DateTime.now(),
      priority: priority,
      packetType: PacketType.message,
      encryptedPayload: Uint8List(0),
      nonce: Uint8List(12),
      mac: Uint8List(16),
    );

void main() {
  group('RoutingEngine — temel davranış', () {
    test('1-hop komşuya doğrudan yol', () {
      final engine = RoutingEngine(ourId: 'A');
      engine.addNeighbor(_peer('B'));
      final packet = _testPacket(id: 'p1', dest: 'B');
      expect(engine.pickNextHop(packet), 'B');
    });

    test('aynı paket iki kere gelirse drop (dedup)', () {
      final engine = RoutingEngine(
          ourId: 'A', dedupFilter: DeduplicationFilter());
      engine.onHeartbeat(_peer('B'), {'C': 1});
      final packet = _testPacket(id: 'p1', dest: 'C');
      expect(engine.pickNextHop(packet), 'B');
      expect(engine.pickNextHop(packet), isNull); // duplicate
    });

    test('hop count >= maxHop → drop', () {
      final engine = RoutingEngine(ourId: 'A');
      engine.onHeartbeat(_peer('B'), {'C': 1});
      final packet = _testPacket(id: 'p2', dest: 'C', hopCount: 8, maxHop: 8);
      expect(engine.pickNextHop(packet), isNull);
    });

    test('SOS — yol yoksa BROADCAST', () {
      final engine = RoutingEngine(ourId: 'A');
      final packet = _testPacket(
          id: 'p3', dest: 'unknown', priority: Priority.sos);
      expect(engine.pickNextHop(packet), 'BROADCAST');
    });

    test('Heartbeat ile multi-hop yol kurulur', () {
      final engine = RoutingEngine(ourId: 'A');
      // B komşumuz, B'den C'ye 1 hop → A'dan C'ye 2 hop
      engine.onHeartbeat(_peer('B'), {'C': 1, 'D': 2});
      final pkt = _testPacket(id: 'p4', dest: 'C');
      expect(engine.pickNextHop(pkt), 'B');
      expect(engine.routingTable['C']?.hopCount, 2);
      expect(engine.routingTable['D']?.hopCount, 3);
    });

    test('Daha düşük cost olan yolu tercih eder', () {
      final engine = RoutingEngine(ourId: 'A');
      engine.onHeartbeat(_peer('B'), {'X': 5}); // A→B→...→X = 6 hop
      engine.onHeartbeat(_peer('C'), {'X': 1}); // A→C→X = 2 hop
      final pkt = _testPacket(id: 'p5', dest: 'X');
      expect(engine.pickNextHop(pkt), 'C');
    });

    test('Bloklu peer üzerinden yol seçmez', () {
      final engine = RoutingEngine(ourId: 'A');
      engine.onHeartbeat(_peer('B'), {'X': 1});
      engine.block('B');
      final pkt = _testPacket(id: 'p6', dest: 'X');
      expect(engine.pickNextHop(pkt), isNull);
    });

    test('exportReachableDestinations heartbeat için liste verir', () {
      final engine = RoutingEngine(ourId: 'A');
      engine.onHeartbeat(_peer('B'), {'C': 1});
      final dests = engine.exportReachableDestinations();
      expect(dests.containsKey('B'), isTrue);
      expect(dests['B'], 1);
      expect(dests['C'], 2);
    });
  });
}
