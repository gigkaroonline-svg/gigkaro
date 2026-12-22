import 'call_disposition.dart';

enum QueueEntryStatus {
  waiting('Waiting'),
  inProgress('In progress'),
  callbackScheduled('Callback'),
  completed('Done'),
  skipped('Skipped');

  const QueueEntryStatus(this.label);

  final String label;

  bool get isOpen {
    return this == waiting || this == inProgress || this == callbackScheduled;
  }
}

/// Recruiter worklists. [aiQualified] is a demo label only.
enum QueueCategory {
  newApplications('Partner leads'),
  aiQualified('AI-qualified'),
  interested('Interested'),
  hotLeads('Hot leads'),
  interviewFollowUps('Interview follow-ups'),
  interviewNoShows('Interview no-shows'),
  joiningFollowUps('Joining follow-ups'),
  notReachable('Not reachable'),
  callbacks('Callbacks');

  const QueueCategory(this.label);

  final String label;

  /// Where a saved disposition should move the candidate, when it implies a
  /// different worklist. Closing outcomes stay on their current list.
  static QueueCategory? forDisposition(CallDisposition disposition) {
    return switch (disposition) {
      CallDisposition.interested ||
      CallDisposition.inProgression => QueueCategory.interested,
      CallDisposition.interviewScheduled ||
      CallDisposition.interviewCompleted ||
      CallDisposition.schedule => QueueCategory.interviewFollowUps,
      CallDisposition.callbackRequested => QueueCategory.callbacks,
      CallDisposition.notReachable ||
      CallDisposition.ringingNotReachable ||
      CallDisposition.switchedOff => QueueCategory.notReachable,
      CallDisposition.joined => QueueCategory.joiningFollowUps,
      CallDisposition.notInterested ||
      CallDisposition.notRelevant ||
      CallDisposition.wrongNumber ||
      CallDisposition.dnd ||
      CallDisposition.notJoined ||
      CallDisposition.salaryIssue ||
      CallDisposition.locationIssue ||
      CallDisposition.alreadyEmployed => null,
    };
  }
}

class QueueEntry {
  const QueueEntry({
    required this.id,
    required this.candidateId,
    required this.priority,
    required this.status,
    required this.attemptCount,
    required this.category,
    required this.appliedAt,
    this.nextAttemptAt,
    this.skipReason,
  });

  final String id;
  final String candidateId;

  /// Lower numbers are called first.
  final int priority;
  final QueueEntryStatus status;
  final int attemptCount;
  final QueueCategory category;
  final DateTime appliedAt;
  final DateTime? nextAttemptAt;
  final String? skipReason;

  QueueEntry copyWith({
    QueueEntryStatus? status,
    int? attemptCount,
    DateTime? nextAttemptAt,
    bool clearNextAttempt = false,
    QueueCategory? category,
    String? skipReason,
    bool clearSkipReason = false,
  }) {
    return QueueEntry(
      id: id,
      candidateId: candidateId,
      priority: priority,
      status: status ?? this.status,
      attemptCount: attemptCount ?? this.attemptCount,
      category: category ?? this.category,
      appliedAt: appliedAt,
      nextAttemptAt: clearNextAttempt
          ? null
          : (nextAttemptAt ?? this.nextAttemptAt),
      skipReason: clearSkipReason ? null : (skipReason ?? this.skipReason),
    );
  }
}

class CallingQueue {
  const CallingQueue({
    required this.id,
    required this.name,
    required this.jobId,
    required this.entries,
    this.recruiterId,
  });

  final String id;
  final String name;
  final String? recruiterId;
  final String jobId;
  final List<QueueEntry> entries;

  CallingQueue copyWith({List<QueueEntry>? entries}) {
    return CallingQueue(
      id: id,
      name: name,
      recruiterId: recruiterId,
      jobId: jobId,
      entries: entries ?? this.entries,
    );
  }
}
