import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/data/mock/mock_seed.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/data/mock/demo_snapshot.dart';
import 'package:gigkaro_hotline/features/home/home_screen.dart';
import 'package:gigkaro_hotline/features/home/home_view.dart';
import 'package:gigkaro_hotline/features/home/productivity.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 10, 7, 11, 30);
  final snapshot = DemoSeed.build(now: now);
  final priya = snapshot.personaFor(RecruiterRole.recruiter);

  RecruiterHomeView homeFor(DashboardSelection selection) {
    final view = buildHomeView(
      snapshot: snapshot,
      recruiter: priya,
      role: RecruiterRole.recruiter,
      now: now,
      selection: selection,
    );
    return view as RecruiterHomeView;
  }

  String metric(RecruiterHomeView home, String label) {
    return home.metrics.firstWhere((item) => item.label == label).value;
  }

  test('today’s dashboard is derived from Priya’s call records', () {
    final home = homeFor(const DashboardSelection());
    final report = home.report;
    expect(int.parse(home.metrics.first.value), report.attempts);
    expect(report.attempts, 9);
    expect(report.connected, 5);
    expect(metric(home, 'Connection rate'), '56%');
    expect(metric(home, 'Calls per hour'), isNot(metricEmDash));
    expect(metric(home, 'Interested candidates'), '1');
    expect(metric(home, 'Interviews scheduled'), '1');
    expect(home.metrics.any((item) => item.label == 'Joinings'), isFalse);
    expect(
      home.metrics
          .firstWhere((item) => item.label == 'Interested candidates')
          .detailLines,
      ['Lakshmi Narayan'],
    );
    expect(report.connectionRate, report.connected / report.attempts);
  });

  test('week and month ranges include earlier records, yesterday does not', () {
    final today = homeFor(const DashboardSelection()).report.attempts;
    final yesterday = homeFor(
      const DashboardSelection(preset: DashboardPreset.yesterday),
    );
    final week = homeFor(
      const DashboardSelection(preset: DashboardPreset.week),
    );
    final month = homeFor(
      const DashboardSelection(preset: DashboardPreset.month),
    );
    expect(yesterday.report.attempts, 8);
    expect(week.report.attempts, greaterThan(today));
    expect(month.report.joinings, 1);
    expect(month.report.joiningNames, ['Shruti Pillai']);
    expect(yesterday.report.joinings, 0);
    expect(week.report.joinings, 0);
  });

  test('empty periods use an em dash for rates', () {
    final home = homeFor(
      DashboardSelection(
        preset: DashboardPreset.custom,
        customStart: DateTime(2020, 1, 1),
        customEnd: DateTime(2020, 1, 1),
      ),
    );
    expect(metric(home, 'Call attempts'), '0');
    expect(metric(home, 'Connection rate'), metricEmDash);
    expect(metric(home, 'Calls per hour'), metricEmDash);
    expect(metric(home, 'First and last call'), metricEmDash);
    expect(home.metrics.any((item) => item.label == 'Joinings'), isFalse);
  });

  test('candidate outcomes count each person once', () {
    final when = DateTime(2026, 10, 7, 10);
    final report = buildProductivity(
      snapshot: DemoSnapshot(
        recruiters: const [],
        candidates: const [
          Candidate(
            id: 'cand_one',
            name: 'Asha Rao',
            phone: '+91 98000 00001',
            city: 'Chennai',
            email: 'asha@mail.demo',
            experienceMonths: 12,
            currentTitle: 'Associate',
            noticePeriod: 'Immediate',
            skills: ['English'],
            source: 'Referral',
          ),
        ],
        jobs: const [],
        calls: [
          _attempt('a', when, CallDisposition.interested),
          _attempt(
            'b',
            when.add(const Duration(hours: 1)),
            CallDisposition.interested,
          ),
        ],
        callbacks: const [],
        sessions: const [],
        communications: const [],
        rules: const [],
        activities: const [],
        queues: const [],
      ),
      recruiterId: 'rec_test',
      now: DateTime(2026, 10, 7, 12),
    );
    expect(report.attempts, 2);
    expect(report.interestedCandidates, 1);
    expect(report.interestedNames, ['Asha Rao']);
    expect(report.callsPerHour, isNull);
  });

  testWidgets('the dashboard opens metric details and changes period', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1400);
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

    expect(find.text('Start calling'), findsOneWidget);
    expect(find.text('Calls by hour'), findsOneWidget);
    expect(find.text('Call status'), findsOneWidget);
    expect(find.text('Progress against targets'), findsNothing);

    final attempts = find.text('Call attempts');
    await tester.ensureVisible(attempts.first);
    await tester.tap(attempts.first);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Total call attempts whose start time'),
      findsOneWidget,
    );
    await tester.tap(find.byType(ModalBarrier).last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Yesterday'));
    await tester.tap(find.text('Yesterday'));
    await tester.pumpAndSettle();
    final home = container.read(homeViewProvider) as RecruiterHomeView;
    expect(home.report.period.label, contains('Yesterday'));
    expect(home.report.attempts, 8);
  });
}

CallRecord _attempt(String id, DateTime started, CallDisposition disposition) {
  return CallRecord(
    id: id,
    recruiterId: 'rec_test',
    candidateId: 'cand_one',
    jobId: 'job_test',
    startedAt: started,
    endedAt: started.add(const Duration(minutes: 4)),
    outcome: CallOutcome.connected,
    disposition: disposition,
    connectedAt: started.add(const Duration(seconds: 10)),
  );
}
