import 'dart:convert';

import 'package:http/http.dart' as http;

import '../auth/portal_auth.dart';
import '../splash/demo_session.dart';

/// Thin client for portal Live Active Users heartbeats.
class ActiveUserApi {
  ActiveUserApi({
    http.Client? client,
    this.baseUrl = portalApiBaseUrl,
    this.onSessionRejected,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;
  final String baseUrl;
  final void Function()? onSessionRejected;

  Future<void> update({
    required String token,
    required String currentPage,
  }) {
    return _send(
      'POST',
      '/active-users/update',
      token: token,
      payload: {
        'currentPage': currentPage,
        'source': 'recruit_app',
      },
    );
  }

  Future<void> offline({required String token}) {
    return _send(
      'POST',
      '/active-users/offline',
      token: token,
      // Only clear presence owned by the app — don't wipe an active web session.
      payload: {'source': 'recruit_app'},
    );
  }

  Future<void> _send(
    String method,
    String path, {
    required String token,
    Map<String, Object?>? payload,
  }) async {
    final root = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    try {
      final request = http.Request(method, Uri.parse('$root$path'));
      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        if (payload != null) 'Content-Type': 'application/json',
      });
      if (payload != null) request.body = jsonEncode(payload);
      final streamed = await _client.send(request);
      final response = await http.Response.fromStream(streamed);
      if (portalSessionWasRejected(response.statusCode)) {
        onSessionRejected?.call();
      }
      // Presence is best-effort; ignore non-auth failures.
    } catch (_) {
      // Ignore offline / transient network errors.
    }
  }

  void close() {
    if (_ownsClient) _client.close();
  }
}
