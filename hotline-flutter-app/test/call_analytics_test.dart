import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/data/mock/mock_seed.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/analytics/analytics_charts.dart';
import 'package:gigkaro_hotline/features/analytics/analytics_screen.dart';
import 'package:gigkaro_hotline/features/analytics/call_analytics.dart';
import 'package:gigkaro_hotline/features/home/productivity.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 10, 7, 11, 30);
  final snapshot = DemoSeed.build(now: now);

  CallAnalyticsReport reportFor(
    AnalyticsQuery query, {
    AnalyticsGrain grain = AnalyticsGrain.day,
  }) {
    return buildCallAnalytics(
      snapshot: snapshot,
      query: query,
      now: now,
      grain: grain,
    );
  }

  test('charts and tables use the same attempts as the totals', () {
    final report = reportFor(const AnalyticsQuery());
    final attempts = report.totals.attempts;
    expect(attempts, greaterThan(0));
    expect(
      report.series.fold<int>(0, (sum, bucket) => sum + bucket.attempts),
      attempts,
    );
    expect(
      report.hours.fold<int>(0, (sum, hour) => sum + hour.hour.attempts),
      attempts,
    );
    expect(
      report.hours.fold<int>(0, (sum, hour) => sum + hour.calls.length),
      attempts,
    );
    expect(
      report.dispositions.fold<int>(0, (sum, slice) => sum + slice.attempts),
      attempts,
    );
    expect(
      report.recruiters.fold<int>(0, (sum, row) => sum + row.metrics.attempts),
      attempts,
    );
    expect(
      report.companies.fold<int>(0, (sum, row) => sum + row.metrics.attempts),
      attempts,
    );
    expect(
      report.jobs.fold<int>(0, (sum, row) => sum + row.metrics.attempts),
      attempts,
    );
    expect(report.totals.connectionRate, report.totals.connected / attempts);
    expect(
      report.totals.talkTime,
      report.calls.fold(Duration.zero, (sum, call) => sum + call.talkTime),
    );

    for (final grain in AnalyticsGrain.values) {
      final view = reportFor(const AnalyticsQuery(), grain: grain);
      expect(
        view.series.fold<int>(0, (sum, bucket) => sum + bucket.attempts),
        view.totals.attempts,
      );
    }
  });

  test('recruiter totals match the personal dashboard definitions', () {
    final report = reportFor(const AnalyticsQuery());
    final priya = buildProductivity(
      snapshot: snapshot,
      recruiterId: DemoIds.priya,
      now: now,
      selection: const DashboardSelection(preset: DashboardPreset.month),
    );
    final row = report.recruiters.firstWhere(
      (item) => item.title == 'Priya Nair',
    );
    expect(row.metrics.attempts, priya.attempts);
    expect(row.metrics.connected, priya.connected);
    expect(row.metrics.talkTime, priya.talkTime);
    expect(row.metrics.connectionRate, priya.connectionRate);
    expect(row.metrics.interestedCandidates, priya.interestedCandidates);
    expect(row.metrics.interviewsScheduled, priya.interviewsScheduled);
    expect(row.metrics.joinings, priya.joinings);
    expect(row.metrics.interestedCandidates, lessThan(row.metrics.attempts));
  });

  test('filters narrow the shared calls and an empty range has no rate', () {
    final all = reportFor(const AnalyticsQuery());
    final hm = reportFor(const AnalyticsQuery(desk: HiringDesk.hm));
    expect(hm.totals.attempts, lessThan(all.totals.attempts));
    expect(hm.calls, isNotEmpty);
    expect(
      hm.calls.every(
        (call) =>
            snapshot.recruiterById(call.recruiterId)?.desk == HiringDesk.hm,
      ),
      isTrue,
    );
    expect(
      hm.recruiters.every((row) => row.subtitle!.startsWith('HM')),
      isTrue,
    );

    final company = reportFor(
      const AnalyticsQuery(company: 'Northstar Logistics'),
    );
    expect(company.calls, isNotEmpty);
    expect(company.companies.single.title, 'Northstar Logistics');
    expect(
      company.calls.every(
        (call) =>
            snapshot.jobById(call.jobId)?.company == 'Northstar Logistics',
      ),
      isTrue,
    );

    final source = snapshot.candidateById(all.calls.first.candidateId)!.source;
    final sourced = reportFor(AnalyticsQuery(source: source));
    expect(sourced.totals.attempts, greaterThan(0));
    expect(
      sourced.calls.every(
        (call) => snapshot.candidateById(call.candidateId)?.source == source,
      ),
      isTrue,
    );

    final empty = reportFor(const AnalyticsQuery(location: 'Atlantis'));
    expect(empty.totals.attempts, 0);
    expect(empty.totals.connectionRate, isNull);
    expect(formatConnectionRate(empty.totals.connectionRate), metricEmDash);
    expect(empty.companies, isEmpty);
    expect(empty.jobs, isEmpty);
    expect(empty.dispositions, isEmpty);
  });

  test('unique candidates stay distinct from repeated attempts', () {
    final started = DateTime(2026, 10, 7, 10);
    final calls = [
      CallRecord(
        id: 'repeat_a',
        recruiterId: DemoIds.priya,
        candidateId: 'cand_lakshmi',
        jobId: DemoIds.bde,
        startedAt: started,
        endedAt: started.add(const Duration(minutes: 4)),
        connectedAt: started,
        outcome: CallOutcome.connected,
        disposition: CallDisposition.interested,
      ),
      CallRecord(
        id: 'repeat_b',
        recruiterId: DemoIds.priya,
        candidateId: 'cand_lakshmi',
        jobId: DemoIds.bde,
        startedAt: started.add(const Duration(hours: 1)),
        endedAt: started.add(const Duration(hours: 1, minutes: 3)),
        connectedAt: started.add(const Duration(hours: 1)),
        outcome: CallOutcome.connected,
        disposition: CallDisposition.interested,
      ),
    ];
    expect(calls.length, 2);
    expect(uniqueCandidateNames(snapshot, calls, CallDisposition.interested), [
      'Lakshmi Narayan',
    ]);
    expect(measureCalls(snapshot, calls).interestedCandidates, 1);
    expect(measureCalls(snapshot, calls).attempts, 2);
  });

  test('breakdown sort and the export preview read the same report', () {
    final report = reportFor(const AnalyticsQuery());
    final busiest = sortBreakdown(
      report.recruiters,
      BreakdownColumn.attempts,
      ascending: false,
    );
    expect(
      busiest.first.metrics.attempts,
      greaterThanOrEqualTo(busiest.last.metrics.attempts),
    );
    final names = sortBreakdown(
      report.recruiters,
      BreakdownColumn.name,
      ascending: true,
    );
    expect(names.first.title, 'Arjun Mehta');
    expect(names.last.title, 'Rohan Iyer');

    final preview = buildExportPreview(snapshot, report);
    expect(preview.reportName, contains('Call analytics'));
    expect(preview.filters, contains('Desk · HM and SHM'));
    expect(preview.filters, contains('Location · All locations'));
    expect(preview.totalAttempts, report.totals.attempts);
    expect(preview.sampleRows, isNotEmpty);
    expect(preview.sampleRows.length, lessThanOrEqualTo(5));
    expect(preview.sampleRows.first, contains('·'));
  });

  testWidgets('manager can change grain, open a row, and preview an export', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(480, 6400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: AnalyticsScreen())),
      ),
    );
    await tester.pump();

    expect(find.text('Call attempts'), findsOneWidget);
    expect(find.text('Connection rate'), findsOneWidget);
    expect(find.text('Talk time'), findsOneWidget);
    expect(find.text('Interested candidates'), findsOneWidget);
    expect(find.byKey(const Key('apply-filters')), findsOneWidget);
    expect(find.text('Day'), findsOneWidget);

    await tester.tap(find.text('Week'));
    await tester.pump();
    expect(find.text('Week'), findsOneWidget);

    await tester.ensureVisible(find.text('Priya Nair'));
    await tester.tap(find.text('Priya Nair'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Lakshmi Narayan'), findsWidgets);

    Navigator.of(tester.element(find.text('Lakshmi Narayan').first)).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.ensureVisible(find.byKey(const Key('export-preview')));
    await tester.tap(find.byKey(const Key('export-preview')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Preview only'), findsOneWidget);
    expect(find.text('Report name'), findsOneWidget);
    expect(find.textContaining('Date ·'), findsWidgets);

    await tester.tap(find.widgetWithText(FilledButton, 'Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byKey(const Key('clear-filters')));
    await tester.pump();
    expect(find.text('Call attempts'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AnalyticsChartEmpty(message: 'No calls match these filters.'),
        ),
      ),
    );
    expect(find.text('Nothing to chart'), findsOneWidget);
    expect(find.text('No calls match these filters.'), findsOneWidget);
  });
}
