import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/app.dart';
import 'package:gigkaro_hotline/core/navigation/app_destination.dart';
import 'package:gigkaro_hotline/core/router/app_router.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/call/call_session.dart';
import 'package:gigkaro_hotline/features/call/call_session_controller.dart';
import 'package:gigkaro_hotline/features/offline/connectivity.dart';
import 'package:gigkaro_hotline/features/offline/pending_changes.dart';
import 'package:gigkaro_hotline/features/power_dialer/power_dialer.dart';
import 'package:gigkaro_hotline/features/splash/demo_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a lost line is not saved as a successful call', () {
    final scope = ProviderContainer();
    final callKeep = scope.listen(callSessionProvider, (_, _) {});
    addTearDown(callKeep.close);
    addTearDown(scope.dispose);
    final call = scope.read(callSessionProvider.notifier);
    expect(call.start(candidateId: 'cand_aditi', jobId: 'job_horizon'), isTrue);
    scope.read(connectivityProvider.notifier).holdOffline();
    final session = scope.read(callSessionProvider);
    expect(session.connectionLost, isTrue);
    expect(session.phase, CallPhase.dialing);
    expect(session.statusLabel, 'Connection lost');
    expect(call.applyDemoLine(CallOutcome.connected), isFalse);
    expect(call.endConnected(), isTrue);
    expect(scope.read(callSessionProvider).outcome, CallOutcome.failed);
  });

  test('offline edits stay unique and a failed sync can be retried', () async {
    final scope = ProviderContainer(
      overrides: [
        connectionStepDelayProvider.overrideWithValue(Duration.zero),
        backOnlineDurationProvider.overrideWithValue(const Duration(days: 1)),
      ],
    );
    addTearDown(scope.dispose);
    final pending = scope.read(pendingChangesProvider.notifier);
    scope.read(connectivityProvider.notifier).holdOffline();
    pending.record(
      candidateId: 'cand_aditi',
      candidateName: 'Aditi Krishnan',
      type: PendingChangeType.candidateNote,
      detail: 'Call after 6 pm',
    );
    pending.record(
      candidateId: 'cand_aditi',
      candidateName: 'Aditi Krishnan',
      type: PendingChangeType.candidateNote,
      detail: 'Call after 6 pm',
    );
    expect(scope.read(pendingChangesProvider), hasLength(1));

    await scope
        .read(connectivityProvider.notifier)
        .runSync(SyncPreview.failure);
    final failed = scope.read(pendingChangesProvider).single;
    expect(failed.status, PendingChangeStatus.failed);
    expect(failed.id, isNotEmpty);

    await pending.retry(failed.id);
    final retried = scope.read(pendingChangesProvider).single;
    expect(retried.id, failed.id);
    expect(retried.status, PendingChangeStatus.synced);
    expect(scope.read(pendingChangesProvider), hasLength(1));
    scope.read(connectivityProvider.notifier).holdOffline();
  });

  test('reconnecting does not start the next power-dialer call', () {
    final scope = ProviderContainer();
    final callKeep = scope.listen(callSessionProvider, (_, _) {});
    final powerKeep = scope.listen(powerDialerProvider, (_, _) {});
    addTearDown(callKeep.close);
    addTearDown(powerKeep.close);
    addTearDown(() {
      scope.read(callSessionProvider.notifier).reset();
      scope.read(powerDialerProvider.notifier).reset();
      scope.dispose();
    });

    final power = scope.read(powerDialerProvider.notifier);
    expect(
      power.startSession(
        queueId: 'queue_priya_bde',
        delay: const Duration(seconds: 10),
      ),
      isTrue,
    );
    expect(scope.read(callSessionProvider).phase, CallPhase.idle);
    expect(scope.read(powerDialerProvider).phase, PowerDialerPhase.active);

    scope.read(connectivityProvider.notifier).holdOffline();
    expect(scope.read(callSessionProvider).phase, CallPhase.idle);

    scope.read(connectivityProvider.notifier).recover();
    expect(scope.read(callSessionProvider).phase, CallPhase.idle);
    expect(scope.read(powerDialerProvider).current?.candidateId, 'cand_aditi');
  });

  testWidgets('the offline banner, empty page, and settings preview fit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final scope = ProviderContainer(
      overrides: [
        demoSessionLoaderProvider.overrideWithValue(
          () async => const DemoSessionRecord(signedIn: true, offline: true),
        ),
        connectionStepDelayProvider.overrideWithValue(Duration.zero),
        backOnlineDurationProvider.overrideWithValue(
          const Duration(seconds: 1),
        ),
      ],
    );
    addTearDown(scope.dispose);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: const EarlyJobsHotlineApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('You\'re offline. Viewing locally available data.'),
      findsOneWidget,
    );
    expect(find.text('Changes are kept for this demo session'), findsOneWidget);
    expect(find.textContaining('Last updated'), findsNothing);
    expect(tester.takeException(), isNull);

    scope.read(routerProvider).go('/candidates/missing-person');
    await tester.pumpAndSettle();
    expect(find.text('This page isn\'t available offline'), findsOneWidget);
    expect(find.text('Reconnect to load this information.'), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'candidate page');
    await tester.tap(find.byKey(const ValueKey('offline-home')));
    await tester.pumpAndSettle();
    expect(scope.read(routerProvider).state.uri.path, AppRoutes.home);
    expect(tester.takeException(), isNull, reason: 'return home');

    tester.view.physicalSize = const Size(1280, 800);
    await tester.pump();
    expect(tester.takeException(), isNull, reason: 'desktop width');

    scope.read(connectivityProvider.notifier).recover();
    await tester.pump();
    expect(
      find.byKey(const ValueKey('connection-back-online')),
      findsOneWidget,
    );
    expect(find.text('Back online'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('connection-back-online')));
    await tester.pumpAndSettle();
    expect(find.text('No pending changes'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
