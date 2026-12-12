import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../api/gigkaro_api.dart';
import '../models/auth_user.dart';
import '../profile/candidate_profile.dart';

/// Local cache for profile + API base URL (survives restarts).
class LocalCache {
  LocalCache(this._prefs);

  static const _apiBaseKey = 'gigkaro.api_base_url';
  static const _userKey = 'gigkaro.cached_user';
  static const _guestPrefsKey = 'gigkaro.guest_preferences';
  static const _sessionExpiresKey = 'gigkaro.session_expires_at';
  static const _lastMobileKey = 'gigkaro.last_mobile';
  static const _jobsPageKey = 'gigkaro.cached_jobs_page';

  final SharedPreferences _prefs;

  String? readApiBaseUrl() => _prefs.getString(_apiBaseKey);

  Future<void> writeApiBaseUrl(String url) =>
      _prefs.setString(_apiBaseKey, url);

  /// Last mobile used for signup/login on this device (kept after sign-out).
  String? readLastMobile() {
    final raw = _prefs.getString(_lastMobileKey)?.trim() ?? '';
    return raw.isEmpty ? null : raw;
  }

  Future<void> writeLastMobile(String? mobile) async {
    final value = mobile?.trim() ?? '';
    if (value.isEmpty) {
      await _prefs.remove(_lastMobileKey);
      return;
    }
    await _prefs.setString(_lastMobileKey, value);
  }

  DateTime? readSessionExpiresAt() {
    final raw = _prefs.getString(_sessionExpiresKey);
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> writeSessionExpiresAt(DateTime? expiresAt) async {
    if (expiresAt == null) {
      await _prefs.remove(_sessionExpiresKey);
      return;
    }
    await _prefs.setString(
      _sessionExpiresKey,
      expiresAt.toUtc().toIso8601String(),
    );
  }

  Map<String, dynamic>? readCachedUserJson() {
    final raw = _prefs.getString(_userKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  Future<void> writeCachedUser(AuthUser user) async {
    await _prefs.setString(
      _userKey,
      jsonEncode({
        'id': user.id,
        'role': user.role,
        'name': user.name,
        'mobile': user.mobile,
        'email': user.email,
        'profile': {
          'name': user.name,
          'mobile': user.mobile,
          'email': user.email,
          'pincode': user.preferences.pincode,
          'city': user.preferences.city,
          'radius': user.preferences.radius,
          'category': user.preferences.category,
          'employmentType': user.preferences.employmentType,
          'shift': user.preferences.shift,
          'vehicle': user.preferences.vehicle,
          'licence': user.preferences.licence,
          'bike': user.applicant.hasBike,
          'pan': user.applicant.hasPan,
          'joining': user.applicant.joining,
          'dob': user.preferences.dob,
          'gender': user.preferences.gender,
        },
        'applicant': user.applicant.toJson(),
      }),
    );
  }

  Future<void> clearCachedUser() async {
    await _prefs.remove(_userKey);
    await _prefs.remove(_sessionExpiresKey);
  }

  CandidateProfileDraft? readGuestPreferences() {
    final raw = _prefs.getString(_guestPrefsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      return CandidateProfileDraft(
        pincode: (map['pincode'] as String?) ?? '',
        city: (map['city'] as String?) ?? '',
        category: (map['category'] as String?) ?? '',
        radius: (map['radius'] as String?) ?? '',
        employmentType: (map['employmentType'] as String?) ?? '',
        shift: (map['shift'] as String?) ?? '',
        vehicle: (map['vehicle'] as String?) ?? '',
        licence: (map['licence'] as String?) ?? '',
        dob: (map['dob'] as String?) ?? '',
        gender: (map['gender'] as String?) ?? '',
        nearbyAlerts: map['nearbyAlerts'] == true,
        language: (map['language'] as String?) ?? 'en',
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> writeGuestPreferences(CandidateProfileDraft draft) async {
    await _prefs.setString(
      _guestPrefsKey,
      jsonEncode({
        'pincode': draft.pincode,
        'city': draft.city,
        'category': draft.category,
        'radius': draft.radius,
        'employmentType': draft.employmentType,
        'shift': draft.shift,
        'vehicle': draft.vehicle,
        'licence': draft.licence,
        'dob': draft.dob,
        'gender': draft.gender,
        'nearbyAlerts': draft.nearbyAlerts,
        'language': draft.language,
      }),
    );
  }

  /// Up to 3 successful Jobs list pages (keyed by API query string, incl. page).
  List<({String key, JobsPageResult result, DateTime cachedAt})>
      readCachedJobsPages() {
    final raw = _prefs.getString(_jobsPageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      // Legacy single-entry shape: { key, result, cachedAt }
      if (decoded is Map) {
        final map = Map<String, dynamic>.from(decoded);
        if (map.containsKey('pages') && map['pages'] is List) {
          return _parseJobsPageEntries(map['pages'] as List);
        }
        final single = _parseJobsPageEntry(map);
        return single == null ? const [] : [single];
      }
      if (decoded is List) return _parseJobsPageEntries(decoded);
    } catch (_) {}
    return const [];
  }

  Future<void> writeCachedJobsPages(
    List<({String key, JobsPageResult result, DateTime cachedAt})> pages,
  ) async {
    final trimmed = pages.length <= 3 ? pages : pages.sublist(pages.length - 3);
    await _prefs.setString(
      _jobsPageKey,
      jsonEncode({
        'pages': trimmed
            .map(
              (e) => {
                'key': e.key,
                'result': e.result.toCacheJson(),
                'cachedAt': e.cachedAt.toUtc().toIso8601String(),
              },
            )
            .toList(),
      }),
    );
  }

  static ({String key, JobsPageResult result, DateTime cachedAt})?
      _parseJobsPageEntry(Map<String, dynamic> map) {
    final key = (map['key'] as String?)?.trim() ?? '';
    final payload = map['result'];
    if (key.isEmpty || payload is! Map) return null;
    final cachedAtRaw = (map['cachedAt'] as String?)?.trim() ?? '';
    final cachedAt = DateTime.tryParse(cachedAtRaw) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    return (
      key: key,
      result: JobsPageResult.fromCacheJson(
        Map<String, dynamic>.from(payload),
      ),
      cachedAt: cachedAt.toLocal(),
    );
  }

  static List<({String key, JobsPageResult result, DateTime cachedAt})>
      _parseJobsPageEntries(List<dynamic> raw) {
    final out = <({String key, JobsPageResult result, DateTime cachedAt})>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final entry = _parseJobsPageEntry(Map<String, dynamic>.from(item));
      if (entry != null) out.add(entry);
    }
    return out;
  }
}

final localCacheProviderFuture = SharedPreferences.getInstance();
