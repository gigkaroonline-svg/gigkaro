import '../../core/format/formatters.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/models/models.dart';

enum QueueSort {
  priority('Priority'),
  oldestApplication('Oldest application'),
  callbackDue('Callback due');

  const QueueSort(this.label);

  final String label;
}

enum QueuePriorityBand {
  high('High'),
  medium('Medium'),
  later('Later');

  const QueuePriorityBand(this.label);

  final String label;

  bool matches(int priority) {
    return switch (this) {
      QueuePriorityBand.high => priority <= 1,
      QueuePriorityBand.medium => priority == 2,
      QueuePriorityBand.later => priority >= 3,
    };
  }
}

enum QueueMetric {
  pending('Pending', 'pending'),
  completedToday('Completed today', 'completed'),
  callbacksDue('Callbacks due', 'callbacks');

  const QueueMetric(this.label, this.apiValue);

  final String label;
  final String apiValue;
}

class QueueQuery {
  const QueueQuery({
    this.category,
    this.search = '',
    this.jobId,
    this.company,
    this.city,
    this.priority,
    this.outcome,
    this.sort = QueueSort.priority,
    this.metric = QueueMetric.pending,
  });

  final QueueCategory? category;
  final String search;
  final String? jobId;
  final String? company;
  final String? city;
  final QueuePriorityBand? priority;
  final String? outcome;
  final QueueSort sort;
  final QueueMetric metric;

  bool get hasNarrowing {
    return search.trim().isNotEmpty ||
        jobId != null ||
        company != null ||
        city != null ||
        priority != null ||
        outcome != null;
  }

  QueueQuery copyWith({
    QueueCategory? category,
    bool clearCategory = false,
    String? search,
    String? jobId,
    bool clearJob = false,
    String? company,
    bool clearCompany = false,
    String? city,
    bool clearCity = false,
    QueuePriorityBand? priority,
    bool clearPriority = false,
    String? outcome,
    bool clearOutcome = false,
    QueueSort? sort,
    QueueMetric? metric,
  }) {
    return QueueQuery(
      category: clearCategory ? null : (category ?? this.category),
      search: search ?? this.search,
      jobId: clearJob ? null : (jobId ?? this.jobId),
      company: clearCompany ? null : (company ?? this.company),
      city: clearCity ? null : (city ?? this.city),
      priority: clearPriority ? null : (priority ?? this.priority),
      outcome: clearOutcome ? null : (outcome ?? this.outcome),
      sort: sort ?? this.sort,
      metric: metric ?? this.metric,
    );
  }
}

class QueueRow {
  const QueueRow({
    required this.entry,
    required this.candidate,
    required this.job,
    required this.lastCall,
    required this.callback,
  });

  final QueueEntry entry;
  final Candidate candidate;
  final Job job;
  final CallRecord? lastCall;
  final Callback? callback;

  String outcomeLabel() {
    final call = lastCall;
    if (call == null) return 'No calls yet';
    return call.disposition?.label ?? call.outcome.label;
  }

  DateTime? get dueAt => entry.nextAttemptAt ?? callback?.dueAt;

  String nextAction(DateTime now) {
    final status = entry.status;
    if (status == QueueEntryStatus.skipped) {
      return entry.skipReason ?? 'Skipped';
    }
    if (status == QueueEntryStatus.completed) return 'Completed';
    final due = dueAt;
    if (due != null) return formatDue(due, now);
    if (entry.attemptCount == 0) return 'Place the first call';
    return 'Try again';
  }

  String lastContact(DateTime now) {
    final call = lastCall;
    if (call == null) return 'No contact yet';
    return formatAgo(call.endedAt, now);
  }
}

class QueueCategoryCount {
  const QueueCategoryCount({required this.category, required this.count});

  final QueueCategory category;
  final int count;
}

class QueueBoard {
  const QueueBoard({
    required this.rows,
    required this.openCount,
    required this.categoryCounts,
    required this.pending,
    required this.completedToday,
    required this.callbacksDue,
    required this.priorityLeads,
    required this.jobs,
    required this.companies,
    required this.cities,
    required this.outcomes,
  });

  final List<QueueRow> rows;
  final int openCount;
  final List<QueueCategoryCount> categoryCounts;
  final int pending;
  final int completedToday;
  final int callbacksDue;
  final int priorityLeads;
  final List<Job> jobs;
  final List<String> companies;
  final List<String> cities;
  final List<String> outcomes;

  double get sessionProgress {
    final total = pending + completedToday;
    if (total == 0) return 0;
    return completedToday / total;
  }

  List<QueueRow> get callable {
    return [
      for (final row in rows)
        if (row.entry.status.isOpen) row,
    ];
  }
}

QueueRow? queueRowFor({
  required DemoSnapshot snapshot,
  required String recruiterId,
  required String candidateId,
}) {
  final queue = snapshot.queueForCandidate(candidateId);
  if (queue == null || queue.recruiterId != recruiterId) return null;
  final job = snapshot.jobById(queue.jobId);
  final candidate = snapshot.candidateById(candidateId);
  final entry = snapshot.entryForCandidate(candidateId);
  if (job == null || candidate == null || entry == null) return null;
  return QueueRow(
    entry: entry,
    candidate: candidate,
    job: job,
    lastCall: _latestCall(snapshot, candidateId),
    callback: _openCallback(snapshot, recruiterId, candidateId),
  );
}

QueueBoard buildQueueBoard({
  required DemoSnapshot snapshot,
  required String recruiterId,
  required DateTime now,
  required QueueQuery query,
}) {
  final rows = <QueueRow>[];
  for (final queue in snapshot.queues) {
    if (queue.recruiterId != recruiterId) continue;
    final job = snapshot.jobById(queue.jobId);
    if (job == null) continue;
    for (final entry in queue.entries) {
      final candidate = snapshot.candidateById(entry.candidateId);
      if (candidate == null) continue;
      rows.add(
        QueueRow(
          entry: entry,
          candidate: candidate,
          job: job,
          lastCall: _latestCall(snapshot, entry.candidateId),
          callback: _openCallback(snapshot, recruiterId, entry.candidateId),
        ),
      );
    }
  }

  final open = [
    for (final row in rows)
      if (row.entry.status.isOpen) row,
  ];
  final counts = [
    for (final category in QueueCategory.values)
      QueueCategoryCount(
        category: category,
        count: open.where((row) => row.entry.category == category).length,
      ),
  ];

  final endOfToday = startOfDay(now).add(const Duration(days: 1));
  final callbacksDue = snapshot.callbacks.where((callback) {
    return callback.recruiterId == recruiterId &&
        callback.status == CallbackStatus.open &&
        callback.dueAt.isBefore(endOfToday);
  }).length;

  final completedToday = rows.where((row) {
    if (row.entry.status != QueueEntryStatus.completed) return false;
    final call = row.lastCall;
    return call != null &&
        call.recruiterId == recruiterId &&
        isSameDay(call.endedAt, now);
  }).length;

  final filtered = rows.where((row) {
    if (!_matchesMetric(row, query.metric, now, recruiterId: recruiterId)) {
      return false;
    }
    return _matchesQuery(row, query);
  }).toList()..sort((a, b) => _compare(a, b, query.sort));

  final jobs = <Job>[];
  final companies = <String>{};
  final cities = <String>{};
  final outcomes = <String>{};
  for (final row in open) {
    if (!jobs.any((job) => job.id == row.job.id)) jobs.add(row.job);
    companies.add(row.job.company);
    cities.add(row.candidate.city);
    outcomes.add(row.outcomeLabel());
  }
  jobs.sort((a, b) => a.title.compareTo(b.title));

  return QueueBoard(
    rows: filtered,
    openCount: open.length,
    categoryCounts: counts,
    pending: open.length,
    completedToday: completedToday,
    callbacksDue: callbacksDue,
    priorityLeads: open.where((row) => row.entry.priority <= 2).length,
    jobs: jobs,
    companies: companies.toList()..sort(),
    cities: cities.toList()..sort(),
    outcomes: outcomes.toList()..sort(),
  );
}

CallRecord? _latestCall(DemoSnapshot snapshot, String candidateId) {
  CallRecord? latest;
  for (final call in snapshot.calls) {
    if (call.candidateId != candidateId) continue;
    if (latest == null || call.endedAt.isAfter(latest.endedAt)) latest = call;
  }
  return latest;
}

Callback? _openCallback(
  DemoSnapshot snapshot,
  String recruiterId,
  String candidateId,
) {
  Callback? earliest;
  for (final callback in snapshot.callbacks) {
    if (callback.recruiterId != recruiterId ||
        callback.candidateId != candidateId ||
        callback.status != CallbackStatus.open) {
      continue;
    }
    if (earliest == null || callback.dueAt.isBefore(earliest.dueAt)) {
      earliest = callback;
    }
  }
  return earliest;
}

bool _matchesMetric(
  QueueRow row,
  QueueMetric metric,
  DateTime now, {
  required String recruiterId,
}) {
  final endOfToday = startOfDay(now).add(const Duration(days: 1));
  return switch (metric) {
    QueueMetric.pending => row.entry.status.isOpen,
    QueueMetric.completedToday =>
      row.entry.status == QueueEntryStatus.completed &&
          row.lastCall != null &&
          row.lastCall!.recruiterId == recruiterId &&
          isSameDay(row.lastCall!.endedAt, now),
    QueueMetric.callbacksDue =>
      row.entry.status.isOpen &&
          row.callback != null &&
          row.callback!.dueAt.isBefore(endOfToday),
  };
}

bool _matchesQuery(QueueRow row, QueueQuery query) {
  if (query.category != null && row.entry.category != query.category) {
    return false;
  }
  if (!_matchesSearch(row, query.search)) return false;
  if (query.jobId != null && row.job.id != query.jobId) return false;
  if (query.company != null && row.job.company != query.company) return false;
  if (query.city != null && row.candidate.city != query.city) return false;
  if (query.priority != null && !query.priority!.matches(row.entry.priority)) {
    return false;
  }
  if (query.outcome != null && row.outcomeLabel() != query.outcome) {
    return false;
  }
  return true;
}

bool _matchesSearch(QueueRow row, String search) {
  final query = search.trim().toLowerCase();
  if (query.isEmpty) return true;
  if (row.candidate.name.toLowerCase().contains(query)) return true;
  if (row.job.title.toLowerCase().contains(query)) return true;
  if (row.job.company.toLowerCase().contains(query)) return true;
  if (row.candidate.city.toLowerCase().contains(query)) return true;
  final digits = query.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 3) return false;
  final phone = row.candidate.phone.replaceAll(RegExp(r'\D'), '');
  return phone.contains(digits);
}

int _compare(QueueRow a, QueueRow b, QueueSort sort) {
  final ranked = switch (sort) {
    QueueSort.priority => a.entry.priority.compareTo(b.entry.priority),
    QueueSort.oldestApplication => a.entry.appliedAt.compareTo(
      b.entry.appliedAt,
    ),
    QueueSort.callbackDue => _compareDue(a.dueAt, b.dueAt),
  };
  if (ranked != 0) return ranked;
  return a.candidate.name.compareTo(b.candidate.name);
}

int _compareDue(DateTime? a, DateTime? b) {
  if (a == null && b == null) return 0;
  if (a == null) return 1;
  if (b == null) return -1;
  return a.compareTo(b);
}

/// Applies the queue screen filters to rows already loaded from the portal.
QueueBoard presentHotlineBoard({
  required List<QueueRow> rows,
  required QueueQuery query,
  required int pending,
  required int completedToday,
  required int callbacksDue,
  required int priorityLeads,
  required Map<QueueCategory, int> categoryCounts,
}) {
  final open = [
    for (final row in rows)
      if (row.entry.status.isOpen) row,
  ];
  final counts = [
    for (final category in QueueCategory.values)
      if ((categoryCounts[category] ?? 0) > 0)
        QueueCategoryCount(
          category: category,
          count: categoryCounts[category] ?? 0,
        ),
  ];
  final filtered = rows.where((row) {
    if (query.metric == QueueMetric.pending && !row.entry.status.isOpen) {
      return false;
    }
    if (query.metric == QueueMetric.completedToday &&
        row.entry.status != QueueEntryStatus.completed) {
      return false;
    }
    if (query.metric == QueueMetric.callbacksDue &&
        (row.entry.category != QueueCategory.callbacks ||
            !row.entry.status.isOpen)) {
      return false;
    }
    return _matchesQuery(row, query);
  }).toList()..sort((a, b) => _compare(a, b, query.sort));

  final jobs = <Job>[];
  final companies = <String>{};
  final cities = <String>{};
  final outcomes = <String>{};
  for (final row in open) {
    if (!jobs.any((job) => job.id == row.job.id)) jobs.add(row.job);
    if (row.job.company.isNotEmpty) companies.add(row.job.company);
    if (row.candidate.city.isNotEmpty) cities.add(row.candidate.city);
    outcomes.add(row.outcomeLabel());
  }
  jobs.sort((a, b) => a.title.compareTo(b.title));

  return QueueBoard(
    rows: filtered,
    openCount: pending,
    categoryCounts: counts,
    pending: pending,
    completedToday: completedToday,
    callbacksDue: callbacksDue,
    priorityLeads: priorityLeads,
    jobs: jobs,
    companies: companies.toList()..sort(),
    cities: cities.toList()..sort(),
    outcomes: outcomes.toList()..sort(),
  );
}
