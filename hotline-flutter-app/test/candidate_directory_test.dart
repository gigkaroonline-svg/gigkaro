import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:gigkaro_hotline/data/mock/mock_seed.dart';
import 'package:gigkaro_hotline/data/mock/mock_repository.dart';
import 'package:gigkaro_hotline/features/candidates/candidate_detail_screen.dart';
import 'package:gigkaro_hotline/features/candidates/candidate_directory.dart';
import 'package:gigkaro_hotline/features/candidates/candidates_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 10, 7, 11, 30);
  final snapshot = DemoSeed.build(now: now);

  test('search and filters use the shared candidate records', () {
    final byPhone = candidateRows(
      snapshot,
      const CandidateQuery(search: '98450'),
    );
    expect(byPhone.single.candidate.name, 'Aditi Krishnan');

    final nurse = candidateRows(
      snapshot,
      const CandidateQuery(jobId: DemoIds.nurse),
    );
    expect(nurse.any((row) => row.candidate.id == 'cand_meera'), isTrue);
    expect(nurse.any((row) => row.candidate.id == 'cand_aditi'), isFalse);

    final priya = candidateRows(
      snapshot,
      const CandidateQuery(recruiterId: DemoIds.priya, status: 'Waiting'),
    );
    expect(priya.any((row) => row.candidate.id == 'cand_aditi'), isTrue);

    final missing = candidateRows(
      snapshot,
      const CandidateQuery(search: 'zzzz'),
    );
    expect(missing, isEmpty);
  });

  test('the timeline keeps calls, messages, and interviews distinct', () {
    final meera = candidateTimeline(snapshot, 'cand_meera');
    final callCount = snapshot.calls
        .where((call) => call.candidateId == 'cand_meera')
        .length;
    expect(
      meera.where((item) => item.kind == TimelineKind.call).length,
      callCount,
    );
    final interviewCall = meera.firstWhere(
      (item) => item.id == 'call_priya_01',
    );
    expect(interviewCall.title, 'Outgoing call');
    expect(
      interviewCall.lines.any((line) => line.contains('Connected')),
      isTrue,
    );
    expect(
      interviewCall.lines.any((line) => line.contains('Interview scheduled')),
      isTrue,
    );
    expect(
      interviewCall.lines.any((line) => line.contains('Recording available')),
      isTrue,
    );
    expect(filterTimeline(meera, TimelineFilter.interviews), isNotEmpty);
    expect(
      filterTimeline(
        meera,
        TimelineFilter.calls,
      ).every((item) => item.kind == TimelineKind.call),
      isTrue,
    );

    final vignesh = candidateTimeline(snapshot, 'cand_vignesh');
    expect(vignesh.any((item) => item.title == 'Incoming call'), isTrue);

    final message = candidateTimeline(
      snapshot,
      'cand_neha',
    ).firstWhere((item) => item.kind == TimelineKind.message);
    expect(message.demoOnly, isTrue);
    expect(message.title, contains('Demo'));
    expect(message.lines.last, 'Demo only. This message was not sent.');

    final days = groupTimeline(meera, now);
    expect(days.map((day) => day.label), contains('Today'));
    expect(days.first.items.first.recruiterName, isNotEmpty);
  });

  test('a saved note joins the same timeline', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final saved = container
        .read(mockRepositoryProvider.notifier)
        .addCandidateNote(
          candidateId: 'cand_aditi',
          recruiterId: DemoIds.priya,
          text: '  Bring the marksheet.  ',
          now: now,
        );
    expect(saved, isTrue);
    final notes = filterTimeline(
      candidateTimeline(container.read(mockRepositoryProvider), 'cand_aditi'),
      TimelineFilter.notes,
    );
    final savedNote = notes.firstWhere(
      (item) => item.lines.first == 'Bring the marksheet.',
    );
    expect(savedNote.recruiterName, 'Priya Nair');
    expect(
      container
          .read(mockRepositoryProvider.notifier)
          .addCandidateNote(
            candidateId: 'cand_aditi',
            recruiterId: DemoIds.priya,
            text: '   ',
          ),
      isFalse,
    );
  });

  testWidgets('search opens the communication timeline', (tester) async {
    tester.view.physicalSize = const Size(1100, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = GoRouter(
      initialLocation: '/candidates',
      routes: [
        GoRoute(
          path: '/candidates',
          builder: (context, state) => const Scaffold(body: CandidatesScreen()),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) {
                return Scaffold(
                  body: CandidateDetailScreen(
                    candidateId: state.pathParameters['id']!,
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
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await tester.pump();

    expect(find.text('Phone'), findsOneWidget);
    expect(find.text('Search name or phone'), findsOneWidget);

    tester.view.physicalSize = const Size(420, 2200);
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pump();
    expect(find.text('No matching candidates'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Aditi');
    await tester.pump();
    expect(find.text('Aditi Krishnan'), findsOneWidget);
    await tester.tap(find.text('Aditi Krishnan'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Call now'), findsOneWidget);
    expect(find.text('Add note'), findsOneWidget);
    expect(find.text('Communication timeline'), findsOneWidget);
    expect(find.text('Calls'), findsOneWidget);
    expect(find.textContaining('Assigned recruiter'), findsOneWidget);
  });
}
