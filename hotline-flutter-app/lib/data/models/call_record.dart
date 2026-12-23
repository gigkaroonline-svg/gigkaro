import 'call_disposition.dart';

enum CallOutcome {
  connected('Connected'),
  busy('Busy'),
  noAnswer('No answer'),
  failed('Failed'),
  unreachable('Unreachable'),
  cancelled('Cancelled');

  const CallOutcome(this.label);

  final String label;
}

class CallRecord {
  const CallRecord({
    required this.id,
    required this.recruiterId,
    required this.candidateId,
    required this.jobId,
    required this.startedAt,
    required this.endedAt,
    required this.outcome,
    this.connectedAt,
    this.disposition,
    this.note,
    this.dialedNumber,
    this.scheduledAt,
    this.scheduleMode,
    this.schedulePlace,
    this.dispositionReason,
    this.expectedSalary,
    this.preferredLocation,
    this.incoming = false,
    this.recruiterReported = false,
  });

  final String id;
  final String recruiterId;
  final String candidateId;
  final String jobId;
  final DateTime startedAt;
  final DateTime? connectedAt;
  final DateTime endedAt;
  final CallOutcome outcome;
  final CallDisposition? disposition;
  final String? note;
  final String? dialedNumber;
  final DateTime? scheduledAt;
  final String? scheduleMode;
  final String? schedulePlace;
  final String? dispositionReason;
  final String? expectedSalary;
  final String? preferredLocation;
  final bool incoming;

  /// True when a recruiter typed the outcome after a phone-dialer handoff.
  /// Talk time is unknown in that case.
  final bool recruiterReported;

  Duration get talkTime {
    final connected = connectedAt;
    if (connected == null) return Duration.zero;
    final delta = endedAt.difference(connected);
    return delta.isNegative ? Duration.zero : delta;
  }
}
