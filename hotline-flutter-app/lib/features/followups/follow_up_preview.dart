import '../../data/models/models.dart';

class FollowUpPreviewStep {
  const FollowUpPreviewStep({
    required this.step,
    required this.at,
    required this.shifted,
  });

  final FollowUpStep step;
  final DateTime at;
  final bool shifted;
}

List<FollowUpPreviewStep> previewWorkflow(FollowUpRule rule, DateTime from) {
  var cursor = from;
  final planned = <FollowUpPreviewStep>[];
  for (final step in rule.steps) {
    final raw = cursor.add(step.delay);
    final at = rule.window.place(raw);
    planned.add(FollowUpPreviewStep(step: step, at: at, shifted: at != raw));
    cursor = at;
  }
  return planned;
}

String? followUpRuleError(FollowUpRule rule) {
  if (rule.name.trim().isEmpty) return 'Add a rule name.';
  if (rule.steps.isEmpty) return 'Add at least one step.';
  if (rule.window.endHour <= rule.window.startHour) {
    return 'The calling window needs an end time after the start.';
  }
  if (rule.maxAttempts < 1) return 'Allow at least one attempt.';
  return null;
}
