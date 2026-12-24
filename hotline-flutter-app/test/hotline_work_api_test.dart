import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/features/working_time/hotline_work_api.dart';
import 'package:gigkaro_hotline/features/working_time/work_time.dart';

void main() {
  test('work payload keeps the open shift and today history', () {
    final state = workShiftsFromJson({
      'data': {
        'shifts': [
          {
            'id': 'shift-1',
            'recruiterId': 'user-1',
            'startedAt': '2026-10-09T04:30:00.000Z',
            'endedAt': null,
            'segments': [
              {
                'id': 'seg-1',
                'activity': 'idle',
                'startedAt': '2026-10-09T04:30:00.000Z',
                'endedAt': '2026-10-09T05:00:00.000Z',
                'breakReason': null,
              },
              {
                'id': 'seg-2',
                'activity': 'breakTime',
                'startedAt': '2026-10-09T05:00:00.000Z',
                'endedAt': null,
                'breakReason': 'Tea',
              },
            ],
          },
        ],
      },
    });

    final shift = state.shifts.single;
    expect(shift.isOpen, isTrue);
    expect(shift.openSegment!.activity, WorkActivity.breakTime);
    expect(shift.openSegment!.breakReason, 'Tea');
    expect(shift.segments.first.endedAt, isNotNull);
  });

  test('team payload reads who is on a call', () {
    final people = workTeamFromJson({
      'data': {
        'items': [
          {
            'recruiterId': 'user-2',
            'name': 'Priya',
            'status': 'on_call',
            'breakReason': null,
            'startedAt': '2026-10-09T04:30:00.000Z',
            'todaySeconds': 900,
            'callingSeconds': 180,
          },
        ],
      },
    });

    expect(people.single.statusLabel, 'On a call');
    expect(people.single.todaySeconds, 900);
    expect(people.single.callingSeconds, 180);
  });
}
