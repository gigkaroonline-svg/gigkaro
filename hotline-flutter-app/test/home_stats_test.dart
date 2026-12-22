import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/data/models/call_disposition.dart';
import 'package:gigkaro_hotline/data/models/call_record.dart';
import 'package:gigkaro_hotline/features/home/home_activity.dart';
import 'package:gigkaro_hotline/features/home/home_stats.dart';
import 'package:gigkaro_hotline/features/home/home_view.dart';
import 'package:gigkaro_hotline/features/home/productivity.dart';
import 'package:gigkaro_hotline/features/queue/hotline_queue_api.dart';

void main() {
  test('home stats read the signed-in period from the server', () {
    final stats = homeCallStatsFromJson({
      'data': {
        'attempts': 4,
        'connected': 2,
        'talkSeconds': 180,
        'sessionSeconds': 3600,
        'firstCallAt': '2026-10-09T04:30:00.000Z',
        'lastCallAt': '2026-10-09T08:15:00.000Z',
        'firstCallName': 'Rachana',
        'lastCallName': 'Roshni',
        'interestedNames': ['Rachana'],
        'interviewNames': [],
        'joiningNames': [],
        'hours': [
          {'hour': 10, 'attempts': 3, 'connected': 1},
          {'hour': 14, 'attempts': 1, 'connected': 1},
        ],
        'outcomes': [
          {'outcome': 'connected', 'count': 2},
          {'outcome': 'noAnswer', 'count': 2},
        ],
      },
    });

    final period = const DashboardSelection().resolve(DateTime(2026, 10, 9, 16));
    final report = stats.toReport(period);
    expect(report.attempts, 4);
    expect(report.connected, 2);
    expect(report.talkTime, const Duration(minutes: 3));
    expect(report.callsPerHour, 4);
    expect(report.connectionRate, 0.5);
    expect(report.interestedNames, ['Rachana']);
    expect(report.firstCallName, 'Rachana');
    expect(
      report.outcomes
          .firstWhere((item) => item.outcome == CallOutcome.noAnswer)
          .count,
      2,
    );
  });

  test('recent activity lists the call and its note', () {
    final now = DateTime(2026, 10, 9, 18);
    final items = activityFromCalls([
      PortalRecentCall(
        id: 'call_1',
        queueItemId: 'queue_1',
        candidateName: 'Asha Menon',
        phone: '9876543210',
        jobTitle: 'Staff Nurse',
        company: 'City Hospital',
        startedAt: now.subtract(const Duration(minutes: 5)),
        endedAt: now,
        connectedAt: now.subtract(const Duration(minutes: 4)),
        lineOutcome: CallOutcome.connected,
        disposition: CallDisposition.interested,
        incoming: false,
        note: 'Will join Monday',
      ),
    ], now);

    expect(items, hasLength(2));
    expect(items.first.kind, ActivityKind.call);
    expect(items.first.title, 'Asha Menon');
    expect(items.first.subtitle, contains('+91 98765 43210'));
    expect(items.last.kind, ActivityKind.note);
    expect(items.last.title, 'Will join Monday');
  });
}
