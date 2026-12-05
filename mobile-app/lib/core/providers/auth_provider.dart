import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../constants.dart';
import '../models/auth_user.dart';
import '../profile/candidate_profile.dart';
import 'core_providers.dart';

class AuthState {
  const AuthState({
    this.ready = false,
    this.apiReachable = false,
    this.user,
    this.token,
    this.sessionExpiresAt,
    this.applicant = const ApplicantDetails(),
    this.guestPreferences = const CandidateProfileDraft(),
    this.nearbyAlerts = false,
    this.emailNotifications = true,
    this.smsNotifications = false,
    this.language = 'en',
    this.bootstrapError,
  });

  final bool ready;
  final bool apiReachable;
  final AuthUser? user;
  final String? token;
  final DateTime? sessionExpiresAt;
  final ApplicantDetails applicant;
  final CandidateProfileDraft guestPreferences;
  final bool nearbyAlerts;
  final bool emailNotifications;
  final bool smsNotifications;
  final String language;
  final String? bootstrapError;

  bool get signedIn {
    if (user == null || token == null || token!.isEmpty) return false;
    final expires = sessionExpiresAt;
    if (expires != null && expires.isBefore(DateTime.now().toUtc())) {
      return false;
    }
    return true;
  }

  CandidateProfileDraft get preferences {
    final prefs = user?.preferences ?? guestPreferences;
    return prefs.copyWith(
      nearbyAlerts: nearbyAlerts,
      language: language,
    );
  }

  bool get hasCompleteApplyProfile {
    if (!signedIn) return false;
    final applicant = effectiveApplicant;
    if (!applicant.isComplete) return false;
    final userName = user?.name.trim() ?? '';
    final applicantName = applicant.name.trim();
    return userName.length >= 2 || applicantName.length >= 2;
  }

  /// Personal Information complete (name/gender/DOB/bike/PAN/joining).
  /// Used as the only apply gate — not location, categories, or work prefs.
  bool get hasBasicProfile {
    if (!signedIn) return false;
    final u = user;
    if (u == null) return false;
    final applicant = effectiveApplicant;
    final nameOk =
        u.name.trim().length >= 2 || applicant.name.trim().length >= 2;
    final genderOk = preferences.gender.trim().isNotEmpty;
    final dobOk = preferences.dob.trim().isNotEmpty;
    final bike = applicant.hasBike.trim();
    final pan = applicant.hasPan.trim();
    final bikeOk = bike == 'Yes' || bike == 'No';
    final panOk = pan == 'Yes' || pan == 'No';
    final joiningOk = applicant.joining.trim().isNotEmpty;
    return nameOk && genderOk && dobOk && bikeOk && panOk && joiningOk;
  }

  ApplicantDetails get effectiveApplicant {
    final u = user;
    if (u == null) return applicant;
    final fromUser = u.applicant;
    return applicant.copyWith(
      name: applicant.name.trim().isEmpty ? u.name : applicant.name,
      pincode: applicant.pincode.trim().isEmpty
          ? u.preferences.pincode
          : applicant.pincode,
      hasLicence: applicant.hasLicence.trim().isEmpty
          ? (fromUser.hasLicence.trim().isNotEmpty
              ? fromUser.hasLicence
              : u.preferences.licence)
          : applicant.hasLicence,
      hasBike: applicant.hasBike.trim().isEmpty
          ? fromUser.hasBike
          : applicant.hasBike,
      hasPan: applicant.hasPan.trim().isEmpty
          ? fromUser.hasPan
          : applicant.hasPan,
      joining: applicant.joining.trim().isEmpty
          ? fromUser.joining
          : applicant.joining,
    );
  }

  String get profileInitial {
    if (!signedIn) return 'G';
    final name = user?.name.trim() ?? '';
    if (name.isNotEmpty) return name[0].toUpperCase();
    final phone = user?.mobile ?? '';
    return phone.isNotEmpty ? phone[0] : 'U';
  }

  String? get mobile => user?.mobile;

  String? get displayName => user?.name;

  AuthState copyWith({
    bool? ready,
    bool? apiReachable,
    AuthUser? user,
    String? token,
    DateTime? sessionExpiresAt,
    ApplicantDetails? applicant,
    CandidateProfileDraft? guestPreferences,
    bool? nearbyAlerts,
    bool? emailNotifications,
    bool? smsNotifications,
    String? language,
    String? bootstrapError,
    bool clearUser = false,
    bool clearToken = false,
    bool clearSessionExpires = false,
    bool clearBootstrapError = false,
  }) {
    return AuthState(
      ready: ready ?? this.ready,
      apiReachable: apiReachable ?? this.apiReachable,
      user: clearUser ? null : (user ?? this.user),
      token: clearToken ? null : (token ?? this.token),
      sessionExpiresAt: clearSessionExpires
          ? null
          : (sessionExpiresAt ?? this.sessionExpiresAt),
      applicant: applicant ?? this.applicant,
      guestPreferences: guestPreferences ?? this.guestPreferences,
      nearbyAlerts: nearbyAlerts ?? this.nearbyAlerts,
      emailNotifications: emailNotifications ?? this.emailNotifications,
      smsNotifications: smsNotifications ?? this.smsNotifications,
      language: language ?? this.language,
      bootstrapError:
          clearBootstrapError ? null : (bootstrapError ?? this.bootstrapError),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  static final RegExp _mobilePattern = RegExp(r'^[6-9]\d{9}$');

  @override
  AuthState build() => const AuthState();

  bool isValidMobile(String mobile) =>
      _mobilePattern.hasMatch(mobile.trim());

  Future<bool> _pingUrl(String baseUrl) async {
    // Use /health — /jobs is too slow (~2.6s+) and false-flags the app offline
    // when this probe times out before the list can respond.
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 3),
      ),
    );
    try {
      final response = await dio.get<dynamic>('/health');
      return (response.statusCode ?? 500) < 500;
    } catch (_) {
      return false;
    }
  }

  Future<String?> _resolveApiBaseUrl() async {
    final cache = ref.read(localCacheProvider);
    final current = ref.read(apiBaseUrlProvider);
    final tried = <String>{};

    Future<String?> tryUrl(String url) async {
      final normalized = url.trim();
      if (normalized.isEmpty || tried.contains(normalized)) return null;
      if (!AppConstants.isAllowedApiBaseUrl(normalized)) return null;
      tried.add(normalized);
      if (await _pingUrl(normalized)) {
        await ref.read(apiBaseUrlProvider.notifier).setUrl(normalized);
        return normalized;
      }
      return null;
    }

    final cached = cache.readApiBaseUrl();
    final override = AppConstants.apiBaseUrlOverride;
    // Debug/profile candidates put LAN before prod. Prefer those (and any
    // dart-define override) over a cached production URL so local OTP works.
    for (final candidate in [
      if (override.isNotEmpty) override,
      ...AppConstants.apiBaseUrlCandidates,
      ?cached,
      current,
    ]) {
      final hit = await tryUrl(candidate);
      if (hit != null) return hit;
    }
    return null;
  }

  /// Lightweight connectivity recheck — does not flip [AuthState.ready] or
  /// bounce the user back to splash (unlike [bootstrap]).
  Future<bool> recheckApiReachability() async {
    final resolved = await _resolveApiBaseUrl();
    final online = resolved != null;
    state = state.copyWith(
      apiReachable: online,
      bootstrapError: online
          ? null
          : 'You’re offline. Check your connection and try again.',
      clearBootstrapError: online,
    );
    return online;
  }

  /// Used when a request times out / fails with a network error so later
  /// screens can fail fast instead of waiting on another skeleton.
  void markApiUnreachable() {
    if (!state.apiReachable) return;
    state = state.copyWith(
      apiReachable: false,
      bootstrapError: 'You’re offline. Check your connection and try again.',
    );
  }

  /// Optimistic / recovery path after a successful API call or an explicit retry.
  void markApiReachable() {
    if (state.apiReachable && state.bootstrapError == null) return;
    state = state.copyWith(
      apiReachable: true,
      clearBootstrapError: true,
    );
  }

  /// Always finishes with [AuthState.ready]=true so home can show.
  /// Uses local cache when the QA API is unreachable (physical device / offline).
  Future<void> bootstrap() async {
    state = state.copyWith(ready: false, clearBootstrapError: true);
    final store = ref.read(secureStoreProvider);
    final cache = ref.read(localCacheProvider);

    final settings = await store.readSettings();
    final extras = await store.readApplicant() ?? const ApplicantDetails();
    final guestPrefs =
        cache.readGuestPreferences() ?? const CandidateProfileDraft();
    final token = await store.readToken();
    final expiresAt = cache.readSessionExpiresAt();
    final cachedUserJson = cache.readCachedUserJson();

    final resolved = await _resolveApiBaseUrl();
    final online = resolved != null;

    // Restore cached session first (works offline for up to 7 days).
    if (token != null &&
        token.isNotEmpty &&
        cachedUserJson != null &&
        (expiresAt == null || expiresAt.isAfter(DateTime.now().toUtc()))) {
      final cachedUser = AuthUser.fromJson(cachedUserJson, applicant: extras);
      final cachedApplicant = cachedUser.applicant;
      if (cachedUser.mobile.trim().isNotEmpty) {
        await cache.writeLastMobile(cachedUser.mobile.trim());
      }
      state = state.copyWith(
        ready: true,
        apiReachable: online,
        token: token,
        sessionExpiresAt: expiresAt,
        user: cachedUser,
        applicant: cachedApplicant,
        guestPreferences: guestPrefs,
        nearbyAlerts: settings?.nearbyAlerts ?? false,
        emailNotifications: settings?.emailNotifications ?? true,
        smsNotifications: settings?.smsNotifications ?? false,
        language: settings?.language ?? 'en',
        bootstrapError: online
            ? null
            : 'You’re offline. Browsing with your cached session.',
        clearBootstrapError: online,
      );

      if (online) {
        try {
          final api = ref.read(gigkaroApiProvider);
          final userMap = await api.fetchMe();
          final user = AuthUser.fromJson(userMap, applicant: cachedApplicant);
          final mergedApplicant = user.applicant;
          await store.writeApplicant(mergedApplicant);
          await cache.writeCachedUser(
            user.copyWith(applicant: mergedApplicant),
          );
          if (user.mobile.trim().isNotEmpty) {
            await cache.writeLastMobile(user.mobile.trim());
          }
          final serverAlerts = user.preferences.nearbyAlerts;
          await store.writeSettings(
            nearbyAlerts: serverAlerts,
            language: settings?.language ?? state.language,
            emailNotifications: settings?.emailNotifications ?? true,
            smsNotifications: settings?.smsNotifications ?? false,
          );
          state = state.copyWith(
            user: user.copyWith(applicant: mergedApplicant),
            applicant: mergedApplicant,
            nearbyAlerts: serverAlerts,
            emailNotifications: settings?.emailNotifications ?? true,
            smsNotifications: settings?.smsNotifications ?? false,
            apiReachable: true,
            clearBootstrapError: true,
          );
        } catch (_) {
          // Keep cached session — JWT may still be valid locally.
        }
      }
      return;
    }

    // Expired / missing session.
    if (token != null &&
        expiresAt != null &&
        expiresAt.isBefore(DateTime.now().toUtc())) {
      await store.clearSession();
      await cache.clearCachedUser();
    }

    if (!online) {
      state = state.copyWith(
        ready: true,
        apiReachable: false,
        clearUser: true,
        clearToken: true,
        clearSessionExpires: true,
        applicant: extras,
        guestPreferences: guestPrefs,
        nearbyAlerts: settings?.nearbyAlerts ?? false,
        emailNotifications: settings?.emailNotifications ?? true,
        smsNotifications: settings?.smsNotifications ?? false,
        language: settings?.language ?? 'en',
        bootstrapError:
            'You’re offline. Some features need a connection — try again when you’re back online.',
      );
      return;
    }

    if (token == null || token.isEmpty) {
      state = state.copyWith(
        ready: true,
        apiReachable: true,
        clearUser: true,
        clearToken: true,
        clearSessionExpires: true,
        applicant: extras,
        guestPreferences: guestPrefs,
        nearbyAlerts: settings?.nearbyAlerts ?? false,
        emailNotifications: settings?.emailNotifications ?? true,
        smsNotifications: settings?.smsNotifications ?? false,
        language: settings?.language ?? 'en',
        clearBootstrapError: true,
      );
      return;
    }

    state = state.copyWith(token: token, sessionExpiresAt: expiresAt);
    try {
      final api = ref.read(gigkaroApiProvider);
      final userMap = await api.fetchMe();
      final user = AuthUser.fromJson(userMap, applicant: extras);
      final mergedApplicant = user.applicant;
      final sessionExpires =
          expiresAt ?? DateTime.now().toUtc().add(AppConstants.sessionTtl);
      await store.writeApplicant(mergedApplicant);
      await cache.writeCachedUser(user.copyWith(applicant: mergedApplicant));
      await cache.writeSessionExpiresAt(sessionExpires);
      if (user.mobile.trim().isNotEmpty) {
        await cache.writeLastMobile(user.mobile.trim());
      }
      state = state.copyWith(
        ready: true,
        apiReachable: true,
        user: user.copyWith(applicant: mergedApplicant),
        token: token,
        sessionExpiresAt: sessionExpires,
        applicant: mergedApplicant,
        guestPreferences: guestPrefs,
        nearbyAlerts: settings?.nearbyAlerts ?? false,
        emailNotifications: settings?.emailNotifications ?? true,
        smsNotifications: settings?.smsNotifications ?? false,
        language: settings?.language ?? 'en',
        clearBootstrapError: true,
      );
    } catch (_) {
      // Fall back to cache if /auth/me fails but we still have a user blob.
      if (cachedUserJson != null) {
        final cachedUser = AuthUser.fromJson(cachedUserJson, applicant: extras);
        final cachedApplicant = cachedUser.applicant;
        if (cachedUser.mobile.trim().isNotEmpty) {
          await cache.writeLastMobile(cachedUser.mobile.trim());
        }
        state = state.copyWith(
          ready: true,
          apiReachable: true,
          user: cachedUser,
          token: token,
          sessionExpiresAt: expiresAt,
          applicant: cachedApplicant,
          guestPreferences: guestPrefs,
          nearbyAlerts: settings?.nearbyAlerts ?? false,
          emailNotifications: settings?.emailNotifications ?? true,
          smsNotifications: settings?.smsNotifications ?? false,
          language: settings?.language ?? 'en',
          clearBootstrapError: true,
        );
        return;
      }
      await store.clearSession();
      await cache.clearCachedUser();
      state = state.copyWith(
        ready: true,
        apiReachable: true,
        clearUser: true,
        clearToken: true,
        clearSessionExpires: true,
        applicant: extras,
        guestPreferences: guestPrefs,
        nearbyAlerts: settings?.nearbyAlerts ?? false,
        emailNotifications: settings?.emailNotifications ?? true,
        smsNotifications: settings?.smsNotifications ?? false,
        language: settings?.language ?? 'en',
        clearBootstrapError: true,
      );
    }
  }

  Future<void> establish({
    required String token,
    required Map<String, dynamic> user,
  }) async {
    final store = ref.read(secureStoreProvider);
    final cache = ref.read(localCacheProvider);
    await store.writeToken(token);
    final extras = await store.readApplicant() ?? state.applicant;
    final settings = await store.readSettings();
    final authUser = AuthUser.fromJson(user, applicant: extras);
    // Prefer server profile bike/pan/joining after logout cleared local extras.
    final mergedApplicant = authUser.applicant;
    await store.writeApplicant(mergedApplicant);
    final expiresAt = DateTime.now().toUtc().add(AppConstants.sessionTtl);
    await cache.writeSessionExpiresAt(expiresAt);
    await cache.writeCachedUser(
      authUser.copyWith(applicant: mergedApplicant),
    );
    final mobile = authUser.mobile.trim();
    if (mobile.isNotEmpty) {
      await cache.writeLastMobile(mobile);
    }

    final nearbyAlerts =
        authUser.preferences.nearbyAlerts || (settings?.nearbyAlerts ?? false);
    final emailNotifications = settings?.emailNotifications ?? true;
    final smsNotifications = settings?.smsNotifications ?? false;
    await store.writeSettings(
      nearbyAlerts: nearbyAlerts,
      language: settings?.language ?? state.language,
      emailNotifications: emailNotifications,
      smsNotifications: smsNotifications,
    );

    state = state.copyWith(
      ready: true,
      apiReachable: true,
      token: token,
      sessionExpiresAt: expiresAt,
      user: authUser.copyWith(applicant: mergedApplicant),
      applicant: mergedApplicant,
      nearbyAlerts: nearbyAlerts,
      emailNotifications: emailNotifications,
      smsNotifications: smsNotifications,
      language: settings?.language ?? state.language,
      clearBootstrapError: true,
    );
  }

  Future<void> signOut() async {
    final store = ref.read(secureStoreProvider);
    final cache = ref.read(localCacheProvider);
    await store.clearSession();
    await cache.clearCachedUser();
    state = state.copyWith(
      clearUser: true,
      clearToken: true,
      clearSessionExpires: true,
      guestPreferences:
          cache.readGuestPreferences() ?? const CandidateProfileDraft(),
      applicant: const ApplicantDetails(),
    );
  }

  /// Refresh signed-in profile from API, with local cache fallback.
  Future<void> refreshProfile() async {
    if (!state.signedIn) return;
    final cache = ref.read(localCacheProvider);
    final store = ref.read(secureStoreProvider);
    try {
      final api = ref.read(gigkaroApiProvider);
      final userMap = await api.fetchMyProfile();
      final user = AuthUser.fromJson(userMap, applicant: state.applicant);
      final mergedApplicant = user.applicant;
      await store.writeApplicant(mergedApplicant);
      await cache.writeCachedUser(
        user.copyWith(applicant: mergedApplicant),
      );
      await store.writeSettings(
        nearbyAlerts: user.preferences.nearbyAlerts,
        language: state.language,
        emailNotifications: state.emailNotifications,
        smsNotifications: state.smsNotifications,
      );
      state = state.copyWith(
        user: user.copyWith(applicant: mergedApplicant),
        applicant: mergedApplicant,
        nearbyAlerts: user.preferences.nearbyAlerts,
        apiReachable: true,
      );
    } on ApiException {
      // Keep cached profile.
      rethrow;
    }
  }

  Future<CandidateProfileDraft> _resolveCityForPincode(
    CandidateProfileDraft draft,
  ) async {
    final pin = draft.pincode.trim();
    if (!RegExp(r'^[1-9]\d{5}$').hasMatch(pin)) return draft;
    // Prefer the city already filled by the preferences UI auto-lookup.
    if (draft.city.trim().length >= 2) return draft;
    try {
      final hit = await ref
          .read(gigkaroApiProvider)
          .fetchLocationByPincode(pin)
          .timeout(const Duration(seconds: 3));
      final resolved = hit?.city.trim() ?? '';
      if (resolved.isEmpty) return draft;
      return draft.copyWith(city: resolved);
    } catch (_) {
      return draft;
    }
  }

  Future<void> savePreferences(CandidateProfileDraft draft) async {
    final cache = ref.read(localCacheProvider);
    final nextDraft = await _resolveCityForPincode(draft);

    if (!state.signedIn) {
      await cache.writeGuestPreferences(nextDraft);
      state = state.copyWith(guestPreferences: nextDraft);
      return;
    }

    final store = ref.read(secureStoreProvider);
    final nextApplicant = state.applicant.copyWith(
      pincode: nextDraft.pincode.trim().isNotEmpty
          ? nextDraft.pincode.trim()
          : state.applicant.pincode,
      hasLicence: nextDraft.licence.trim().isNotEmpty
          ? nextDraft.licence.trim()
          : state.applicant.hasLicence,
    );
    await store.writeApplicant(nextApplicant);

    // Local-first so Save can return to Profile immediately.
    final localUser = state.user!.copyWith(
      preferences: nextDraft,
      applicant: nextApplicant,
    );
    await cache.writeCachedUser(localUser);
    state = state.copyWith(user: localUser, applicant: nextApplicant);

    // Sync in the background — do not block navigation on network latency.
    final api = ref.read(gigkaroApiProvider);
    final patch = {
      ...nextDraft.toProfilePatch(),
      if (localUser.name.trim().isNotEmpty) 'name': localUser.name.trim(),
    };
    unawaited(() async {
      try {
        final userMap = await api
            .updateMyProfile(patch)
            .timeout(const Duration(seconds: 8));
        final synced =
            AuthUser.fromJson(userMap, applicant: nextApplicant);
        final mergedPrefs = synced.preferences.copyWith(
          pincode: _preferFilled(
            synced.preferences.pincode,
            nextDraft.pincode,
          ),
          city: _preferFilled(synced.preferences.city, nextDraft.city),
          category: _preferFilled(
            synced.preferences.category,
            nextDraft.category,
          ),
          radius: _preferFilled(
            synced.preferences.radius,
            nextDraft.radius,
          ),
          employmentType: _preferFilled(
            synced.preferences.employmentType,
            nextDraft.employmentType,
          ),
          shift: _preferFilled(
            synced.preferences.shift,
            nextDraft.shift,
          ),
          vehicle: _preferFilled(
            synced.preferences.vehicle,
            nextDraft.vehicle,
          ),
          licence: _preferFilled(
            synced.preferences.licence,
            nextDraft.licence,
          ),
          gender: _preferFilled(
            synced.preferences.gender,
            nextDraft.gender,
          ),
          dob: _preferFilled(synced.preferences.dob, nextDraft.dob),
        );
        final user = synced.copyWith(
          preferences: mergedPrefs,
          applicant: nextApplicant,
        );
        await cache.writeCachedUser(user);
        if (state.signedIn) {
          state = state.copyWith(
            user: user,
            applicant: nextApplicant,
            apiReachable: true,
          );
        }
      } catch (_) {
        // Keep local preferences; next refresh/login will retry sync.
      }
    }());
  }

  Future<void> saveApplicantDetails(
    ApplicantDetails details, {
    String? email,
    String? gender,
    String? dob,
  }) async {
    if (!state.signedIn) return;
    final api = ref.read(gigkaroApiProvider);
    final store = ref.read(secureStoreProvider);
    final cache = ref.read(localCacheProvider);
    final next = details.copy();
    await store.writeApplicant(next);

    var vehicle = state.preferences.vehicle.trim();
    // Only fill vehicle when the user has not chosen one yet.
    if (next.hasBike == 'Yes' && vehicle.isEmpty) {
      vehicle = 'Bike required';
    }

    // Do not block Save & continue on pincode lookup — resolve in background.
    final city = state.preferences.city.trim();

    final nextEmail = (email ?? state.user?.email ?? '').trim();
    final nextGender = (gender ?? state.preferences.gender).trim();
    final nextDob = (dob ?? state.preferences.dob).trim();
    final nextPrefs = state.preferences.copyWith(
      pincode: next.pincode.trim(),
      licence: next.hasLicence,
      vehicle: vehicle,
      city: city,
      gender: nextGender,
      dob: nextDob,
    );

    final localUser = state.user!.copyWith(
      name: next.name.trim(),
      email: nextEmail,
      preferences: nextPrefs,
      applicant: next,
    );
    // Local-first — return immediately so Apply can open; sync in background.
    await cache.writeCachedUser(localUser);
    state = state.copyWith(user: localUser, applicant: next);

    unawaited(() async {
      var resolvedCity = city;
      final pin = next.pincode.trim();
      if (RegExp(r'^[1-9]\d{5}$').hasMatch(pin) && resolvedCity.isEmpty) {
        try {
          final hit = await api
              .fetchLocationByPincode(pin)
              .timeout(const Duration(seconds: 3));
          final resolved = hit?.city.trim() ?? '';
          if (resolved.isNotEmpty) resolvedCity = resolved;
        } catch (_) {
          // Keep existing city when catalog lookup is offline.
        }
      }

      try {
        final userMap = await api
            .updateMyProfile({
              'name': next.name.trim(),
              'email': nextEmail,
              'pincode': next.pincode.trim(),
              'licence': next.hasLicence,
              if (next.hasBike.trim().isNotEmpty) 'bike': next.hasBike.trim(),
              if (next.hasPan.trim().isNotEmpty) 'pan': next.hasPan.trim(),
              if (next.joining.trim().isNotEmpty) 'joining': next.joining.trim(),
              if (vehicle.trim().isNotEmpty) 'vehicle': vehicle.trim(),
              if (resolvedCity.isNotEmpty) 'city': resolvedCity,
              if (nextGender.isNotEmpty) 'gender': nextGender,
              if (nextDob.isNotEmpty) 'dob': nextDob,
            })
            .timeout(const Duration(seconds: 8));
        if (!state.signedIn) return;
        final synced = AuthUser.fromJson(userMap, applicant: next);
        // Never let an incomplete API profile wipe gender/DOB (or other
        // fields) that were just saved locally — that re-opens Personal Info.
        final mergedPrefs = synced.preferences.copyWith(
          pincode: _preferFilled(
            synced.preferences.pincode,
            nextPrefs.pincode,
          ),
          city: _preferFilled(
            synced.preferences.city,
            resolvedCity.isNotEmpty ? resolvedCity : nextPrefs.city,
          ),
          vehicle: _preferFilled(
            synced.preferences.vehicle,
            nextPrefs.vehicle,
          ),
          licence: _preferFilled(
            synced.preferences.licence,
            nextPrefs.licence,
          ),
          gender: _preferFilled(synced.preferences.gender, nextGender),
          dob: _preferFilled(synced.preferences.dob, nextDob),
        );
        final user = synced.copyWith(
          name: _preferFilled(synced.name, next.name.trim()),
          email: _preferFilled(synced.email, nextEmail),
          preferences: mergedPrefs,
          applicant: next,
        );
        await cache.writeCachedUser(user);
        if (!state.signedIn) return;
        state = state.copyWith(user: user, applicant: next, apiReachable: true);
      } catch (_) {
        // Keep the local profile; do not block Complete profile / Apply.
      }
    }());
  }

  /// Prefer [primary] when non-empty; otherwise keep [fallback].
  static String _preferFilled(String primary, String fallback) {
    final p = primary.trim();
    return p.isNotEmpty ? p : fallback.trim();
  }

  Future<void> saveSettings({
    bool? nearbyAlerts,
    bool? emailNotifications,
    bool? smsNotifications,
    String? language,
  }) async {
    final store = ref.read(secureStoreProvider);
    final cache = ref.read(localCacheProvider);
    final nextNearby = nearbyAlerts ?? state.nearbyAlerts;
    final nextEmail = emailNotifications ?? state.emailNotifications;
    final nextSms = smsNotifications ?? state.smsNotifications;
    final nextLanguage = language ?? state.language;

    await store.writeSettings(
      nearbyAlerts: nextNearby,
      language: nextLanguage,
      emailNotifications: nextEmail,
      smsNotifications: nextSms,
    );
    final guest = state.guestPreferences.copyWith(
      nearbyAlerts: nextNearby,
      language: nextLanguage,
    );
    if (!state.signedIn) {
      await cache.writeGuestPreferences(guest);
      state = state.copyWith(
        nearbyAlerts: nextNearby,
        emailNotifications: nextEmail,
        smsNotifications: nextSms,
        language: nextLanguage,
        guestPreferences: guest,
      );
      return;
    }

    var user = state.user;
    if (user != null) {
      user = user.copyWith(
        preferences: user.preferences.copyWith(
          nearbyAlerts: nextNearby,
          language: nextLanguage,
        ),
      );
      await cache.writeCachedUser(user);
    }

    state = state.copyWith(
      nearbyAlerts: nextNearby,
      emailNotifications: nextEmail,
      smsNotifications: nextSms,
      language: nextLanguage,
      guestPreferences: guest,
      user: user,
    );

    if (nearbyAlerts == null) return;

    try {
      final api = ref.read(gigkaroApiProvider);
      final userMap = await api.updateMyProfile({
        'nearbyAlerts': nextNearby,
      });
      final syncedBase = AuthUser.fromJson(
        userMap,
        applicant: state.applicant,
      );
      final synced = syncedBase.copyWith(
        preferences: syncedBase.preferences.copyWith(
          nearbyAlerts: nextNearby,
          language: nextLanguage,
        ),
      );
      await cache.writeCachedUser(synced);
      state = state.copyWith(
        user: synced,
        nearbyAlerts: nextNearby,
        emailNotifications: nextEmail,
        smsNotifications: nextSms,
        language: nextLanguage,
        apiReachable: true,
      );
    } catch (_) {
      // Preference is kept locally; sync on next profile refresh.
    }
  }
}

final authProvider =
    NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
