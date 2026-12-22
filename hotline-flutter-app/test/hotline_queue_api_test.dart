import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:gigkaro_hotline/data/models/calling_queue.dart';
import 'package:gigkaro_hotline/features/queue/hotline_queue_api.dart';

void main() {
  test('queue list reads rows and sends the portal token', () async {
    late http.Request sent;
    final api = HttpHotlineQueueApi(
      baseUrl: 'http://localhost:5001/api',
      client: MockClient((request) async {
        sent = request;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'summary': {
                'pending': 1,
                'completedToday': 2,
                'callbacksDue': 0,
                'priorityLeads': 1,
                'categoryCounts': [
                  {'category': 'newApplications', 'count': 1},
                ],
              },
              'items': [
                {
                  'id': 'queue_1',
                  'assignedToUserId': 'user_1',
                  'candidateName': 'Asha Menon',
                  'phone': '9876543210',
                  'city': 'Kochi',
                  'candidateTitle': 'Nurse',
                  'jobTitle': 'Staff Nurse',
                  'companyName': 'City Hospital',
                  'status': 'waiting',
                  'category': 'newApplications',
                  'priority': 1,
                  'attemptCount': 0,
                  'appliedAt': '2026-10-08T10:00:00.000Z',
                  'lastDisposition': null,
                },
              ],
            },
          }),
          200,
        );
      }),
    );

    final payload = await api.list(token: 'token-1');

    expect(sent.method, 'GET');
    expect(sent.url.path, '/api/hotline-queue');
    expect(sent.url.queryParameters['page'], '1');
    expect(sent.url.queryParameters['limit'], '20');
    expect(sent.headers['authorization'], 'Bearer token-1');
    expect(payload.hasMore, isFalse);
    expect(payload.pending, 1);
    expect(payload.completedToday, 2);
    expect(payload.priorityLeads, 1);
    expect(payload.categoryCounts[QueueCategory.newApplications], 1);
    expect(payload.rows.single.candidate.name, 'Asha Menon');
    expect(payload.rows.single.candidate.phone, '9876543210');
    expect(payload.rows.single.job.title, 'Staff Nurse');
    expect(payload.rows.single.entry.status, QueueEntryStatus.waiting);
  });

  test('saving an outcome posts the disposition', () async {
    late http.Request sent;
    final api = HttpHotlineQueueApi(
      baseUrl: 'http://localhost:5001/api',
      client: MockClient((request) async {
        sent = request;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {'item': {}},
          }),
          200,
        );
      }),
    );

    await api.saveOutcome(
      token: 'token-1',
      id: 'queue_1',
      disposition: 'callbackRequested',
      note: 'Call after lunch',
      nextAttemptAt: DateTime.utc(2026, 10, 8, 12),
    );

    expect(sent.method, 'POST');
    expect(sent.url.path, '/api/hotline-queue/queue_1/outcome');
    expect(jsonDecode(sent.body), {
      'disposition': 'callbackRequested',
      'note': 'Call after lunch',
      'nextAttemptAt': '2026-10-08T12:00:00.000Z',
    });
  });

  test('recent calls are read newest first from the server list', () async {
    late http.Request sent;
    final api = HttpHotlineQueueApi(
      baseUrl: 'http://localhost:5001/api',
      client: MockClient((request) async {
        sent = request;
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'items': [
                {
                  'id': 'call_1',
                  'queueItemId': 'queue_1',
                  'candidateName': 'Asha Menon',
                  'phone': '9876543210',
                  'jobTitle': 'Staff Nurse',
                  'companyName': 'City Hospital',
                  'startedAt': '2026-10-09T06:00:00.000Z',
                  'endedAt': '2026-10-09T06:04:00.000Z',
                  'connectedAt': '2026-10-09T06:01:00.000Z',
                  'lineOutcome': 'connected',
                  'disposition': 'interested',
                  'incoming': false,
                },
              ],
            },
          }),
          200,
        );
      }),
    );

    final calls = await api.calls(token: 'token-1');

    expect(sent.method, 'GET');
    expect(sent.url.path, '/api/hotline-queue/calls');
    expect(sent.url.queryParameters.containsKey('page'), isFalse);
    expect(calls.items.single.candidateName, 'Asha Menon');
    expect(calls.items.single.queueItemId, 'queue_1');
    expect(calls.items.single.outcomeLabel, 'Interested');
    expect(calls.items.single.talkTime, const Duration(minutes: 3));
    expect(calls.items.single.jobLabel, 'Staff Nurse · City Hospital');
    expect(calls.hasMore, isFalse);
  });

  test('a rejected login token signs the recruiter out', () async {
    var signedOut = false;
    final api = HttpHotlineQueueApi(
      baseUrl: 'http://localhost:5001/api',
      onSessionRejected: () => signedOut = true,
      client: MockClient((request) async {
        return http.Response(
          jsonEncode({
            'status': 'fail',
            'message': 'Invalid token or token type.',
          }),
          401,
        );
      }),
    );

    await expectLater(
      api.list(token: 'stale-token'),
      throwsA(isA<HotlineQueueException>()),
    );
    expect(signedOut, isTrue);
  });
}
