import '../../data/models/call_record.dart';

enum CallSource {
  queue,
  dialer,
  candidate,
  callback,
  history,
  home,
  powerDialer,
}

enum PendingReviewStatus { handedOff, updateLater, reviewing }

/// Recruiter-reported result after the phone app was opened.
/// This is not a device-verified call result.
enum ReportedLine {
  connected('Connected', CallOutcome.connected),
  noAnswer('No Answer', CallOutcome.noAnswer),
  busy('Busy', CallOutcome.busy),
  unreachable('Switched Off / Unreachable', CallOutcome.unreachable),
  failed('Call Failed', CallOutcome.failed),
  notPlaced("Didn't Place Call", null),
  stillOnCall('Still on Call / Update Later', null);

  const ReportedLine(this.label, this.outcome);

  final String label;
  final CallOutcome? outcome;

  bool get countsAsAttempt => outcome != null;
}

class NextCandidatePrompt {
  const NextCandidatePrompt({
    required this.candidateId,
    required this.jobId,
    required this.name,
    this.phone = '',
    this.jobTitle = '',
    this.company = '',
    this.portal = false,
    this.waiting = 0,
  });

  final String candidateId;
  final String jobId;
  final String name;
  final String phone;
  final String jobTitle;
  final String company;
  final bool portal;
  final int waiting;
}

class PendingCallContext {
  const PendingCallContext({
    required this.id,
    required this.candidateId,
    required this.candidateName,
    required this.phone,
    required this.jobId,
    required this.jobTitle,
    required this.company,
    required this.recruiterId,
    required this.source,
    required this.openedAt,
    this.queuePosition,
    this.draftNotes = '',
    this.status = PendingReviewStatus.handedOff,
  });

  final String id;
  final String candidateId;
  final String candidateName;
  final String phone;
  final String jobId;
  final String jobTitle;
  final String company;
  final String recruiterId;
  final CallSource source;
  final int? queuePosition;
  final DateTime openedAt;
  final String draftNotes;
  final PendingReviewStatus status;

  PendingCallContext copyWith({
    String? draftNotes,
    PendingReviewStatus? status,
  }) {
    return PendingCallContext(
      id: id,
      candidateId: candidateId,
      candidateName: candidateName,
      phone: phone,
      jobId: jobId,
      jobTitle: jobTitle,
      company: company,
      recruiterId: recruiterId,
      source: source,
      queuePosition: queuePosition,
      openedAt: openedAt,
      draftNotes: draftNotes ?? this.draftNotes,
      status: status ?? this.status,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'candidateId': candidateId,
      'candidateName': candidateName,
      'phone': phone,
      'jobId': jobId,
      'jobTitle': jobTitle,
      'company': company,
      'recruiterId': recruiterId,
      'source': source.name,
      'queuePosition': queuePosition,
      'openedAt': openedAt.toIso8601String(),
      'draftNotes': draftNotes,
      'status': status.name,
    };
  }

  static T _enumByName<T extends Enum>(
    List<T> values,
    Object? raw,
    T fallback,
  ) {
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return fallback;
  }

  static PendingCallContext? fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final candidateId = json['candidateId'];
    final opened = json['openedAt'];
    if (id is! String || candidateId is! String || opened is! String) {
      return null;
    }
    final openedAt = DateTime.tryParse(opened);
    if (openedAt == null) return null;
    return PendingCallContext(
      id: id,
      candidateId: candidateId,
      candidateName: json['candidateName'] as String? ?? 'Candidate',
      phone: json['phone'] as String? ?? '',
      jobId: json['jobId'] as String? ?? '',
      jobTitle: json['jobTitle'] as String? ?? '',
      company: json['company'] as String? ?? '',
      recruiterId: json['recruiterId'] as String? ?? '',
      source: _enumByName(CallSource.values, json['source'], CallSource.dialer),
      queuePosition: json['queuePosition'] as int?,
      openedAt: openedAt,
      draftNotes: json['draftNotes'] as String? ?? '',
      status: _enumByName(
        PendingReviewStatus.values,
        json['status'],
        PendingReviewStatus.handedOff,
      ),
    );
  }
}
