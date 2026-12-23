import 'call_disposition.dart';

enum FollowUpAction {
  scheduleCall('Schedule another call'),
  createCallback('Create a callback'),
  whatsAppJd('Preview a WhatsApp JD'),
  interviewReminder('Create an interview reminder');

  const FollowUpAction(this.label);

  final String label;
}

class CallingWindow {
  const CallingWindow({this.startHour = 10, this.endHour = 19});

  final int startHour;
  final int endHour;

  String get label {
    String clock(int hour) {
      final suffix = hour >= 12 ? 'PM' : 'AM';
      final shown = hour % 12 == 0 ? 12 : hour % 12;
      return '$shown $suffix';
    }

    return '${clock(startHour)} – ${clock(endHour)}';
  }

  bool contains(DateTime moment) {
    final minutes = moment.hour * 60 + moment.minute;
    return minutes >= startHour * 60 && minutes < endHour * 60;
  }

  /// Moves [moment] to the next open minute inside this window.
  DateTime place(DateTime moment) {
    if (contains(moment)) return moment;
    final day = DateTime(moment.year, moment.month, moment.day);
    final opens = day.add(Duration(hours: startHour));
    if (moment.isBefore(opens)) return opens;
    return opens.add(const Duration(days: 1));
  }
}

class FollowUpStep {
  const FollowUpStep({
    required this.id,
    required this.action,
    required this.delay,
  });

  final String id;
  final FollowUpAction action;

  /// Wait after the previous step, or after the disposition for the first step.
  final Duration delay;

  FollowUpStep copyWith({FollowUpAction? action, Duration? delay}) {
    return FollowUpStep(
      id: id,
      action: action ?? this.action,
      delay: delay ?? this.delay,
    );
  }
}

class FollowUpRule {
  const FollowUpRule({
    required this.id,
    required this.name,
    required this.trigger,
    required this.steps,
    required this.maxAttempts,
    this.jobId,
    this.window = const CallingWindow(),
    this.enabled = true,
  });

  final String id;
  final String name;
  final CallDisposition trigger;
  final String? jobId;
  final List<FollowUpStep> steps;
  final CallingWindow window;
  final int maxAttempts;
  final bool enabled;

  Duration get delay => steps.isEmpty ? Duration.zero : steps.first.delay;

  String get instruction {
    if (steps.isEmpty) return 'No steps yet.';
    return steps.map((step) => step.action.label).join(' → ');
  }

  FollowUpRule copyWith({
    String? name,
    CallDisposition? trigger,
    String? jobId,
    bool clearJob = false,
    List<FollowUpStep>? steps,
    CallingWindow? window,
    int? maxAttempts,
    bool? enabled,
  }) {
    return FollowUpRule(
      id: id,
      name: name ?? this.name,
      trigger: trigger ?? this.trigger,
      jobId: clearJob ? null : (jobId ?? this.jobId),
      steps: steps ?? this.steps,
      window: window ?? this.window,
      maxAttempts: maxAttempts ?? this.maxAttempts,
      enabled: enabled ?? this.enabled,
    );
  }
}

const followUpDelayChoices = <({String label, Duration delay})>[
  (label: '15 minutes', delay: Duration(minutes: 15)),
  (label: '1 hour', delay: Duration(hours: 1)),
  (label: '2 hours', delay: Duration(hours: 2)),
  (label: '4 hours', delay: Duration(hours: 4)),
  (label: 'Next day', delay: Duration(hours: 20)),
];

String followUpDelayLabel(Duration delay) {
  for (final choice in followUpDelayChoices) {
    if (choice.delay == delay) return choice.label;
  }
  final hours = delay.inHours;
  final minutes = delay.inMinutes.remainder(60);
  if (hours > 0 && minutes > 0) return '${hours}h ${minutes}m';
  if (hours > 0) return hours == 1 ? '1 hour' : '$hours hours';
  return '${delay.inMinutes} minutes';
}

String whatsAppJdPreview({
  required String candidateName,
  required String recruiterName,
  String? jobTitle,
  String? company,
  String? city,
  String? salary,
}) {
  final role = jobTitle == null
      ? 'a role we are hiring for'
      : '$jobTitle at $company, $city. Salary band: $salary.';
  return '''Preview only. This message was not sent.

Hi $candidateName, this is $recruiterName from GigKaro.
Here is a JD preview for $role
Reply on this chat if you want to talk. This preview stays inside the demo.''';
}
