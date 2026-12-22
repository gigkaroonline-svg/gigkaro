import '../../data/models/models.dart';

enum CallPhase {
  idle('Ready'),
  dialing('Dialing'),
  ringing('Ringing'),
  connected('Connected'),
  ended('Call ended'),
  dispositionRequired('Log outcome'),
  completed('Call logged');

  const CallPhase(this.label);

  final String label;

  bool get isVisible => this != CallPhase.idle;
}

abstract final class CallSimulationTiming {
  static const dialing = Duration(milliseconds: 1200);
  static const endedPause = Duration(milliseconds: 700);
  static const completedVisible = Duration(milliseconds: 1400);
}

enum CallDirection { outbound, inbound }

/// A number that is not on a candidate record. The call still runs locally.
abstract final class UnlistedCall {
  static const candidateId = 'cand_unlisted';
  static const jobId = 'job_unlisted';
}

class CallSession {
  const CallSession({
    this.phase = CallPhase.idle,
    this.direction = CallDirection.outbound,
    this.candidateId,
    this.jobId,
    this.recruiterId,
    this.callerIdId,
    this.dialedNumber,
    this.startedAt,
    this.connectedAt,
    this.endedAt,
    this.outcome,
    this.disposition,
    this.note,
    this.callRecordId,
    this.muted = false,
    this.speakerOn = false,
    this.onHold = false,
    this.transferRecruiterId,
    this.connectionLost = false,
    this.recruiterReported = false,
    this.revising = false,
  });

  final CallPhase phase;
  final CallDirection direction;
  final String? candidateId;
  final String? jobId;
  final String? recruiterId;
  final String? callerIdId;
  final String? dialedNumber;
  final DateTime? startedAt;
  final DateTime? connectedAt;
  final DateTime? endedAt;
  final CallOutcome? outcome;
  final CallDisposition? disposition;
  final String? note;
  final String? callRecordId;
  final bool muted;
  final bool speakerOn;
  final bool onHold;
  final String? transferRecruiterId;
  final bool connectionLost;
  final bool recruiterReported;

  /// True when this form is correcting a status that was already saved.
  final bool revising;

  bool get blocksNewCall {
    return phase != CallPhase.idle && phase != CallPhase.completed;
  }

  bool get showRecording =>
      phase == CallPhase.connected && !onHold && !connectionLost;

  String get statusLabel {
    if (connectionLost &&
        (phase == CallPhase.dialing ||
            phase == CallPhase.ringing ||
            phase == CallPhase.connected)) {
      return 'Connection lost';
    }
    if (direction == CallDirection.inbound && phase == CallPhase.ringing) {
      return 'Incoming';
    }
    if (onHold && phase == CallPhase.connected) return 'On hold';
    return phase.label;
  }

  CallSession copyWith({
    CallPhase? phase,
    CallDirection? direction,
    String? candidateId,
    String? jobId,
    String? recruiterId,
    String? callerIdId,
    String? dialedNumber,
    DateTime? startedAt,
    DateTime? connectedAt,
    DateTime? endedAt,
    CallOutcome? outcome,
    CallDisposition? disposition,
    String? note,
    String? callRecordId,
    bool? muted,
    bool? speakerOn,
    bool? onHold,
    String? transferRecruiterId,
    bool? connectionLost,
    bool? recruiterReported,
    bool? revising,
  }) {
    return CallSession(
      phase: phase ?? this.phase,
      direction: direction ?? this.direction,
      candidateId: candidateId ?? this.candidateId,
      jobId: jobId ?? this.jobId,
      recruiterId: recruiterId ?? this.recruiterId,
      callerIdId: callerIdId ?? this.callerIdId,
      dialedNumber: dialedNumber ?? this.dialedNumber,
      startedAt: startedAt ?? this.startedAt,
      connectedAt: connectedAt ?? this.connectedAt,
      endedAt: endedAt ?? this.endedAt,
      outcome: outcome ?? this.outcome,
      disposition: disposition ?? this.disposition,
      note: note ?? this.note,
      callRecordId: callRecordId ?? this.callRecordId,
      muted: muted ?? this.muted,
      speakerOn: speakerOn ?? this.speakerOn,
      onHold: onHold ?? this.onHold,
      transferRecruiterId: transferRecruiterId ?? this.transferRecruiterId,
      connectionLost: connectionLost ?? this.connectionLost,
      recruiterReported: recruiterReported ?? this.recruiterReported,
      revising: revising ?? this.revising,
    );
  }
}

/// Recruiter dispositions offered after a call.
/// A cancelled dial has no conversation to classify.
const _omittedFromCallStatus = {
  CallDisposition.interviewScheduled,
  CallDisposition.interviewCompleted,
  CallDisposition.joined,
  CallDisposition.notJoined,
};

List<CallDisposition> get callStatuses => dispositionsFor(CallOutcome.connected);

List<CallDisposition> dispositionsFor(CallOutcome? outcome) {
  if (outcome == null || outcome == CallOutcome.cancelled) return const [];
  return [
    for (final disposition in CallDisposition.values)
      if (!_omittedFromCallStatus.contains(disposition)) disposition,
  ];
}

/// The line result does not pick a recruiter disposition.
CallDisposition? defaultDisposition(CallOutcome? outcome) => null;
