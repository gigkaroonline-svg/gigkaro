import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:gigkaro_hotline/core/router/app_router.dart';
import 'package:gigkaro_hotline/data/mock/mock_seed.dart';
import 'package:gigkaro_hotline/data/models/recruiter.dart';
import 'package:gigkaro_hotline/features/auth/portal_auth.dart';
import 'package:gigkaro_hotline/features/more/more_screen.dart';
import 'package:gigkaro_hotline/features/session/demo_role_controller.dart';
import 'package:gigkaro_hotline/features/team/hotline_team.dart';
import 'package:gigkaro_hotline/features/team/hotline_team_controller.dart';
import 'package:gigkaro_hotline/features/team/team_member_screen.dart';
import 'package:gigkaro_hotline/features/working_time/hotline_work_api.dart';
import 'package:gigkaro_hotline/features/team/team_monitor.dart';
import 'package:gigkaro_hotline/features/team/team_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime(2026, 10, 7, 11, 30);

  test('online is the sum of the session statuses', () {
    final monitor = seedTeamMonitor(now);
    final summary = summarizeMonitor(monitor.members);

    final exclusive = monitorStatuses.fold<int>(
      0,
      (sum, status) => sum + summary.of(status),
    );
    expect(summary.online, exclusive);
    expect(summary.online, 4);
    expect(summary.of(MonitorStatus.available), 1);
    expect(summary.of(MonitorStatus.dialing), 1);
    expect(summary.of(MonitorStatus.onCall), 1);
    expect(summary.of(MonitorStatus.afterCall), 0);
    expect(summary.of(MonitorStatus.idle), 0);
    expect(summary.of(MonitorStatus.onBreak), 1);
    expect(summary.of(MonitorStatus.offline), 0);
  });

  test('filters and the demo script stay deterministic', () {
    final snapshot = DemoSeed.build(now: now);
    final monitor = seedTeamMonitor(now);
    final hm = monitorRows(
      snapshot: snapshot,
      monitor: monitor,
      query: const TeamMonitorQuery(desk: HiringDesk.hm),
    );
    expect(hm.map((row) => row.recruiter.name), ['Kavya Reddy', 'Priya Nair']);
    expect(hm.every((row) => row.recruiter.desk == HiringDesk.hm), isTrue);

    final search = monitorRows(
      snapshot: snapshot,
      monitor: monitor,
      query: const TeamMonitorQuery(search: 'mehta'),
    );
    expect(search.single.recruiter.name, 'Arjun Mehta');
    expect(search.single.recruiter.teamName, 'South Pod');

    final priya = dayStats(snapshot, DemoIds.priya, now);
    final attempts = snapshot.calls
        .where(
          (call) =>
              call.recruiterId == DemoIds.priya &&
              call.startedAt.year == now.year &&
              call.startedAt.month == now.month &&
              call.startedAt.day == now.day,
        )
        .length;
    expect(priya.attempts, attempts);
    expect(priya.attempts, greaterThan(0));
    expect(priya.connected, lessThanOrEqualTo(priya.attempts));

    final first = monitor.advance(now.add(const Duration(seconds: 5)));
    final again = seedTeamMonitor(
      now,
    ).advance(now.add(const Duration(seconds: 5)));
    expect(first.member(DemoIds.kavya)!.current.status, MonitorStatus.onCall);
    expect(
      again.member(DemoIds.kavya)!.current.status,
      first.member(DemoIds.kavya)!.current.status,
    );
    expect(first.demoStep, again.demoStep);
    expect(first.lastRefreshed, now.add(const Duration(seconds: 5)));

    var running = monitor.setDemo(true);
    for (var second = 1; second <= 4; second++) {
      running = running.tick(now.add(Duration(seconds: second)));
    }
    expect(
      running.member(DemoIds.kavya)!.current.status,
      MonitorStatus.dialing,
    );
    expect(running.lastRefreshed, now);
    running = running.tick(now.add(const Duration(seconds: 5)));
    expect(running.member(DemoIds.kavya)!.current.status, MonitorStatus.onCall);
    expect(running.lastRefreshed, now.add(const Duration(seconds: 5)));
  });

  testWidgets('a recruiter is sent away from a team detail link', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(routerProvider);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    router.go('/team/${DemoIds.priya}');
    await tester.pump();
    expect(router.state.uri.path, '/more');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('manager can filter the pod and open a recruiter', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(demoRoleProvider.notifier).setRole(RecruiterRole.manager);

    final router = GoRouter(
      initialLocation: '/team',
      routes: [
        GoRoute(
          path: '/team',
          builder: (context, state) => const Scaffold(body: TeamScreen()),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) {
                return Scaffold(
                  body: TeamMemberScreen(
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

    expect(find.text('Priya Nair'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Run demo'), findsOneWidget);
    expect(find.text('Available'), findsWidgets);

    await tester.tap(find.text('HM'));
    await tester.pump();
    expect(find.text('Arjun Mehta'), findsNothing);
    expect(find.text('Priya Nair'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    expect(find.text('No matching recruiters'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('All'));
    await tester.pump();

    tester.view.physicalSize = const Size(1200, 1600);
    await tester.pump();
    expect(find.text('Connected'), findsOneWidget);

    await tester.tap(find.text('Priya Nair'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Activity timeline'), findsOneWidget);
    expect(find.text('Recent calls'), findsOneWidget);
    expect(find.text('Due callbacks'), findsOneWidget);
    expect(find.text('Assigned queue'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  test('team response keeps named people', () {
    final people = hotlineTeamFromJson({
      'data': {
        'people': [
          {
            'id': 'hr',
            'username': 'QA HR',
            'email': 'qa-hr@earlyjobs.ai',
            'role': 'HR',
            'level': 1,
            'managerId': 'hm',
          },
          {'id': '', 'username': 'Skipped'},
        ],
      },
    });
    expect(people, hasLength(1));
    expect(people.single.roleLabel, 'Intern Recruiter');
    expect(people.single.managerId, 'hm');
  });

  testWidgets('signed-in team lists people who report in', (tester) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          portalAccountProvider.overrideWith(_HmAccount.new),
          hotlineTeamProvider.overrideWith(_Branch.new),
          hotlineWorkTeamProvider.overrideWith((ref) async {
            return const [
              WorkPresence(
                recruiterId: 'hr',
                name: 'QA HR',
                status: 'working',
                todaySeconds: 3600,
                callingSeconds: 0,
              ),
            ];
          }),
        ],
        child: const MaterialApp(home: Scaffold(body: TeamScreen())),
      ),
    );
    await tester.pump();

    expect(find.text('QA HM'), findsNothing);
    expect(find.text('QA HR'), findsOneWidget);
    expect(find.text('QA SHM'), findsOneWidget);
    expect(find.text('Working'), findsOneWidget);
    expect(find.text('1h today'), findsOneWidget);
    expect(find.text('Run demo'), findsNothing);

    await tester.tap(find.text('Intern Recruiter'));
    await tester.pump();
    expect(find.text('QA HR'), findsOneWidget);
    expect(find.text('QA SHM'), findsNothing);
  });

  testWidgets('a signed-in manager opens team without the demo prompt', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/more',
      routes: [
        GoRoute(
          path: '/more',
          builder: (context, state) => const Scaffold(body: MoreScreen()),
        ),
        GoRoute(
          path: '/team',
          builder: (context, state) => const Scaffold(body: Text('team-open')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [portalAccountProvider.overrideWith(_HmAccount.new)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    await tester.scrollUntilVisible(find.text('Team'), 400);
    await tester.tap(find.text('Team'));
    await tester.pumpAndSettle();

    expect(find.text('Manager demo'), findsNothing);
    expect(find.text('team-open'), findsOneWidget);
  });
}

class _HmAccount extends PortalAccountController {
  @override
  PortalAccount? build() {
    return const PortalAccount(
      accessToken: 'token',
      id: 'hm',
      username: 'QA HM',
      email: 'qa-hm@earlyjobs.ai',
      role: 'HM',
    );
  }
}

class _Branch extends HotlineTeamController {
  @override
  HotlineTeamState build() {
    return const HotlineTeamState(
      people: [
        HotlineTeamMember(
          id: 'hm',
          name: 'QA HM',
          email: 'qa-hm@earlyjobs.ai',
          role: 'HM',
          level: 2,
        ),
        HotlineTeamMember(
          id: 'hr',
          name: 'QA HR',
          email: 'qa-hr@earlyjobs.ai',
          role: 'HR',
          level: 1,
          managerId: 'hm',
        ),
        HotlineTeamMember(
          id: 'shm',
          name: 'QA SHM',
          email: 'qa-shm@earlyjobs.ai',
          role: 'SHM',
          level: 3,
        ),
      ],
    );
  }
}
