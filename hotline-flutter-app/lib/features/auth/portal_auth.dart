import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/models/recruiter.dart';

/// Store builds use the production GigKaro API. Local runs override it with
/// `--dart-define=PORTAL_API_URL=http://127.0.0.1:5050/api`.
const portalApiBaseUrl = String.fromEnvironment(
  'PORTAL_API_URL',
  defaultValue: 'https://api.gigkaro.in/api',
);

String apiBaseUrlFor({required bool alternateUi}) => portalApiBaseUrl;

final apiBaseUrlProvider = Provider<String>((ref) {
  return portalApiBaseUrl;
});

String apiErrorMessage(Map<String, Object?> body, String fallback) {
  for (final key in ['error', 'message']) {
    final value = body[key];
    if (value is String && value.trim().isNotEmpty) return value;
  }
  return fallback;
}

class PortalAuthException implements Exception {
  PortalAuthException(this.message);

  final String message;
}

class PortalAccount {
  const PortalAccount({
    required this.accessToken,
    required this.id,
    required this.username,
    required this.email,
    required this.role,
    this.rememberMe = false,
    this.rememberedEmail,
    this.alternateUi = false,
  });

  final String accessToken;
  final String id;
  final String username;
  final String email;
  final String role;
  final bool rememberMe;
  final String? rememberedEmail;

  /// Password sign-in for an email stored in hotline_alternate_accounts.
  final bool alternateUi;

  String get displayName => username.trim().isEmpty ? email : username;

  RecruiterRole get hotlineRole => hotlineRoleForPortal(role);

  Recruiter toRecruiter() {
    return Recruiter(
      id: id,
      name: displayName,
      email: email,
      city: 'GigKaro',
      title: role,
      role: hotlineRole,
      orgLevel: orgLevelForPortal(role),
      teamName: 'Portal',
      isSignedInPersona: true,
    );
  }

  PortalAccount copyWith({
    bool? rememberMe,
    String? rememberedEmail,
    bool? alternateUi,
  }) {
    return PortalAccount(
      accessToken: accessToken,
      id: id,
      username: username,
      email: email,
      role: role,
      rememberMe: rememberMe ?? this.rememberMe,
      rememberedEmail: rememberedEmail ?? this.rememberedEmail,
      alternateUi: alternateUi ?? this.alternateUi,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'accessToken': accessToken,
      'id': id,
      'username': username,
      'email': email,
      'role': role,
      'rememberMe': rememberMe,
      'alternateUi': alternateUi,
      if (rememberedEmail != null) 'rememberedEmail': rememberedEmail,
    };
  }

  static PortalAccount? fromStoredJson(Map<String, Object?> json) {
    final token = json['accessToken'];
    if (token is! String || token.isEmpty) return null;
    return _accountFromUser(
      token: token,
      user: json,
      rememberMe: json['rememberMe'] == true,
      rememberedEmail: json['rememberedEmail'] as String?,
    );
  }

  static PortalAccount fromLoginJson(Map<String, Object?> json) {
    final token = json['token'] ?? json['accessToken'];
    final data = json['data'];
    final nested = data is Map ? data['user'] : null;
    final user = json['user'] ?? nested;
    if (token is! String || token.isEmpty || user is! Map) {
      throw PortalAuthException('Sign-in did not return an account.');
    }
    return _accountFromUser(
      token: token,
      user: Map<String, Object?>.from(user),
    );
  }
}

PortalAccount _accountFromUser({
  required String token,
  required Map<String, Object?> user,
  bool rememberMe = false,
  String? rememberedEmail,
}) {
  final id = user['id'];
  final role = user['role'];
  final emailValue = user['email'];
  final mobileValue = user['mobile'];
  final email = emailValue is String && emailValue.trim().isNotEmpty
      ? emailValue
      : (mobileValue is String ? mobileValue : '');
  if (id is! String || role is! String || email.isEmpty) {
    throw PortalAuthException('Sign-in did not return an account.');
  }
  final username = user['username'] ?? user['name'];
  return PortalAccount(
    accessToken: token,
    id: id,
    username: username is String ? username : '',
    email: email,
    role: role,
    rememberMe: rememberMe,
    rememberedEmail: rememberedEmail,
    alternateUi: user['alternateUi'] == true,
  );
}

/// The 10-digit mobile number the portal OTP login expects.
String loginPhoneDigits(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  final phone = digits.length > 10
      ? digits.substring(digits.length - 10)
      : digits;
  if (!RegExp(r'^\d{10}$').hasMatch(phone)) {
    throw PortalAuthException('Enter a valid 10-digit mobile number.');
  }
  return phone;
}

/// Email or 10-digit mobile the portal password reset accepts.
String portalIdentity(String raw) {
  final value = raw.trim();
  if (value.contains('@')) {
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)) {
      throw PortalAuthException('Enter a valid email or 10-digit mobile number.');
    }
    return value;
  }
  try {
    return loginPhoneDigits(value);
  } on PortalAuthException {
    throw PortalAuthException('Enter a valid email or 10-digit mobile number.');
  }
}

/// Portal passwords need 8 characters, mixed case, a number, and a symbol.
bool portalPasswordIsStrong(String password) {
  return RegExp(
    r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&])[A-Za-z\d@$!%*?&]{8,}$',
  ).hasMatch(password);
}

/// Maps a GigKaro staff role onto the Hotline workspace that role can open.
RecruiterRole hotlineRoleForPortal(String role) {
  return switch (role.trim().toUpperCase()) {
    'ADMIN' ||
    'HIRING_MANAGER' ||
    'HM' ||
    'SHM' ||
    'SHM_ADMIN' ||
    'FBDE_ADMIN' ||
    'AGENCY' ||
    'FBDE' ||
    'CONSULTANT' ||
    'MASTER_BDE' ||
    'MODERATOR' => RecruiterRole.manager,
    _ => RecruiterRole.recruiter,
  };
}

/// Places a GigKaro staff role on the four-level calling hierarchy.
OrgLevel orgLevelForPortal(String role) {
  return switch (role.trim().toUpperCase()) {
    'RECRUITER' || 'HR' => OrgLevel.hr,
    'HIRING_MANAGER' || 'HM' || 'AGENCY' => OrgLevel.hm,
    'SHM' || 'FBDE' || 'CONSULTANT' => OrgLevel.shm,
    'ADMIN' || 'SHM_ADMIN' || 'FBDE_ADMIN' || 'AGENCY_ADMIN' => OrgLevel.branch,
    _ => OrgLevel.hr,
  };
}

abstract class PortalAuth {
  Future<PortalAccount> login({
    required String email,
    required String password,
  });

  Future<void> sendLoginOtp({required String phone});

  Future<PortalAccount> loginWithOtp({
    required String phone,
    required String otp,
  });

  Future<void> sendPasswordResetOtp({required String emailOrPhone});

  Future<void> verifyPasswordResetOtp({
    required String emailOrPhone,
    required String otp,
  });

  Future<void> resetPassword({
    required String emailOrPhone,
    required String password,
    required String passwordConfirm,
  });
}

final portalAuthProvider = Provider<PortalAuth>((ref) {
  final client = HttpPortalAuth();
  ref.onDispose(client.close);
  return client;
});

class HttpPortalAuth implements PortalAuth {
  HttpPortalAuth({http.Client? client, this.baseUrl = portalApiBaseUrl})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;
  final String baseUrl;

  @override
  Future<PortalAccount> login({
    required String email,
    required String password,
  }) async {
    final body = await _post('/auth/login', {
      'email': email,
      'password': password,
    });
    return PortalAccount.fromLoginJson(body);
  }

  @override
  Future<void> sendLoginOtp({required String phone}) async {
    await _post('/auth/request-otp', {
      'mobile': loginPhoneDigits(phone),
      'intent': 'login',
    });
  }

  @override
  Future<PortalAccount> loginWithOtp({
    required String phone,
    required String otp,
  }) async {
    final body = await _post('/auth/verify-otp', {
      'mobile': loginPhoneDigits(phone),
      'otp': otp.trim(),
    });
    return PortalAccount.fromLoginJson(body);
  }

  @override
  Future<void> sendPasswordResetOtp({required String emailOrPhone}) async {
    portalIdentity(emailOrPhone);
    throw PortalAuthException(
      'Ask your administrator to reset your password.',
    );
  }

  @override
  Future<void> verifyPasswordResetOtp({
    required String emailOrPhone,
    required String otp,
  }) async {
    portalIdentity(emailOrPhone);
    throw PortalAuthException(
      'Ask your administrator to reset your password.',
    );
  }

  @override
  Future<void> resetPassword({
    required String emailOrPhone,
    required String password,
    required String passwordConfirm,
  }) async {
    portalIdentity(emailOrPhone);
    throw PortalAuthException(
      'Ask your administrator to reset your password.',
    );
  }

  Future<Map<String, Object?>> _post(
    String path,
    Map<String, Object?> payload,
  ) async {
    final root = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final http.Response response;
    try {
      response = await _client.post(
        Uri.parse('$root$path'),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(payload),
      );
    } catch (_) {
      throw PortalAuthException('The GigKaro server could not be reached.');
    }
    Map<String, Object?> body = {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) body = Map<String, Object?>.from(decoded);
      } catch (_) {
        throw PortalAuthException('Sign-in could not be completed.');
      }
    }
    if (response.statusCode != 200) {
      throw PortalAuthException(
        apiErrorMessage(body, 'Sign-in could not be completed.'),
      );
    }
    return body;
  }

  void close() {
    if (_ownsClient) _client.close();
  }
}

abstract class PortalSessionStore {
  Future<PortalAccount?> read();

  Future<String?> readRememberedEmail();

  Future<void> write(PortalAccount account);

  Future<void> clear({String? rememberedEmail});
}

final portalSessionStoreProvider = Provider<PortalSessionStore>((ref) {
  return SharedPrefsPortalSessionStore();
});

class MemoryPortalSessionStore implements PortalSessionStore {
  PortalAccount? account;
  String? rememberedEmail;

  @override
  Future<PortalAccount?> read() async => account;

  @override
  Future<String?> readRememberedEmail() async => rememberedEmail;

  @override
  Future<void> write(PortalAccount account) async {
    this.account = account;
    rememberedEmail = account.rememberMe ? account.email : rememberedEmail;
  }

  @override
  Future<void> clear({String? rememberedEmail}) async {
    account = null;
    this.rememberedEmail = rememberedEmail;
  }
}

class SharedPrefsPortalSessionStore implements PortalSessionStore {
  static const _key = 'portal_session_v1';

  Map<String, Object?>? _fallback;
  var _useFallback = false;

  Future<SharedPreferences?> _prefs() async {
    if (_useFallback) return null;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      _useFallback = true;
      return null;
    }
  }

  Future<Map<String, Object?>?> _readMap() async {
    final prefs = await _prefs();
    if (prefs == null) return _fallback;
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    return Map<String, Object?>.from(decoded);
  }

  Future<void> _writeMap(Map<String, Object?>? value) async {
    final prefs = await _prefs();
    if (prefs == null) {
      _fallback = value;
      return;
    }
    if (value == null) {
      await prefs.remove(_key);
      return;
    }
    await prefs.setString(_key, jsonEncode(value));
  }

  @override
  Future<PortalAccount?> read() async {
    final json = await _readMap();
    if (json == null) return null;
    return PortalAccount.fromStoredJson(json);
  }

  @override
  Future<String?> readRememberedEmail() async {
    final json = await _readMap();
    final email = json?['rememberedEmail'];
    if (email is String && email.trim().isNotEmpty) return email;
    return null;
  }

  @override
  Future<void> write(PortalAccount account) async {
    await _writeMap(
      account
          .copyWith(
            rememberedEmail: account.rememberMe
                ? account.email
                : account.rememberedEmail,
          )
          .toJson(),
    );
  }

  @override
  Future<void> clear({String? rememberedEmail}) async {
    final email = rememberedEmail?.trim();
    if (email == null || email.isEmpty) {
      await _writeMap(null);
      return;
    }
    await _writeMap({'rememberedEmail': email});
  }
}

final portalAccountProvider =
    NotifierProvider<PortalAccountController, PortalAccount?>(
      PortalAccountController.new,
    );

class PortalAccountController extends Notifier<PortalAccount?> {
  @override
  PortalAccount? build() => null;

  void restore(PortalAccount account) => state = account;

  Future<void> save(PortalAccount account) async {
    state = account;
    await ref.read(portalSessionStoreProvider).write(account);
  }

  Future<void> clear({String? rememberedEmail}) async {
    state = null;
    await ref.read(portalSessionStoreProvider).clear(
      rememberedEmail: rememberedEmail,
    );
  }
}
