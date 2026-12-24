import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:gigkaro_hotline/data/mock/mock_seed.dart';
import 'package:gigkaro_hotline/features/home/productivity.dart';
import 'package:gigkaro_hotline/features/auth/portal_auth.dart';
import 'package:gigkaro_hotline/features/jobs/assigned_jobs_controller.dart';
import 'package:gigkaro_hotline/features/jobs/job_calling.dart';
import 'package:gigkaro_hotline/features/jobs/job_calling_screen.dart';
import 'package:gigkaro_hotline/features/jobs/jobs_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 10, 7, 11, 30);
  final snapshot = DemoSeed.build(now: now);

  JobCallingReport nurseReport([
    JobCallingQuery query = const JobCallingQuery(),
  ]) {
    return buildJobCalling(
      snapshot: snapshot,
      jobId: DemoIds.nurse,
      query: query,
    )!;
  }

  test('assigned jobs are the signed-in user list', () {
    final summaries = assignedJobSummariesFromJson({
      'data': {
        'jobs': [
          {
            'id': 'job_1',
            'title': 'Warehouse Associate',
            'companyName': 'Northstar',
            'location': 'Hyderabad',
            'status': 'published',
          },
          {'id': '', 'title': 'Skipped'},
          {
            'id': 'job_2',
            'title': 'Closed Role',
            'companyName': '',
            'location': 'Chennai',
            'status': 'archived',
          },
        ],
      },
    });

    expect(summaries, hasLength(2));
    expect(summaries.first.job.title, 'Warehouse Associate');
    expect(summaries.first.job.company, 'Northstar');
    expect(summaries.first.status, 'Open');
    expect(summaries.first.showCohort, isFalse);
    expect(summaries.last.status, 'Archived');
  });

  test('later stages stay inside earlier stage counts', () {
    final report = nurseReport();
    final steps = report.steps;
    for (var index = 1; index < steps.length; index++) {
      expect(steps[index].count, lessThanOrEqualTo(steps[index - 1].count));
      expect(
        steps[index].candidateIds.every(steps[index - 1].candidateIds.contains),
        isTrue,
      );
    }

    final interview = report.step(JobFunnelStage.interviewScheduled);
    expect(interview.candidateIds, containsAll(['cand_meera', 'cand_farhan']));
    expect(
      report.step(JobFunnelStage.interested).candidateIds,
      contains('cand_farhan'),
    );
    expect(report.step(JobFunnelStage.attended).count, 0);
    expect(report.step(JobFunnelStage.joined).count, 0);

    expect(report.attempts, 5);
    expect(report.candidatesCalled, 2);
    expect(report.attempts, isNot(report.candidatesCalled));
    expect(report.connectedCandidates, 2);
    expect(report.talkTime, const Duration(minutes: 24));
    expect(report.callsPerInterview, 2.5);
    expect(formatCallsPerOutcome(report.callsPerInterview), '2.5');
    expect(report.callsPerJoining, isNull);
    expect(formatCallsPerOutcome(report.callsPerJoining), metricEmDash);

    final dispositionAttempts = report.dispositions.fold<int>(
      0,
      (sum, row) => sum + row.attempts,
    );
    expect(dispositionAttempts, report.attempts);
    final activityAttempts = report.activity.fold<int>(
      0,
      (sum, day) => sum + day.attempts,
    );
    expect(activityAttempts, report.attempts);

    final people = stageCandidates(
      snapshot,
      report,
      JobFunnelStage.interviewScheduled,
    );
    expect(people.map((person) => person.candidate.name), [
      'Farhan Sheikh',
      'Meera Iyer',
    ]);
  });

  test('assignment filters define the cohort, not stray calls', () {
    final bde = buildJobCalling(
      snapshot: snapshot,
      jobId: DemoIds.bde,
      query: const JobCallingQuery(),
    )!;
    expect(
      bde.step(JobFunnelStage.assigned).candidateIds,
      contains('cand_aditi'),
    );
    expect(
      bde.step(JobFunnelStage.called).candidateIds,
      isNot(contains('cand_aditi')),
    );
    expect(
      bde.step(JobFunnelStage.joined).candidateIds,
      isNot(contains('cand_shruti')),
    );
    expect(bde.callsPerJoining, isNull);
    expect(bde.status, 'Open');
    expect(bde.recruiterNames, contains('Priya Nair'));

    final walkIn = nurseReport(const JobCallingQuery(source: 'Walk-in'));
    expect(walkIn.step(JobFunnelStage.assigned).candidateIds, ['cand_farhan']);
    expect(walkIn.attempts, 3);
    expect(formatCallsPerOutcome(walkIn.callsPerInterview), '3');

    final recent = nurseReport(
      queryForWindow(window: AssignmentWindow.sevenDays, now: now),
    );
    expect(recent.step(JobFunnelStage.assigned).count, 0);
    expect(recent.attempts, 0);
    expect(recent.callsPerInterview, isNull);

    final otherRecruiter = nurseReport(
      const JobCallingQuery(recruiterId: DemoIds.kavya),
    );
    expect(otherRecruiter.step(JobFunnelStage.assigned).count, 0);
  });

  testWidgets('a job opens its calling dashboard', (tester) async {
    tester.view.physicalSize = const Size(420, 2800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/jobs',
      routes: [
        GoRoute(
          path: '/jobs',
          builder: (context, state) => const Scaffold(body: JobsScreen()),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) {
                return Scaffold(
                  body: JobCallingScreen(jobId: state.pathParameters['id']!),
                );
              },
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await tester.pump();

    expect(find.text('Staff Nurse'), findsOneWidget);
    await tester.tap(find.text('Staff Nurse'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Horizon Hospitals · Chennai'), findsWidgets);
    expect(find.text('Open'), findsWidgets);
    expect(find.text('Call attempts'), findsOneWidget);
    expect(find.text('Candidates called'), findsOneWidget);
    expect(find.byTooltip(jobCohortTooltip), findsOneWidget);

    await tester.ensureVisible(find.text('Calls per joining').first);
    expect(find.text('Calls per joining'), findsWidgets);
    expect(find.text('2.5'), findsWidgets);
    expect(find.text(metricEmDash), findsWidgets);

    final interview = find.text('Interview scheduled').first;
    await tester.ensureVisible(interview);
    await tester.tap(interview);
    await tester.pump();
    await tester.ensureVisible(find.text('Meera Iyer').first);
    expect(find.text('Meera Iyer'), findsWidgets);
    expect(find.text('Farhan Sheikh'), findsWidgets);
  });

  testWidgets('swiping the jobs list reloads assigned jobs', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          portalAccountProvider.overrideWith(_SignedInAccount.new),
          assignedJobsProvider.overrideWith(_RefreshableJobs.new),
        ],
        child: const MaterialApp(home: JobsScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Telesales'), findsOneWidget);
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1200);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Warehouse Associate'), findsOneWidget);
    expect(find.text('Telesales'), findsNothing);
  });
}

class _SignedInAccount extends PortalAccountController {
  @override
  PortalAccount? build() {
    return const PortalAccount(
      accessToken: 'token',
      id: 'user_hr',
      username: 'QA HR',
      email: 'qa-hr@earlyjobs.ai',
      role: 'HR',
    );
  }
}

class _RefreshableJobs extends AssignedJobsController {
  @override
  AssignedJobsState build() => AssignedJobsState(jobs: _titles(['Telesales']));

  @override
  Future<void> reload() async {
    state = AssignedJobsState(jobs: _titles(['Warehouse Associate']));
  }
}

List<JobSummary> _titles(List<String> titles) {
  return assignedJobSummariesFromJson({
    'data': {
      'jobs': [
        for (final title in titles)
          {
            'id': title,
            'title': title,
            'companyName': 'GigKaro',
            'location': 'Hyderabad',
            'status': 'published',
          },
      ],
    },
  });
}
