import 'dart:typed_data';

import 'package:afetnet/features/mesh/domain/entities/mesh_packet.dart';
import 'package:afetnet/features/mesh/domain/services/packet_serializer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PacketSerializer', () {
    test('serialize → deserialize round-trip', () {
      final p = MeshPacket(
        id: '0123456789abcdef0123456789abcdef',
        sourceId: 'aaaaaaaaaaaaaaaa',
        destinationId: 'bbbbbbbbbbbbbbbb',
        hopCount: 2,
        maxHopCount: 8,
        ttlSeconds: 3600,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(1700000000000, isUtc: true),
        priority: Priority.high,
        packetType: PacketType.message,
        encryptedPayload: Uint8List.fromList(List.generate(64, (i) => i)),
        nonce: Uint8List.fromList(List.generate(12, (i) => i + 1)),
        mac: Uint8List.fromList(List.generate(16, (i) => i + 100)),
      );
      final bytes = PacketSerializer.serialize(p);
      expect(bytes.length, PacketSerializer.serializedSize(p));
      final r = PacketSerializer.deserialize(bytes);
      expect(r.id, p.id);
      expect(r.sourceId, p.sourceId);
      expect(r.destinationId, p.destinationId);
      expect(r.hopCount, 2);
      expect(r.maxHopCount, 8);
      expect(r.ttlSeconds, 3600);
      expect(r.priority, Priority.high);
      expect(r.packetType, PacketType.message);
      expect(r.encryptedPayload, p.encryptedPayload);
      expect(r.nonce, p.nonce);
      expect(r.mac, p.mac);
    });

    test('512 byte sınırının altında kalır', () {
      final p = MeshPacket(
        id: '0123456789abcdef0123456789abcdef',
        sourceId: 'aaaaaaaaaaaaaaaa',
        destinationId: 'bbbbbbbbbbbbbbbb',
        hopCount: 0,
        maxHopCount: 8,
        ttlSeconds: 86400,
        createdAt: DateTime.now(),
        priority: Priority.normal,
        packetType: PacketType.message,
        encryptedPayload: Uint8List(426), // 58+12+16+426 = 512
        nonce: Uint8List(12),
        mac: Uint8List(16),
      );
      expect(PacketSerializer.serializedSize(p), lessThanOrEqualTo(512));
    });

    test('geçersiz magic byte → SerializationFailure', () {
      final junk = Uint8List(86);
      expect(() => PacketSerializer.deserialize(junk), throwsA(isA<Object>()));
    });
  });
}
