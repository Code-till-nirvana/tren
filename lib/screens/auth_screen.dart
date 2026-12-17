import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../services/auth_service.dart';
import '../services/sync_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/tren_tokens.dart';
import '../widgets/glass.dart';
import '../widgets/tren_brand_mark.dart';
import '../widgets/ui_kit.dart';

Future<void> showAuthSheet(BuildContext context) {
  return showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AuthSheetBody(),
  );
}

class _AuthSheetBody extends StatefulWidget {
  const _AuthSheetBody();

  @override
  State<_AuthSheetBody> createState() => _AuthSheetBodyState();
}

class _AuthSheetBodyState extends State<_AuthSheetBody> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _signUp = false;
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    HapticFeedback.selectionClick();
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid email address.')),
      );
      return;
    }
    if (pass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must be at least 6 characters.')),
      );
      return;
    }

    final ok = _signUp
        ? await AuthService.instance.signUpWithEmail(email, pass, fullName: _nameCtrl.text)
        : await AuthService.instance.signInWithEmail(email, pass);

    if (!mounted) return;
    if (ok && AuthService.instance.isSignedIn) {
      SyncService.instance.subscribeRealtime();
      await SyncService.instance.syncNow();
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _googleSignIn() async {
    HapticFeedback.selectionClick();
    final ok = await AuthService.instance.signInWithGoogle();
    if (!mounted) return;
    if (ok && AuthService.instance.isSignedIn) {
      SyncService.instance.subscribeRealtime();
      await SyncService.instance.syncNow();
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _guestMode() async {
    HapticFeedback.selectionClick();
    await AuthService.instance.continueAsGuest();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final gc = context.gc;
    return AnimatedBuilder(
      animation: AuthService.instance,
      builder: (context, _) {
        final auth = AuthService.instance;
        final configured = auth.isCloudConfigured;
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            decoration: sheetDecoration(gc),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SheetHandle(),
                  const SizedBox(height: 16),
                  Row(children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: gc.accentSoft,
                        borderRadius: BorderRadius.circular(TrenRadius.sm),
                        border: Border.all(color: gc.accent.withValues(alpha: 0.35)),
                      ),
                      child: const Center(child: TrenBrandMark(size: 24)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _signUp ? 'CREATE TREN ACCOUNT' : 'TREN CLOUD SYNC',
                            style: AppTheme.d(17, weight: FontWeight.w800, color: gc.text, letterSpacing: 0.8),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'End-to-end AES-256-GCM encrypted backup & sync',
                            style: AppTheme.f(12, weight: FontWeight.w500, color: gc.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  if (!configured)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: gc.bgRaised2,
                        borderRadius: BorderRadius.circular(TrenRadius.sm),
                        border: Border.all(color: gc.border),
                      ),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(PhosphorIconsBold.shieldCheck, size: 18, color: gc.accent),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Local-First Guest Mode active. Cloud endpoints connect automatically once SUPABASE_URL and SUPABASE_ANON_KEY are supplied at build time.',
                            style: AppTheme.f(12.5, weight: FontWeight.w500, color: gc.textSecondary, height: 1.4),
                          ),
                        ),
                      ]),
                    ),
                  SegToggle([
                    SegOption('Sign In', !_signUp, () => setState(() => _signUp = false)),
                    SegOption('Create Account', _signUp, () => setState(() => _signUp = true)),
                  ]),
                  const SizedBox(height: 14),
                  if (_signUp) ...[
                    _inputField(gc, controller: _nameCtrl, label: 'Display Name', icon: PhosphorIconsRegular.user),
                    const SizedBox(height: 10),
                  ],
                  _inputField(
                    gc,
                    controller: _emailCtrl,
                    label: 'Email',
                    icon: PhosphorIconsRegular.envelopeSimple,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 10),
                  _inputField(
                    gc,
                    controller: _passCtrl,
                    label: 'Password',
                    icon: PhosphorIconsRegular.lockKey,
                    obscure: _obscure,
                    trailing: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure ? PhosphorIconsRegular.eye : PhosphorIconsRegular.eyeSlash,
                        size: 18,
                        color: gc.textSecondary,
                      ),
                    ),
                  ),
                  if (auth.lastError != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: gc.danger.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(TrenRadius.xs),
                        border: Border.all(color: gc.danger.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        auth.lastError!,
                        style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.danger),
                      ),
                    ),
                  ],
                  if (auth.statusMessage != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: gc.sageSoft,
                        borderRadius: BorderRadius.circular(TrenRadius.xs),
                        border: Border.all(color: gc.sage.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        auth.statusMessage!,
                        style: AppTheme.f(12.5, weight: FontWeight.w600, color: gc.sage),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: auth.busy
                        ? 'Working...'
                        : (_signUp ? 'Create Account & Verify Email' : 'Sign In'),
                    onTap: auth.busy ? null : _submitEmail,
                  ),
                  if (!_signUp && _emailCtrl.text.trim().contains('@'))
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: auth.busy ? null : () => auth.sendPasswordReset(_emailCtrl.text),
                        child: Text(
                          'Reset password',
                          style: AppTheme.f(12, weight: FontWeight.w600, color: gc.textSecondary),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  GhostButton(
                    label: 'Continue with Google',
                    icon: PhosphorIconsBold.googleLogo,
                    onTap: () {
                      if (!auth.busy) _googleSignIn();
                    },
                  ),
                  const SizedBox(height: 8),
                  GhostButton(
                    label: 'Continue in Guest Mode (Offline Only)',
                    icon: PhosphorIconsRegular.userCheck,
                    onTap: () {
                      if (!auth.busy) _guestMode();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _inputField(
    GymColors gc, {
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool obscure = false,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: gc.bgRaised2,
        borderRadius: BorderRadius.circular(TrenRadius.sm),
        border: Border.all(color: gc.border),
      ),
      child: Row(children: [
        Icon(icon, size: 18, color: gc.textTertiary),
        const SizedBox(width: 10),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            obscureText: obscure,
            style: AppTheme.f(14.5, weight: FontWeight.w600, color: gc.text),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: label,
              hintStyle: AppTheme.f(14, weight: FontWeight.w500, color: gc.textTertiary),
            ),
          ),
        ),
        if (trailing != null) trailing,
      ]),
    );
  }
}
