import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/gigkaro_api.dart';
import '../auth/otp_service.dart';
import '../constants.dart';
import '../storage/local_cache.dart';
import '../storage/secure_store.dart';
import 'auth_provider.dart';

final secureStoreProvider = Provider<SecureStore>((ref) => SecureStore());

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in main()');
});

final localCacheProvider = Provider<LocalCache>((ref) {
  return LocalCache(ref.watch(sharedPreferencesProvider));
});

/// Resolved API base URL (LAN for physical devices, 10.0.2.2 for emulator).
final apiBaseUrlProvider = NotifierProvider<ApiBaseUrlNotifier, String>(
  ApiBaseUrlNotifier.new,
);

class ApiBaseUrlNotifier extends Notifier<String> {
  @override
  String build() {
    final cached = ref.read(localCacheProvider).readApiBaseUrl();
    if (cached != null && AppConstants.isAllowedApiBaseUrl(cached)) {
      return cached.trim();
    }
    return AppConstants.defaultApiBaseUrl;
  }

  Future<void> setUrl(String url) async {
    if (!AppConstants.isAllowedApiBaseUrl(url)) return;
    state = url;
    await ref.read(localCacheProvider).writeApiBaseUrl(url);
  }
}

final dioProvider = Provider<Dio>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 12),
      sendTimeout: const Duration(seconds: 12),
      headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = ref.read(authProvider).token;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        } else {
          options.headers.remove('Authorization');
        }
        handler.next(options);
      },
    ),
  );

  return dio;
});

final gigkaroApiProvider = Provider<GigKaroApi>((ref) {
  return GigKaroApi(ref.watch(dioProvider));
});

final otpServiceProvider = Provider<OtpService>((ref) {
  return OtpService(ref.watch(gigkaroApiProvider));
});
