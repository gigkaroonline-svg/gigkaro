import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/data/mock/mock_repository.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/call/call_session.dart';
import 'package:gigkaro_hotline/features/call/call_session_controller.dart';
import 'package:gigkaro_hotline/features/dialer/dialer_screen.dart';
import 'package:gigkaro_hotline/features/power_dialer/power_dialer.dart';
import 'package:gigkaro_hotline/features/power_dialer/power_dialer_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const delay = Duration(seconds: 1);

  testWidgets('the next call waits until the outcome is saved', (tester) async {
    final scope = ProviderContainer();
    try {
      final power = scope.read(powerDialerProvider.notifier);
      expect(
        power.startSession(queueId: 'queue_priya_bde', delay: delay),
        isTrue,
      );
      expect(
        power.startSession(queueId: 'queue_priya_field', delay: delay),
        isFalse,
      );
      expect(scope.read(powerDialerProvider).positionLabel, '1 of 5');
      expect(scope.read(callSessionProvider).phase, CallPhase.idle);

      await tester.pump(const Duration(seconds: 3));
      expect(scope.read(callSessionProvider).phase, CallPhase.idle);
      expect(scope.read(powerDialerProvider).completed, 0);

      await _saveLine(
        tester,
        scope,
        outcome: CallOutcome.failed,
        disposition: CallDisposition.notReachable,
      );
      final failed = scope.read(mockRepositoryProvider).calls.last;
      expect(failed.outcome, CallOutcome.failed);
      expect(failed.disposition, CallDisposition.notReachable);
      expect(scope.read(powerDialerProvider).phase, PowerDialerPhase.active);
      expect(scope.read(powerDialerProvider).positionLabel, '2 of 5');
      expect(
        scope.read(powerDialerProvider).current?.candidateId,
        'cand_karthik',
      );

      await tester.pump(const Duration(seconds: 2));
      expect(scope.read(callSessionProvider).phase, CallPhase.idle);
      expect(scope.read(callSessionProvider).candidateId, isNull);
    } finally {
      scope.dispose();
    }
  });

  testWidgets('pause cancels the countdown and a skip needs a reason', (
    tester,
  ) async {
    final scope = ProviderContainer();
    try {
      final power = scope.read(powerDialerProvider.notifier);
      power.startSession(queueId: 'queue_priya_bde', delay: delay);
      await _saveLine(
        tester,
        scope,
        outcome: CallOutcome.connected,
        disposition: CallDisposition.callbackRequested,
      );
      final session = scope.read(powerDialerProvider);
      expect(session.connected, 1);
      expect(session.callbacks, 1);
      expect(session.phase, PowerDialerPhase.active);

      power.pause();
      expect(scope.read(powerDialerProvider).phase, PowerDialerPhase.active);
      expect(
        scope.read(powerDialerProvider).current?.candidateId,
        'cand_karthik',
      );
      await tester.pump(const Duration(seconds: 3));
      expect(scope.read(callSessionProvider).phase, CallPhase.idle);
      expect(scope.read(powerDialerProvider).phase, PowerDialerPhase.active);
      expect(power.skipCurrent('   '), isFalse);
      expect(power.skipCurrent('Role is not a match'), isTrue);
      expect(
        scope
            .read(mockRepositoryProvider)
            .entryForCandidate('cand_karthik')
            ?.status,
        QueueEntryStatus.skipped,
      );
      expect(scope.read(powerDialerProvider).phase, PowerDialerPhase.active);
      expect(scope.read(powerDialerProvider).current?.candidateId, 'cand_arun');
      expect(scope.read(callSessionProvider).phase, CallPhase.idle);

      power.resume();
      await tester.pump(delay);
      expect(scope.read(callSessionProvider).candidateId, isNull);
    } finally {
      scope.dispose();
    }
  });

  testWidgets('the last saved outcome opens the summary', (tester) async {
    final scope = ProviderContainer();
    try {
      final power = scope.read(powerDialerProvider.notifier);
      expect(
        power.startSession(queueId: 'queue_priya_field', delay: delay),
        isTrue,
      );
      expect(scope.read(powerDialerProvider).current?.name, 'Harish Babu');
      await _saveLine(
        tester,
        scope,
        outcome: CallOutcome.noAnswer,
        disposition: CallDisposition.notReachable,
      );
      final session = scope.read(powerDialerProvider);
      expect(session.phase, PowerDialerPhase.summary);
      expect(session.completed, 1);
      expect(session.remaining, 0);
      expect(session.connected, 0);
      final logged = scope.read(mockRepositoryProvider).calls.length;
      await tester.pump(const Duration(seconds: 2));
      expect(scope.read(mockRepositoryProvider).calls.length, logged);
      expect(scope.read(powerDialerProvider).phase, PowerDialerPhase.summary);
    } finally {
      scope.dispose();
    }
  });

  testWidgets('disposing the session cancels a pending countdown', (
    tester,
  ) async {
    final scope = ProviderContainer();
    try {
      final power = scope.read(powerDialerProvider.notifier);
      power.startSession(queueId: 'queue_priya_bde', delay: delay);
      await _saveLine(tester, scope);
      expect(scope.read(powerDialerProvider).phase, PowerDialerPhase.active);
    } finally {
      scope.dispose();
    }
  });

  testWidgets('leaving the screen keeps the same session', (tester) async {
    final scope = ProviderContainer();
    try {
      await tester.binding.setSurfaceSize(const Size(800, 2200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_app(scope, const PowerDialerScreen()));
      expect(find.text('5 candidates ready.'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('power-start')));
      await tester.pump();
      expect(find.text('1 of 5'), findsOneWidget);
      expect(find.text('Aditi Krishnan'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(scope, const PowerDialerScreen()));
      expect(find.text('1 of 5'), findsOneWidget);
      expect(scope.read(callSessionProvider).phase, CallPhase.idle);
      expect(
        scope.read(powerDialerProvider).current?.candidateId,
        'cand_aditi',
      );
      expect(
        scope
            .read(powerDialerProvider.notifier)
            .startSession(queueId: 'queue_priya_field', delay: delay),
        isFalse,
      );

      await tester.tap(find.byKey(const ValueKey('power-end')));
      await tester.pump();
      expect(scope.read(powerDialerProvider).phase, PowerDialerPhase.summary);
    } finally {
      scope.dispose();
    }
  });

  testWidgets('the dialer does not open a second call surface', (tester) async {
    final scope = ProviderContainer();
    try {
      scope
          .read(powerDialerProvider.notifier)
          .startSession(queueId: 'queue_priya_bde', delay: delay);
      await tester.pumpWidget(_app(scope, const DialerScreen()));
      expect(find.textContaining('calling app'), findsOneWidget);
      expect(find.text('Power dialer'), findsNothing);
    } finally {
      scope.dispose();
    }
  });

  testWidgets('unmounting the screen does not orphan the countdown', (
    tester,
  ) async {
    final scope = ProviderContainer();
    try {
      scope
          .read(powerDialerProvider.notifier)
          .startSession(queueId: 'queue_priya_bde', delay: delay);
      await tester.pumpWidget(_app(scope, const PowerDialerScreen()));
      await _saveLine(tester, scope);
      expect(scope.read(powerDialerProvider).phase, PowerDialerPhase.active);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(delay);
      expect(scope.read(callSessionProvider).phase, CallPhase.idle);
      expect(
        scope.read(powerDialerProvider).current?.candidateId,
        'cand_karthik',
      );
    } finally {
      scope.dispose();
    }
  });
}

Widget _app(ProviderContainer scope, Widget home) {
  return UncontrolledProviderScope(
    container: scope,
    child: MaterialApp(home: Scaffold(body: home)),
  );
}

Future<void> _saveLine(
  WidgetTester tester,
  ProviderContainer scope, {
  CallOutcome outcome = CallOutcome.noAnswer,
  CallDisposition disposition = CallDisposition.notReachable,
}) async {
  final current = scope.read(powerDialerProvider).current!;
  final calls = scope.read(callSessionProvider.notifier);
  calls.beginReportedReview(
    candidateId: current.candidateId,
    jobId: current.jobId,
    outcome: outcome,
    recordId: 'handoff_${current.candidateId}',
    dialedNumber: current.phone,
    openedAt: DateTime.now(),
  );
  expect(await calls.submitDisposition(disposition: disposition), isTrue);
  await tester.pump();
  await tester.pump(CallSimulationTiming.completedVisible);
}
