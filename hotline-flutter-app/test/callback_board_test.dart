import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:gigkaro_hotline/core/format/formatters.dart';
import 'package:gigkaro_hotline/core/navigation/app_destination.dart';
import 'package:gigkaro_hotline/core/theme/app_theme.dart';
import 'package:gigkaro_hotline/data/mock/mock_repository.dart';
import 'package:gigkaro_hotline/data/mock/mock_seed.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/call/call_session.dart';
import 'package:gigkaro_hotline/features/call/call_session_controller.dart';
import 'package:gigkaro_hotline/features/callbacks/callback_board.dart';
import 'package:gigkaro_hotline/features/callbacks/callbacks_screen.dart';
import 'package:gigkaro_hotline/features/candidates/candidate_detail_screen.dart';
import 'package:gigkaro_hotline/features/dialer/dialer_screen.dart';
import 'package:gigkaro_hotline/features/dialer/handoff_controller.dart';
import 'package:gigkaro_hotline/features/dialer/pending_call_store.dart';
import 'package:gigkaro_hotline/features/dialer/phone_dialer.dart';
import 'package:gigkaro_hotline/features/session/demo_role_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 10, 7, 11, 30);

  test('tabs follow the schedule and the timezone label is stable', () {
    final snapshot = DemoSeed.build(now: now);
    final priya = snapshot.personaFor(RecruiterRole.recruiter);
    final personal = buildCallbackBoard(
      snapshot: snapshot,
      recruiter: priya,
      role: RecruiterRole.recruiter,
      now: now,
      tab: CallbackTab.overdue,
      recruiterId: null,
      jobId: null,
    );
    expect(personal.counts[CallbackTab.overdue], 1);
    expect(personal.cards.single.candidateName, 'Divya Menon');
    expect(personal.cards.single.recruiterName, 'Priya Nair');
    expect(personal.cards.single.previousOutcome, contains('Connected'));
    expect(personal.cards.single.showOverdueIndicator, isTrue);
    expect(personal.reminders.single.message, contains(personal.zoneLabel));
    expect(personal.cards.single.scheduleLabel, contains(personal.zoneLabel));

    final today = buildCallbackBoard(
      snapshot: snapshot,
      recruiter: priya,
      role: RecruiterRole.recruiter,
      now: now,
      tab: CallbackTab.today,
      recruiterId: null,
      jobId: null,
    );
    expect(today.cards.map((card) => card.candidateName), [
      'Vignesh Kumar',
      'Arun Prakash',
    ]);

    final upcoming = buildCallbackBoard(
      snapshot: snapshot,
      recruiter: priya,
      role: RecruiterRole.recruiter,
      now: now,
      tab: CallbackTab.upcoming,
      recruiterId: null,
      jobId: null,
    );
    expect(upcoming.cards.single.candidateName, 'Meera Iyer');
    expect(upcoming.days.single.title, contains(formatTimezone(now)));

    final manager = snapshot.personaFor(RecruiterRole.manager);
    final team = buildCallbackBoard(
      snapshot: snapshot,
      recruiter: manager,
      role: RecruiterRole.manager,
      now: now,
      tab: CallbackTab.overdue,
      recruiterId: null,
      jobId: null,
    );
    expect(
      team.cards.map((card) => card.candidateName),
      containsAll(['Divya Menon', 'Neha Gupta']),
    );
    expect(
      formatTimezone(now),
      formatTimezone(now.add(const Duration(hours: 5))),
    );
  });

  test('reschedule keeps history and a result closes the callback', () {
    final scope = ProviderContainer();
    addTearDown(scope.dispose);
    final repo = scope.read(mockRepositoryProvider.notifier);
    final clock = DateTime.now();
    final original = scope
        .read(mockRepositoryProvider)
        .callbacks
        .firstWhere((callback) => callback.id == 'cb_divya');
    final later = clock.add(const Duration(days: 1, hours: 2));
    expect(
      repo.rescheduleCallback(
        callbackId: 'cb_divya',
        dueAt: later,
        reason: '   ',
        actorId: DemoIds.priya,
        now: clock,
      ),
      isFalse,
    );
    expect(
      repo.rescheduleCallback(
        callbackId: 'cb_divya',
        dueAt: later,
        reason: 'Shift moved',
        actorId: DemoIds.priya,
        now: clock,
      ),
      isTrue,
    );
    final moved = scope
        .read(mockRepositoryProvider)
        .callbacks
        .firstWhere((callback) => callback.id == 'cb_divya');
    expect(moved.status, CallbackStatus.open);
    expect(moved.reason, original.reason);
    expect(moved.dueAt, later);
    expect(moved.history.single.previousDueAt, original.dueAt);
    expect(moved.history.single.reason, 'Shift moved');
    final priya = scope.read(currentRecruiterProvider);
    final board = buildCallbackBoard(
      snapshot: scope.read(mockRepositoryProvider),
      recruiter: priya,
      role: RecruiterRole.recruiter,
      now: clock,
      tab: CallbackTab.upcoming,
      recruiterId: null,
      jobId: null,
    );
    expect(
      board.cards.map((card) => card.candidateName),
      contains('Divya Menon'),
    );

    repo.recordCall(
      record: CallRecord(
        id: 'call_divya_result',
        recruiterId: DemoIds.priya,
        candidateId: 'cand_divya',
        jobId: DemoIds.support,
        startedAt: clock,
        endedAt: clock.add(const Duration(minutes: 2)),
        outcome: CallOutcome.noAnswer,
        disposition: CallDisposition.notInterested,
      ),
    );
    final settled = scope
        .read(mockRepositoryProvider)
        .callbacks
        .firstWhere((callback) => callback.id == 'cb_divya');
    expect(settled.status, CallbackStatus.completed);
    expect(settled.resultCallId, 'call_divya_result');
    expect(settled.history.single.reason, 'Shift moved');
    expect(
      scope
          .read(mockRepositoryProvider)
          .entryForCandidate('cand_aditi')
          ?.status,
      QueueEntryStatus.waiting,
    );
  });

  test('clearing indicators leaves the callback overdue', () {
    final scope = ProviderContainer();
    addTearDown(scope.dispose);
    final repo = scope.read(mockRepositoryProvider.notifier);
    final priya = scope.read(currentRecruiterProvider);
    final before = buildCallbackBoard(
      snapshot: scope.read(mockRepositoryProvider),
      recruiter: priya,
      role: RecruiterRole.recruiter,
      now: DateTime.now(),
      tab: CallbackTab.overdue,
      recruiterId: null,
      jobId: null,
    );
    expect(before.reminders, isNotEmpty);
    expect(
      repo.clearOverdueIndicators(
        before.reminders.map((reminder) => reminder.callbackId),
        DateTime.now(),
      ),
      before.reminders.length,
    );
    final after = buildCallbackBoard(
      snapshot: scope.read(mockRepositoryProvider),
      recruiter: priya,
      role: RecruiterRole.recruiter,
      now: DateTime.now(),
      tab: CallbackTab.overdue,
      recruiterId: null,
      jobId: null,
    );
    expect(after.reminders, isEmpty);
    expect(
      after.cards.map((card) => card.candidateName),
      contains('Divya Menon'),
    );
    expect(
      after.cards
          .firstWhere((card) => card.candidateName == 'Divya Menon')
          .showOverdueIndicator,
      isFalse,
    );
    expect(
      scope
          .read(mockRepositoryProvider)
          .callbacks
          .firstWhere((callback) => callback.id == 'cb_divya')
          .status,
      CallbackStatus.open,
    );
  });

  testWidgets('call now opens the dialer and the callback stays open', (
    tester,
  ) async {
    final dialer = _FakeDialer();
    final scope = ProviderContainer(
      overrides: [
        phoneDialerProvider.overrideWithValue(dialer),
        pendingCallStoreProvider.overrideWithValue(MemoryPendingCallStore()),
      ],
    );
    final router = _router();
    addTearDown(router.dispose);
    try {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining(formatTimezone(DateTime.now())), findsWidgets);
      expect(find.text('Neha Gupta'), findsNothing);
      expect(find.text('In-app reminders'), findsOneWidget);

      await tester.tap(find.text('Overdue 1'));
      await tester.pump();
      expect(find.text('Divya Menon'), findsOneWidget);
      expect(find.textContaining('Coastline BPO'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('call-now-cb_divya')));
      await tester.pump();
      await tester.pump();
      expect(dialer.opened.single, 'tel:+919744422018');
      expect(scope.read(handoffProvider).pending?.candidateId, 'cand_divya');
      expect(scope.read(callSessionProvider).phase, CallPhase.idle);
      expect(router.state.uri.path, AppRoutes.callbacks);
      expect(
        scope
            .read(mockRepositoryProvider)
            .callbacks
            .firstWhere((callback) => callback.id == 'cb_divya')
            .status,
        CallbackStatus.open,
      );
    } finally {
      scope.dispose();
    }
  });

  testWidgets('a manager sees the team callbacks', (tester) async {
    final scope = ProviderContainer();
    final router = _router();
    addTearDown(router.dispose);
    try {
      tester.view.physicalSize = const Size(900, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Overdue 1'));
      await tester.pump();
      expect(find.text('Reschedule'), findsNothing);
      expect(find.text('Cancel'), findsNothing);

      scope.read(demoRoleProvider.notifier).setRole(RecruiterRole.manager);
      await tester.pump();
      expect(find.text('Neha Gupta'), findsOneWidget);
    } finally {
      scope.dispose();
    }
  });
}

class _FakeDialer implements PhoneDialer {
  final opened = <String>[];

  @override
  Future<DialerLaunch> open(String telUri) async {
    opened.add(telUri);
    return DialerLaunch.opened;
  }
}

GoRouter _router() {
  return GoRouter(
    initialLocation: AppRoutes.callbacks,
    routes: [
      GoRoute(
        path: AppRoutes.callbacks,
        builder: (context, state) => const Scaffold(body: CallbacksScreen()),
      ),
      GoRoute(
        path: AppRoutes.dialer,
        builder: (context, state) => const Scaffold(body: DialerScreen()),
      ),
      GoRoute(
        path: '/candidates/:id',
        builder: (context, state) => Scaffold(
          body: CandidateDetailScreen(candidateId: state.pathParameters['id']!),
        ),
      ),
    ],
  );
}
