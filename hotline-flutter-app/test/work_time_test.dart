import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/call/call_session.dart';
import 'package:gigkaro_hotline/features/call/call_session_controller.dart';
import 'package:gigkaro_hotline/features/home/home_screen.dart';
import 'package:gigkaro_hotline/features/working_time/work_time.dart';
import 'package:gigkaro_hotline/features/working_time/work_time_controller.dart';
import 'package:gigkaro_hotline/features/working_time/working_time_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('segments stay exclusive and calling time is not added twice', () {
    const recruiterId = 'rec_test';
    final start = DateTime(2026, 10, 7, 10);
    var state = const WorkTimeState();
    state = startShift(state, recruiterId, start)!;
    state = markActivity(
      state,
      recruiterId,
      start.add(const Duration(minutes: 15)),
      WorkActivity.review,
    )!;
    state = beginBreak(
      state,
      recruiterId,
      start.add(const Duration(minutes: 30)),
      'Tea',
    )!;
    state = resumeFromBreak(
      state,
      recruiterId,
      start.add(const Duration(minutes: 45)),
    )!;
    state = endShift(state, recruiterId, start.add(const Duration(hours: 1)))!;

    final shift = state.shifts.single;
    var cursor = shift.startedAt;
    for (final segment in shift.segments) {
      expect(segment.startedAt, cursor);
      expect(segment.endedAt, isNotNull);
      cursor = segment.endedAt!;
    }
    expect(cursor, shift.endedAt);

    final summary = summarizeDay(
      state,
      recruiterId,
      start.add(const Duration(hours: 1)),
    );
    final categorySum = WorkActivity.values.fold<Duration>(
      Duration.zero,
      (sum, activity) => sum + summary.of(activity),
    );
    expect(summary.total, const Duration(minutes: 45));
    expect(
      categorySum - summary.of(WorkActivity.breakTime),
      summary.total,
    );
    expect(summary.calling, Duration.zero);
    expect(summary.of(WorkActivity.breakTime), const Duration(minutes: 15));
    expect(summary.of(WorkActivity.review), const Duration(minutes: 15));
  });

  test('a shift from yesterday is closed at the start of today', () {
    const recruiterId = 'rec_test';
    final yesterday = DateTime(2026, 10, 20, 18);
    final today = DateTime(2026, 10, 21, 9, 5);
    var state = startShift(const WorkTimeState(), recruiterId, yesterday)!;
    expect(shiftBelongsToPreviousDay(state.openShiftFor(recruiterId)!, today), isTrue);
    state = closeShiftAt(state, recruiterId, calendarDayStart(today))!;
    state = startShift(state, recruiterId, today)!;

    final summary = summarizeDay(state, recruiterId, today);
    expect(state.shifts.first.endedAt, calendarDayStart(today));
    expect(summary.total, Duration.zero);
    expect(state.isClockedIn(recruiterId), isTrue);
  });

  test('time after the app closes is not work time', () {
    const recruiterId = 'rec_test';
    final start = DateTime(2026, 10, 19, 9);
    var state = const WorkTimeState();
    state = startShift(state, recruiterId, start)!;
    final left = start.add(const Duration(minutes: 20));
    state = closeShiftAt(state, recruiterId, left)!;

    final summary = summarizeDay(
      state,
      recruiterId,
      left.add(const Duration(hours: 5)),
    );
    expect(state.isClockedIn(recruiterId), isFalse);
    expect(summary.total, const Duration(minutes: 20));
  });

  test('the offline popup break is not added to work time', () {
    const recruiterId = 'rec_test';
    final start = DateTime(2026, 10, 19, 9);
    var state = const WorkTimeState();
    state = startShift(state, recruiterId, start)!;
    final popup = start.add(const Duration(minutes: 30));
    state = beginBreak(state, recruiterId, popup, 'No activity')!;

    final summary = summarizeDay(
      state,
      recruiterId,
      popup.add(const Duration(minutes: 40)),
    );
    expect(summary.of(WorkActivity.breakTime), const Duration(minutes: 40));
    expect(summary.total, const Duration(minutes: 30));
  });

  test('a call moves the session through after-call work, then idle', () {
    const recruiterId = 'rec_test';
    final start = DateTime(2026, 10, 7, 12);
    var state = applyCallPhase(
      const WorkTimeState(),
      CallPhase.dialing,
      start,
      recruiterId,
    );
    expect(
      state.openShiftFor(recruiterId)!.openSegment!.activity,
      WorkActivity.dialing,
    );

    state = applyCallPhase(
      state,
      CallPhase.ringing,
      start.add(const Duration(seconds: 1)),
      recruiterId,
    );
    expect(state.openShiftFor(recruiterId)!.segments, hasLength(1));

    state = applyCallPhase(
      state,
      CallPhase.connected,
      start.add(const Duration(seconds: 2)),
      recruiterId,
    );
    expect(
      state.openShiftFor(recruiterId)!.openSegment!.activity,
      WorkActivity.talk,
    );

    state = applyCallPhase(
      state,
      CallPhase.ended,
      start.add(const Duration(minutes: 3)),
      recruiterId,
    );
    expect(
      state.openShiftFor(recruiterId)!.openSegment!.activity,
      WorkActivity.afterCall,
    );
    expect(beginBreak(state, recruiterId, start, 'Lunch'), isNull);
    expect(endShift(state, recruiterId, start), isNull);

    state = applyCallPhase(
      state,
      CallPhase.completed,
      start.add(const Duration(minutes: 4)),
      recruiterId,
    );
    expect(
      state.openShiftFor(recruiterId)!.openSegment!.activity,
      WorkActivity.idle,
    );
    state = markActivity(
      state,
      recruiterId,
      start.add(const Duration(minutes: 5)),
      WorkActivity.review,
    )!;
    expect(
      state.openShiftFor(recruiterId)!.openSegment!.activity,
      WorkActivity.review,
    );

    final summary = summarizeDay(
      state,
      recruiterId,
      start.add(const Duration(minutes: 5)),
    );
    expect(
      summary.calling,
      summary.of(WorkActivity.dialing) + summary.of(WorkActivity.talk),
    );
    expect(summary.total >= summary.calling, isTrue);
  });

  test('the shared call session updates the open activity', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(workTimeProvider);
    final calls = container.read(callSessionProvider.notifier);

    expect(calls.start(candidateId: 'cand_aditi', jobId: 'job_bde'), isTrue);
    expect(_open(container), WorkActivity.dialing);

    expect(calls.applyDemoLine(CallOutcome.connected), isTrue);
    expect(_open(container), WorkActivity.talk);

    expect(calls.endConnected(), isTrue);
    expect(_open(container), WorkActivity.afterCall);

    expect(
      await calls.submitDisposition(disposition: CallDisposition.interested),
      isTrue,
    );
    expect(_open(container), WorkActivity.idle);
    calls.releaseToIdle();
    expect(_open(container), WorkActivity.idle);
  });

  testWidgets('work, break, and resume update the session timeline', (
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

    expect(find.textContaining('starts automatically'), findsWidgets);
    expect(find.text('Off shift'), findsOneWidget);
    expect(find.text('Start work'), findsNothing);
    expect(find.text('End work'), findsNothing);

    expect(
      await container.read(workTimeProvider.notifier).startWork(),
      isTrue,
    );
    await tester.pump();
    expect(find.text('Working'), findsOneWidget);
    expect(find.text('Idle / Unclassified'), findsWidgets);

    expect(find.text('Start break'), findsNothing);
    expect(
      await container.read(workTimeProvider.notifier).startBreak('Tea'),
      isTrue,
    );
    await tester.pump();
    expect(find.text('On break'), findsOneWidget);
    expect(find.textContaining('Break · Tea'), findsOneWidget);

    await tester.tap(find.text('Resume work'));
    await tester.pump();
    expect(find.text('Working'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Candidate review'));
    await tester.pump();
    expect(
      container
          .read(workTimeProvider)
          .openShiftFor('rec_priya')!
          .openSegment!
          .activity,
      WorkActivity.review,
    );

    expect(
      await container.read(workTimeProvider.notifier).endWork(),
      isTrue,
    );
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Off shift'),
      -400,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('Off shift'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('home does not show a start work button', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [workTimeProvider.overrideWith(_ClosedShift.new)],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('home-start-work')), findsNothing);
    expect(find.text('Start work'), findsNothing);
    expect(find.text('End work'), findsNothing);
  });
}

class _ClosedShift extends WorkTimeController {
  @override
  WorkTimeState build() => const WorkTimeState();
}

WorkActivity? _open(ProviderContainer container) {
  return container
      .read(workTimeProvider)
      .openShiftFor('rec_priya')
      ?.openSegment
      ?.activity;
}
