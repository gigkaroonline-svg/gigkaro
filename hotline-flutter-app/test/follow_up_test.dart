import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/data/mock/mock_repository.dart';
import 'package:gigkaro_hotline/data/mock/mock_seed.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/followups/follow_up_activity_screen.dart';
import 'package:gigkaro_hotline/features/followups/follow_up_editor_screen.dart';
import 'package:gigkaro_hotline/features/followups/follow_up_preview.dart';
import 'package:gigkaro_hotline/features/followups/follow_up_rules_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('preview walks the steps and shifts times into the calling window', () {
    final snapshot = DemoSeed.build(now: DateTime(2026, 10, 7, 11, 0));
    final interested = snapshot.rules.firstWhere(
      (rule) => rule.id == 'rule_interested',
    );
    final from = DateTime(2026, 10, 7, 11, 0);
    final interestedPlan = previewWorkflow(interested, from);
    expect(interestedPlan, hasLength(2));
    expect(interestedPlan[0].step.action, FollowUpAction.whatsAppJd);
    expect(interestedPlan[0].at, DateTime(2026, 10, 7, 11, 15));
    expect(interestedPlan[0].shifted, isFalse);
    expect(interestedPlan[1].step.action, FollowUpAction.interviewReminder);
    expect(interestedPlan[1].at, DateTime(2026, 10, 8, 10, 0));
    expect(interestedPlan[1].shifted, isTrue);

    final retry = snapshot.rules.firstWhere(
      (rule) => rule.id == 'rule_no_answer',
    );
    final retryPlan = previewWorkflow(retry, DateTime(2026, 10, 7, 18, 30));
    expect(retryPlan[0].at, DateTime(2026, 10, 8, 10, 0));
    expect(retryPlan[0].shifted, isTrue);
    expect(retryPlan[1].at, DateTime(2026, 10, 8, 11, 0));
    expect(retryPlan[1].shifted, isFalse);
    expect(retryPlan[2].at, DateTime(2026, 10, 9, 10, 0));
    expect(retryPlan[2].shifted, isTrue);
  });

  test('saving a matching disposition schedules pending steps', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final repo = container.read(mockRepositoryProvider.notifier);
    final ended = DateTime(2026, 10, 7, 11, 0);
    repo.recordCall(
      record: CallRecord(
        id: 'call_follow_aditi',
        recruiterId: DemoIds.priya,
        candidateId: 'cand_aditi',
        jobId: DemoIds.bde,
        startedAt: ended.subtract(const Duration(minutes: 4)),
        endedAt: ended,
        outcome: CallOutcome.connected,
        disposition: CallDisposition.interested,
      ),
    );
    final created = container
        .read(mockRepositoryProvider)
        .activities
        .where((item) => item.id.startsWith('fua_call_follow_aditi'))
        .toList();
    expect(created, hasLength(2));
    expect(
      created.every((item) => item.status == FollowUpActivityStatus.pending),
      isTrue,
    );
    expect(created[0].action, FollowUpAction.whatsAppJd);
    expect(created[0].detail, contains('not sent'));
    expect(created[1].action, FollowUpAction.interviewReminder);
  });

  test('a disabled rule and a job filter skip scheduling', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final repo = container.read(mockRepositoryProvider.notifier);
    final interested = container
        .read(mockRepositoryProvider)
        .rules
        .firstWhere((rule) => rule.id == 'rule_interested');
    repo.saveRule(interested.copyWith(enabled: false));
    repo.recordCall(
      record: _call('call_disabled', DemoIds.bde, candidateId: 'cand_follow_a'),
    );
    expect(
      container
          .read(mockRepositoryProvider)
          .activities
          .where((item) => item.id.contains('call_disabled')),
      isEmpty,
    );

    repo.saveRule(interested.copyWith(enabled: true, jobId: DemoIds.nurse));
    repo.recordCall(
      record: _call(
        'call_other_job',
        DemoIds.bde,
        candidateId: 'cand_follow_b',
      ),
    );
    repo.recordCall(
      record: _call(
        'call_nurse_job',
        DemoIds.nurse,
        candidateId: 'cand_follow_c',
      ),
    );
    final snapshot = container.read(mockRepositoryProvider);
    expect(
      snapshot.activities.where((item) => item.id.contains('call_other_job')),
      isEmpty,
    );
    expect(
      snapshot.activities.where((item) => item.id.contains('call_nurse_job')),
      hasLength(2),
    );
  });

  test('simulate and cancel update the local activity state', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final repo = container.read(mockRepositoryProvider.notifier);
    final before = container.read(mockRepositoryProvider).communications.length;

    expect(
      repo.simulateActivity(
        'fua_karthik_retry',
        now: DateTime(2026, 10, 7, 21, 0),
      ),
      isTrue,
    );
    final failed = container
        .read(mockRepositoryProvider)
        .activities
        .firstWhere((item) => item.id == 'fua_karthik_retry');
    expect(failed.status, FollowUpActivityStatus.failedPreview);
    expect(failed.failureReason, contains('Nothing was sent'));
    expect(
      container.read(mockRepositoryProvider).communications.length,
      before,
    );

    expect(
      repo.simulateActivity(
        'fua_lakshmi_wa',
        now: DateTime(2026, 10, 7, 11, 0),
      ),
      isTrue,
    );
    final sent = container
        .read(mockRepositoryProvider)
        .activities
        .firstWhere((item) => item.id == 'fua_lakshmi_wa');
    expect(sent.status, FollowUpActivityStatus.simulated);
    expect(sent.detail.toLowerCase(), contains('not sent'));

    expect(repo.cancelActivity('fua_lakshmi_wa'), isFalse);
    expect(repo.cancelActivity('fua_revathi_cancel'), isFalse);

    repo.recordCall(
      record: CallRecord(
        id: 'call_cancel_me',
        recruiterId: DemoIds.priya,
        candidateId: 'cand_follow_cancel',
        jobId: DemoIds.bde,
        startedAt: DateTime(2026, 10, 7, 11, 0),
        endedAt: DateTime(2026, 10, 7, 11, 4),
        outcome: CallOutcome.connected,
        disposition: CallDisposition.interested,
      ),
    );
    expect(
      repo.cancelActivity('fua_call_cancel_me_step_interested_wa'),
      isTrue,
    );
    final cancelled = container
        .read(mockRepositoryProvider)
        .activities
        .firstWhere(
          (item) => item.id == 'fua_call_cancel_me_step_interested_wa',
        );
    expect(cancelled.status, FollowUpActivityStatus.cancelled);
  });

  testWidgets('rules and scheduled activity show the sample workspace', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: FollowUpRulesScreen())),
    );
    expect(find.text('Interested → JD and interview reminder'), findsOneWidget);
    expect(find.text('Not reachable retry'), findsOneWidget);
    expect(find.textContaining('Preview a WhatsApp JD'), findsWidgets);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: FollowUpActivityScreen())),
    );
    await tester.pump();
    expect(find.text('Pending'), findsWidgets);
    expect(find.text('Simulated'), findsWidgets);
    expect(find.text('Cancelled'), findsWidgets);
    expect(find.text('Failed preview'), findsWidgets);
    expect(find.textContaining('not sent'), findsWidgets);
  });

  testWidgets('preview workflow lists the expected sequence', (tester) async {
    tester.view.physicalSize = const Size(1200, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: FollowUpEditorScreen(ruleId: 'rule_interested'),
        ),
      ),
    );
    final button = find.text('Preview workflow');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Expected sequence'), findsOneWidget);
    expect(find.textContaining('Preview a WhatsApp JD'), findsWidgets);
    expect(find.textContaining('This message was not sent'), findsWidgets);
    final rule =
        ProviderScope.containerOf(
              tester.element(find.text('Expected sequence')),
            )
            .read(mockRepositoryProvider)
            .rules
            .firstWhere((item) => item.id == 'rule_interested');
    final shifted = previewWorkflow(
      rule,
      DateTime.now(),
    ).any((step) => step.shifted);
    expect(
      find.textContaining('Moved into the calling window'),
      shifted ? findsWidgets : findsNothing,
    );
  });
}

CallRecord _call(String id, String jobId, {required String candidateId}) {
  final ended = DateTime(2026, 10, 7, 11, 0);
  return CallRecord(
    id: id,
    recruiterId: DemoIds.priya,
    candidateId: candidateId,
    jobId: jobId,
    startedAt: ended.subtract(const Duration(minutes: 3)),
    endedAt: ended,
    outcome: CallOutcome.connected,
    disposition: CallDisposition.interested,
  );
}
