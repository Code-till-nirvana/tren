import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/fit_state.dart';
import 'crypto_service.dart';
import 'local_store.dart';
import 'supabase_config.dart';

enum AuthMode {
  guest,
  signedIn,
}

/// Manages authentication across Google OAuth, Email/Password, and Guest Mode.
///
/// Guest Mode is always supported as a first-class offline mode even when
/// Supabase credentials are not supplied or network connectivity is absent.
class AuthService extends ChangeNotifier {
  AuthService._();

  static final AuthService instance = AuthService._();

  static const _guestKey = 'auth_guest_mode';

  StreamSubscription<AuthState>? _authSub;
  bool _initialized = false;
  bool _googleInitialized = false;

  bool busy = false;
  String? lastError;
  String? statusMessage;

  bool get isCloudConfigured => SupabaseConfig.isConfigured && SupabaseConfig.isReady;

  User? get currentUser => SupabaseConfig.clientOrNull?.auth.currentUser;

  bool get isSignedIn => currentUser != null;

  bool get isGuest {
    if (isSignedIn) return false;
    return Store.instance.note(_guestKey) == '1' || !isCloudConfigured;
  }

  AuthMode get mode => isSignedIn ? AuthMode.signedIn : AuthMode.guest;

  String? get userId => currentUser?.id;

  String? get email => currentUser?.email;

  bool get isEmailVerified => currentUser?.emailConfirmedAt != null;

  String get displayName {
    final user = currentUser;
    if (user == null) {
      return fit.displayName.isEmpty ? 'Athlete' : fit.displayName;
    }
    final meta = user.userMetadata;
    final fromMeta = (meta?['full_name'] ?? meta?['name']) as String?;
    if (fromMeta != null && fromMeta.trim().isNotEmpty) return fromMeta.trim();
    if (user.email != null && user.email!.isNotEmpty) return user.email!.split('@').first;
    return 'TREN Athlete';
  }

  String get authProvider {
    final user = currentUser;
    if (user == null) return 'local';
    final appMeta = user.appMetadata;
    return (appMeta['provider'] as String?) ?? 'email';
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    await CryptoService.instance.ensureInitialized();

    final client = SupabaseConfig.clientOrNull;
    if (client != null) {
      _authSub = client.auth.onAuthStateChange.listen((data) async {
        if (data.session != null) {
          Store.instance.setNote(_guestKey, '0');
          await CryptoService.instance.ensureInitialized();
        }
        notifyListeners();
      });
    }
  }

  Future<void> continueAsGuest() async {
    lastError = null;
    statusMessage = 'Running locally in Guest Mode';
    Store.instance.setNote(_guestKey, '1');
    await CryptoService.instance.ensureInitialized();
    notifyListeners();
  }

  void clearMessages() {
    lastError = null;
    statusMessage = null;
    notifyListeners();
  }

  Future<bool> signInWithEmail(String email, String password) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) {
      lastError = 'Cloud sync is not configured in this build. Use Guest Mode or supply SUPABASE_URL.';
      notifyListeners();
      return false;
    }
    busy = true;
    lastError = null;
    statusMessage = null;
    notifyListeners();

    try {
      final res = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      if (res.user == null) {
        lastError = 'Sign-in did not return an active user.';
        return false;
      }
      await CryptoService.instance.ensureInitialized();
      Store.instance.setNote(_guestKey, '0');
      statusMessage = 'Signed in as ${res.user!.email ?? 'athlete'}';
      return true;
    } on AuthException catch (e) {
      lastError = e.message;
      return false;
    } catch (e) {
      lastError = 'Sign-in failed: $e';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> signUpWithEmail(
    String email,
    String password, {
    String? fullName,
  }) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) {
      lastError = 'Cloud sync is not configured in this build.';
      notifyListeners();
      return false;
    }
    busy = true;
    lastError = null;
    statusMessage = null;
    notifyListeners();

    try {
      final res = await client.auth.signUp(
        email: email.trim(),
        password: password,
        data: <String, dynamic>{
          if (fullName != null && fullName.trim().isNotEmpty) 'full_name': fullName.trim(),
        },
      );
      if (res.user == null) {
        lastError = 'Could not create account.';
        return false;
      }
      await CryptoService.instance.ensureInitialized();
      if (res.session == null) {
        statusMessage = 'Verification email sent to ${email.trim()}. Check your inbox to activate cloud sync.';
      } else {
        Store.instance.setNote(_guestKey, '0');
        statusMessage = 'Account created and signed in.';
      }
      return true;
    } on AuthException catch (e) {
      lastError = e.message;
      return false;
    } catch (e) {
      lastError = 'Registration failed: $e';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> resendVerificationEmail(String email) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return false;
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      await client.auth.resend(type: OtpType.signup, email: email.trim());
      statusMessage = 'Verification link resent to ${email.trim()}.';
      return true;
    } on AuthException catch (e) {
      lastError = e.message;
      return false;
    } catch (e) {
      lastError = 'Failed to resend verification email: $e';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> sendPasswordReset(String email) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return false;
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      await client.auth.resetPasswordForEmail(email.trim());
      statusMessage = 'Password reset link sent to ${email.trim()}.';
      return true;
    } on AuthException catch (e) {
      lastError = e.message;
      return false;
    } catch (e) {
      lastError = 'Failed to send reset link: $e';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithGoogle() async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) {
      lastError = 'Cloud sync is not configured in this build.';
      notifyListeners();
      return false;
    }
    if (!SupabaseConfig.hasGoogleClientId) {
      lastError = 'Google Sign-In requires GOOGLE_WEB_CLIENT_ID passed via --dart-define.';
      notifyListeners();
      return false;
    }

    busy = true;
    lastError = null;
    statusMessage = null;
    notifyListeners();

    try {
      final google = GoogleSignIn.instance;
      if (!_googleInitialized) {
        await google.initialize(serverClientId: SupabaseConfig.googleWebClientId.trim());
        _googleInitialized = true;
      }

      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        lastError = 'Google Sign-In did not return an ID token.';
        return false;
      }

      await client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
      await CryptoService.instance.ensureInitialized();
      Store.instance.setNote(_guestKey, '0');
      statusMessage = 'Signed in with Google (${account.email})';
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        statusMessage = 'Google sign-in cancelled.';
      } else {
        lastError = e.description ?? 'Google sign-in error (${e.code.name})';
      }
      return false;
    } on AuthException catch (e) {
      lastError = e.message;
      return false;
    } catch (e) {
      lastError = 'Google sign-in failed: $e';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Signs out while preserving all local workout history and offline data.
  Future<void> signOut() async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      if (_googleInitialized) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {}
      }
      await SupabaseConfig.clientOrNull?.auth.signOut();
      Store.instance.setNote(_guestKey, '1');
      statusMessage = 'Signed out. Local workouts preserved offline.';
    } catch (e) {
      lastError = 'Sign-out failed: $e';
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Deletes the remote account, encrypted PostgreSQL rows, and private Storage objects
  /// via the verified `delete-account` Edge Function.
  Future<bool> deleteAccount({bool wipeLocalData = false}) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null || currentUser == null) {
      lastError = 'Sign in required before deleting a cloud account.';
      notifyListeners();
      return false;
    }

    busy = true;
    lastError = null;
    notifyListeners();

    try {
      final res = await client.functions.invoke(
        'delete-account',
        body: const <String, dynamic>{'confirmDelete': 'DELETE_TREN_ACCOUNT'},
      );
      if (res.status < 200 || res.status >= 300) {
        lastError = 'Account deletion rejected (${res.status}).';
        return false;
      }

      await CryptoService.instance.clearKeys();
      try {
        await client.auth.signOut();
      } catch (_) {}

      if (wipeLocalData) {
        fit.resetAllData();
      }
      Store.instance.setNote(_guestKey, '1');
      statusMessage = 'Cloud account and encrypted storage deleted.';
      return true;
    } catch (e) {
      lastError = 'Account deletion failed: $e';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
