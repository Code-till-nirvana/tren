import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Interface for persisting sensitive key material so tests can supply an
/// isolated in-memory vault instead of Android Keystore.
abstract class SecureKeyVault {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyVault implements SecureKeyVault {
  FlutterSecureKeyVault([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class InMemoryKeyVault implements SecureKeyVault {
  final Map<String, String> _map = <String, String>{};

  @override
  Future<String?> read(String key) async => _map[key];

  @override
  Future<void> write(String key, String value) async => _map[key] = value;

  @override
  Future<void> delete(String key) async => _map.remove(key);
}

/// Encrypted AES-256-GCM envelope serialized cleanly for JSON / Postgres / Storage.
class EncryptedEnvelope {
  const EncryptedEnvelope({
    required this.ciphertextB64,
    required this.nonceB64,
    this.keyVersion = 1,
  });

  final String ciphertextB64;
  final String nonceB64;
  final int keyVersion;

  factory EncryptedEnvelope.fromJson(Map<String, dynamic> json) => EncryptedEnvelope(
        ciphertextB64: json['ciphertext'] as String? ?? '',
        nonceB64: json['nonce'] as String? ?? '',
        keyVersion: (json['keyVersion'] as num?)?.toInt() ?? 1,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'ciphertext': ciphertextB64,
        'nonce': nonceB64,
        'keyVersion': keyVersion,
      };
}

/// Zero-knowledge recovery bundle stored in `recovery_key_metadata`.
class RecoveryBundle {
  const RecoveryBundle({
    required this.kdfAlgorithm,
    required this.kdfSaltB64,
    required this.kdfMemoryKib,
    required this.kdfIterations,
    required this.kdfParallelism,
    required this.wrappedMasterKeyB64,
    required this.wrapNonceB64,
    required this.recoveryWrappedMasterKeyB64,
    required this.recoveryWrapNonceB64,
    required this.keyFingerprint,
    this.version = 1,
  });

  final String kdfAlgorithm;
  final String kdfSaltB64;
  final int kdfMemoryKib;
  final int kdfIterations;
  final int kdfParallelism;
  final String wrappedMasterKeyB64;
  final String wrapNonceB64;
  final String recoveryWrappedMasterKeyB64;
  final String recoveryWrapNonceB64;
  final String keyFingerprint;
  final int version;

  factory RecoveryBundle.fromSupabaseRow(Map<String, dynamic> row) => RecoveryBundle(
        kdfAlgorithm: row['kdf_algorithm'] as String? ?? 'argon2id',
        kdfSaltB64: row['kdf_salt'] as String,
        kdfMemoryKib: (row['kdf_memory_kib'] as num?)?.toInt() ?? 65536,
        kdfIterations: (row['kdf_iterations'] as num?)?.toInt() ?? 3,
        kdfParallelism: (row['kdf_parallelism'] as num?)?.toInt() ?? 1,
        wrappedMasterKeyB64: row['wrapped_master_key'] as String,
        wrapNonceB64: row['wrap_nonce'] as String,
        recoveryWrappedMasterKeyB64: row['recovery_wrapped_master_key'] as String,
        recoveryWrapNonceB64: row['recovery_wrap_nonce'] as String,
        keyFingerprint: row['key_fingerprint'] as String,
        version: (row['version'] as num?)?.toInt() ?? 1,
      );

  Map<String, dynamic> toSupabaseRow(String userId) => <String, dynamic>{
        'user_id': userId,
        'kdf_algorithm': kdfAlgorithm,
        'kdf_salt': kdfSaltB64,
        'kdf_memory_kib': kdfMemoryKib,
        'kdf_iterations': kdfIterations,
        'kdf_parallelism': kdfParallelism,
        'wrapped_master_key': wrappedMasterKeyB64,
        'wrap_nonce': wrapNonceB64,
        'recovery_wrapped_master_key': recoveryWrappedMasterKeyB64,
        'recovery_wrap_nonce': recoveryWrapNonceB64,
        'key_fingerprint': keyFingerprint,
        'version': version,
      };
}

/// Client-side AES-256-GCM encryption + Argon2id key derivation & recovery.
///
/// Personal fitness data is encrypted before sync or cloud backup upload.
class CryptoService {
  CryptoService({
    SecureKeyVault? vault,
    this.kdfMemoryKib = 32768,
    this.kdfIterations = 2,
    this.kdfParallelism = 1,
  }) : _vault = vault ?? FlutterSecureKeyVault();

  static final CryptoService instance = CryptoService();

  static const _dekStorageKey = 'tren_dek_v1';
  static const _fingerprintStorageKey = 'tren_dek_fp_v1';
  static const _recoveryBundleStorageKey = 'tren_recovery_bundle_v1';

  final SecureKeyVault _vault;
  final int kdfMemoryKib;
  final int kdfIterations;
  final int kdfParallelism;

  final AesGcm _aesGcm = AesGcm.with256bits();
  final Sha256 _sha256 = Sha256();
  final math.Random _secureRandom = math.Random.secure();

  SecretKey? _dek;
  String? _fingerprint;

  bool get isUnlocked => _dek != null;
  String? get keyFingerprint => _fingerprint;

  /// Loads an existing Data Encryption Key from Android Keystore / SecureStorage,
  /// or generates a fresh 256-bit DEK on first run.
  Future<void> ensureInitialized() async {
    if (_dek != null) return;
    final stored = await _vault.read(_dekStorageKey);
    if (stored != null && stored.isNotEmpty) {
      final raw = base64Decode(stored);
      if (raw.length == 32) {
        _dek = SecretKey(raw);
        _fingerprint = await _vault.read(_fingerprintStorageKey) ?? await _computeFingerprint(raw);
        return;
      }
    }
    await generateAndStoreNewKey();
  }

  /// Generates a fresh 256-bit random DEK and saves it to secure hardware-backed storage.
  Future<String> generateAndStoreNewKey() async {
    final key = await _aesGcm.newSecretKey();
    final bytes = await key.extractBytes();
    final fp = await _computeFingerprint(bytes);
    await _vault.write(_dekStorageKey, base64Encode(bytes));
    await _vault.write(_fingerprintStorageKey, fp);
    _dek = SecretKey(bytes);
    _fingerprint = fp;
    return fp;
  }

  /// Generates a human-enterable recovery code formatted as `TREN-XXXX-XXXX-XXXX-XXXX-XXXX`.
  String generateRecoveryCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final groups = List<String>.generate(5, (_) {
      final chars = List<String>.generate(
        4,
        (_) => alphabet[_secureRandom.nextInt(alphabet.length)],
      );
      return chars.join();
    });
    return 'TREN-${groups.join('-')}';
  }

  Future<Uint8List> _randomBytes(int length) async =>
      Uint8List.fromList(List<int>.generate(length, (_) => _secureRandom.nextInt(256)));

  Future<String> _computeFingerprint(List<int> dekBytes) async {
    final digest = await _sha256.hash(dekBytes);
    final hex = digest.bytes.take(6).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return hex.toUpperCase();
  }

  Future<SecretKey> _deriveKeyFromSecret({
    required String secret,
    required List<int> salt,
    required int memoryKib,
    required int iterations,
    required int parallelism,
  }) async {
    final kdf = Argon2id(
      parallelism: parallelism,
      memory: memoryKib,
      iterations: iterations,
      hashLength: 32,
    );
    return kdf.deriveKeyFromPassword(password: secret, nonce: salt);
  }

  /// Wraps the active 256-bit DEK twice:
  /// 1) With an Argon2id-derived key from the user's [passphrase]
  /// 2) With an Argon2id-derived key from the generated/provided [recoveryCode]
  /// Returns both the [RecoveryBundle] and the formatted [recoveryCode].
  Future<({RecoveryBundle bundle, String recoveryCode})> createRecoveryBundle({
    required String passphrase,
    String? recoveryCode,
  }) async {
    if (passphrase.trim().length < 8) {
      throw ArgumentError('Passphrase must be at least 8 characters');
    }
    await ensureInitialized();
    final dekBytes = await _dek!.extractBytes();
    final salt = await _randomBytes(16);
    final code = (recoveryCode ?? generateRecoveryCode()).trim().toUpperCase();

    final passKey = await _deriveKeyFromSecret(
      secret: passphrase,
      salt: salt,
      memoryKib: kdfMemoryKib,
      iterations: kdfIterations,
      parallelism: kdfParallelism,
    );
    final passWrapped = await _aesGcm.encrypt(dekBytes, secretKey: passKey);
    final passCombined = <int>[...passWrapped.cipherText, ...passWrapped.mac.bytes];

    final recKey = await _deriveKeyFromSecret(
      secret: code,
      salt: salt,
      memoryKib: kdfMemoryKib,
      iterations: kdfIterations,
      parallelism: kdfParallelism,
    );
    final recWrapped = await _aesGcm.encrypt(dekBytes, secretKey: recKey);
    final recCombined = <int>[...recWrapped.cipherText, ...recWrapped.mac.bytes];

    final fp = _fingerprint ?? await _computeFingerprint(dekBytes);
    final bundle = RecoveryBundle(
      kdfAlgorithm: 'argon2id',
      kdfSaltB64: base64Encode(salt),
      kdfMemoryKib: kdfMemoryKib,
      kdfIterations: kdfIterations,
      kdfParallelism: kdfParallelism,
      wrappedMasterKeyB64: base64Encode(passCombined),
      wrapNonceB64: base64Encode(passWrapped.nonce),
      recoveryWrappedMasterKeyB64: base64Encode(recCombined),
      recoveryWrapNonceB64: base64Encode(recWrapped.nonce),
      keyFingerprint: fp,
    );

    await _vault.write(_recoveryBundleStorageKey, jsonEncode(bundle.toSupabaseRow('local')));
    return (bundle: bundle, recoveryCode: code);
  }

  Future<RecoveryBundle?> loadLocalRecoveryBundle() async {
    final raw = await _vault.read(_recoveryBundleStorageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      return RecoveryBundle.fromSupabaseRow(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  /// Unwraps and activates a 256-bit DEK from a [RecoveryBundle] using either
  /// the user's passphrase (`useRecoveryCode: false`) or recovery key (`true`).
  Future<void> restoreFromRecoveryBundle({
    required RecoveryBundle bundle,
    required String secret,
    bool useRecoveryCode = false,
  }) async {
    final salt = base64Decode(bundle.kdfSaltB64);
    final normalizedSecret = useRecoveryCode ? secret.trim().toUpperCase() : secret;
    final wrappingKey = await _deriveKeyFromSecret(
      secret: normalizedSecret,
      salt: salt,
      memoryKib: bundle.kdfMemoryKib,
      iterations: bundle.kdfIterations,
      parallelism: bundle.kdfParallelism,
    );

    final combined = base64Decode(
      useRecoveryCode ? bundle.recoveryWrappedMasterKeyB64 : bundle.wrappedMasterKeyB64,
    );
    final nonce = base64Decode(
      useRecoveryCode ? bundle.recoveryWrapNonceB64 : bundle.wrapNonceB64,
    );
    if (combined.length <= 16) {
      throw const FormatException('Corrupt wrapped key payload');
    }

    final cipherText = combined.sublist(0, combined.length - 16);
    final macBytes = combined.sublist(combined.length - 16);
    final box = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));

    final restoredBytes = await _aesGcm.decrypt(box, secretKey: wrappingKey);
    if (restoredBytes.length != 32) {
      throw const FormatException('Invalid DEK length after unwrap');
    }

    final fp = await _computeFingerprint(restoredBytes);
    await _vault.write(_dekStorageKey, base64Encode(restoredBytes));
    await _vault.write(_fingerprintStorageKey, fp);
    _dek = SecretKey(restoredBytes);
    _fingerprint = fp;
  }

  /// Encrypts an arbitrary byte array using AES-256-GCM.
  /// Binary format when combined: `[1-byte version=1][12-byte nonce][ciphertext][16-byte GCM tag]`.
  Future<Uint8List> encryptBytes(Uint8List plaintext) async {
    await ensureInitialized();
    final box = await _aesGcm.encrypt(plaintext, secretKey: _dek!);
    final out = BytesBuilder(copy: false)
      ..addByte(1)
      ..add(box.nonce)
      ..add(box.cipherText)
      ..add(box.mac.bytes);
    return out.toBytes();
  }

  /// Decrypts bytes produced by [encryptBytes] and verifies the AES-GCM tag.
  Future<Uint8List> decryptBytes(Uint8List payload) async {
    await ensureInitialized();
    if (payload.length < 1 + 12 + 16 || payload[0] != 1) {
      throw const FormatException('Invalid encrypted binary header');
    }
    final nonce = payload.sublist(1, 13);
    final cipherText = payload.sublist(13, payload.length - 16);
    final macBytes = payload.sublist(payload.length - 16);
    final box = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));
    final plain = await _aesGcm.decrypt(box, secretKey: _dek!);
    return Uint8List.fromList(plain);
  }

  /// Encrypts a JSON map into a compact [EncryptedEnvelope] (ciphertext+mac, nonce).
  Future<EncryptedEnvelope> encryptJson(Map<String, dynamic> data) async {
    await ensureInitialized();
    final encoded = utf8.encode(jsonEncode(data));
    final box = await _aesGcm.encrypt(encoded, secretKey: _dek!);
    final combined = <int>[...box.cipherText, ...box.mac.bytes];
    return EncryptedEnvelope(
      ciphertextB64: base64Encode(combined),
      nonceB64: base64Encode(box.nonce),
    );
  }

  /// Decrypts an [EncryptedEnvelope] and validates the AES-256-GCM authentication tag.
  Future<Map<String, dynamic>> decryptJson(EncryptedEnvelope envelope) async {
    await ensureInitialized();
    final combined = base64Decode(envelope.ciphertextB64);
    final nonce = base64Decode(envelope.nonceB64);
    if (combined.length < 16) {
      throw const FormatException('Encrypted payload shorter than GCM tag');
    }
    final cipherText = combined.sublist(0, combined.length - 16);
    final macBytes = combined.sublist(combined.length - 16);
    final box = SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));
    final plain = await _aesGcm.decrypt(box, secretKey: _dek!);
    return jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
  }

  /// Wipes local key material from memory and secure storage (e.g., on explicit account delete).
  Future<void> clearKeys() async {
    _dek = null;
    _fingerprint = null;
    await _vault.delete(_dekStorageKey);
    await _vault.delete(_fingerprintStorageKey);
    await _vault.delete(_recoveryBundleStorageKey);
  }
}
