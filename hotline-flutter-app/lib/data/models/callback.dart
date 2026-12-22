enum CallbackStatus {
  open('Open'),
  completed('Completed'),
  cancelled('Cancelled');

  const CallbackStatus(this.label);

  final String label;
}

/// A reschedule, kept on the same callback so the original time stays visible.
class CallbackRevision {
  const CallbackRevision({
    required this.at,
    required this.previousDueAt,
    required this.dueAt,
    required this.reason,
    required this.actorId,
  });

  final DateTime at;
  final DateTime previousDueAt;
  final DateTime dueAt;
  final String reason;
  final String actorId;
}

class Callback {
  const Callback({
    required this.id,
    required this.recruiterId,
    required this.candidateId,
    required this.jobId,
    required this.dueAt,
    required this.reason,
    required this.status,
    this.note,
    this.history = const [],
    this.overdueIndicatorCleared = false,
    this.resultCallId,
  });

  final String id;
  final String recruiterId;
  final String candidateId;
  final String jobId;
  final DateTime dueAt;
  final String reason;
  final CallbackStatus status;
  final String? note;
  final List<CallbackRevision> history;
  final bool overdueIndicatorCleared;

  /// The call that recorded this callback's result, once it is no longer open.
  final String? resultCallId;

  Callback copyWith({
    CallbackStatus? status,
    DateTime? dueAt,
    String? note,
    String? recruiterId,
    List<CallbackRevision>? history,
    bool? overdueIndicatorCleared,
    String? resultCallId,
  }) {
    return Callback(
      id: id,
      recruiterId: recruiterId ?? this.recruiterId,
      candidateId: candidateId,
      jobId: jobId,
      dueAt: dueAt ?? this.dueAt,
      reason: reason,
      status: status ?? this.status,
      note: note ?? this.note,
      history: history ?? this.history,
      overdueIndicatorCleared:
          overdueIndicatorCleared ?? this.overdueIndicatorCleared,
      resultCallId: resultCallId ?? this.resultCallId,
    );
  }
}
