import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../data/models/call_disposition.dart';
import '../../data/models/call_record.dart';
import '../../data/models/calling_queue.dart';
import '../../data/models/callback.dart';
import '../../data/models/candidate.dart';
import '../../data/models/job.dart';
import '../auth/portal_auth.dart';
import '../callbacks/callback_board.dart';
import '../jobs/job_calling.dart';
import '../splash/demo_session.dart';
import '../team/hotline_team.dart';
import 'queue_board.dart';

class HotlineQueueException implements Exception {
  HotlineQueueException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;
}

const queueItemAlreadyClosedMessage = 'This queue item is already closed.';

bool queueItemAlreadyClosed(String? message) =>
    message == queueItemAlreadyClosedMessage;

class HotlineQueuePayload {
  const HotlineQueuePayload({
    required this.rows,
    required this.pending,
    required this.completedToday,
    required this.callbacksDue,
    required this.priorityLeads,
    required this.categoryCounts,
    this.page = 1,
    this.total = 0,
    this.hasMore = false,
  });

  final List<QueueRow> rows;
  final int pending;
  final int completedToday;
  final int callbacksDue;
  final int priorityLeads;
  final Map<QueueCategory, int> categoryCounts;
  final int page;
  final int total;
  final bool hasMore;
}

abstract class HotlineQueueApi {
  Future<HotlineQueuePayload> list({
    required String token,
    int page = 1,
    int limit = 20,
    String? category,
    String? search,
    String? metric,
    String? disposition,
  });

  Future<void> start({required String token, required String id});

  Future<void> release({required String token, required String id});

  Future<void> saveOutcome({
    required String token,
    required String id,
    required String disposition,
    String? note,
    DateTime? nextAttemptAt,
    String? clientCallId,
    DateTime? startedAt,
    DateTime? endedAt,
    DateTime? connectedAt,
    String? lineOutcome,
    String? dialedNumber,
    bool incoming = false,
    bool revise = false,
    String? callId,
  });

  Future<List<PortalCallback>> callbacks({required String token});

  Future<List<JobSummary>> assignedJobs({required String token});

  Future<List<HotlineTeamMember>> team({required String token});

  Future<HotlineCallPage> calls({
    required String token,
    DateTime? from,
    DateTime? to,
    int? page,
    int? limit,
    String? query,
    String? tab,
  });

  Future<Map<String, Object?>> stats({
    required String token,
    required DateTime from,
    required DateTime to,
  });

  Future<void> logCall({
    required String token,
    required PortalRecentCallDraft draft,
  });

  Future<void> reviseCall({
    required String token,
    required String id,
    required String disposition,
    String? note,
    DateTime? nextAttemptAt,
    String? company,
    String? source,
  });

  Future<void> scheduleCallback({
    required String token,
    required String id,
    required DateTime dueAt,
    required String reason,
  });

  Future<void> createCallbackByPhone({
    required String token,
    required String phone,
    required DateTime dueAt,
    String name = '',
    String company = '',
    String source = '',
  });

  Future<void> rescheduleCallback({
    required String token,
    required String id,
    required DateTime dueAt,
    required String reason,
  });

  Future<void> cancelCallback({required String token, required String id});

  Future<void> clearCallbackIndicators({
    required String token,
    required List<String> ids,
  });
}

final hotlineQueueApiProvider = Provider<HotlineQueueApi>((ref) {
  final client = HttpHotlineQueueApi(
    baseUrl: ref.watch(apiBaseUrlProvider),
    onSessionRejected: () => signOutRejectedPortalSession(ref),
  );
  ref.onDispose(client.close);
  return client;
});

class HttpHotlineQueueApi implements HotlineQueueApi {
  HttpHotlineQueueApi({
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
  Future<HotlineQueuePayload> list({
    required String token,
    int page = 1,
    int limit = 20,
    String? category,
    String? search,
    String? metric,
    String? disposition,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (category != null && category.isNotEmpty) 'category': category,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (metric != null && metric.isNotEmpty) 'metric': metric,
      if (disposition != null && disposition.isNotEmpty) 'disposition': disposition,
    };
    final body = await _send(
      'GET',
      '/hotline-queue',
      token: token,
      query: query,
    );
    return hotlineQueueFromJson(body);
  }

  @override
  Future<void> start({required String token, required String id}) {
    return _send('POST', '/hotline-queue/$id/start', token: token);
  }

  @override
  Future<void> release({required String token, required String id}) {
    return _send('POST', '/hotline-queue/$id/release', token: token);
  }

  @override
  Future<void> saveOutcome({
    required String token,
    required String id,
    required String disposition,
    String? note,
    DateTime? nextAttemptAt,
    String? clientCallId,
    DateTime? startedAt,
    DateTime? endedAt,
    DateTime? connectedAt,
    String? lineOutcome,
    String? dialedNumber,
    bool incoming = false,
    bool revise = false,
    String? callId,
  }) {
    return _send(
      'POST',
      '/hotline-queue/$id/outcome',
      token: token,
      payload: {
        'disposition': disposition,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        if (nextAttemptAt != null)
          'nextAttemptAt': nextAttemptAt.toUtc().toIso8601String(),
        if (clientCallId != null && clientCallId.isNotEmpty)
          'clientCallId': clientCallId,
        if (startedAt != null) 'startedAt': startedAt.toUtc().toIso8601String(),
        if (endedAt != null) 'endedAt': endedAt.toUtc().toIso8601String(),
        if (connectedAt != null)
          'connectedAt': connectedAt.toUtc().toIso8601String(),
        if (lineOutcome != null) 'lineOutcome': lineOutcome,
        if (dialedNumber != null && dialedNumber.isNotEmpty)
          'dialedNumber': dialedNumber,
        if (incoming) 'incoming': true,
        if (revise) 'revise': true,
        if (callId != null && callId.isNotEmpty) 'callId': callId,
      },
    );
  }

  @override
  Future<Map<String, Object?>> stats({
    required String token,
    required DateTime from,
    required DateTime to,
  }) async {
    return _send(
      'GET',
      '/hotline-queue/stats',
      token: token,
      query: {
        'from': from.toUtc().toIso8601String(),
        'to': to.toUtc().toIso8601String(),
      },
    );
  }

  @override
  Future<HotlineCallPage> calls({
    required String token,
    DateTime? from,
    DateTime? to,
    int? page,
    int? limit,
    String? query,
    String? tab,
  }) async {
    final ranged = from != null && to != null;
    final search = query?.trim() ?? '';
    final params = <String, String>{
      if (ranged) 'from': from.toUtc().toIso8601String(),
      if (ranged) 'to': to.toUtc().toIso8601String(),
      if (page != null) 'page': '$page',
      if (page != null) 'limit': '${limit ?? 20}',
      if (search.isNotEmpty) 'q': search,
      if (tab != null && tab.isNotEmpty && tab != 'all') 'tab': tab,
    };
    final body = await _send(
      'GET',
      '/hotline-queue/calls',
      token: token,
      query: params.isEmpty ? null : params,
    );
    return hotlineCallPageFromJson(body);
  }

  @override
  Future<void> logCall({
    required String token,
    required PortalRecentCallDraft draft,
  }) {
    return _send(
      'POST',
      '/hotline-queue/calls',
      token: token,
      payload: draft.toJson(),
    );
  }

  @override
  Future<void> reviseCall({
    required String token,
    required String id,
    required String disposition,
    String? note,
    DateTime? nextAttemptAt,
    String? company,
    String? source,
  }) {
    return _send(
      'POST',
      '/hotline-queue/calls/$id/status',
      token: token,
      payload: {
        'disposition': disposition,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        if (nextAttemptAt != null)
          'nextAttemptAt': nextAttemptAt.toUtc().toIso8601String(),
        if (company != null && company.trim().isNotEmpty)
          'companyName': company.trim(),
        if (source != null && source.trim().isNotEmpty) 'source': source.trim(),
      },
    );
  }

  @override
  Future<List<JobSummary>> assignedJobs({required String token}) async {
    final body = await _send(
      'GET',
      '/hotline-queue/jobs/assigned',
      token: token,
    );
    return assignedJobSummariesFromJson(body);
  }

  @override
  Future<List<HotlineTeamMember>> team({required String token}) async {
    final body = await _send('GET', '/hotline-queue/team', token: token);
    return hotlineTeamFromJson(body);
  }

  @override
  Future<List<PortalCallback>> callbacks({required String token}) async {
    final body = await _send('GET', '/hotline-queue/callbacks', token: token);
    return hotlineCallbacksFromJson(body);
  }

  @override
  Future<void> scheduleCallback({
    required String token,
    required String id,
    required DateTime dueAt,
    required String reason,
  }) {
    return _send(
      'POST',
      '/hotline-queue/$id/callback',
      token: token,
      payload: {
        'dueAt': dueAt.toUtc().toIso8601String(),
        'reason': reason.trim(),
      },
    );
  }

  @override
  Future<void> createCallbackByPhone({
    required String token,
    required String phone,
    required DateTime dueAt,
    String name = '',
    String company = '',
    String source = '',
  }) {
    return _send(
      'POST',
      '/hotline-queue/callbacks',
      token: token,
      payload: {
        'phone': phone,
        'dueAt': dueAt.toUtc().toIso8601String(),
        if (name.trim().isNotEmpty) 'candidateName': name.trim(),
        if (company.trim().isNotEmpty) 'companyName': company.trim(),
        if (source.trim().isNotEmpty) 'source': source.trim(),
      },
    );
  }

  @override
  Future<void> rescheduleCallback({
    required String token,
    required String id,
    required DateTime dueAt,
    required String reason,
  }) {
    return _send(
      'POST',
      '/hotline-queue/$id/callback/reschedule',
      token: token,
      payload: {
        'dueAt': dueAt.toUtc().toIso8601String(),
        'reason': reason.trim(),
      },
    );
  }

  @override
  Future<void> cancelCallback({required String token, required String id}) {
    return _send('POST', '/hotline-queue/$id/callback/cancel', token: token);
  }

  @override
  Future<void> clearCallbackIndicators({
    required String token,
    required List<String> ids,
  }) {
    return _send(
      'POST',
      '/hotline-queue/callbacks/clear',
      token: token,
      payload: {'ids': ids},
    );
  }

  Future<Map<String, Object?>> _send(
    String method,
    String path, {
    required String token,
    Map<String, Object?>? payload,
    Map<String, String>? query,
  }) async {
    final root = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final http.Response response;
    try {
      final request = http.Request(
        method,
        Uri.parse('$root$path').replace(queryParameters: query),
      );
      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
        if (payload != null) 'Content-Type': 'application/json',
      });
      if (payload != null) request.body = jsonEncode(payload);
      final streamed = await _client.send(request);
      response = await http.Response.fromStream(streamed);
    } catch (_) {
      throw HotlineQueueException('The GigKaro server could not be reached.');
    }

    Map<String, Object?> body = {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) body = Map<String, Object?>.from(decoded);
      } catch (_) {
        throw HotlineQueueException('The queue response could not be read.');
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (portalSessionWasRejected(response.statusCode)) {
        onSessionRejected?.call();
      }
      throw HotlineQueueException(
        apiErrorMessage(body, 'The queue could not be updated.'),
        statusCode: response.statusCode,
      );
    }
    return body;
  }

  void close() {
    if (_ownsClient) _client.close();
  }
}

HotlineQueuePayload hotlineQueueFromJson(Map<String, Object?> json) {
  final data = json['data'];
  if (data is! Map) {
    throw HotlineQueueException('The queue response could not be read.');
  }
  final summary = data['summary'];
  final items = data['items'];
  if (summary is! Map || items is! List) {
    throw HotlineQueueException('The queue response could not be read.');
  }
  final counts = <QueueCategory, int>{};
  final rawCounts = summary['categoryCounts'];
  if (rawCounts is List) {
    for (final row in rawCounts) {
      if (row is! Map) continue;
      final category = _category(row['category']);
      if (category == null) continue;
      counts[category] = _int(row['count']);
    }
  }
  return HotlineQueuePayload(
    rows: [
      for (final item in items)
        if (item is Map) _row(Map<String, Object?>.from(item)),
    ].whereType<QueueRow>().toList(),
    pending: _int(summary['pending']),
    completedToday: _int(summary['completedToday']),
    callbacksDue: _int(summary['callbacksDue']),
    priorityLeads: _int(summary['priorityLeads']),
    categoryCounts: counts,
    page: _int(data['page']),
    total: _int(data['total']),
    hasMore: data['hasMore'] == true,
  );
}

QueueRow? _row(Map<String, Object?> json) {
  final id = json['id']?.toString() ?? '';
  final name = json['candidateName'];
  if (id.isEmpty || name is! String || name.trim().isEmpty) return null;
  final phone = json['phone']?.toString() ?? '';
  final city = _text(json['city']);
  final title = _text(json['candidateTitle']);
  final jobTitle = _text(json['jobTitle']);
  final company = _text(json['companyName']);
  final category = _category(json['category']) ?? QueueCategory.newApplications;
  final status = _status(json['status']) ?? QueueEntryStatus.waiting;
  final appliedAt = DateTime.tryParse('${json['appliedAt']}') ?? DateTime.now();
  final nextAttemptAt = DateTime.tryParse('${json['nextAttemptAt']}');
  final updatedAt =
      DateTime.tryParse('${json['updatedAt']}') ??
      DateTime.tryParse('${json['completedAt']}') ??
      appliedAt;
  final disposition = _disposition(json['lastDisposition']);
  final note = _text(json['note']);
  return QueueRow(
    entry: QueueEntry(
      id: id,
      candidateId: id,
      priority: _int(json['priority'], fallback: 3),
      status: status,
      attemptCount: _int(json['attemptCount']),
      category: category,
      appliedAt: appliedAt,
      nextAttemptAt: nextAttemptAt,
      skipReason: _text(json['skipReason']),
    ),
    candidate: Candidate(
      id: id,
      name: name.trim(),
      phone: phone,
      city: city ?? '',
      email: '',
      experienceMonths: 0,
      currentTitle: title ?? '—',
      noticePeriod: '—',
      skills: const [],
      source: _text(json['sourceType']) ?? '',
    ),
    job: Job(
      id: _text(json['sourceId']) ?? id,
      title: jobTitle ?? 'Open role',
      company: company ?? '',
      city: city ?? '',
      employmentType: '',
      openings: 0,
      shift: '',
      experienceLabel: '',
      salaryBand: '—',
    ),
    lastCall: disposition == null
        ? null
        : CallRecord(
            id: 'queue_$id',
            recruiterId: json['assignedToUserId']?.toString() ?? '',
            candidateId: id,
            jobId: id,
            startedAt: updatedAt,
            endedAt: updatedAt,
            outcome: CallOutcome.connected,
            disposition: disposition,
            note: note,
            recruiterReported: true,
          ),
    callback: null,
  );
}

QueueCategory? _category(Object? raw) {
  final value = raw?.toString();
  for (final category in QueueCategory.values) {
    if (category.name == value) return category;
  }
  return null;
}

QueueEntryStatus? _status(Object? raw) {
  final value = raw?.toString();
  for (final status in QueueEntryStatus.values) {
    if (status.name == value) return status;
  }
  return null;
}

CallDisposition? _disposition(Object? raw) {
  final value = raw?.toString();
  if (value == null || value.isEmpty || value == 'null') return null;
  for (final disposition in CallDisposition.values) {
    if (disposition.name == value) return disposition;
  }
  return null;
}

String? _text(Object? raw) {
  if (raw == null) return null;
  final value = raw.toString().trim();
  if (value.isEmpty || value == 'null') return null;
  return value;
}

int _int(Object? raw, {int fallback = 0}) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse('$raw') ?? fallback;
}

List<PortalCallback> hotlineCallbacksFromJson(Map<String, Object?> json) {
  final data = json['data'];
  if (data is! Map) {
    throw HotlineQueueException('The callback response could not be read.');
  }
  final items = data['items'];
  if (items is! List) {
    throw HotlineQueueException('The callback response could not be read.');
  }
  return [
    for (final item in items)
      if (item is Map) _portalCallback(Map<String, Object?>.from(item)),
  ].whereType<PortalCallback>().toList();
}

PortalCallback? _portalCallback(Map<String, Object?> json) {
  final id = json['id']?.toString() ?? '';
  final name = json['candidateName'];
  final due = DateTime.tryParse('${json['dueAt']}');
  if (id.isEmpty || name is! String || name.trim().isEmpty || due == null) {
    return null;
  }
  final status = switch (json['status']?.toString()) {
    'completed' => CallbackStatus.completed,
    'cancelled' => CallbackStatus.cancelled,
    _ => CallbackStatus.open,
  };
  final disposition = _disposition(json['lastDisposition']);
  final history = <CallbackRevision>[];
  final rawHistory = json['history'];
  if (rawHistory is List) {
    for (final revision in rawHistory) {
      if (revision is! Map) continue;
      final at = DateTime.tryParse('${revision['at']}');
      final previous = DateTime.tryParse('${revision['previousDueAt']}');
      final next = DateTime.tryParse('${revision['dueAt']}');
      final reason = revision['reason']?.toString().trim() ?? '';
      if (at == null || previous == null || next == null || reason.isEmpty) {
        continue;
      }
      history.add(
        CallbackRevision(
          at: at.toLocal(),
          previousDueAt: previous.toLocal(),
          dueAt: next.toLocal(),
          reason: reason,
          actorId: revision['actorId']?.toString() ?? '',
        ),
      );
    }
  }
  return PortalCallback(
    id: id,
    assigneeId: json['assignedToUserId']?.toString() ?? '',
    assigneeName: _text(json['assigneeName']) ?? 'Recruiter',
    candidateName: name.trim(),
    phone: json['phone']?.toString() ?? '',
    jobTitle: _text(json['jobTitle']) ?? '',
    company: _text(json['companyName']) ?? '',
    dueAt: due.toLocal(),
    reason: _text(json['reason']) ?? 'Callback',
    status: status,
    previousOutcome: disposition?.label ?? 'No calls yet',
    indicatorCleared: json['overdueIndicatorCleared'] == true,
    history: history,
  );
}

String dialerSourceLabel(String id) {
  return switch (id) {
    'apna' => 'Apna',
    'jobhe' => 'Jobhe',
    'workIndia' => 'Work India',
    'excel' => 'Excel',
    'hotLead' => 'Hot leads',
    _ => id,
  };
}

class PortalRecentCall {
  const PortalRecentCall({
    required this.id,
    required this.queueItemId,
    required this.candidateName,
    required this.phone,
    required this.jobTitle,
    required this.company,
    this.source = '',
    required this.startedAt,
    required this.endedAt,
    required this.connectedAt,
    required this.lineOutcome,
    required this.disposition,
    required this.incoming,
    this.note = '',
  });

  final String id;
  final String? queueItemId;
  final String candidateName;
  final String phone;
  final String jobTitle;
  final String company;
  final String source;
  final DateTime startedAt;
  final DateTime endedAt;
  final DateTime? connectedAt;
  final CallOutcome lineOutcome;
  final CallDisposition? disposition;
  final bool incoming;
  final String note;

  Duration get talkTime {
    final connected = connectedAt;
    if (connected == null) return Duration.zero;
    final delta = endedAt.difference(connected);
    return delta.isNegative ? Duration.zero : delta;
  }

  String get outcomeLabel => disposition?.label ?? lineOutcome.label;

  String get jobLabel {
    final sourceLabel = dialerSourceLabel(source);
    final companyLine = [
      company,
      sourceLabel,
    ].where((part) => part.isNotEmpty).join(' · ');
    if (jobTitle.isEmpty && companyLine.isEmpty) return 'Not on a job';
    if (companyLine.isEmpty) return jobTitle;
    if (jobTitle.isEmpty) return companyLine;
    return '$jobTitle · $companyLine';
  }
}

class PortalRecentCallDraft {
  const PortalRecentCallDraft({
    required this.clientCallId,
    required this.candidateName,
    required this.phone,
    required this.startedAt,
    required this.endedAt,
    this.connectedAt,
    this.jobTitle,
    this.company,
    this.source,
    this.lineOutcome = 'connected',
    this.disposition,
    this.note,
    this.dialedNumber,
    this.incoming = false,
  });

  final String clientCallId;
  final String candidateName;
  final String phone;
  final DateTime startedAt;
  final DateTime endedAt;
  final DateTime? connectedAt;
  final String? jobTitle;
  final String? company;
  final String? source;
  final String lineOutcome;
  final String? disposition;
  final String? note;
  final String? dialedNumber;
  final bool incoming;

  Map<String, Object?> toJson() {
    return {
      'clientCallId': clientCallId,
      'candidateName': candidateName,
      'phone': phone,
      'startedAt': startedAt.toUtc().toIso8601String(),
      'endedAt': endedAt.toUtc().toIso8601String(),
      if (connectedAt != null)
        'connectedAt': connectedAt!.toUtc().toIso8601String(),
      if (jobTitle != null && jobTitle!.trim().isNotEmpty)
        'jobTitle': jobTitle!.trim(),
      if (company != null && company!.trim().isNotEmpty)
        'companyName': company!.trim(),
      if (source != null && source!.trim().isNotEmpty) 'source': source!.trim(),
      'lineOutcome': lineOutcome,
      if (disposition != null) 'disposition': disposition,
      if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
      if (dialedNumber != null && dialedNumber!.isNotEmpty)
        'dialedNumber': dialedNumber,
      if (incoming) 'incoming': true,
    };
  }
}

class HotlineCallPage {
  const HotlineCallPage({
    required this.items,
    this.page = 1,
    this.total = 0,
    this.hasMore = false,
    this.allCount = 0,
    this.incomingCount = 0,
    this.outgoingCount = 0,
    this.missedCount = 0,
  });

  final List<PortalRecentCall> items;
  final int page;
  final int total;
  final bool hasMore;
  final int allCount;
  final int incomingCount;
  final int outgoingCount;
  final int missedCount;
}

HotlineCallPage hotlineCallPageFromJson(Map<String, Object?> json) {
  final data = json['data'];
  final raw = data is Map
      ? Map<String, Object?>.from(data)
      : <String, Object?>{};
  int number(Object? value) => value is num ? value.round() : 0;
  final counts = raw['counts'];
  final countMap = counts is Map
      ? Map<String, Object?>.from(counts)
      : <String, Object?>{};
  return HotlineCallPage(
    items: hotlineCallsFromJson(json),
    page: number(raw['page']),
    total: number(raw['total']),
    hasMore: raw['hasMore'] == true,
    allCount: number(countMap['all']),
    incomingCount: number(countMap['incoming']),
    outgoingCount: number(countMap['outgoing']),
    missedCount: number(countMap['missed']),
  );
}

List<PortalRecentCall> hotlineCallsFromJson(Map<String, Object?> json) {
  final data = json['data'];
  if (data is! Map) {
    throw HotlineQueueException('The recent calls response could not be read.');
  }
  final items = data['items'];
  if (items is! List) {
    throw HotlineQueueException('The recent calls response could not be read.');
  }
  return [
    for (final item in items)
      if (item is Map) _portalCall(Map<String, Object?>.from(item)),
  ].whereType<PortalRecentCall>().toList();
}

PortalRecentCall? _portalCall(Map<String, Object?> json) {
  final id = json['id']?.toString() ?? '';
  final name = json['candidateName'];
  final started = DateTime.tryParse('${json['startedAt']}');
  final ended = DateTime.tryParse('${json['endedAt']}');
  if (id.isEmpty || name is! String || name.trim().isEmpty) return null;
  if (started == null || ended == null) return null;
  return PortalRecentCall(
    id: id,
    queueItemId: _text(json['queueItemId']),
    candidateName: name.trim(),
    phone: json['phone']?.toString() ?? '',
    jobTitle: _text(json['jobTitle']) ?? '',
    company: _text(json['companyName']) ?? '',
    source: _text(json['source']) ?? '',
    startedAt: started.toLocal(),
    endedAt: ended.toLocal(),
    connectedAt: DateTime.tryParse('${json['connectedAt']}')?.toLocal(),
    lineOutcome: _lineOutcome(json['lineOutcome']),
    disposition: _disposition(json['disposition']),
    incoming: json['incoming'] == true,
    note: _text(json['note']) ?? '',
  );
}

CallOutcome _lineOutcome(Object? raw) {
  final value = raw?.toString();
  for (final outcome in CallOutcome.values) {
    if (outcome.name == value) return outcome;
  }
  return CallOutcome.connected;
}
