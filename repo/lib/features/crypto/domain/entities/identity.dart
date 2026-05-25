import 'dart:typed_data';
import 'package:equatable/equatable.dart';
import '../../../../core/utils/hex.dart';

class Identity extends Equatable {
  const Identity({
    required this.publicKey,
    required this.fingerprint,
    required this.createdAt,
    this.nickname,
    this.rotatedAt,
  });

  /// 32 byte X25519 public key.
  final Uint8List publicKey;

  /// SHA-256(publicKey) ilk 8 byte hex (16 char). Kullanıcı görür.
  final String fingerprint;
  final String? nickname;
  final DateTime createdAt;
  final DateTime? rotatedAt;

  Map<String, dynamic> toJson() => {
        'publicKey': HexCodec.encode(publicKey),
        'fingerprint': fingerprint,
        'nickname': nickname,
        'createdAt': createdAt.toIso8601String(),
        'rotatedAt': rotatedAt?.toIso8601String(),
      };

  factory Identity.fromJson(Map<String, dynamic> j) => Identity(
        publicKey: HexCodec.decode(j['publicKey'] as String),
        fingerprint: j['fingerprint'] as String,
        nickname: j['nickname'] as String?,
        createdAt: DateTime.parse(j['createdAt'] as String),
        rotatedAt: j['rotatedAt'] == null
            ? null
            : DateTime.parse(j['rotatedAt'] as String),
      );

  @override
  List<Object?> get props => [fingerprint, createdAt];
}
