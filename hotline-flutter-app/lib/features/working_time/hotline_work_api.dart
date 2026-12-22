import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../auth/portal_auth.dart';
import '../splash/demo_session.dart';
import 'work_time.dart';

class HotlineWorkException implements Exception {
  HotlineWorkException(this.message);

  final String message;
}

class WorkPresence {
  const WorkPresence({
    required this.recruiterId,
    required this.name,
    required this.status,
    required this.todaySeconds,
    required this.callingSeconds,
    this.breakReason,
    this.startedAt,
  });

  final String recruiterId;
  final String name;
  final String status;
  final String? breakReason;
  final DateTime? startedAt;
  final int todaySeconds;
  final int callingSeconds;

  String get statusLabel => switch (status) {
    'on_call' => 'On a call',
    'break' => 'On break',
    'working' => 'Working',
    _ => 'Off shift',
  };
}

abstract class HotlineWorkApi {
  Future<WorkTimeState> load({required String token});

  Future<WorkTimeState> start({required String token});

  Future<WorkTimeState> end({required String token});

  Future<WorkTimeState> pause({required String token, required DateTime at});

  Future<WorkTimeState?> beat({required String token, required String activity});

  Future<WorkTimeState> startBreak({required String token, required String reason});

  Future<WorkTimeState> resume({required String token});

  Future<WorkTimeState> mark({required String token, required String activity});

  Future<WorkTimeState> phase({
    required String token,
    required String activity,
    DateTime? openedAt,
    DateTime? connectedAt,
    DateTime? endedAt,
  });

  Future<List<WorkPresence>> team({required String token});
}

final hotlineWorkApiProvider = Provider<HotlineWorkApi>((ref) {
  final api = HttpHotlineWorkApi(
    baseUrl: ref.watch(apiBaseUrlProvider),
    onSessionRejected: () => signOutRejectedPortalSession(ref),
  );
  ref.onDispose(api.close);
  return api;
});

final hotlineWorkTeamProvider = FutureProvider<List<WorkPresence>>((ref) async {
  final account = ref.watch(portalAccountProvider);
  if (account == null) return const [];
  return ref.watch(hotlineWorkApiProvider).team(token: account.accessToken);
});

class HttpHotlineWorkApi implements HotlineWorkApi {
  HttpHotlineWorkApi({
    http.Client? client,
    this.baseUrl = portalApiBaseUrl,
    this.onSessionRejected,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;
  final String baseUrl;
  final void Function()? onSessionRejected;

  @override
  Future<WorkTimeState> load({required String token}) async {
    return _state(await _send('GET', '/hotline-queue/work', token: token));
  }

  @override
  Future<WorkTimeState> start({required String token}) async {
    return _state(await _send('POST', '/hotline-queue/work/start', token: token));
  }

  @override
  Future<WorkTimeState> end({required String token}) async {
    return _state(await _send('POST', '/hotline-queue/work/end', token: token));
  }

  @override
  Future<WorkTimeState?> beat({
    required String token,
    required String activity,
  }) async {
    final body = await _send(
      'POST',
      '/hotline-queue/work/heartbeat',
      token: token,
      payload: {'activity': activity},
    );
    final data = body['data'];
    if (data is Map && data['shifts'] is List) return _state(body);
    return null;
  }

  @override
  Future<WorkTimeState> pause({required String token, required DateTime at}) async {
    return _state(
      await _send(
        'POST',
        '/hotline-queue/work/pause',
        token: token,
        payload: {'at': at.toUtc().toIso8601String()},
      ),
    );
  }

  @override
  Future<WorkTimeState> startBreak({
    required String token,
    required String reason,
  }) async {
    return _state(
      await _send(
        'POST',
        '/hotline-queue/work/break',
        token: token,
        payload: {'reason': reason},
      ),
    );
  }

  @override
  Future<WorkTimeState> resume({required String token}) async {
    return _state(await _send('POST', '/hotline-queue/work/resume', token: token));
  }

  @override
  Future<WorkTimeState> mark({
    required String token,
    required String activity,
  }) async {
    return _state(
      await _send(
        'POST',
        '/hotline-queue/work/activity',
        token: token,
        payload: {'activity': activity},
      ),
    );
  }

  @override
  Future<WorkTimeState> phase({
    required String token,
    required String activity,
    DateTime? openedAt,
    DateTime? connectedAt,
    DateTime? endedAt,
  }) async {
    return _state(
      await _send(
        'POST',
        '/hotline-queue/work/phase',
        token: token,
        payload: {
          'phase': activity,
          if (openedAt != null) 'openedAt': openedAt.toUtc().toIso8601String(),
          if (connectedAt != null)
            'connectedAt': connectedAt.toUtc().toIso8601String(),
          if (endedAt != null) 'endedAt': endedAt.toUtc().toIso8601String(),
        },
      ),
    );
  }

  @override
  Future<List<WorkPresence>> team({required String token}) async {
    final body = await _send('GET', '/hotline-queue/work/team', token: token);
    return workTeamFromJson(body);
  }

  WorkTimeState _state(Map<String, Object?> body) => workShiftsFromJson(body);

  Future<Map<String, Object?>> _send(
    String method,
    String path, {
    required String token,
    Map<String, Object?>? payload,
  }) async {
    final root = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final http.Response response;
    try {
      final request = http.Request(method, Uri.parse('$root$path'));
      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        if (payload != null) 'Content-Type': 'application/json',
      });
      if (payload != null) request.body = jsonEncode(payload);
      final streamed = await _client.send(request);
      response = await http.Response.fromStream(streamed);
    } catch (_) {
      throw HotlineWorkException('The GigKaro server could not be reached.');
    }

    Map<String, Object?> body = {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) body = Map<String, Object?>.from(decoded);
      } catch (_) {
        throw HotlineWorkException('Working time could not be read.');
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (portalSessionWasRejected(response.statusCode)) {
        onSessionRejected?.call();
      }
      throw HotlineWorkException(
        apiErrorMessage(body, 'Working time could not be saved.'),
      );
    }
    return body;
  }

  void close() {
    if (_ownsClient) _client.close();
  }
}

WorkTimeState workShiftsFromJson(Map<String, Object?> json) {
  final data = json['data'];
  if (data is! Map) {
    throw HotlineWorkException('Working time could not be read.');
  }
  final raw = data['shifts'];
  if (raw is! List) return const WorkTimeState();
  return WorkTimeState(
    shifts: [
      for (final item in raw)
        if (item is Map) _shift(Map<String, Object?>.from(item)),
    ].whereType<WorkShift>().toList(),
  );
}

List<WorkPresence> workTeamFromJson(Map<String, Object?> json) {
  final data = json['data'];
  if (data is! Map) {
    throw HotlineWorkException('Working time could not be read.');
  }
  final raw = data['items'];
  if (raw is! List) return const [];
  return [
    for (final item in raw)
      if (item is Map) _presence(Map<String, Object?>.from(item)),
  ].whereType<WorkPresence>().toList();
}

WorkShift? _shift(Map<String, Object?> json) {
  final id = json['id']?.toString();
  final recruiterId = json['recruiterId']?.toString();
  final startedAt = _time(json['startedAt']);
  if (id == null || recruiterId == null || startedAt == null) return null;
  final segments = json['segments'];
  return WorkShift(
    id: id,
    recruiterId: recruiterId,
    startedAt: startedAt,
    endedAt: _time(json['endedAt']),
    segments: [
      if (segments is List)
        for (final segment in segments)
          if (segment is Map) _segment(Map<String, Object?>.from(segment)),
    ].whereType<WorkSegment>().toList(),
  );
}

WorkSegment? _segment(Map<String, Object?> json) {
  final id = json['id']?.toString();
  final startedAt = _time(json['startedAt']);
  if (id == null || startedAt == null) return null;
  return WorkSegment(
    id: id,
    activity: _activity(json['activity']?.toString()),
    startedAt: startedAt,
    endedAt: _time(json['endedAt']),
    breakReason: json['breakReason']?.toString(),
  );
}

WorkPresence? _presence(Map<String, Object?> json) {
  final recruiterId = json['recruiterId']?.toString();
  final name = json['name']?.toString();
  if (recruiterId == null || name == null) return null;
  return WorkPresence(
    recruiterId: recruiterId,
    name: name,
    status: json['status']?.toString() ?? 'off',
    breakReason: json['breakReason']?.toString(),
    startedAt: _time(json['startedAt']),
    todaySeconds: json['todaySeconds'] is num
        ? (json['todaySeconds'] as num).round()
        : 0,
    callingSeconds: json['callingSeconds'] is num
        ? (json['callingSeconds'] as num).round()
        : 0,
  );
}

WorkActivity _activity(String? name) {
  for (final activity in WorkActivity.values) {
    if (activity.name == name) return activity;
  }
  return WorkActivity.idle;
}

DateTime? _time(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value)?.toLocal();
}
