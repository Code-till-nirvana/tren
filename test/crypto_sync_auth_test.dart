import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tren/screens/sync_security_screen.dart';
import 'package:tren/services/auth_service.dart';
import 'package:tren/services/crypto_service.dart';
import 'package:tren/services/local_store.dart';
import 'package:tren/services/sync_service.dart';
import 'package:tren/state/fit_state.dart';
import 'package:tren/theme/app_colors.dart';
import 'package:tren/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CryptoService AES-256-GCM + Argon2id E2EE', () {
    test('encrypts and decrypts binary payloads and detects ciphertext tampering', () async {
      final vault = InMemoryKeyVault();
      final crypto = CryptoService(
        vault: vault,
        kdfMemoryKib: 1024,
        kdfIterations: 1,
        kdfParallelism: 1,
      );

      final plain = Uint8List.fromList(utf8.encode('TREN secret squat PR: 180kg x 3'));
      final encrypted = await crypto.encryptBytes(plain);

      expect(encrypted.length, greaterThan(plain.length + 16));
      expect(utf8.decode(encrypted, allowMalformed: true), isNot(contains('180kg')));

      final decrypted = await crypto.decryptBytes(encrypted);
      expect(decrypted, equals(plain));

      // Flip a ciphertext bit and ensure AES-GCM rejects it.
      final tampered = Uint8List.fromList(encrypted);
      tampered[tampered.length - 1] ^= 0xFF;
      await expectLater(
        () => crypto.decryptBytes(tampered),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    });

    test('wraps and restores identical DEK via Argon2id passphrase and recovery code', () async {
      final vaultA = InMemoryKeyVault();
      final cryptoA = CryptoService(
        vault: vaultA,
        kdfMemoryKib: 1024,
        kdfIterations: 1,
        kdfParallelism: 1,
      );

      final secretData = {'workout': 'Push A', 'volumeKg': 4250, 'rpe': 8.5};
      final envelope = await cryptoA.encryptJson(secretData);
      final created = await cryptoA.createRecoveryBundle(passphrase: 'HeavySquat#2026');
      final originalFp = cryptoA.keyFingerprint;

      // Fresh device vault restores using recovery code.
      final vaultB = InMemoryKeyVault();
      final cryptoB = CryptoService(
        vault: vaultB,
        kdfMemoryKib: 1024,
        kdfIterations: 1,
        kdfParallelism: 1,
      );
      await cryptoB.restoreFromRecoveryBundle(
        bundle: created.bundle,
        secret: created.recoveryCode,
        useRecoveryCode: true,
      );

      expect(cryptoB.keyFingerprint, equals(originalFp));
      expect(await cryptoB.decryptJson(envelope), equals(secretData));

      // Fresh device vault restores using passphrase.
      final vaultC = InMemoryKeyVault();
      final cryptoC = CryptoService(
        vault: vaultC,
        kdfMemoryKib: 1024,
        kdfIterations: 1,
        kdfParallelism: 1,
      );
      await cryptoC.restoreFromRecoveryBundle(
        bundle: created.bundle,
        secret: 'HeavySquat#2026',
        useRecoveryCode: false,
      );
      expect(await cryptoC.decryptJson(envelope), equals(secretData));

      // Wrong passphrase fails tag authentication.
      await expectLater(
        () => cryptoC.restoreFromRecoveryBundle(
          bundle: created.bundle,
          secret: 'WrongPassphrase',
          useRecoveryCode: false,
        ),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    });
  });

  group('Offline Sync Queue & Guest Mode', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      await Store.instance.init();
      fit.resetAllData();
      fit.onboarded = true;
      await CryptoService.instance.clearKeys();
      await CryptoService.instance.ensureInitialized();
      SyncService.instance.clearOfflineQueue();
    });

    test('queues encrypted deltas offline and reloads across restarts', () async {
      await AuthService.instance.continueAsGuest();
      expect(AuthService.instance.isGuest, isTrue);

      fit.createRoutine('Upper Power');
      final queued = await SyncService.instance.queueLocalDeltaFromFit();
      expect(queued, greaterThan(0));
      expect(SyncService.instance.pendingCount, equals(queued));

      // Ciphertext stored in offline queue must not leak routine name in cleartext.
      final routineItem = SyncService.instance.pendingItems.firstWhere((i) => i.entityType == 'routine');
      expect(routineItem.encryptedPayload, isNot(contains('Upper Power')));

      // Reload from persistent Store and confirm queue survived.
      SyncService.instance.reloadFromStore();
      expect(SyncService.instance.pendingCount, equals(queued));

      // Offline syncNow keeps queue safe in Guest Mode without failing.
      final res = await SyncService.instance.syncNow();
      expect(res.ok, isTrue);
      expect(res.pushed, 0);
      expect(res.pending, equals(queued));
    });

    testWidgets('SyncSecurityScreen renders cleanly in dark theme without overflow', (tester) async {
      await AuthService.instance.continueAsGuest();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            backgroundColor: GymColors.dark.bg,
            body: const SyncSecurityScreen(),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Cloud & Encryption'), findsOneWidget);
      expect(find.text('Guest Mode (Offline-First)'), findsOneWidget);
      expect(find.text('Generate Argon2id Recovery Key'), findsOneWidget);
    });
  });
}
