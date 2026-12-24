import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/data/mock/demo_snapshot.dart';
import 'package:gigkaro_hotline/data/mock/mock_repository.dart';
import 'package:gigkaro_hotline/data/mock/mock_seed.dart';
import 'package:gigkaro_hotline/data/models/models.dart';
import 'package:gigkaro_hotline/features/queue/queue_board.dart';
import 'package:gigkaro_hotline/features/queue/queue_dial_list.dart';

void main() {
  final now = DateTime(2026, 10, 7, 11, 30);
  final snapshot = DemoSeed.build(now: now);

  test('Priya has an open candidate in every queue category', () {
    final board = buildQueueBoard(
      snapshot: snapshot,
      recruiterId: DemoIds.priya,
      now: now,
      query: const QueueQuery(),
    );
    expect(board.categoryCounts, hasLength(QueueCategory.values.length));
    for (final count in board.categoryCounts) {
      expect(count.count, greaterThan(0), reason: count.category.label);
    }
    expect(board.rows.first.candidate.name, 'Aditi Krishnan');
    expect(board.pending, board.openCount);
    expect(board.completedToday, greaterThan(0));
  });

  test('sorting and filters narrow the live list', () {
    final oldest = buildQueueBoard(
      snapshot: snapshot,
      recruiterId: DemoIds.priya,
      now: now,
      query: const QueueQuery(sort: QueueSort.oldestApplication),
    );
    expect(
      oldest.rows.first.entry.appliedAt.isBefore(
        oldest.rows.last.entry.appliedAt,
      ),
      isTrue,
    );

    final due = buildQueueBoard(
      snapshot: snapshot,
      recruiterId: DemoIds.priya,
      now: now,
      query: const QueueQuery(sort: QueueSort.callbackDue),
    );
    expect(due.rows.first.candidate.name, 'Divya Menon');

    final search = buildQueueBoard(
      snapshot: snapshot,
      recruiterId: DemoIds.priya,
      now: now,
      query: const QueueQuery(search: 'farhan'),
    );
    expect(search.rows, hasLength(1));
    expect(search.rows.single.entry.category, QueueCategory.interviewNoShows);

    final company = buildQueueBoard(
      snapshot: snapshot,
      recruiterId: DemoIds.priya,
      now: now,
      query: const QueueQuery(company: 'Horizon Hospitals'),
    );
    expect(
      company.rows.map((row) => row.candidate.name),
      containsAll(['Meera Iyer', 'Farhan Sheikh']),
    );

    final none = buildQueueBoard(
      snapshot: snapshot,
      recruiterId: DemoIds.priya,
      now: now,
      query: const QueueQuery(search: 'zzz-no-match'),
    );
    expect(none.rows, isEmpty);
    expect(const QueueQuery(search: 'zzz-no-match').hasNarrowing, isTrue);
    expect(none.openCount, greaterThan(0));
  });

  test('a saved disposition moves the candidate and a skip records why', () {
    final scope = ProviderContainer(
      overrides: [
        mockRepositoryProvider.overrideWith(() => _RepositoryAt(now)),
      ],
    );
    addTearDown(scope.dispose);
    final repo = scope.read(mockRepositoryProvider.notifier);
    final before = scope.read(mockRepositoryProvider).calls.length;
    repo.recordCall(
      record: CallRecord(
        id: 'call_queue_aditi',
        recruiterId: DemoIds.priya,
        candidateId: 'cand_aditi',
        jobId: DemoIds.bde,
        startedAt: now,
        endedAt: now.add(const Duration(minutes: 4)),
        outcome: CallOutcome.connected,
        disposition: CallDisposition.interested,
      ),
    );
    final afterCall = scope.read(mockRepositoryProvider);
    expect(afterCall.calls.length, before + 1);
    final aditi = afterCall.entryForCandidate('cand_aditi');
    expect(aditi?.category, QueueCategory.interested);
    expect(aditi?.status, QueueEntryStatus.completed);

    expect(
      repo.skipCandidate(
        candidateId: 'cand_karthik',
        recruiterId: DemoIds.priya,
        reason: 'Role is not a match',
      ),
      isTrue,
    );
    final skipped = scope
        .read(mockRepositoryProvider)
        .entryForCandidate('cand_karthik');
    expect(skipped?.status, QueueEntryStatus.skipped);
    expect(skipped?.skipReason, 'Role is not a match');
    expect(
      repo.skipCandidate(
        candidateId: 'cand_karthik',
        recruiterId: DemoIds.priya,
        reason: 'Again',
      ),
      isFalse,
    );

    final board = buildQueueBoard(
      snapshot: scope.read(mockRepositoryProvider),
      recruiterId: DemoIds.priya,
      now: now.add(const Duration(minutes: 5)),
      query: const QueueQuery(),
    );
    expect(
      board.rows.map((row) => row.candidate.id),
      isNot(contains('cand_aditi')),
    );
    expect(
      board.rows.map((row) => row.candidate.id),
      isNot(contains('cand_karthik')),
    );
    expect(board.completedToday, greaterThan(3));
  });

  test('queue selection keeps the focused candidate first for the dialer', () {
    final scope = ProviderContainer();
    addTearDown(scope.dispose);
    final board = buildQueueBoard(
      snapshot: snapshot,
      recruiterId: DemoIds.priya,
      now: now,
      query: const QueueQuery(category: QueueCategory.callbacks),
    );
    scope
        .read(queueDialListProvider.notifier)
        .assign(label: 'Callbacks', rows: board.rows, focusId: 'cand_vignesh');
    final list = scope.read(queueDialListProvider);
    expect(list?.label, 'Callbacks');
    expect(list?.targets.first.candidateId, 'cand_vignesh');
    expect(list?.nextOpen(snapshot)?.name, 'Vignesh Kumar');
  });
}

class _RepositoryAt extends MockRepository {
  _RepositoryAt(this.clock);

  final DateTime clock;

  @override
  DemoSnapshot build() => DemoSeed.build(now: clock);
}
