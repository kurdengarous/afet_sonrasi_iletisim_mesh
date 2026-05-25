import 'dart:typed_data';
import 'package:equatable/equatable.dart';
import '../../../../core/utils/hex.dart';

enum TrustLevel { unknown, known, trusted, blocked }

enum DeviceTransport { ble, nearby, lora }

class Peer extends Equatable {
  const Peer({
    required this.id,
    required this.publicKey,
    required this.firstSeenAt,
    required this.lastSeenAt,
    this.nickname,
    this.contactCount = 0,
    this.trustLevel = TrustLevel.unknown,
    this.commonGroups = const {},
    this.transports = const [DeviceTransport.ble],
    this.lastKnownLatitude,
    this.lastKnownLongitude,
  });

  /// public key fingerprint (8 byte hex = 16 char)
  final String id;
  final Uint8List publicKey;
  final String? nickname;
  final DateTime firstSeenAt;
  final DateTime lastSeenAt;
  final int contactCount;
  final TrustLevel trustLevel;
  final Set<String> commonGroups;
  final List<DeviceTransport> transports;
  final double? lastKnownLatitude;
  final double? lastKnownLongitude;

  Peer copyWith({
    DateTime? lastSeenAt,
    int? contactCount,
    TrustLevel? trustLevel,
    String? nickname,
    List<DeviceTransport>? transports,
  }) =>
      Peer(
        id: id,
        publicKey: publicKey,
        firstSeenAt: firstSeenAt,
        lastSeenAt: lastSeenAt ?? this.lastSeenAt,
        nickname: nickname ?? this.nickname,
        contactCount: contactCount ?? this.contactCount,
        trustLevel: trustLevel ?? this.trustLevel,
        commonGroups: commonGroups,
        transports: transports ?? this.transports,
        lastKnownLatitude: lastKnownLatitude,
        lastKnownLongitude: lastKnownLongitude,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'publicKey': HexCodec.encode(publicKey),
        'nickname': nickname,
        'firstSeenAt': firstSeenAt.toIso8601String(),
        'lastSeenAt': lastSeenAt.toIso8601String(),
        'contactCount': contactCount,
        'trustLevel': trustLevel.name,
        'commonGroups': commonGroups.toList(),
        'transports': transports.map((e) => e.name).toList(),
        'lastKnownLatitude': lastKnownLatitude,
        'lastKnownLongitude': lastKnownLongitude,
      };

  factory Peer.fromJson(Map<String, dynamic> j) => Peer(
        id: j['id'] as String,
        publicKey: HexCodec.decode(j['publicKey'] as String),
        nickname: j['nickname'] as String?,
        firstSeenAt: DateTime.parse(j['firstSeenAt'] as String),
        lastSeenAt: DateTime.parse(j['lastSeenAt'] as String),
        contactCount: j['contactCount'] as int? ?? 0,
        trustLevel: TrustLevel.values.firstWhere(
          (t) => t.name == j['trustLevel'],
          orElse: () => TrustLevel.unknown,
        ),
        commonGroups: ((j['commonGroups'] as List?) ?? const [])
            .cast<String>()
            .toSet(),
        transports: ((j['transports'] as List?) ?? const ['ble'])
            .cast<String>()
            .map((s) =>
                DeviceTransport.values.firstWhere((t) => t.name == s))
            .toList(),
        lastKnownLatitude: (j['lastKnownLatitude'] as num?)?.toDouble(),
        lastKnownLongitude: (j['lastKnownLongitude'] as num?)?.toDouble(),
      );

  @override
  List<Object?> get props => [id, lastSeenAt, trustLevel];
}
