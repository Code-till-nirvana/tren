import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../l10n/l10n.dart';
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
      setState(() => _feedback = t.cloudNeedPassphrase);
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
            ? t.cloudRecoverySyncedMsg
            : t.cloudRecoveryLocalMsg;
      });
    } catch (e) {
      if (mounted) setState(() => _feedback = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreKey() async {
    final secret = _restoreCtrl.text.trim();
    if (secret.isEmpty) {
      setState(() => _feedback = t.cloudEnterSecretMsg);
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
        setState(() => _feedback = t.cloudNoBundleMsg);
        return;
      }
      await CryptoService.instance.restoreFromRecoveryBundle(
        bundle: bundle,
        secret: secret,
        useRecoveryCode: _restoreByCode,
      );
      if (mounted) {
        setState(() => _feedback = 'OK · ${CryptoService.instance.keyFingerprint ?? ''}');
      }
    } catch (_) {
      if (mounted) setState(() => _feedback = t.cloudBadSecretMsg);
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
          _feedback = path == null ? t.cloudSignInBackupMsg : t.cloudBackupUploadedMsg;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _feedback = e.toString());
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
          _feedback = ok ? t.cloudBackupRestoredMsg : t.cloudNoBackupMsg;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _feedback = e.toString());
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
          title: Text(t.cloudDeleteAccountTitle, style: AppTheme.d(17, weight: FontWeight.w800, color: gc.text)),
          content: Text(
            t.cloudDeleteAccountBody,
            style: AppTheme.f(13.5, color: gc.textSecondary, height: 1.4),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.cancel)),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t.cloudDeleteAccountBtn, style: TextStyle(color: gc.danger, fontWeight: FontWeight.w700)),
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
        _feedback = ok ? t.cloudDeletedMsg : (AuthService.instance.lastError ?? t.cloudDeleteFailedMsg);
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
                  title: t.cloudAndEncryption,
                  onBack: () => fit.popRoute(fallback: 'settings'),
                  subtitle: auth.isSignedIn ? (auth.email ?? t.cloudSignInTab) : t.cloudGuestSubtitle,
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
                                auth.isSignedIn ? auth.displayName : t.cloudGuestCardTitle,
                                style: AppTheme.d(15.5, weight: FontWeight.w800, color: gc.text),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                auth.isSignedIn
                                    ? t.cloudProviderMeta(auth.authProvider, auth.isEmailVerified)
                                    : t.cloudGuestZeroUpload,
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
                          label: t.cloudConnectBtn,
                          onTap: () => showAuthSheet(context),
                        )
                      else
                        Row(children: [
                          Expanded(
                            child: PrimaryButton(
                              label: _busy ? t.cloudSyncing : t.cloudSyncNow,
                              onTap: _busy ? null : _runSync,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: GhostButton(
                              label: t.cloudSignOut,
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
                SectionLabel(t.cloudRecoverySection),
                SoftCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        t.cloudRecoveryBlurb,
                        style: AppTheme.f(12.5, color: gc.textSecondary, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      _field(gc, _passphraseCtrl, t.cloudPassphraseHint, obscure: true),
                      const SizedBox(height: 10),
                      GhostButton(
                        label: t.cloudGenerateRecoveryBtn,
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
                            setState(() => _feedback = t.cloudCopiedMsg);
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
                        SegOption(t.cloudRecoveryCodeTab, _restoreByCode, () => setState(() => _restoreByCode = true)),
                        SegOption(t.cloudPassphraseTab, !_restoreByCode, () => setState(() => _restoreByCode = false)),
                      ]),
                      const SizedBox(height: 10),
                      _field(
                        gc,
                        _restoreCtrl,
                        _restoreByCode ? 'TREN-XXXX-XXXX-...' : t.cloudCodeHint,
                        obscure: !_restoreByCode,
                      ),
                      const SizedBox(height: 10),
                      GhostButton(
                        label: t.cloudUnlockKeyBtn,
                        icon: PhosphorIconsRegular.lockOpen,
                        onTap: () {
                          if (!_busy) _restoreKey();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SectionLabel(t.cloudStorageSection),
                SoftCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GhostButton(
                        label: t.cloudQueueSnapshotBtn,
                        icon: PhosphorIconsRegular.queue,
                        onTap: () async {
                          if (_busy) return;
                          final n = await SyncService.instance.queueLocalDeltaFromFit();
                          if (mounted) {
                            setState(() => _feedback = t.cloudQueuedCountMsg(n));
                          }
                        },
                      ),
                      const SizedBox(height: 8),
                      GhostButton(
                        label: t.cloudUploadBackupBtn,
                        icon: PhosphorIconsRegular.cloudArrowUp,
                        onTap: () {
                          if (!_busy) _uploadEncryptedBackup();
                        },
                      ),
                      const SizedBox(height: 8),
                      GhostButton(
                        label: t.cloudRestoreBackupBtn,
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
                              t.cloudDeleteCloudBtn,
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
