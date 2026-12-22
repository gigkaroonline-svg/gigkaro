import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:gigkaro_hotline/data/mock/mock_seed.dart';
import 'package:gigkaro_hotline/data/models/recruiter.dart';
import 'package:gigkaro_hotline/features/home/productivity.dart';
import 'package:gigkaro_hotline/features/leaderboard/leaderboard.dart';
import 'package:gigkaro_hotline/features/leaderboard/leaderboard_detail_screen.dart';
import 'package:gigkaro_hotline/features/leaderboard/leaderboard_screen.dart';
import 'package:gigkaro_hotline/features/session/demo_role_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 10, 7, 11, 30);
  final snapshot = DemoSeed.build(now: now);

  LeaderboardBoard boardFor(LeaderboardSelection selection) {
    return buildLeaderboard(snapshot: snapshot, now: now, selection: selection);
  }

  test('each ranking uses the same call definitions as the dashboard', () {
    final calls = boardFor(const LeaderboardSelection(minimumAttempts: 5));
    expect(calls.ranked.map((entry) => entry.recruiter.name), [
      'Priya Nair',
      'Kavya Reddy',
    ]);
    expect(calls.ranked.map((entry) => entry.rank), [1, 2]);
    expect(
      calls.belowMinimum.map((entry) => entry.recruiter.name),
      containsAll(['Arjun Mehta', 'Rohan Iyer']),
    );
    expect(calls.belowMinimum.every((entry) => entry.rank == null), isTrue);

    final priyaDash = buildProductivity(
      snapshot: snapshot,
      recruiterId: DemoIds.priya,
      now: now,
    );
    final rate = boardFor(
      const LeaderboardSelection(
        metric: LeaderboardMetric.connectionRate,
        minimumAttempts: 5,
      ),
    );
    final priya = rate.entryFor(DemoIds.priya)!;
    expect(priya.metrics.attempts, priyaDash.attempts);
    expect(priya.metrics.connected, priyaDash.connected);
    expect(priya.metrics.connectionRate, priyaDash.connectionRate);
    expect(priya.valueLabel, '56%');
    expect(priya.supportLabel, '5 connected · 9 calls');
    expect(priya.rank, 1);

    final interested = boardFor(
      const LeaderboardSelection(
        metric: LeaderboardMetric.interested,
        minimumAttempts: 1,
      ),
    ).entryFor(DemoIds.priya)!;
    expect(interested.metrics.interestedCandidates, 1);
    expect(interested.metrics.attempts, 9);
    expect(interested.valueLabel, '1');
    expect(interested.supportLabel, '9 attempts');
  });

  test('tied joinings share a rank and the team filter is exact', () {
    final month = boardFor(
      const LeaderboardSelection(
        period: DashboardPreset.month,
        metric: LeaderboardMetric.joinings,
        minimumAttempts: 1,
      ),
    );
    expect(month.entryFor(DemoIds.priya)!.rank, 1);
    expect(month.entryFor(DemoIds.priya)!.metrics.joinings, 1);
    final others = [
      month.entryFor(DemoIds.arjun)!,
      month.entryFor(DemoIds.kavya)!,
      month.entryFor(DemoIds.rohan)!,
    ];
    expect(others.every((entry) => entry.rank == 2), isTrue);
    expect(others.every((entry) => entry.metrics.joinings == 0), isTrue);

    final pod = boardFor(const LeaderboardSelection(teamName: 'South Pod'));
    expect(pod.ranked.length + pod.belowMinimum.length, 4);
    final missing = boardFor(const LeaderboardSelection(teamName: 'North Pod'));
    expect(missing.ranked, isEmpty);
    expect(missing.belowMinimum, isEmpty);
  });

  testWidgets('the current recruiter can open performance details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(demoRoleProvider.notifier).setRole(RecruiterRole.recruiter);

    final router = GoRouter(
      initialLocation: '/leaderboard',
      routes: [
        GoRoute(
          path: '/leaderboard',
          builder: (context, state) =>
              const Scaffold(body: LeaderboardScreen()),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) {
                return Scaffold(
                  body: LeaderboardDetailScreen(
                    recruiterId: state.pathParameters['id']!,
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    expect(find.text('Total calls'), findsOneWidget);
    expect(find.text('Minimum attempts'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Under the minimum'), findsOneWidget);

    await tester.ensureVisible(find.text('Connection rate'));
    await tester.tap(find.text('Connection rate'));
    await tester.pump();
    expect(find.textContaining('connected ·'), findsWidgets);

    await tester.ensureVisible(find.text('Priya Nair'));
    await tester.tap(find.text('Priya Nair'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Attempts in this period'), findsOneWidget);
    expect(find.text('Talk time'), findsWidgets);
    expect(find.textContaining('Rank '), findsOneWidget);
    expect(find.textContaining('not added into a score'), findsOneWidget);
    expect(find.text('5 connected · 9 calls'), findsWidgets);
  });
}
