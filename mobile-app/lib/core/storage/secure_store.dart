import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/auth_user.dart';

/// Secure persistence for JWT + apply extras / device settings.
class SecureStore {
  SecureStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const tokenKey = 'gigkaro-token';
  static const applicantKey = 'gigkaro-applicant';
  static const settingsKey = 'gigkaro-settings';

  final FlutterSecureStorage _storage;

  Future<String?> readToken() => _storage.read(key: tokenKey);

  Future<void> writeToken(String? token) async {
    if (token == null || token.isEmpty) {
      await _storage.delete(key: tokenKey);
      return;
    }
    await _storage.write(key: tokenKey, value: token);
  }

  Future<ApplicantDetails?> readApplicant() async {
    final raw = await _storage.read(key: applicantKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return ApplicantDetails.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return null;
  }

  Future<void> writeApplicant(ApplicantDetails details) async {
    await _storage.write(
      key: applicantKey,
      value: jsonEncode(details.toJson()),
    );
  }

  Future<
      ({
        bool nearbyAlerts,
        bool emailNotifications,
        bool smsNotifications,
        String language,
      })?> readSettings() async {
    final raw = await _storage.read(key: settingsKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final map = Map<String, dynamic>.from(decoded);
      return (
        nearbyAlerts: map['nearbyAlerts'] == true,
        emailNotifications: map['emailNotifications'] != false,
        smsNotifications: map['smsNotifications'] == true,
        language: (map['language'] as String?) ?? 'en',
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> writeSettings({
    required bool nearbyAlerts,
    required String language,
    bool emailNotifications = true,
    bool smsNotifications = false,
  }) async {
    await _storage.write(
      key: settingsKey,
      value: jsonEncode({
        'nearbyAlerts': nearbyAlerts,
        'emailNotifications': emailNotifications,
        'smsNotifications': smsNotifications,
        'language': language,
      }),
    );
  }

  Future<void> clearSession() async {
    await _storage.delete(key: tokenKey);
    // Apply/profile extras are user-specific — never leave the previous
    // name (or other applicant fields) for the next login/signup.
    await _storage.delete(key: applicantKey);
  }
}
