import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/data/mock/mock_repository.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/call/call_session.dart';
import 'package:gigkaro_hotline/features/call/call_session_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('only one simulated call can be active', () {
    final scope = ProviderContainer();
    try {
      final controller = scope.read(callSessionProvider.notifier);
      expect(
        controller.start(candidateId: 'cand_aditi', jobId: 'job_bde'),
        isTrue,
      );
      expect(scope.read(callSessionProvider).phase, CallPhase.dialing);
      expect(
        controller.start(candidateId: 'cand_karthik', jobId: 'job_bde'),
        isFalse,
      );
      expect(scope.read(callSessionProvider).candidateId, 'cand_aditi');
    } finally {
      scope.dispose();
    }
  });

  testWidgets(
    'dialing moves to ringing, then a connected call needs an outcome',
    (tester) async {
      final scope = ProviderContainer();
      addTearDown(scope.dispose);
      final controller = scope.read(callSessionProvider.notifier);
      controller.start(candidateId: 'cand_aditi', jobId: 'job_bde');

      await tester.pump(CallSimulationTiming.dialing);
      expect(scope.read(callSessionProvider).phase, CallPhase.ringing);
      expect(controller.markConnected(), isTrue);
      expect(controller.markBusy(), isFalse);
      expect(controller.endConnected(), isTrue);
      expect(scope.read(callSessionProvider).phase, CallPhase.ended);

      await tester.pump(CallSimulationTiming.endedPause);
      expect(
        scope.read(callSessionProvider).phase,
        CallPhase.dispositionRequired,
      );

      final before = scope.read(mockRepositoryProvider).calls.length;
      expect(
        await controller.submitDisposition(
          disposition: CallDisposition.interested,
          note: 'Open to the role',
          followUpAfter: const Duration(hours: 24),
        ),
        isTrue,
      );
      final snapshot = scope.read(mockRepositoryProvider);
      expect(snapshot.calls.length, before + 1);
      expect(snapshot.calls.last.candidateId, 'cand_aditi');
      expect(snapshot.calls.last.disposition, CallDisposition.interested);
      expect(
        snapshot.callbacks.any(
          (callback) => callback.id.startsWith('cb_call_'),
        ),
        isTrue,
      );
      expect(scope.read(callSessionProvider).phase, CallPhase.completed);
      await tester.pump(CallSimulationTiming.completedVisible);
      expect(scope.read(callSessionProvider).phase, CallPhase.idle);
    },
  );

  test('a cancelled dial is logged without a sales disposition', () async {
    final scope = ProviderContainer();
    try {
      final controller = scope.read(callSessionProvider.notifier);
      controller.start(candidateId: 'cand_harish', jobId: 'job_field');
      expect(controller.cancel(), isTrue);
      expect(
        await controller.submitDisposition(disposition: null, note: 'Stopped'),
        isTrue,
      );
      final call = scope.read(mockRepositoryProvider).calls.last;
      expect(call.outcome, CallOutcome.cancelled);
      expect(call.disposition, isNull);
    } finally {
      scope.dispose();
    }
  });

  test('a demo line can connect before ringing, and mute is visual only', () {
    final scope = ProviderContainer();
    try {
      final controller = scope.read(callSessionProvider.notifier);
      controller.start(candidateId: 'cand_aditi', jobId: 'job_bde');
      expect(controller.setMuted(true), isFalse);
      expect(controller.applyDemoLine(CallOutcome.connected), isTrue);
      expect(scope.read(callSessionProvider).phase, CallPhase.connected);
      expect(controller.setMuted(true), isTrue);
      expect(controller.setHeld(true), isTrue);
      expect(scope.read(callSessionProvider).onHold, isTrue);
      expect(scope.read(callSessionProvider).showRecording, isFalse);
      expect(
        controller.start(candidateId: 'cand_karthik', jobId: 'job_bde'),
        isFalse,
      );
    } finally {
      scope.dispose();
    }
  });

  test('declining an incoming call logs it as cancelled', () async {
    final scope = ProviderContainer();
    try {
      final controller = scope.read(callSessionProvider.notifier);
      expect(
        controller.start(
          candidateId: 'cand_aditi',
          jobId: 'job_bde',
          direction: CallDirection.inbound,
        ),
        isTrue,
      );
      expect(scope.read(callSessionProvider).phase, CallPhase.ringing);
      expect(scope.read(callSessionProvider).statusLabel, 'Incoming');
      final before = scope.read(mockRepositoryProvider).calls.length;
      expect(await controller.declineIncoming(), isTrue);
      final call = scope.read(mockRepositoryProvider).calls.last;
      expect(scope.read(mockRepositoryProvider).calls.length, before + 1);
      expect(call.outcome, CallOutcome.cancelled);
      expect(scope.read(callSessionProvider).phase, CallPhase.completed);
    } finally {
      scope.dispose();
    }
  });

  test('dispositions stay separate from the line result', () {
    final offered = dispositionsFor(CallOutcome.connected);
    expect(offered, contains(CallDisposition.callbackRequested));
    expect(offered, isNot(contains(CallDisposition.interviewScheduled)));
    expect(offered, isNot(contains(CallDisposition.interviewCompleted)));
    expect(offered, isNot(contains(CallDisposition.joined)));
    expect(offered, isNot(contains(CallDisposition.notJoined)));
    expect(dispositionsFor(CallOutcome.busy), offered);
    expect(dispositionsFor(CallOutcome.cancelled), isEmpty);
    expect(defaultDisposition(CallOutcome.busy), isNull);
    expect(defaultDisposition(CallOutcome.connected), isNull);
  });
}
