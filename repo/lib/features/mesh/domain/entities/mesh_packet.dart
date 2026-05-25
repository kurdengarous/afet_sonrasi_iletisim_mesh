import 'dart:typed_data';
import 'package:equatable/equatable.dart';

enum PacketType {
  message,
  ack,
  heartbeat,
  routeRequest,
  routeReply,
  sosBroadcast,
  keyExchange,
  groupUpdate,
}

enum Priority { normal, high, sos }

/// Wire formatı: docs/OFFLINE-PROTOCOL.md §1
class MeshPacket extends Equatable {
  const MeshPacket({
    required this.id,
    required this.sourceId,
    required this.destinationId,
    required this.hopCount,
    required this.maxHopCount,
    required this.ttlSeconds,
    required this.createdAt,
    required this.priority,
    required this.packetType,
    required this.encryptedPayload,
    required this.nonce,
    required this.mac,
    this.traversedPath = const [],
  });

  final String id;
  final String sourceId;
  final String destinationId;
  final int hopCount;
  final int maxHopCount;
  final int ttlSeconds;
  final DateTime createdAt;
  final Priority priority;
  final PacketType packetType;
  final Uint8List encryptedPayload;
  final Uint8List nonce;
  final Uint8List mac;
  final List<String> traversedPath;

  bool get isExpired {
    final age = DateTime.now().difference(createdAt).inSeconds;
    return age > ttlSeconds;
  }

  bool get isHopExhausted => hopCount >= maxHopCount;

  MeshPacket copyWith({
    int? hopCount,
    List<String>? traversedPath,
  }) =>
      MeshPacket(
        id: id,
        sourceId: sourceId,
        destinationId: destinationId,
        hopCount: hopCount ?? this.hopCount,
        maxHopCount: maxHopCount,
        ttlSeconds: ttlSeconds,
        createdAt: createdAt,
        priority: priority,
        packetType: packetType,
        encryptedPayload: encryptedPayload,
        nonce: nonce,
        mac: mac,
        traversedPath: traversedPath ?? this.traversedPath,
      );

  @override
  List<Object?> get props => [id, sourceId, destinationId, hopCount];
}
