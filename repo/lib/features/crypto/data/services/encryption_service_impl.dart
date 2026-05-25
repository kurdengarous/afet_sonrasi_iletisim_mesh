import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as sync_crypto;
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/hex.dart';
import '../../domain/entities/encrypted_payload.dart';
import '../../domain/entities/identity.dart';
import '../../domain/services/encryption_service.dart';

/// X25519 anahtar değişimi + ChaCha20-Poly1305 simetrik şifreleme.
///
/// Private key `flutter_secure_storage` (Keystore/Keychain) içinde tutulur.
/// Public key + fingerprint Hive'da public meta olarak saklanabilir.
class EncryptionServiceImpl implements EncryptionService {
  EncryptionServiceImpl({
    FlutterSecureStorage? secureStorage,
    X25519? keyExchange,
    Chacha20? cipher,
  })  : _secure = secureStorage ?? const FlutterSecureStorage(),
        _x25519 = keyExchange ?? X25519(),
        _cipher = cipher ?? Chacha20.poly1305Aead();

  final FlutterSecureStorage _secure;
  final X25519 _x25519;
  final Chacha20 _cipher;

  SimpleKeyPair? _cachedKeyPair;
  Identity? _cachedIdentity;

  @override
  Future<Identity> getOrCreateIdentity() async {
    if (_cachedIdentity != null) return _cachedIdentity!;

    final priv = await _secure.read(key: AppConstants.secureKeyPrivateKey);
    final pub = await _secure.read(key: AppConstants.secureKeyPublicKey);

    if (priv != null && pub != null) {
      final pubBytes = HexCodec.decode(pub);
      _cachedKeyPair = await _x25519.newKeyPairFromSeed(HexCodec.decode(priv));
      final id = Identity(
        publicKey: pubBytes,
        fingerprint: fingerprint(pubBytes),
        createdAt: DateTime.now(),
      );
      _cachedIdentity = id;
      return id;
    }

    // İlk açılış — yeni keypair üret
    final keyPair = await _x25519.newKeyPair();
    _cachedKeyPair = keyPair;
    final pubKey = await keyPair.extractPublicKey();
    final pubBytes = Uint8List.fromList(pubKey.bytes);
    final privBytes = Uint8List.fromList(await keyPair.extractPrivateKeyBytes());

    await _secure.write(
      key: AppConstants.secureKeyPrivateKey,
      value: HexCodec.encode(privBytes),
    );
    await _secure.write(
      key: AppConstants.secureKeyPublicKey,
      value: HexCodec.encode(pubBytes),
    );

    final id = Identity(
      publicKey: pubBytes,
      fingerprint: fingerprint(pubBytes),
      createdAt: DateTime.now(),
    );
    _cachedIdentity = id;
    return id;
  }

  @override
  Future<Uint8List> ourPublicKey() async {
    final id = await getOrCreateIdentity();
    return id.publicKey;
  }

  @override
  Future<EncryptedPayload> encrypt({
    required Uint8List plaintext,
    required Uint8List recipientPublicKey,
    required String packetId,
  }) async {
    try {
      await getOrCreateIdentity();
      final shared = await _x25519.sharedSecretKey(
        keyPair: _cachedKeyPair!,
        remotePublicKey:
            SimplePublicKey(recipientPublicKey, type: KeyPairType.x25519),
      );
      final symmetric = await _deriveSymmetric(shared);
      final nonce = _derivePerMessageNonce(packetId);

      final secretBox = await _cipher.encrypt(
        plaintext,
        secretKey: symmetric,
        nonce: nonce,
      );
      return EncryptedPayload(
        ciphertext: Uint8List.fromList(secretBox.cipherText),
        nonce: Uint8List.fromList(secretBox.nonce),
        mac: Uint8List.fromList(secretBox.mac.bytes),
      );
    } catch (e) {
      throw CryptoFailure('encrypt failed', cause: e);
    }
  }

  @override
  Future<Uint8List> decrypt({
    required Uint8List ciphertext,
    required Uint8List nonce,
    required Uint8List mac,
    required Uint8List senderPublicKey,
  }) async {
    try {
      await getOrCreateIdentity();
      final shared = await _x25519.sharedSecretKey(
        keyPair: _cachedKeyPair!,
        remotePublicKey:
            SimplePublicKey(senderPublicKey, type: KeyPairType.x25519),
      );
      final symmetric = await _deriveSymmetric(shared);
      final box = SecretBox(
        ciphertext,
        nonce: nonce,
        mac: Mac(mac),
      );
      final clear = await _cipher.decrypt(box, secretKey: symmetric);
      return Uint8List.fromList(clear);
    } catch (e) {
      throw CryptoFailure('decrypt failed', cause: e);
    }
  }

  @override
  String fingerprint(Uint8List publicKey) {
    // SHA-256 → ilk 8 byte → hex (16 char)
    final digest = sync_crypto.sha256.convert(publicKey).bytes;
    return HexCodec.encode(Uint8List.fromList(digest.sublist(0, 8)));
  }

  /// HKDF benzeri sade türetme: X25519 paylaşılan sırrı 32 byte ChaCha key'e çevir.
  Future<SecretKey> _deriveSymmetric(SecretKey shared) async {
    final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
    return hkdf.deriveKey(
      secretKey: shared,
      info: utf8.encode('AfetNet/v1/chacha20-poly1305'),
      nonce: utf8.encode('AfetNet/static-salt'),
    );
  }

  /// packetId tabanlı deterministik nonce (12 byte).
  /// Reuse riskini azaltmak için packetId UUID v4 (random).
  List<int> _derivePerMessageNonce(String packetId) {
    final clean = packetId.replaceAll('-', '');
    final bytes = HexCodec.decode(clean.padLeft(24, '0').substring(0, 24));
    return bytes.sublist(0, 12);
  }

}
