import 'follow_up_rule.dart';

enum FollowUpActivityStatus {
  pending('Pending'),
  simulated('Simulated'),
  cancelled('Cancelled'),
  failedPreview('Failed preview');

  const FollowUpActivityStatus(this.label);

  final String label;
}

class FollowUpActivity {
  const FollowUpActivity({
    required this.id,
    required this.ruleId,
    required this.stepId,
    required this.recruiterId,
    required this.candidateId,
    required this.jobId,
    required this.action,
    required this.dueAt,
    required this.status,
    required this.detail,
    this.failureReason,
  });

  final String id;
  final String ruleId;
  final String stepId;
  final String recruiterId;
  final String candidateId;
  final String jobId;
  final FollowUpAction action;
  final DateTime dueAt;
  final FollowUpActivityStatus status;

  /// Local copy of what the step would do. Never a sent message.
  final String detail;
  final String? failureReason;

  FollowUpActivity copyWith({
    FollowUpActivityStatus? status,
    String? detail,
    String? failureReason,
    bool clearFailure = false,
    String? recruiterId,
  }) {
    return FollowUpActivity(
      id: id,
      ruleId: ruleId,
      stepId: stepId,
      recruiterId: recruiterId ?? this.recruiterId,
      candidateId: candidateId,
      jobId: jobId,
      action: action,
      dueAt: dueAt,
      status: status ?? this.status,
      detail: detail ?? this.detail,
      failureReason: clearFailure
          ? null
          : (failureReason ?? this.failureReason),
    );
  }
}
