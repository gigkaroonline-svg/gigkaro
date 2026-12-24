import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/core/format/formatters.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/call/call_session.dart';
import 'package:gigkaro_hotline/features/call/call_session_controller.dart';
import 'package:gigkaro_hotline/features/session/demo_role_controller.dart';
import 'package:gigkaro_hotline/features/working_time/work_time.dart';
import 'package:gigkaro_hotline/features/working_time/work_time_controller.dart';
import 'package:gigkaro_hotline/features/working_time/working_time_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const recruiterId = 'rec_test';

  test('a blank break reason is rejected and a second shift cannot open', () {
    final start = DateTime(2026, 10, 12, 10);
    final clocked = startShift(const WorkTimeState(), recruiterId, start)!;
    expect(beginBreak(clocked, recruiterId, start, '   '), isNull);
    expect(startShift(clocked, recruiterId, start), isNull);
    expect(resumeFromBreak(clocked, recruiterId, start), isNull);
  });

  test('break, review, and end work are blocked while a call owns the segment', () {
    final start = DateTime(2026, 10, 12, 11);
    final onCall = applyCallPhase(
      const WorkTimeState(),
      CallPhase.dispositionRequired,
      start,
      recruiterId,
    );
    expect(
      onCall.openShiftFor(recruiterId)!.openSegment!.activity,
      WorkActivity.afterCall,
    );
    expect(beginBreak(onCall, recruiterId, start, 'Tea'), isNull);
    expect(endShift(onCall, recruiterId, start), isNull);
    expect(
      markActivity(onCall, recruiterId, start, WorkActivity.review),
      isNull,
    );
  });

  test('a break blocks review, and resume returns to idle', () {
    final start = DateTime(2026, 10, 12, 12);
    var state = startShift(const WorkTimeState(), recruiterId, start)!;
    state = beginBreak(
      state,
      recruiterId,
      start.add(const Duration(minutes: 3)),
      'No activity for 5 minutes',
    )!;
    expect(
      markActivity(state, recruiterId, start, WorkActivity.review),
      isNull,
    );
    expect(
      displayBreakReason(state.openShiftFor(recruiterId)!.openSegment!.breakReason),
      'No activity',
    );
    final ended = start.add(const Duration(minutes: 6));
    expect(
      state.openShiftFor(recruiterId)!.openSegment!.durationUntil(ended),
      const Duration(minutes: 3),
    );
    expect(formatDuration(const Duration(minutes: 3)), '3m');
    state = resumeFromBreak(state, recruiterId, ended)!;
    expect(
      state.openShiftFor(recruiterId)!.openSegment!.activity,
      WorkActivity.idle,
    );
    expect(beginBreak(state, recruiterId, ended, 'Tea'), isNotNull);
  });

  test('repeating the same activity does not split the segment', () {
    final start = DateTime(2026, 10, 12, 13);
    var state = applyCallPhase(
      const WorkTimeState(),
      CallPhase.dialing,
      start,
      recruiterId,
    );
    state = applyCallPhase(
      state,
      CallPhase.ringing,
      start.add(const Duration(seconds: 20)),
      recruiterId,
    );
    expect(state.openShiftFor(recruiterId)!.segments, hasLength(1));
    state = markActivity(
      applyCallPhase(
        state,
        CallPhase.completed,
        start.add(const Duration(minutes: 1)),
        recruiterId,
      ),
      recruiterId,
      start.add(const Duration(minutes: 2)),
      WorkActivity.idle,
    )!;
    expect(state.openShiftFor(recruiterId)!.segments, hasLength(2));
  });

  test('unsigned work time starts empty until start work', () {
    final state = initialWorkTime();
    expect(state.shifts, isEmpty);
    expect(summarizeDay(state, 'rec_priya', DateTime(2026, 10, 12, 17)).total, Duration.zero);
    expect(state.isClockedIn('rec_priya'), isFalse);
  });

  test('a reversed clock does not produce a negative duration', () {
    final start = DateTime(2026, 10, 12, 14);
    final segment = WorkSegment(
      id: 'seg',
      activity: WorkActivity.talk,
      startedAt: start,
      endedAt: start.subtract(const Duration(minutes: 5)),
    );
    expect(segment.durationUntil(start), Duration.zero);
  });

  test('a shift that started yesterday does not add to today', () {
    const id = 'rec_overnight';
    final yesterday = DateTime(2026, 10, 11, 23, 30);
    final now = DateTime(2026, 10, 12, 0, 30);
    final state = WorkTimeState(
      shifts: [
        WorkShift(
          id: 'shift_night',
          recruiterId: id,
          startedAt: yesterday,
          segments: [
            WorkSegment(
              id: 'seg_night',
              activity: WorkActivity.idle,
              startedAt: yesterday,
            ),
          ],
        ),
      ],
    );
    final today = summarizeDay(state, id, now);
    final session = state.shifts.single.durationUntil(now);
    expect(session, const Duration(hours: 1));
    expect(today.total, Duration.zero);
  });

  test('a phone handoff records dialing and talk before after-call work', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(workTimeProvider);
    final calls = container.read(callSessionProvider.notifier);
    final ended = DateTime.now();
    calls.beginReportedReview(
      candidateId: 'cand_aditi',
      jobId: 'job_bde',
      outcome: CallOutcome.connected,
      recordId: 'phone-1',
      dialedNumber: '9000000004',
      openedAt: ended.subtract(const Duration(minutes: 12)),
      connectedAt: ended.subtract(const Duration(minutes: 10)),
      endedAt: ended,
    );

    final recruiterId = container.read(currentRecruiterProvider).id;
    final shift = container.read(workTimeProvider).openShiftFor(recruiterId)!;
    final dialing = shift.segments.where(
      (segment) => segment.activity == WorkActivity.dialing,
    );
    final talk = shift.segments.where(
      (segment) => segment.activity == WorkActivity.talk,
    );
    expect(dialing.single.durationUntil(ended), const Duration(minutes: 2));
    expect(talk.single.durationUntil(ended), const Duration(minutes: 10));
    expect(shift.openSegment!.activity, WorkActivity.afterCall);
    expect(shift.openSegment!.startedAt, ended);
    expect(
      summarizeDay(
        container.read(workTimeProvider),
        recruiterId,
        ended,
      ).calling,
      greaterThanOrEqualTo(const Duration(minutes: 12)),
    );
  });

  testWidgets('end work stays disabled while the call segment is open', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: WorkingTimeScreen()),
      ),
    );
    await tester.pump();
    expect(
      await container.read(workTimeProvider.notifier).startWork(),
      isTrue,
    );
    await tester.pump();

    container.read(callSessionProvider.notifier).start(
      candidateId: 'cand_aditi',
      jobId: 'job_bde',
    );
    await tester.pump();

    expect(find.text('End work'), findsNothing);
    expect(
      find.text('The open call owns this segment until the disposition is saved.'),
      findsOneWidget,
    );
    expect(find.text('Start break'), findsNothing);
    container.read(callSessionProvider.notifier).reset();

    await tester.pumpWidget(const SizedBox());
  });

  test('a shift that crosses midnight then a phone call keeps today calling time', () {
    const id = 'rec_flow';
    final clockIn = DateTime(2026, 10, 11, 23, 40);
    final opened = DateTime(2026, 10, 12, 0, 2);
    final connected = DateTime(2026, 10, 12, 0, 4);
    final ended = DateTime(2026, 10, 12, 0, 14);
    var state = startShift(const WorkTimeState(), id, clockIn)!;
    state = applyReportedCall(
      state,
      id,
      openedAt: opened,
      connectedAt: connected,
      endedAt: ended,
    );

    final shift = state.openShiftFor(id)!;
    expect(shift.segments.first.activity, WorkActivity.idle);
    expect(shift.segments.first.endedAt, opened);
    expect(
      shift.segments
          .firstWhere((segment) => segment.activity == WorkActivity.dialing)
          .durationUntil(ended),
      const Duration(minutes: 2),
    );
    expect(
      shift.segments
          .firstWhere((segment) => segment.activity == WorkActivity.talk)
          .durationUntil(ended),
      const Duration(minutes: 10),
    );
    expect(shift.openSegment!.activity, WorkActivity.afterCall);
    expect(beginBreak(state, id, ended, 'Tea'), isNull);
    expect(endShift(state, id, ended), isNull);

    state = applyCallPhase(state, CallPhase.completed, ended, id);
    expect(shift.openSegment, isNotNull);
    expect(
      state.openShiftFor(id)!.openSegment!.activity,
      WorkActivity.idle,
    );

    final today = summarizeDay(state, id, ended);
    expect(today.calling, const Duration(minutes: 12));
    expect(today.of(WorkActivity.idle), Duration.zero);
    expect(state.shifts.single.durationUntil(ended), const Duration(minutes: 34));

    final breakAt = ended.add(const Duration(minutes: 3));
    state = beginBreak(state, id, breakAt, 'No activity for 5 minutes')!;
    expect(
      displayBreakReason(state.openShiftFor(id)!.openSegment!.breakReason),
      'No activity',
    );
    expect(
      state.openShiftFor(id)!.openSegment!.durationUntil(
        breakAt.add(const Duration(minutes: 3)),
      ),
      const Duration(minutes: 3),
    );
    state = resumeFromBreak(
      state,
      id,
      breakAt.add(const Duration(minutes: 3)),
    )!;
    state = endShift(state, id, breakAt.add(const Duration(minutes: 8)))!;
    expect(state.isClockedIn(id), isFalse);
    expect(state.historyFor(id), hasLength(1));

    final closed = summarizeDay(state, id, breakAt);
    final categorySum = WorkActivity.values.fold<Duration>(
      Duration.zero,
      (sum, activity) => sum + closed.of(activity),
    );
    expect(categorySum, closed.total);
    expect(closed.calling, const Duration(minutes: 12));
  });

  test('today matches Hotline: breaks excluded, yesterday dropped, copies merged', () {
    const id = 'rec_hotline';
    final day = DateTime(2026, 10, 22, 9);
    var state = startShift(const WorkTimeState(), id, day)!;
    state = beginBreak(
      state,
      id,
      day.add(const Duration(minutes: 20)),
      'Tea',
    )!;
    state = resumeFromBreak(
      state,
      id,
      day.add(const Duration(minutes: 35)),
    )!;
    state = endShift(state, id, day.add(const Duration(minutes: 50)))!;

    final plain = summarizeDay(state, id, day.add(const Duration(hours: 8)));
    expect(plain.total, const Duration(minutes: 35));
    expect(plain.of(WorkActivity.breakTime), const Duration(minutes: 15));
    expect(plain.calling, Duration.zero);

    final stale = WorkTimeState(
      shifts: [
        ...state.shifts,
        WorkShift(
          id: 'shift_stale',
          recruiterId: id,
          startedAt: DateTime(2026, 10, 22, 17, 25),
          endedAt: DateTime(2026, 10, 22, 17, 26),
          segments: [
            WorkSegment(
              id: 'dial_copy_a',
              activity: WorkActivity.dialing,
              startedAt: DateTime(2026, 10, 22, 10, 41),
              endedAt: DateTime(2026, 10, 22, 17, 26),
            ),
          ],
        ),
        WorkShift(
          id: 'shift_stale_2',
          recruiterId: id,
          startedAt: DateTime(2026, 10, 22, 17, 26),
          endedAt: DateTime(2026, 10, 22, 17, 29),
          segments: [
            WorkSegment(
              id: 'dial_copy_b',
              activity: WorkActivity.dialing,
              startedAt: DateTime(2026, 10, 22, 10, 41),
              endedAt: DateTime(2026, 10, 22, 17, 26, 30),
            ),
          ],
        ),
        WorkShift(
          id: 'shift_talk',
          recruiterId: id,
          startedAt: DateTime(2026, 10, 22, 17, 34),
          endedAt: DateTime(2026, 10, 22, 17, 37),
          segments: [
            WorkSegment(
              id: 'talk_real',
              activity: WorkActivity.talk,
              startedAt: DateTime(2026, 10, 22, 17, 34),
              endedAt: DateTime(2026, 10, 22, 17, 37),
            ),
          ],
        ),
        WorkShift(
          id: 'shift_yesterday',
          recruiterId: id,
          startedAt: DateTime(2026, 10, 21, 14, 44),
          endedAt: DateTime(2026, 10, 22, 15, 1),
          segments: [
            WorkSegment(
              id: 'after_yesterday',
              activity: WorkActivity.afterCall,
              startedAt: DateTime(2026, 10, 21, 14, 44),
              endedAt: DateTime(2026, 10, 22, 15, 1),
            ),
          ],
        ),
      ],
    );
    final shown = summarizeDay(stale, id, DateTime(2026, 10, 22, 18));
    expect(shown.calling, const Duration(minutes: 4, seconds: 30));
    expect(shown.of(WorkActivity.afterCall), Duration.zero);
    expect(shown.total, const Duration(minutes: 39, seconds: 30));
  });

  test('every activity in a day lands on the same Hotline totals', () {
    const id = 'rec_flow';
    final day = DateTime(2026, 10, 22, 9);
    DateTime plus(int minutes) => day.add(Duration(minutes: minutes));

    var state = startShift(const WorkTimeState(), id, day)!;
    state = markActivity(state, id, plus(10), WorkActivity.review)!;
    state = beginBreak(state, id, plus(25), 'Tea')!;
    state = resumeFromBreak(state, id, plus(40))!;
    state = applyReportedCall(
      state,
      id,
      openedAt: plus(45),
      connectedAt: plus(47),
      endedAt: plus(57),
    );
    state = applyCallPhase(state, CallPhase.completed, plus(60), id);
    state = endShift(state, id, plus(65))!;

    final closed = summarizeDay(state, id, plus(180));
    expect(closed.of(WorkActivity.idle), const Duration(minutes: 20));
    expect(closed.of(WorkActivity.review), const Duration(minutes: 15));
    expect(closed.of(WorkActivity.breakTime), const Duration(minutes: 15));
    expect(closed.of(WorkActivity.dialing), const Duration(minutes: 2));
    expect(closed.of(WorkActivity.talk), const Duration(minutes: 10));
    expect(closed.of(WorkActivity.afterCall), const Duration(minutes: 3));
    expect(closed.calling, const Duration(minutes: 12));
    expect(closed.total, const Duration(minutes: 50));
    expect(closed.calling <= closed.total, isTrue);

    final withNoise = WorkTimeState(
      shifts: [
        ...state.shifts,
        WorkShift(
          id: 'yesterday',
          recruiterId: id,
          startedAt: DateTime(2026, 10, 21, 14),
          endedAt: DateTime(2026, 10, 22, 15),
          segments: [
            WorkSegment(
              id: 'old_after',
              activity: WorkActivity.afterCall,
              startedAt: DateTime(2026, 10, 21, 14),
              endedAt: DateTime(2026, 10, 22, 15),
            ),
          ],
        ),
        WorkShift(
          id: 'copy_a',
          recruiterId: id,
          startedAt: plus(120),
          endedAt: plus(130),
          segments: [
            WorkSegment(
              id: 'copy_dial_a',
              activity: WorkActivity.dialing,
              startedAt: plus(120),
              endedAt: plus(130),
            ),
          ],
        ),
        WorkShift(
          id: 'copy_b',
          recruiterId: id,
          startedAt: plus(120),
          endedAt: plus(130),
          segments: [
            WorkSegment(
              id: 'copy_dial_b',
              activity: WorkActivity.dialing,
              startedAt: plus(60),
              endedAt: plus(130),
            ),
          ],
        ),
      ],
    );
    final shown = summarizeDay(withNoise, id, plus(180));
    expect(shown.of(WorkActivity.afterCall), const Duration(minutes: 3));
    expect(shown.calling, const Duration(minutes: 22));
    expect(shown.total, const Duration(minutes: 60));
  });
}
