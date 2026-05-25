import 'dart:typed_data';

class EncryptedPayload {
  const EncryptedPayload({
    required this.ciphertext,
    required this.nonce,
    required this.mac,
  });

  final Uint8List ciphertext;
  final Uint8List nonce; // 12 byte
  final Uint8List mac; // 16 byte (Poly1305 tag)
}
