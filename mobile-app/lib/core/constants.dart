import 'package:flutter/foundation.dart';

/// Shared app constants.
///
/// Release builds use HTTPS only. Currently defaulted to QA for Play Store
/// testing — flip [releaseApiBaseUrl] to [productionApiBaseUrl] when going live.
/// Debug/profile can override for local backends with:
/// `--dart-define=API_BASE_URL=http://YOUR_LAN_IP:5050/api`
class AppConstants {
  AppConstants._();

  static const String appName = 'GigKaro';
  static const String tagline = 'Kaam Karo. Kamao.';

  static const int otpLength = 6;

  /// JWT / local session lifetime (matches backend `signToken` `7d`).
  static const Duration sessionTtl = Duration(days: 7);

  static const String _envApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static const String qaApiBaseUrl = 'https://api-qa.gigkaro.in/api';
  static const String productionApiBaseUrl = 'https://api.gigkaro.in/api';

  /// Play Store / release target. Switch to [productionApiBaseUrl] after QA.
  static const String releaseApiBaseUrl = qaApiBaseUrl;

  static bool _isHttps(String url) =>
      url.trim().toLowerCase().startsWith('https://');

  /// Explicit `--dart-define=API_BASE_URL=...` when set.
  static String get apiBaseUrlOverride => _envApiBaseUrl.trim();

  /// Prefer dart-define, then local LAN / emulator / loopback, then hosted
  /// QA (debug/profile). Bootstrap picks the first that answers `/health`.
  static List<String> get apiBaseUrlCandidates {
    const lan = 'http://10.10.15.39:5050/api';
    const androidEmulator = 'http://10.0.2.2:5050/api';
    const loopback = 'http://127.0.0.1:5050/api';

    final override = apiBaseUrlOverride;

    if (kReleaseMode) {
      // HTTPS only. Ignore cleartext dart-define overrides.
      if (override.isNotEmpty && _isHttps(override)) {
        return [override, releaseApiBaseUrl];
      }
      return const [releaseApiBaseUrl];
    }

    // Debug/profile: try local backends before hosted QA.
    if (override.isNotEmpty) {
      return [
        override,
        lan,
        androidEmulator,
        loopback,
        qaApiBaseUrl,
      ];
    }
    return const [lan, androidEmulator, loopback, qaApiBaseUrl];
  }

  static String get defaultApiBaseUrl => apiBaseUrlCandidates.first;

  /// Whether a cached/base URL is allowed for the current build mode.
  static bool isAllowedApiBaseUrl(String url) {
    final normalized = url.trim();
    if (normalized.isEmpty) return false;
    if (kReleaseMode) return _isHttps(normalized);
    return true;
  }
}
