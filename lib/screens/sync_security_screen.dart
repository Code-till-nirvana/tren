import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../services/auth_service.dart';
import '../services/crypto_service.dart';
import '../services/sync_service.dart';
import '../state/fit_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/tren_tokens.dart';
import '../widgets/ui_kit.dart';
import 'auth_screen.dart';

class SyncSecurityScreen extends StatefulWidget {
  const SyncSecurityScreen({super.key});

  @override
  State<SyncSecurityScreen> createState() => _SyncSecurityScreenState();
}

class _SyncSecurityScreenState extends State<SyncSecurityScreen> {
  final _passphraseCtrl = TextEditingController();
  final _restoreCtrl = TextEditingController();
  String? _generatedCode;
  String? _feedback;
  bool _busy = false;
  bool _restoreByCode = true;

  @override
  void dispose() {
    _passphraseCtrl.dispose();
    _restoreCtrl.dispose();
    super.dispose();
  }

  Future<void> _setupRecovery() async {
    final pass = _passphraseCtrl.text.trim();
    if (pass.length < 8) {
      setState(() => _feedback = 'Enter a recovery passphrase of at least 8 characters.');
      return;
    }
    setState(() {
      _busy = true;
      _feedback = null;
    });
    try {
      final result = await CryptoService.instance.createRecoveryBundle(passphrase: pass);
      if (AuthService.instance.isSignedIn) {
        await SyncService.instance.uploadRecoveryMetadata(result.bundle);
      }
      if (!mounted) return;
      setState(() {
        _generatedCode = result.recoveryCode;
        _feedback = AuthService.instance.isSignedIn
            ? 'Argon2id recovery key wrapped and synced to your private vault.'
            : 'Recovery bundle created locally. Save your code safely.';
      });
    } catch (e) {
      if (mounted) setState(() => _feedback = 'Recovery setup failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreKey() async {
    final secret = _restoreCtrl.text.trim();
    if (secret.isEmpty) {
      setState(() => _feedback = 'Enter your recovery code or passphrase first.');
      return;
    }
    setState(() {
      _busy = true;
      _feedback = null;
    });
    try {
      final bundle = await SyncService.instance.fetchRecoveryMetadata() ??
          await CryptoService.instance.loadLocalRecoveryBundle();
      if (bundle == null) {
        setState(() => _feedback = 'No recovery bundle found locally or on server.');
        return;
      }
      await CryptoService.instance.restoreFromRecoveryBundle(
        bundle: bundle,
        secret: secret,
        useRecoveryCode: _restoreByCode,
      );
      if (mounted) {
        setState(() => _feedback = 'Encryption key unlocked (Fingerprint: ${CryptoService.instance.keyFingerprint}).');
      }
    } catch (_) {
      if (mounted) setState(() => _feedback = 'Incorrect passphrase or recovery code.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runSync() async {
    setState(() => _busy = true);
    final res = await SyncService.instance.syncNow();
    if (mounted) {
      setState(() {
        _busy = false;
        _feedback = res.message;
      });
    }
  }

  Future<void> _uploadEncryptedBackup() async {
    setState(() => _busy = true);
    try {
      final path = await SyncService.instance.uploadEncryptedFullBackup();
      if (mounted) {
        setState(() {
          _feedback = path == null
              ? 'Sign in and unlock your key to upload an encrypted cloud backup.'
              : 'Uploaded encrypted archive to private Storage.';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _feedback = 'Backup upload failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreCloudBackup() async {
    setState(() => _busy = true);
    try {
      final ok = await SyncService.instance.restoreLatestEncryptedBackup();
      if (mounted) {
        setState(() {
          _feedback = ok ? 'Restored latest encrypted backup.' : 'No encrypted backup found or key mismatch.';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _feedback = 'Restore failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final gc = ctx.gc;
        return AlertDialog(
          backgroundColor: gc.bgRaised,
          title: Text('Delete Cloud Account?', style: AppTheme.d(17, weight: FontWeight.w800, color: gc.text)),
          content: Text(
            'This permanently removes your cloud auth user, encrypted sync rows, and private storage photos. Local workouts stay on this phone unless wiped separately.',
            style: AppTheme.f(13.5, color: gc.textSecondary, height: 1.4),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Delete Account', style: TextStyle(color: gc.danger, fontWeight: FontWeight.w700)),
            ),
          ],
        );
      },
    );
    if (confirm != true) return;
    setState(() => _busy = true);
    final ok = await AuthService.instance.deleteAccount(wipeLocalData: false);
    if (mounted) {
      setState(() {
        _busy = false;
        _feedback = ok
            ? 'Cloud account deleted. Local offline workouts kept safe.'
            : (AuthService.instance.lastError ?? 'Account deletion failed.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return AnimatedBuilder(
      animation: Listenable.merge([AuthService.instance, SyncService.instance]),
      builder: (context, _) {
        final auth = AuthService.instance;
        final sync = SyncService.instance;
        final crypto = CryptoService.instance;

        return SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ScreenHeader(
                  title: 'Cloud & Encryption',
                  onBack: () => fit.popRoute(fallback: 'settings'),
                  subtitle: auth.isSignedIn ? (auth.email ?? 'Signed in') : 'Guest Mode · Local-First',
                ),
                const SizedBox(height: 18),
                SoftCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: auth.isSignedIn ? gc.accentSoft : gc.bgRaised2,
                            borderRadius: BorderRadius.circular(TrenRadius.sm),
                            border: Border.all(
                              color: auth.isSignedIn ? gc.accent.withValues(alpha: 0.4) : gc.border,
                            ),
                          ),
                          child: Icon(
                            auth.isSignedIn ? PhosphorIconsFill.cloudCheck : PhosphorIconsBold.shieldCheck,
                            size: 19,
                            color: auth.isSignedIn ? gc.accent : gc.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                auth.isSignedIn ? auth.displayName : 'Guest Mode (Offline-First)',
                                style: AppTheme.d(15.5, weight: FontWeight.w800, color: gc.text),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                auth.isSignedIn
                                    ? 'Provider: ${auth.authProvider} · ${auth.isEmailVerified ? 'Verified' : 'Pending Verification'}'
                                    : 'Zero data uploaded until you sign in',
                                style: AppTheme.f(12, color: gc.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        _chip(gc, 'AES-256-GCM', crypto.isUnlocked ? (crypto.keyFingerprint ?? 'UNLOCKED') : 'LOCKED'),
                        _chip(gc, 'QUEUE', '${sync.pendingCount} PENDING'),
                        _chip(gc, 'DEVICE', sync.deviceId.isEmpty ? 'LOCAL' : sync.deviceId.substring(0, 8)),
                      ]),
                      const SizedBox(height: 14),
                      if (!auth.isSignedIn)
                        PrimaryButton(
                          label: 'Sign In / Connect Supabase Account',
                          onTap: () => showAuthSheet(context),
                        )
                      else
                        Row(children: [
                          Expanded(
                            child: PrimaryButton(
                              label: _busy ? 'Syncing...' : 'Sync Now',
                              onTap: _busy ? null : _runSync,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GhostButton(
                              label: 'Sign Out',
                              icon: PhosphorIconsRegular.signOut,
                              onTap: () {
                                if (!_busy) auth.signOut();
                              },
                            ),
                          ),
                        ]),
                    ],
                  ),
                ),
                if (_feedback != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: gc.bgRaised2,
                      borderRadius: BorderRadius.circular(TrenRadius.sm),
                      border: Border.all(color: gc.accent.withValues(alpha: 0.35)),
                    ),
                    child: Text(_feedback!, style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.text)),
                  ),
                ],
                const SizedBox(height: 22),
                const SectionLabel('RECOVERY & KEY WRAP (ARGON2ID)'),
                SoftCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Protect your client-side Data Encryption Key with an Argon2id passphrase and offline recovery code.',
                        style: AppTheme.f(12.5, color: gc.textSecondary, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      _field(gc, _passphraseCtrl, 'Recovery passphrase (min 8 chars)', obscure: true),
                      const SizedBox(height: 10),
                      GhostButton(
                        label: 'Generate Argon2id Recovery Key',
                        icon: PhosphorIconsRegular.key,
                        onTap: () {
                          if (!_busy) _setupRecovery();
                        },
                      ),
                      if (_generatedCode != null) ...[
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: _generatedCode!));
                            setState(() => _feedback = 'Recovery code copied to clipboard.');
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: gc.accentSoft,
                              borderRadius: BorderRadius.circular(TrenRadius.sm),
                              border: Border.all(color: gc.accent.withValues(alpha: 0.4)),
                            ),
                            child: Row(children: [
                              Expanded(
                                child: Text(
                                  _generatedCode!,
                                  style: AppTheme.mono(13, weight: FontWeight.w700, color: gc.accent),
                                ),
                              ),
                              Icon(PhosphorIconsRegular.copy, size: 16, color: gc.accent),
                            ]),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SegToggle([
                        SegOption('Recovery Code', _restoreByCode, () => setState(() => _restoreByCode = true)),
                        SegOption('Passphrase', !_restoreByCode, () => setState(() => _restoreByCode = false)),
                      ]),
                      const SizedBox(height: 10),
                      _field(
                        gc,
                        _restoreCtrl,
                        _restoreByCode ? 'TREN-XXXX-XXXX-...' : 'Enter passphrase',
                        obscure: !_restoreByCode,
                      ),
                      const SizedBox(height: 10),
                      GhostButton(
                        label: 'Unlock Key from Recovery',
                        icon: PhosphorIconsRegular.lockOpen,
                        onTap: () {
                          if (!_busy) _restoreKey();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const SectionLabel('ENCRYPTED STORAGE BACKUPS'),
                SoftCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GhostButton(
                        label: 'Queue Local Encrypted Snapshot',
                        icon: PhosphorIconsRegular.queue,
                        onTap: () async {
                          if (_busy) return;
                          final n = await SyncService.instance.queueLocalDeltaFromFit();
                          if (mounted) {
                            setState(() => _feedback = 'Queued $n encrypted entities in offline store.');
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      GhostButton(
                        label: 'Upload Encrypted .trenbak to Cloud',
                        icon: PhosphorIconsRegular.cloudArrowUp,
                        onTap: () {
                          if (!_busy) _uploadEncryptedBackup();
                        },
                      ),
                      const SizedBox(height: 8),
                      GhostButton(
                        label: 'Restore Latest Encrypted Cloud Backup',
                        icon: PhosphorIconsRegular.cloudArrowDown,
                        onTap: () {
                          if (!_busy) _restoreCloudBackup();
                        },
                      ),
                      if (auth.isSignedIn) ...[
                        const SizedBox(height: 12),
                        Pressable(
                          onTap: _busy ? null : _confirmDeleteAccount,
                          child: Container(
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: gc.danger.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(TrenRadius.sm),
                              border: Border.all(color: gc.danger.withValues(alpha: 0.4)),
                            ),
                            child: Text(
                              'Delete Cloud Account & Storage',
                              style: AppTheme.f(13, weight: FontWeight.w700, color: gc.danger),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _chip(GymColors gc, String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: gc.bgRaised2,
          borderRadius: BorderRadius.circular(TrenRadius.xs),
          border: Border.all(color: gc.border),
        ),
        child: Text(
          '$label · $value',
          style: AppTheme.mono(11, weight: FontWeight.w700, color: gc.textSecondary),
        ),
      );

  Widget _field(GymColors gc, TextEditingController c, String hint, {bool obscure = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        decoration: BoxDecoration(
          color: gc.bgRaised2,
          borderRadius: BorderRadius.circular(TrenRadius.sm),
          border: Border.all(color: gc.border),
        ),
        child: TextField(
          controller: c,
          obscureText: obscure,
          style: AppTheme.f(13.5, weight: FontWeight.w600, color: gc.text),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: hint,
            hintStyle: AppTheme.f(13, color: gc.textTertiary),
          ),
        ),
      );
}
