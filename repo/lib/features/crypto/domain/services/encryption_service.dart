import 'dart:typed_data';
import '../entities/encrypted_payload.dart';
import '../entities/identity.dart';

/// Uçtan uca şifreleme abstract API'si.
/// Implementasyon: X25519 (key exchange) + ChaCha20-Poly1305 (symmetric).
abstract class EncryptionService {
  /// Cihazın kalıcı kimliğini al ya da ilk açılışta oluştur.
  Future<Identity> getOrCreateIdentity();

  /// Bizim public key (raw 32 byte).
  Future<Uint8List> ourPublicKey();

  /// Bir mesajı alıcının public key'i ile şifrele.
  Future<EncryptedPayload> encrypt({
    required Uint8List plaintext,
    required Uint8List recipientPublicKey,
    required String packetId,
  });

  /// Şifreyi çöz. MAC doğrulanır; başarısızlıkta exception.
  Future<Uint8List> decrypt({
    required Uint8List ciphertext,
    required Uint8List nonce,
    required Uint8List mac,
    required Uint8List senderPublicKey,
  });

  /// Public key → 8 byte hex fingerprint
  String fingerprint(Uint8List publicKey);
}
