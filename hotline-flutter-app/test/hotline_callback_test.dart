import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:gigkaro_hotline/data/models/callback.dart';
import 'package:gigkaro_hotline/features/callbacks/callback_board.dart';
import 'package:gigkaro_hotline/features/queue/hotline_queue_api.dart';

void main() {
  test('callback list reads a scheduled callback and posts a new time', () async {
    final requests = <http.Request>[];
    final api = HttpHotlineQueueApi(
      baseUrl: 'http://localhost:5001/api',
      client: MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'items': [
                  {
                    'id': 'queue_1',
                    'assignedToUserId': 'user_1',
                    'assigneeName': 'Priya Nair',
                    'candidateName': 'Asha Menon',
                    'phone': '9876543210',
                    'jobTitle': 'Staff Nurse',
                    'companyName': 'City Hospital',
                    'dueAt': '2026-10-07T04:00:00.000Z',
                    'reason': 'Asked to call after lunch',
                    'status': 'open',
                    'lastDisposition': 'callbackRequested',
                    'overdueIndicatorCleared': false,
                    'history': [
                      {
                        'at': '2026-10-06T04:00:00.000Z',
                        'previousDueAt': '2026-10-06T04:00:00.000Z',
                        'dueAt': '2026-10-07T04:00:00.000Z',
                        'reason': 'In a meeting',
                        'actorId': 'user_1',
                      },
                    ],
                  },
                ],
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {'item': {}},
          }),
          200,
        );
      }),
    );

    final items = await api.callbacks(token: 'token-1');
    await api.scheduleCallback(
      token: 'token-1',
      id: 'queue_1',
      dueAt: DateTime.utc(2026, 10, 8, 9),
      reason: 'After the interview',
    );

    expect(requests.first.headers['authorization'], 'Bearer token-1');
    expect(requests.first.url.path, '/api/hotline-queue/callbacks');
    expect(items.single.candidateName, 'Asha Menon');
    expect(items.single.status, CallbackStatus.open);
    expect(items.single.previousOutcome, 'Call Back');
    expect(items.single.history.single.reason, 'In a meeting');
    expect(requests.last.method, 'POST');
    expect(requests.last.url.path, '/api/hotline-queue/queue_1/callback');
    expect(jsonDecode(requests.last.body), {
      'dueAt': '2026-10-08T09:00:00.000Z',
      'reason': 'After the interview',
    });

    final now = DateTime(2026, 10, 7, 11, 30);
    final board = presentHotlineCallbackBoard(
      items: items,
      now: now,
      tab: CallbackTab.overdue,
      recruiterId: null,
      jobId: null,
    );
    expect(board.counts[CallbackTab.overdue], 1);
    expect(board.cards.single.candidateName, 'Asha Menon');
    expect(board.cards.single.portal, isTrue);
    expect(board.cards.single.phone, '9876543210');
  });
}
