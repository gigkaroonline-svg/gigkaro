import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/core/format/formatters.dart';
import 'package:gigkaro_hotline/core/widgets/metric_card.dart';
import 'package:gigkaro_hotline/data/mock/mock_repository.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/home/home_screen.dart';
import 'package:gigkaro_hotline/features/home/home_view.dart';
import 'package:gigkaro_hotline/features/home/productivity.dart';
import 'package:gigkaro_hotline/features/session/demo_role_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home statistic grid matches the selected period', (tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final recruiter = container.read(currentRecruiterProvider);
    final now = DateTime.now();
    final today = container.read(homeViewProvider) as RecruiterHomeView;
    expect(today.metrics.map((metric) => metric.label), [
      'Call attempts',
      'Connected calls',
      'Talk time',
      'First and last call',
      'Calls per hour',
      'Connection rate',
      'Interested candidates',
      'Interviews scheduled',
    ]);
    for (final metric in today.metrics) {
      expect(_card(tester, metric.label).value, metric.value);
      expect(_card(tester, metric.label).footnote, metric.footnote);
    }
    expect(
      _card(tester, 'Call attempts').value,
      '${today.report.attempts}',
    );
    expect(
      _card(tester, 'Connected calls').value,
      '${today.report.connected}',
    );
    expect(
      _card(tester, 'Talk time').value,
      formatDuration(today.report.talkTime),
    );
    expect(
      _card(tester, 'Connection rate').value,
      formatConnectionRate(today.report.connectionRate),
    );
    expect(
      _card(tester, 'Calls per hour').value,
      formatCallsPerHour(today.report.callsPerHour),
    );
    expect(
      _card(tester, 'Interested candidates').value,
      '${today.report.interestedCandidates}',
    );
    if (today.report.attempts > 0) {
      expect(
        today.report.connectionRate,
        today.report.connected / today.report.attempts,
      );
    }

    expect(find.text('Work time'), findsNothing);
    expect(find.text('Not clocked in'), findsNothing);

    await tester.tap(find.text('Yesterday'));
    await tester.pumpAndSettle();
    final yesterday = container.read(homeViewProvider) as RecruiterHomeView;
    expect(yesterday.report.period.label, startsWith('Yesterday'));
    expect(
      _card(tester, 'Call attempts').value,
      '${yesterday.report.attempts}',
    );
    expect(
      _card(tester, 'Talk time').value,
      formatDuration(yesterday.report.talkTime),
    );

    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    final before = (container.read(homeViewProvider) as RecruiterHomeView).report;
    final started = now.subtract(const Duration(minutes: 2));
    container.read(mockRepositoryProvider.notifier).recordCall(
      record: CallRecord(
        id: 'call_grid_probe',
        recruiterId: recruiter.id,
        candidateId: 'cand_aditi',
        jobId: 'job_bde',
        startedAt: started,
        connectedAt: started,
        endedAt: now,
        outcome: CallOutcome.connected,
        disposition: CallDisposition.interested,
        recruiterReported: true,
      ),
    );
    await tester.pump();
    final after = container.read(homeViewProvider) as RecruiterHomeView;
    expect(after.report.attempts, before.attempts + 1);
    expect(after.report.connected, before.connected + 1);
    expect(
      after.report.talkTime,
      before.talkTime + const Duration(minutes: 2),
    );
    expect(_card(tester, 'Call attempts').value, '${after.report.attempts}');
    expect(_card(tester, 'Connected calls').value, '${after.report.connected}');
    expect(_card(tester, 'Talk time').value, formatDuration(after.report.talkTime));
    expect(
      _card(tester, 'Connection rate').value,
      formatConnectionRate(after.report.connectionRate),
    );
  });
}

MetricCard _card(WidgetTester tester, String label) {
  final cards = tester.widgetList<MetricCard>(find.byType(MetricCard));
  return cards.firstWhere((card) => card.label == label);
}
