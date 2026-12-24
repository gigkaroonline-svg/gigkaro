import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:gigkaro_hotline/app.dart';
import 'package:gigkaro_hotline/core/navigation/app_destination.dart';
import 'package:gigkaro_hotline/core/router/app_router.dart';
import 'package:gigkaro_hotline/core/theme/app_theme.dart';
import 'package:gigkaro_hotline/core/widgets/app_card.dart';
import 'package:gigkaro_hotline/data/mock/mock_repository.dart';
import 'package:gigkaro_hotline/data/mock/mock_seed.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/call/call_session.dart';
import 'package:gigkaro_hotline/features/call/call_session_controller.dart';
import 'package:gigkaro_hotline/features/candidates/candidate_detail_screen.dart';
import 'package:gigkaro_hotline/features/dialer/dialer_screen.dart';
import 'package:gigkaro_hotline/features/dialer/handoff_controller.dart';
import 'package:gigkaro_hotline/features/dialer/pending_call_store.dart';
import 'package:gigkaro_hotline/features/dialer/phone_dialer.dart';
import 'package:gigkaro_hotline/features/history/call_detail_screen.dart';
import 'package:gigkaro_hotline/features/history/call_history.dart';
import 'package:gigkaro_hotline/features/history/call_history_screen.dart';
import 'package:gigkaro_hotline/features/more/more_screen.dart';
import 'package:gigkaro_hotline/features/power_dialer/power_dialer.dart';
import 'package:gigkaro_hotline/features/session/demo_role_controller.dart';
import 'package:gigkaro_hotline/features/settings/hotline_preferences.dart';
import 'package:gigkaro_hotline/features/splash/demo_session.dart';
import 'package:gigkaro_hotline/features/settings/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('history tabs, search, and role scope use the same call records', () {
    final clock = DateTime(2026, 10, 7, 11, 30);
    final snapshot = DemoSeed.build(now: clock);
    final priya = snapshot.personaFor(RecruiterRole.recruiter);
    final manager = snapshot.personaFor(RecruiterRole.manager);

    CallHistoryBoard board(
      CallHistoryTab tab, {
      String query = '',
      String? jobId,
    }) {
      return buildCallHistory(
        snapshot: snapshot,
        recruiter: priya,
        role: RecruiterRole.recruiter,
        tab: tab,
        query: query,
        jobId: jobId,
      );
    }

    final all = board(CallHistoryTab.all);
    expect(all.counts[CallHistoryTab.incoming], 1);
    expect(
      all.rows.every((row) => row.call.recruiterId == DemoIds.priya),
      isTrue,
    );

    final incoming = board(CallHistoryTab.incoming);
    expect(incoming.rows.single.call.id, 'call_priya_07');
    expect(incoming.rows.single.directionLabel, 'Incoming');
    expect(incoming.rows.single.missed, isTrue);

    final outgoing = board(CallHistoryTab.outgoing);
    expect(outgoing.rows.any((row) => row.call.id == 'call_priya_07'), isFalse);
    expect(outgoing.rows.any((row) => row.call.id == 'call_priya_06'), isTrue);

    final missed = board(CallHistoryTab.missed);
    expect(missed.rows.any((row) => row.call.id == 'call_priya_07'), isTrue);
    expect(missed.rows.any((row) => row.call.id == 'call_priya_06'), isTrue);
    expect(
      missed.rows.every((row) => row.call.outcome == CallOutcome.noAnswer),
      isTrue,
    );

    final byNumber = board(CallHistoryTab.all, query: '9952244190');
    expect(byNumber.rows.single.candidateName, 'Vignesh Kumar');

    final byJob = board(CallHistoryTab.all, jobId: DemoIds.bde);
    expect(byJob.rows.every((row) => row.call.jobId == DemoIds.bde), isTrue);
    expect(byJob.rows.any((row) => row.call.id == 'call_priya_01'), isFalse);

    final detail = historyRowFor(snapshot, 'call_priya_01');
    expect(detail?.candidateName, 'Meera Iyer');
    expect(detail?.durationLabel, '7m');
    expect(detail?.call.note, 'Friday 11:00 AM at Horizon Hospitals, Adyar.');
    expect(detail?.dispositionLabel, 'Interview scheduled');
    expect(detail?.canCall, isTrue);

    final team = buildCallHistory(
      snapshot: snapshot,
      recruiter: manager,
      role: RecruiterRole.manager,
      tab: CallHistoryTab.all,
    );
    expect(
      team.rows.any((row) => row.call.recruiterId == DemoIds.kavya),
      isTrue,
    );
    expect(
      team.rows.any((row) => row.call.recruiterId == DemoIds.priya),
      isTrue,
    );
    expect(
      team.rows.any((row) => row.call.recruiterId == DemoIds.ananya),
      isFalse,
    );
  });

  test(
    'more lists every workspace destination and settings is open to everyone',
    () {
      final listed = [for (final group in AppRoutes.moreGroups) ...group.paths];
      final expected = [
        for (final item in AppRoutes.workspace)
          if (!item.primary) item.path,
      ];
      expect(listed.toSet(), expected.toSet());
      expect(listed.toSet().length, listed.length);
      expect(
        AppRoutes.destinationFor(AppRoutes.settings).access,
        DestinationAccess.everyone,
      );
      expect(AppRoutes.destinationFor(AppRoutes.history).label, 'Call history');
      expect(shellTitle('/history/call_priya_01', null), 'Call detail');
      expect(shellTitle(AppRoutes.history, null), 'Call history');
      expect(shellTitle(AppRoutes.settings, null), 'Settings');
    },
  );

  test('preferences, caller ID, and demo data reset stay local', () {
    final scope = ProviderContainer();
    try {
      final prefs = scope.read(hotlinePreferencesProvider.notifier);
      prefs.setNextCallDelay(const Duration(seconds: 15));
      prefs.setNextCallDelay(const Duration(seconds: 1));
      expect(
        scope.read(hotlinePreferencesProvider).nextCallDelay,
        const Duration(seconds: 15),
      );
      prefs.setDefaultQueue('queue_priya_bde');
      prefs.setCompactLists(true);
      prefs.reset();
      final cleared = scope.read(hotlinePreferencesProvider);
      expect(cleared.defaultQueueId, isNull);
      expect(cleared.compactLists, isFalse);
      expect(cleared.nextCallDelay, const Duration(seconds: 10));
      expect(cleared.callbackReminders, isTrue);

      final now = DateTime.now();
      final added = scope
          .read(mockRepositoryProvider.notifier)
          .createCallback(
            recruiterId: DemoIds.priya,
            candidateId: 'cand_aditi',
            jobId: DemoIds.bde,
            dueAt: now.add(const Duration(hours: 2)),
            reason: 'Check the sample reset.',
            now: now,
          );
      expect(added, isTrue);
      final seeded = DemoSeed.build().callbacks.length;
      expect(scope.read(mockRepositoryProvider).callbacks.length, seeded + 1);
      scope.read(mockRepositoryProvider.notifier).resetDemo();
      expect(
        scope.read(mockRepositoryProvider).callbacks.length,
        DemoSeed.build().callbacks.length,
      );

      final started = scope
          .read(callSessionProvider.notifier)
          .start(candidateId: 'cand_aditi', jobId: DemoIds.bde);
      expect(started, isTrue);
      expect(scope.read(callSessionProvider).phase, CallPhase.dialing);
      final session = scope
          .read(powerDialerProvider.notifier)
          .startSession(
            queueId: 'queue_priya_bde',
            delay: const Duration(seconds: 1),
          );
      expect(session, isFalse);
      scope.read(callSessionProvider.notifier).reset();
      final dialing = scope
          .read(powerDialerProvider.notifier)
          .startSession(
            queueId: 'queue_priya_bde',
            delay: const Duration(seconds: 1),
          );
      expect(dialing, isTrue);
      scope.read(powerDialerProvider.notifier).reset();
      scope.read(callSessionProvider.notifier).reset();
      expect(scope.read(powerDialerProvider).phase, PowerDialerPhase.setup);
      expect(scope.read(callSessionProvider).phase, CallPhase.idle);
    } finally {
      scope.dispose();
    }
  });

  testWidgets('call detail shows the saved call and calls again', (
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
      tester.view.physicalSize = const Size(1000, 1800);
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

      final snapshot = scope.read(mockRepositoryProvider);
      final recruiter = scope.read(currentRecruiterProvider);
      final counts = buildCallHistory(
        snapshot: snapshot,
        recruiter: recruiter,
        role: RecruiterRole.recruiter,
        tab: CallHistoryTab.all,
      ).counts;
      await tester.tap(
        find.text('Incoming ${counts[CallHistoryTab.incoming]}'),
      );
      await tester.pump();
      expect(find.text('Vignesh Kumar'), findsOneWidget);
      expect(find.text('Meera Iyer'), findsNothing);

      await tester.tap(find.text('Missed ${counts[CallHistoryTab.missed]}'));
      await tester.pump();
      expect(find.text('Vignesh Kumar'), findsWidgets);
      expect(find.text('Meera Iyer'), findsNothing);

      await tester.enterText(
        find.byKey(const ValueKey('history-search')),
        '9952244190',
      );
      await tester.pump();
      expect(find.text('Vignesh Kumar'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('history-phone-call_priya_07')),
        findsOneWidget,
      );
      scope
          .read(hotlinePreferencesProvider.notifier)
          .setShowPhoneNumbers(false);
      scope.read(hotlinePreferencesProvider.notifier).setCompactLists(true);
      await tester.pump();
      expect(
        find.byKey(const ValueKey('history-phone-call_priya_07')),
        findsNothing,
      );
      expect(
        tester
            .widget<AppCard>(
              find.byKey(const ValueKey('history-call-call_priya_07')),
            )
            .padding,
        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      );

      router.go(AppRoutes.call('call_priya_01'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.call('call_priya_01'));
      expect(
        find.text('Friday 11:00 AM at Horizon Hospitals, Adyar.'),
        findsOneWidget,
      );
      expect(find.text('7m'), findsOneWidget);
      expect(find.text('Interview scheduled'), findsWidgets);
      expect(find.text('Open timeline'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('call-again')));
      await tester.pump();
      await tester.pump();
      expect(dialer.opened.single, 'tel:+919840177820');
      expect(scope.read(handoffProvider).pending?.candidateId, 'cand_meera');
      expect(scope.read(callSessionProvider).phase, CallPhase.idle);
      expect(router.state.uri.path, AppRoutes.call('call_priya_01'));
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      scope.dispose();
    }
  });

  testWidgets('more reaches every destination and settings share preferences', (
    tester,
  ) async {
    final scope = ProviderContainer(
      overrides: [
        demoSessionLoaderProvider.overrideWithValue(
          () async => const DemoSessionRecord(signedIn: true, offline: false),
        ),
      ],
    );
    try {
      tester.view.physicalSize = const Size(640, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: const EarlyJobsHotlineApp(),
        ),
      );
      final router = scope.read(routerProvider);
      router.go(AppRoutes.more);
      await tester.pumpAndSettle();

      for (final label in [
        'Call history',
        'Working time',
        'Jobs',
        'Team',
        'Controls',
        'Analytics',
        'Settings',
      ]) {
        await tester.scrollUntilVisible(find.text(label), 400);
        expect(find.text(label), findsOneWidget);
      }

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.settings);
      expect(find.text('Priya Nair'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('role-manager')));
      await tester.pump();
      expect(scope.read(demoRoleProvider), RecruiterRole.manager);
      expect(find.text('Ananya Sharma'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('role-recruiter')));
      await tester.pump();
      expect(scope.read(currentRecruiterProvider).name, 'Priya Nair');

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('phone-dialer-note')),
        400,
        scrollable: _settingsScroll,
      );
      expect(find.textContaining('does not choose the SIM'), findsOneWidget);
      expect(find.text('Calling defaults'), findsNothing);

      router.go(AppRoutes.callbacks);
      await tester.pumpAndSettle();
      expect(find.text('In-app reminders'), findsOneWidget);
      scope
          .read(hotlinePreferencesProvider.notifier)
          .setCallbackReminders(false);
      scope
          .read(hotlinePreferencesProvider.notifier)
          .setOverdueIndicators(false);
      await tester.pump();
      expect(find.text('In-app reminders'), findsNothing);
      await tester.ensureVisible(find.text('Overdue 1'));
      await tester.tap(find.text('Overdue 1'));
      await tester.pump();
      expect(find.text('Overdue'), findsNothing);
      expect(find.text('Scheduled'), findsWidgets);

      router.go(AppRoutes.settings);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('About GigKaro Recruit'),
        400,
        scrollable: _settingsScroll,
      );
      expect(find.text('About GigKaro Recruit'), findsOneWidget);
      expect(find.text('Notification preferences'), findsNothing);
      expect(find.text('Display preferences'), findsNothing);
      expect(find.text('Demo data'), findsNothing);

      router.go(AppRoutes.more);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Team'),
        400,
        scrollable: find.descendant(
          of: find.byType(MoreScreen),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(find.text('Team'));
      await tester.pump();
      expect(find.text('Manager demo'), findsOneWidget);
      await tester.tap(find.text('Switch to Manager'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(router.state.uri.path, AppRoutes.team);
      expect(scope.read(demoRoleProvider), RecruiterRole.manager);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      scope.dispose();
    }
  });
}

final _settingsScroll = find.descendant(
  of: find.byType(SettingsScreen),
  matching: find.byType(Scrollable),
);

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
    initialLocation: AppRoutes.history,
    routes: [
      GoRoute(
        path: AppRoutes.history,
        builder: (context, state) => const Scaffold(body: CallHistoryScreen()),
      ),
      GoRoute(
        path: '${AppRoutes.history}/:id',
        builder: (context, state) => Scaffold(
          body: CallDetailScreen(callId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: AppRoutes.dialer,
        builder: (context, state) => const Scaffold(body: DialerScreen()),
      ),
      GoRoute(
        path: AppRoutes.candidates,
        builder: (context, state) => const Scaffold(body: SizedBox.shrink()),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) => Scaffold(
              body: CandidateDetailScreen(
                candidateId: state.pathParameters['id']!,
              ),
            ),
          ),
        ],
      ),
    ],
  );
}
