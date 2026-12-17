import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Build-time backend configuration supplied via `--dart-define`.
///
/// TREN intentionally ships with zero hardcoded backend secrets so offline
/// local/guest builds run safely out of the box and environments can inject
/// dedicated Supabase project parameters at build/run time.
class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );
  static const String googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');

  static bool _initialized = false;

  /// True when both a Supabase URL and publishable/anon key were supplied.
  static bool get isConfigured => url.trim().isNotEmpty && publishableKey.trim().isNotEmpty;

  /// True when Google OAuth via Web Client ID is configured.
  static bool get hasGoogleClientId => googleWebClientId.trim().isNotEmpty;

  /// True after [tryInitialize] has successfully initialized [Supabase].
  static bool get isReady => _initialized;

  /// Safe accessor that returns `null` in Guest/offline mode or unconfigured tests.
  static SupabaseClient? get clientOrNull {
    if (!_initialized) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  /// Initializes Supabase if build-time `--dart-define` credentials are present.
  /// Never throws on missing credentials or offline startup; falls back to Guest Mode.
  static Future<bool> tryInitialize() async {
    if (_initialized) return true;
    if (!isConfigured) return false;

    try {
      await Supabase.initialize(
        url: url.trim(),
        publishableKey: publishableKey.trim(),
        debug: kDebugMode,
      );
      _initialized = true;
      return true;
    } catch (e) {
      debugPrint('Supabase initialization skipped/deferred: $e');
      return false;
    }
  }
}
