import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/core/router/app_router.dart';
import 'package:gigkaro_hotline/data/mock/mock_repository.dart';
import 'package:gigkaro_hotline/data/mock/mock_seed.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/manager/manager_controls.dart';
import 'package:gigkaro_hotline/features/manager/manager_controls_screen.dart';
import 'package:gigkaro_hotline/features/session/demo_role_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 10, 7, 11, 30);

  test('allocation updates the queue and keeps the caller on past calls', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final repo = container.read(mockRepositoryProvider.notifier);
    final before = container.read(mockRepositoryProvider);
    final meeraCalls = [
      for (final call in before.calls)
        if (call.candidateId == 'cand_meera') call.recruiterId,
    ];
    expect(meeraCalls, isNotEmpty);
    expect(meeraCalls.every((id) => id == DemoIds.priya), isTrue);

    final missingReason = repo.applyAllocation(
      actorId: DemoIds.ananya,
      moves: [(entryId: 'qe_meera', toRecruiterId: DemoIds.kavya)],
      reason: '   ',
      summary: 'Should not save',
      now: now,
    );
    expect(missingReason, isFalse);
    expect(
      container
          .read(mockRepositoryProvider)
          .queueForCandidate('cand_meera')
          ?.recruiterId,
      DemoIds.priya,
    );

    final saved = repo.applyAllocation(
      actorId: DemoIds.ananya,
      moves: [(entryId: 'qe_meera', toRecruiterId: DemoIds.kavya)],
      reason: 'Shift cover',
      summary: 'Kavya Reddy receives Meera Iyer. Reason: Shift cover',
      now: now,
    );
    expect(saved, isTrue);
    final after = container.read(mockRepositoryProvider);
    expect(after.queueForCandidate('cand_meera')?.recruiterId, DemoIds.kavya);
    expect(
      after.calls
          .where((call) => call.candidateId == 'cand_meera')
          .map((call) => call.recruiterId),
      everyElement(DemoIds.priya),
    );
    expect(
      after.callbacks.firstWhere((item) => item.id == 'cb_meera').recruiterId,
      DemoIds.kavya,
    );
    expect(
      after.activities
          .firstWhere((item) => item.id == 'fua_lakshmi_wa')
          .recruiterId,
      DemoIds.priya,
    );
    expect(after.managerLog.single.summary, contains('Shift cover'));

    final pool = repo.applyAllocation(
      actorId: DemoIds.ananya,
      moves: [
        (entryId: 'qe_deepa', toRecruiterId: DemoIds.arjun),
        (entryId: 'qe_kiran', toRecruiterId: DemoIds.priya),
      ],
      reason: '',
      summary: 'Split the unassigned pool',
      now: now.add(const Duration(minutes: 1)),
    );
    expect(pool, isTrue);
    final split = container.read(mockRepositoryProvider);
    expect(split.queueForCandidate('cand_deepa')?.recruiterId, DemoIds.arjun);
    expect(split.queueForCandidate('cand_kiran')?.recruiterId, DemoIds.priya);
    expect(split.managerLog.first.summary, 'Split the unassigned pool');
  });

  test(
    'equal split, overdue callbacks, targets, and history stay consistent',
    () {
      final snapshot = DemoSeed.build(now: now);
      final rows = assignmentRows(snapshot);
      final deepa = rows.firstWhere((row) => row.entryId == 'qe_deepa');
      final salim = rows.firstWhere((row) => row.entryId == 'qe_salim');
      final kiran = rows.firstWhere((row) => row.entryId == 'qe_kiran');
      final owners = fieldRecruiters(snapshot);
      final pair = owners
          .where(
            (person) =>
                person.id == DemoIds.arjun || person.id == DemoIds.priya,
          )
          .toList();
      final preview = buildAllocation(
        selected: [kiran, deepa, salim],
        recruiters: pair,
        mode: AllocationMode.equal,
        reason: '',
      );
      expect(preview.canSave, isTrue);
      expect(preview.moves.map((move) => move.row.candidateName), [
        'Deepa Natarajan',
        'Kiran Deshmukh',
        'Salim Ahmed',
      ]);
      expect(preview.moves.map((move) => move.to.name), [
        'Arjun Mehta',
        'Priya Nair',
        'Arjun Mehta',
      ]);

      final blocked = buildAllocation(
        selected: [rows.firstWhere((row) => row.entryId == 'qe_meera')],
        recruiters: [
          fieldRecruiters(
            snapshot,
          ).firstWhere((person) => person.id == DemoIds.kavya),
        ],
        mode: AllocationMode.manual,
        reason: '',
      );
      expect(blocked.canSave, isFalse);

      final overdue = overdueCallbacks(snapshot, now);
      expect(overdue.map((row) => row.candidateName), contains('Divya Menon'));
      expect(
        overdue.map((row) => row.candidateName),
        isNot(contains('Vignesh Kumar')),
      );

      final pace = recruiterPace(snapshot, now);
      final priya = pace.firstWhere((row) => row.recruiterId == DemoIds.priya);
      expect(priya.callTarget, 40);
      expect(priya.attempts, greaterThan(0));
      expect(priya.attempts, isNot(priya.callTarget));

      final history = teamHistory(snapshot, recruiterId: DemoIds.priya);
      final meera = history.firstWhere((row) => row.call.id == 'call_priya_01');
      expect(meera.recruiterName, 'Priya Nair');
      expect(meera.recordingLabel, 'Recording available');

      final export = buildControlsExport(snapshot, now);
      expect(export.lines.first, controlsExportNote);
      expect(
        export.lines.any((line) => line.startsWith('Priya Nair:')),
        isTrue,
      );

      final container = ProviderContainer();
      addTearDown(container.dispose);
      final saved = container
          .read(mockRepositoryProvider.notifier)
          .saveDailyTargets(
            actorId: DemoIds.ananya,
            targets: [
              for (final target in snapshot.targets)
                if (target.recruiterId == DemoIds.priya)
                  const DailyTarget(
                    recruiterId: DemoIds.priya,
                    calls: 20,
                    talkMinutes: 90,
                    interviews: 4,
                  )
                else
                  target,
            ],
            now: now,
          );
      expect(saved, isTrue);
      final again = container
          .read(mockRepositoryProvider.notifier)
          .saveDailyTargets(
            actorId: DemoIds.ananya,
            targets: container.read(mockRepositoryProvider).targets,
            now: now,
          );
      expect(again, isFalse);
      expect(
        container.read(mockRepositoryProvider).managerLog.single.summary,
        contains('20 calls'),
      );
    },
  );

  testWidgets('a manager previews and confirms an assignment', (tester) async {
    tester.view.physicalSize = const Size(420, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(demoRoleProvider.notifier).setRole(RecruiterRole.manager);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: ManagerControlsScreen())),
      ),
    );
    await tester.pump();

    expect(find.text('Export preview'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('owner-rec_priya')));
    await tester.pump();
    final deepa = find.byKey(const ValueKey('assign-qe_deepa'));
    await tester.ensureVisible(deepa);
    await tester.tap(deepa);
    await tester.pump();
    final preview = find.text('Preview allocation');
    await tester.ensureVisible(preview);
    await tester.tap(preview);
    await tester.pump();
    expect(find.text('Confirm assignment'), findsOneWidget);
    expect(find.text('Deepa Natarajan'), findsWidgets);
    await tester.tap(find.text('Save assignment'));
    await tester.pump();

    expect(
      container
          .read(mockRepositoryProvider)
          .queueForCandidate('cand_deepa')
          ?.recruiterId,
      DemoIds.priya,
    );
    final log = container.read(mockRepositoryProvider).managerLog.single;
    expect(log.summary, contains('Deepa Natarajan'));
    expect(
      container.read(mockRepositoryProvider).recruiterById(log.actorId)?.name,
      'Ananya Sharma',
    );
  });

  testWidgets('a recruiter is sent away from manager controls', (tester) async {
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
    router.go('/assignments');
    await tester.pump();
    expect(router.state.uri.path, '/more');
    container.read(demoRoleProvider.notifier).setRole(RecruiterRole.manager);
    router.go('/analytics');
    await tester.pump();
    expect(router.state.uri.path, '/more');
    await tester.pumpWidget(const SizedBox());
  });
}
