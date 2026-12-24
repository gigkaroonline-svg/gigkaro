import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/data/mock/mock_repository.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/call/call_session.dart';
import 'package:gigkaro_hotline/features/call/call_session_controller.dart';
import 'package:gigkaro_hotline/features/call/disposition_draft.dart';
import 'package:gigkaro_hotline/features/call/disposition_form.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('contextual fields are required for the matching disposition', () {
    final now = DateTime(2026, 10, 7, 11, 30);
    expect(
      dispositionError(
        const DispositionDraft(),
        dispositionRequired: true,
        now: now,
      ),
      'Choose a disposition.',
    );
    expect(
      dispositionError(
        const DispositionDraft(disposition: CallDisposition.callbackRequested),
        dispositionRequired: true,
        now: now,
      ),
      'Choose a callback date and time.',
    );
    expect(
      dispositionError(
        DispositionDraft(
          disposition: CallDisposition.callbackRequested,
          scheduledAt: now.subtract(const Duration(minutes: 5)),
        ),
        dispositionRequired: true,
        now: now,
      ),
      'Choose a callback time that is still ahead.',
    );
    expect(
      dispositionError(
        DispositionDraft(
          disposition: CallDisposition.interviewScheduled,
          scheduledAt: now.add(const Duration(days: 1)),
          interviewMode: 'Video',
        ),
        dispositionRequired: true,
        now: now,
      ),
      'Add a location or meeting link.',
    );
    expect(
      dispositionError(
        const DispositionDraft(disposition: CallDisposition.notInterested),
        dispositionRequired: true,
        now: now,
      ),
      'Add the reason.',
    );
    expect(
      dispositionError(
        const DispositionDraft(
          disposition: CallDisposition.salaryIssue,
          expectedSalary: '₹4.5 LPA',
        ),
        dispositionRequired: true,
        now: now,
      ),
      isNull,
    );
    expect(
      dispositionError(
        const DispositionDraft(),
        dispositionRequired: false,
        now: now,
      ),
      isNull,
    );
    expect(
      dispositionError(
        const DispositionDraft(disposition: CallDisposition.alreadyEmployed),
        dispositionRequired: true,
        now: now,
        nameRequired: true,
      ),
      'Add the candidate name.',
    );
    expect(
      dispositionError(
        const DispositionDraft(
          disposition: CallDisposition.alreadyEmployed,
          candidateName: 'Ruksana',
        ),
        dispositionRequired: true,
        now: now,
        nameRequired: true,
      ),
      'Choose a source.',
    );
    expect(
      dispositionError(
        const DispositionDraft(
          disposition: CallDisposition.alreadyEmployed,
          candidateName: 'Ruksana',
          source: 'apna',
        ),
        dispositionRequired: true,
        now: now,
        nameRequired: true,
      ),
      isNull,
    );
  });

  test('a draft stays on the same call and a save cannot be repeated', () async {
    final scope = ProviderContainer();
    addTearDown(scope.dispose);
    final calls = scope.read(callSessionProvider.notifier);
    expect(calls.start(candidateId: 'cand_aditi', jobId: 'job_bde'), isTrue);
    calls.applyDemoLine(CallOutcome.connected);
    expect(calls.endConnected(), isTrue);
    expect(calls.start(candidateId: 'cand_karthik', jobId: 'job_bde'), isFalse);

    final draft = scope.read(dispositionDraftProvider.notifier);
    final callId = scope.read(callSessionProvider).callRecordId!;
    draft.bind(callId, seedNote: 'First note');
    draft.setFields(note: 'Still typing');
    draft.bind(callId, seedNote: 'Should not replace');
    expect(scope.read(dispositionDraftProvider).note, 'Still typing');

    final when = DateTime.now().add(const Duration(hours: 3));
    expect(
      await calls.submitDisposition(
        disposition: CallDisposition.callbackRequested,
        note: 'After her shift',
        followUpAt: when,
        scheduledAt: when,
      ),
      isTrue,
    );
    expect(
      await calls.submitDisposition(disposition: CallDisposition.interested),
      isFalse,
    );

    final snapshot = scope.read(mockRepositoryProvider);
    final saved = snapshot.calls.last;
    expect(saved.outcome, CallOutcome.connected);
    expect(saved.disposition, CallDisposition.callbackRequested);
    expect(
      snapshot.callbacks.any(
        (callback) => callback.id == 'cb_${saved.id}' && callback.dueAt == when,
      ),
      isTrue,
    );
    expect(
      snapshot.communications.any(
        (event) => event.summary.startsWith('Spoke with Aditi Krishnan'),
      ),
      isTrue,
    );
  });

  test('scheduling an interview adds a timeline event', () async {
    final scope = ProviderContainer();
    addTearDown(scope.dispose);
    final calls = scope.read(callSessionProvider.notifier);
    calls.start(candidateId: 'cand_meera', jobId: 'job_nurse');
    calls.applyDemoLine(CallOutcome.connected);
    expect(calls.endConnected(), isTrue);
    final when = DateTime.now().add(const Duration(days: 1, hours: 2));
    expect(
      await calls.submitDisposition(
        disposition: CallDisposition.interviewScheduled,
        scheduledAt: when,
        scheduleMode: 'Video',
        schedulePlace: 'https://meet.demo/horizon',
      ),
      isTrue,
    );
    final snapshot = scope.read(mockRepositoryProvider);
    expect(snapshot.calls.last.outcome, CallOutcome.connected);
    expect(
      snapshot.communications.any(
        (event) =>
            event.channel == CommunicationChannel.interview &&
            event.summary.contains('Video') &&
            event.summary.contains('https://meet.demo/horizon'),
      ),
      isTrue,
    );
    calls.releaseToIdle();
    expect(scope.read(callSessionProvider).phase, CallPhase.idle);
    expect(calls.start(candidateId: 'cand_harish', jobId: 'job_field'), isTrue);
  });

  testWidgets('leaving the form keeps the note and the chosen disposition', (
    tester,
  ) async {
    final scope = ProviderContainer();
    addTearDown(scope.dispose);
    final calls = scope.read(callSessionProvider.notifier);
    calls.start(candidateId: 'cand_aditi', jobId: 'job_bde');
    calls.applyDemoLine(CallOutcome.connected);
    calls.endConnected();

    Future<void> showForm() {
      return tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: const MaterialApp(home: Scaffold(body: DispositionForm())),
        ),
      );
    }

    await showForm();
    await tester.pump(CallSimulationTiming.endedPause);
    expect(find.text('Call status'), findsOneWidget);
    expect(find.text('Interested'), findsOneWidget);
    expect(find.text('Call Back'), findsOneWidget);
    expect(find.text('Ringing Not Reachable'), findsOneWidget);
    expect(find.text('Schedule'), findsOneWidget);
    expect(find.text('In Progression'), findsOneWidget);
    expect(find.text('Not Relevant'), findsOneWidget);
    expect(find.text('DND'), findsOneWidget);
    expect(find.text('Interview scheduled'), findsNothing);
    expect(find.text('Joined'), findsNothing);
    await tester.tap(find.text('Interested'));
    await tester.pump();
    await tester.enterText(
      find.byWidgetPredicate((widget) {
        return widget is TextField &&
            widget.decoration?.hintText ==
                'Optional. Stays in this demo workspace.';
      }),
      'Asked for 4.5',
    );
    await tester.pump();

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('Queue'))),
    );
    expect(scope.read(dispositionDraftProvider).note, 'Asked for 4.5');
    expect(
      scope.read(dispositionDraftProvider).disposition,
      CallDisposition.interested,
    );

    await showForm();
    final notes = tester.widget<TextField>(
      find.byWidgetPredicate((widget) {
        return widget is TextField &&
            widget.decoration?.hintText ==
                'Optional. Stays in this demo workspace.';
      }),
    );
    expect(notes.controller?.text, 'Asked for 4.5');
    expect(find.text('Interested'), findsWidgets);
  });
}
