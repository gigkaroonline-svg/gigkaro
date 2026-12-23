import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:gigkaro_hotline/core/navigation/app_destination.dart';
import 'package:gigkaro_hotline/data/mock/mock_repository.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/call/call_session.dart';
import 'package:gigkaro_hotline/features/call/call_session_controller.dart';
import 'package:gigkaro_hotline/features/dialer/call_review_screen.dart';
import 'package:gigkaro_hotline/features/dialer/handoff_controller.dart';
import 'package:gigkaro_hotline/features/dialer/pending_call.dart';
import 'package:gigkaro_hotline/features/dialer/pending_call_store.dart';
import 'package:gigkaro_hotline/features/dialer/phone_dialer.dart';
import 'package:gigkaro_hotline/features/offline/connectivity.dart';
import 'package:gigkaro_hotline/features/working_time/work_time.dart';
import 'package:gigkaro_hotline/features/working_time/work_time_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a dialer open is not a confirmed call, and a second tap is ignored',
    () async {
      final dialer = _FakeDialer();
      final store = MemoryPendingCallStore();
      final scope = _scope(dialer, store);
      addTearDown(scope.dispose);

      final before = scope.read(mockRepositoryProvider).calls.length;
      final first = await scope
          .read(handoffProvider.notifier)
          .open(
            candidateId: 'cand_aditi',
            jobId: 'job_bde',
            source: CallSource.candidate,
          );
      final second = await scope
          .read(handoffProvider.notifier)
          .open(
            candidateId: 'cand_aditi',
            jobId: 'job_bde',
            source: CallSource.candidate,
          );

      expect(first, HandoffOpen.opened);
      expect(second, HandoffOpen.duplicate);
      expect(dialer.opened, ['tel:+919845022118']);
      expect(scope.read(handoffProvider).launchCount, 1);
      expect(
        scope.read(handoffProvider).pending?.candidateName,
        'Aditi Krishnan',
      );
      expect(scope.read(mockRepositoryProvider).calls.length, before);
      expect((await store.read())?.id, scope.read(handoffProvider).pending?.id);
    },
  );

  test('launch failure does not keep a pending handoff', () async {
    final dialer = _FakeDialer()..next = DialerLaunch.failed;
    final scope = _scope(dialer, MemoryPendingCallStore());
    addTearDown(scope.dispose);

    final result = await scope
        .read(handoffProvider.notifier)
        .open(
          candidateId: 'cand_aditi',
          jobId: 'job_bde',
          source: CallSource.queue,
        );
    expect(result, HandoffOpen.failed);
    expect(scope.read(handoffProvider).pending, isNull);
    expect(scope.read(handoffProvider).launchCount, 0);
  });

  test('offline still opens the phone dialer', () async {
    final scope = _scope(_FakeDialer(), MemoryPendingCallStore());
    addTearDown(scope.dispose);
    scope.read(connectivityProvider.notifier).holdOffline();

    final result = await scope
        .read(handoffProvider.notifier)
        .open(
          candidateId: 'cand_aditi',
          jobId: 'job_bde',
          source: CallSource.callback,
        );
    expect(result, HandoffOpen.opened);
  });

  test(
    'resume opens the call-status form once',
    () async {
      final scope = _scope(_FakeDialer(), MemoryPendingCallStore());
      addTearDown(scope.dispose);
      final handoff = scope.read(handoffProvider.notifier);
      await handoff.open(
        candidateId: 'cand_aditi',
        jobId: 'job_bde',
        source: CallSource.history,
      );

      final before = scope.read(mockRepositoryProvider).calls.length;
      handoff.onAppResumed();
      expect(scope.read(handoffProvider).openReview, isTrue);
      expect(
        scope.read(callSessionProvider).phase,
        CallPhase.dispositionRequired,
      );
      expect(scope.read(callSessionProvider).outcome, CallOutcome.connected);
      expect(scope.read(mockRepositoryProvider).calls.length, before);
      handoff.markReviewOpened();
      handoff.onAppResumed();
      expect(scope.read(handoffProvider).openReview, isFalse);
      expect(scope.read(mockRepositoryProvider).calls.length, before);
    },
  );

  test('a detected hang-up opens the disposition form once', () async {
    final scope = _scope(_FakeDialer(), MemoryPendingCallStore());
    addTearDown(scope.dispose);
    final handoff = scope.read(handoffProvider.notifier);
    await handoff.open(
      candidateId: 'cand_aditi',
      jobId: 'job_bde',
      source: CallSource.queue,
    );

    final before = scope.read(mockRepositoryProvider).calls.length;
    final offHook = DateTime(2026, 10, 9, 10);
    final idle = offHook.add(const Duration(minutes: 2, seconds: 15));
    handoff.noteCallEnded(offHookAt: offHook, idleAt: idle);
    handoff.onAppResumed();

    final session = scope.read(callSessionProvider);
    expect(session.phase, CallPhase.dispositionRequired);
    expect(session.outcome, CallOutcome.connected);
    expect(session.connectedAt, offHook);
    expect(session.endedAt, idle);
    expect(
      session.endedAt!.difference(session.connectedAt!),
      const Duration(minutes: 2, seconds: 15),
    );
    expect(scope.read(mockRepositoryProvider).calls.length, before);
    handoff.noteCallEnded();
    expect(scope.read(callSessionProvider).callRecordId, session.callRecordId);
  });

  test('restart restores a pending review without opening it again', () async {
    final saved = PendingCallContext(
      id: 'handoff_saved',
      candidateId: 'cand_aditi',
      candidateName: 'Aditi Krishnan',
      phone: '+919845022118',
      jobId: 'job_bde',
      jobTitle: 'BDE',
      company: 'Horizon Hospitals',
      recruiterId: 'rec_priya',
      source: CallSource.queue,
      openedAt: DateTime(2026, 10, 7, 11),
    );
    final scope = _scope(_FakeDialer(), MemoryPendingCallStore(saved));
    addTearDown(scope.dispose);
    await scope.read(handoffProvider.notifier).restore();

    final state = scope.read(handoffProvider);
    expect(state.pending?.id, 'handoff_saved');
    expect(state.openReview, isFalse);
    expect(state.launchedThisProcess, isFalse);
  });

  test('did not place and update later do not create attempts', () async {
    final scope = _scope(_FakeDialer(), MemoryPendingCallStore());
    addTearDown(scope.dispose);
    final before = scope.read(mockRepositoryProvider).calls.length;
    await scope
        .read(handoffProvider.notifier)
        .open(
          candidateId: 'cand_aditi',
          jobId: 'job_bde',
          source: CallSource.home,
        );
    await scope.read(handoffProvider.notifier).updateLater();
    expect(
      scope.read(handoffProvider).pending?.status,
      PendingReviewStatus.updateLater,
    );
    expect(scope.read(mockRepositoryProvider).calls.length, before);

    await scope.read(handoffProvider.notifier).didNotPlace();
    expect(scope.read(handoffProvider).pending, isNull);
    expect(scope.read(mockRepositoryProvider).calls.length, before);
  });

  test(
    'a reported outcome is saved once without a duration or recording',
    () async {
      final scope = _scope(_FakeDialer(), MemoryPendingCallStore());
      addTearDown(scope.dispose);
      final handoff = scope.read(handoffProvider.notifier);
      await handoff.open(
        candidateId: 'cand_aditi',
        jobId: 'job_bde',
        source: CallSource.candidate,
      );
      final pending = scope.read(handoffProvider).pending!;
      final before = scope.read(mockRepositoryProvider).calls.length;
      scope
          .read(callSessionProvider.notifier)
          .beginReportedReview(
            candidateId: pending.candidateId,
            jobId: pending.jobId,
            outcome: CallOutcome.connected,
            recordId: pending.id,
            dialedNumber: pending.phone,
            openedAt: pending.openedAt,
          );
      final calls = scope.read(callSessionProvider.notifier);
      expect(
        await calls.submitDisposition(disposition: CallDisposition.interested),
        isTrue,
      );
      expect(
        await calls.submitDisposition(disposition: CallDisposition.interested),
        isFalse,
      );
      await handoff.completeSaved();

      final added = scope
          .read(mockRepositoryProvider)
          .calls
          .where((call) => call.id == pending.id)
          .toList();
      expect(scope.read(mockRepositoryProvider).calls.length, before + 1);
      expect(added, hasLength(1));
      expect(added.single.recruiterReported, isTrue);
      expect(added.single.connectedAt, isNull);
      expect(added.single.talkTime, Duration.zero);
      expect(added.single.outcome, CallOutcome.connected);
      expect(scope.read(handoffProvider).pending, isNull);
      expect(
        scope
            .read(mockRepositoryProvider)
            .callbacks
            .where((item) => item.id == 'cb_${pending.id}'),
        isEmpty,
      );
    },
  );

  testWidgets(
    'opening the status screen shows the call statuses',
    (tester) async {
      final scope = _scope(_FakeDialer(), MemoryPendingCallStore());
      addTearDown(scope.dispose);
      await scope
          .read(handoffProvider.notifier)
          .open(
            candidateId: 'cand_aditi',
            jobId: 'job_bde',
            source: CallSource.queue,
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: const MaterialApp(home: Scaffold(body: CallReviewScreen())),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Phone dialer is open'), findsNothing);
      expect(find.text('Interested'), findsOneWidget);
      expect(
        await scope.read(callSessionProvider.notifier).submitDisposition(
          disposition: CallDisposition.interested,
        ),
        isTrue,
      );
      expect(
        scope.read(mockRepositoryProvider).calls.last.disposition,
        CallDisposition.interested,
      );
      await scope.read(handoffProvider.notifier).completeSaved();
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('No call update is waiting'), findsNothing);
    },
  );

  testWidgets('save only returns to the dialer', (tester) async {
    final scope = _scope(_FakeDialer(), MemoryPendingCallStore());
    addTearDown(scope.dispose);
    final router = GoRouter(
      initialLocation: AppRoutes.callReview,
      routes: [
        GoRoute(
          path: AppRoutes.callReview,
          builder: (context, state) =>
              const Scaffold(body: CallReviewScreen()),
        ),
        GoRoute(
          path: AppRoutes.dialer,
          builder: (context, state) => const Scaffold(body: Text('dialer-home')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await scope
        .read(handoffProvider.notifier)
        .open(
          candidateId: 'cand_aditi',
          jobId: 'job_bde',
          source: CallSource.queue,
        );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(
      await scope.read(callSessionProvider.notifier).submitDisposition(
        disposition: CallDisposition.interested,
      ),
      isTrue,
    );
    await scope.read(handoffProvider.notifier).completeSaved();
    await tester.pump();
    await tester.pump();
    await tester.pump();

    expect(find.text('No call update is waiting'), findsNothing);
    expect(router.state.uri.path, AppRoutes.dialer);
    expect(find.text('dialer-home'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });

  test('queue call, hang-up, and save keep talk time and a callback', () async {
    final dialer = _FakeDialer();
    final scope = _scope(dialer, MemoryPendingCallStore());
    addTearDown(scope.dispose);
    scope.read(workTimeProvider);
    final handoff = scope.read(handoffProvider.notifier);

    expect(
      await handoff.open(
        candidateId: 'cand_aditi',
        jobId: 'job_bde',
        source: CallSource.queue,
        rawPhone: '12345',
      ),
      HandoffOpen.invalidNumber,
    );
    expect(dialer.opened, isEmpty);
    expect(scope.read(handoffProvider).pending, isNull);

    final before = scope.read(mockRepositoryProvider).calls.length;
    expect(
      await handoff.open(
        candidateId: 'cand_aditi',
        jobId: 'job_bde',
        source: CallSource.queue,
      ),
      HandoffOpen.opened,
    );
    expect(
      await handoff.open(
        candidateId: 'cand_aditi',
        jobId: 'job_bde',
        source: CallSource.queue,
      ),
      HandoffOpen.duplicate,
    );
    expect(dialer.opened, ['tel:+919845022118']);
    expect(scope.read(callSessionProvider).phase, CallPhase.idle);
    expect(scope.read(mockRepositoryProvider).calls.length, before);

    final pending = scope.read(handoffProvider).pending!;
    final offHook = pending.openedAt.add(const Duration(seconds: 20));
    final idle = offHook.add(const Duration(minutes: 2, seconds: 15));
    handoff.noteCallEnded(offHookAt: offHook, idleAt: idle);
    handoff.onAppResumed();

    final session = scope.read(callSessionProvider);
    expect(session.phase, CallPhase.dispositionRequired);
    expect(session.outcome, CallOutcome.connected);
    expect(session.connectedAt, offHook);
    expect(session.endedAt, idle);
    expect(session.endedAt!.difference(session.connectedAt!), const Duration(minutes: 2, seconds: 15));

    final shift = scope.read(workTimeProvider).openShiftFor(pending.recruiterId)!;
    expect(
      shift.segments
          .where((segment) => segment.activity == WorkActivity.dialing)
          .single
          .durationUntil(idle),
      const Duration(seconds: 20),
    );
    expect(
      shift.segments
          .where((segment) => segment.activity == WorkActivity.talk)
          .single
          .durationUntil(idle),
      const Duration(minutes: 2, seconds: 15),
    );
    expect(shift.openSegment!.activity, WorkActivity.afterCall);
    expect(
      await scope.read(workTimeProvider.notifier).endWork(),
      isFalse,
    );

    final due = idle.add(const Duration(hours: 2));
    expect(
      await scope.read(callSessionProvider.notifier).submitDisposition(
        disposition: CallDisposition.callbackRequested,
        followUpAt: due,
        note: 'Asked to call after lunch',
      ),
      isTrue,
    );
    expect(
      await scope.read(callSessionProvider.notifier).submitDisposition(
        disposition: CallDisposition.callbackRequested,
        followUpAt: due,
      ),
      isFalse,
    );
    await handoff.completeSaved();

    final saved = scope
        .read(mockRepositoryProvider)
        .calls
        .where((call) => call.id == pending.id)
        .single;
    expect(saved.talkTime, const Duration(minutes: 2, seconds: 15));
    expect(saved.disposition, CallDisposition.callbackRequested);
    expect(saved.recruiterReported, isTrue);
    final callback = scope
        .read(mockRepositoryProvider)
        .callbacks
        .where((item) => item.id == 'cb_${pending.id}')
        .single;
    expect(callback.dueAt, due);
    expect(callback.reason, 'Call Back');
    expect(scope.read(handoffProvider).pending, isNull);
    expect(
      scope.read(workTimeProvider).openShiftFor(pending.recruiterId)!.openSegment!.activity,
      WorkActivity.idle,
    );

    expect(
      await handoff.open(
        candidateId: 'cand_aditi',
        jobId: 'job_bde',
        source: CallSource.queue,
      ),
      HandoffOpen.opened,
    );
    final callsAfterSave = scope.read(mockRepositoryProvider).calls.length;
    await handoff.didNotPlace();
    expect(scope.read(handoffProvider).pending, isNull);
    expect(scope.read(mockRepositoryProvider).calls.length, callsAfterSave);
  });

  test('a hang-up after returning still records talk time', () async {
    final scope = _scope(_FakeDialer(), MemoryPendingCallStore());
    addTearDown(scope.dispose);
    scope.read(workTimeProvider);
    final handoff = scope.read(handoffProvider.notifier);
    await handoff.open(
      candidateId: 'cand_aditi',
      jobId: 'job_bde',
      source: CallSource.queue,
    );
    final pending = scope.read(handoffProvider).pending!;
    handoff.onAppResumed();
    final offHook = pending.openedAt.add(const Duration(seconds: 20));
    final idle = offHook.add(const Duration(minutes: 2));
    handoff.noteCallEnded(offHookAt: offHook, idleAt: idle);

    final session = scope.read(callSessionProvider);
    expect(session.connectedAt, offHook);
    expect(session.endedAt, idle);
    final shift = scope.read(workTimeProvider).openShiftFor(pending.recruiterId)!;
    expect(
      shift.segments
          .where((segment) => segment.activity == WorkActivity.dialing)
          .single
          .durationUntil(idle),
      const Duration(seconds: 20),
    );
    expect(
      shift.segments
          .where((segment) => segment.activity == WorkActivity.talk)
          .single
          .durationUntil(idle),
      const Duration(minutes: 2),
    );
    expect(shift.openSegment!.activity, WorkActivity.afterCall);
  });
}

ProviderContainer _scope(_FakeDialer dialer, MemoryPendingCallStore store) {
  return ProviderContainer(
    overrides: [
      phoneDialerProvider.overrideWithValue(dialer),
      pendingCallStoreProvider.overrideWithValue(store),
    ],
  );
}

class _FakeDialer implements PhoneDialer {
  DialerLaunch next = DialerLaunch.opened;
  final opened = <String>[];

  @override
  Future<DialerLaunch> open(String telUri) async {
    opened.add(telUri);
    return next;
  }
}
