import 'package:flutter/foundation.dart';

/// Shared app constants.
///
/// Release builds use HTTPS only ([productionApiBaseUrl]).
/// Debug/profile can override for local backends with:
/// `--dart-define=API_BASE_URL=http://YOUR_LAN_IP:5050/api`
class AppConstants {
  AppConstants._();

  static const String appName = 'GigKaro';
  static const String tagline = 'Kaam Karo. Kamao.';

  /// Android applicationId — used for Play Store update links.
  static const String androidPackageId = 'com.earlyjobs.gigkaro';

  static String get playStoreListingUrl =>
      'https://play.google.com/store/apps/details?id=$androidPackageId';

  static const int otpLength = 6;

  /// JWT / local session lifetime (matches backend `signToken` `7d`).
  static const Duration sessionTtl = Duration(days: 7);

  static const String _envApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static const String productionApiBaseUrl = 'https://api.gigkaro.in/api';

  /// Play Store / release target.
  static const String releaseApiBaseUrl = productionApiBaseUrl;

  static bool _isHttps(String url) =>
      url.trim().toLowerCase().startsWith('https://');

  /// Explicit `--dart-define=API_BASE_URL=...` when set.
  static String get apiBaseUrlOverride => _envApiBaseUrl.trim();

  /// Prefer dart-define, then local LAN / emulator / loopback, then hosted
  /// production (debug/profile). Bootstrap picks the first that answers `/health`.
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

    // Debug/profile: try local backends before hosted production.
    if (override.isNotEmpty) {
      return [
        override,
        lan,
        androidEmulator,
        loopback,
        productionApiBaseUrl,
      ];
    }
    return const [lan, androidEmulator, loopback, productionApiBaseUrl];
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
