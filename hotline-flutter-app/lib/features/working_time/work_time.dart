import '../call/call_session.dart';

enum WorkActivity {
  dialing('Dialing / Ringing'),
  talk('Talk time'),
  afterCall('After-call work'),
  review('Candidate review'),
  breakTime('Break'),
  idle('Idle / Unclassified');

  const WorkActivity(this.label);

  final String label;

  bool get ownedByCall {
    return this == WorkActivity.dialing ||
        this == WorkActivity.talk ||
        this == WorkActivity.afterCall;
  }
}

const breakReasons = ['Lunch', 'Tea', 'Personal', 'Training', 'System issue'];

bool isIdleBreakReason(String? reason) {
  return reason != null && reason.startsWith('No activity');
}

String displayBreakReason(String? reason) {
  if (reason == null || reason.isEmpty) return '';
  if (isIdleBreakReason(reason)) return 'No activity';
  return reason;
}

class WorkSegment {
  const WorkSegment({
    required this.id,
    required this.activity,
    required this.startedAt,
    this.endedAt,
    this.breakReason,
  });

  final String id;
  final WorkActivity activity;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String? breakReason;

  bool get isOpen => endedAt == null;

  Duration durationUntil(DateTime now) {
    final end = endedAt ?? now;
    final delta = end.difference(startedAt);
    return delta.isNegative ? Duration.zero : delta;
  }

  WorkSegment close(DateTime now) {
    return WorkSegment(
      id: id,
      activity: activity,
      startedAt: startedAt,
      endedAt: endedAt ?? now,
      breakReason: breakReason,
    );
  }

  WorkSegment stopAt(DateTime at) {
    if (endedAt != null) return this;
    return close(at.isBefore(startedAt) ? startedAt : at);
  }
}

class WorkShift {
  const WorkShift({
    required this.id,
    required this.recruiterId,
    required this.startedAt,
    required this.segments,
    this.endedAt,
  });

  final String id;
  final String recruiterId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final List<WorkSegment> segments;

  bool get isOpen => endedAt == null;

  WorkSegment? get openSegment {
    for (final segment in segments) {
      if (segment.isOpen) return segment;
    }
    return null;
  }

  Duration durationUntil(DateTime now) {
    final end = endedAt ?? now;
    final delta = end.difference(startedAt);
    return delta.isNegative ? Duration.zero : delta;
  }

  WorkShift replaceSegments(List<WorkSegment> next, {DateTime? endedAt}) {
    return WorkShift(
      id: id,
      recruiterId: recruiterId,
      startedAt: startedAt,
      segments: next,
      endedAt: endedAt,
    );
  }
}

class WorkTimeState {
  const WorkTimeState({this.shifts = const [], this.loading = false, this.error});

  final List<WorkShift> shifts;
  final bool loading;
  final String? error;

  WorkShift? openShiftFor(String recruiterId) {
    for (final shift in shifts) {
      if (shift.recruiterId == recruiterId && shift.isOpen) return shift;
    }
    return null;
  }

  bool isClockedIn(String recruiterId) => openShiftFor(recruiterId) != null;

  List<WorkShift> historyFor(String recruiterId) {
    return [
      for (final shift in shifts)
        if (shift.recruiterId == recruiterId && !shift.isOpen) shift,
    ].reversed.toList();
  }
}

class DayTimeSummary {
  const DayTimeSummary(this.byActivity);

  final Map<WorkActivity, Duration> byActivity;

  Duration of(WorkActivity activity) => byActivity[activity] ?? Duration.zero;

  /// Clocked-in time except a break. The Offline popup does not add to this.
  Duration get total {
    var sum = Duration.zero;
    for (final activity in WorkActivity.values) {
      if (activity == WorkActivity.breakTime) continue;
      sum += of(activity);
    }
    return sum;
  }

  /// Dialing / ringing plus talk time. Already inside [total].
  Duration get calling => of(WorkActivity.dialing) + of(WorkActivity.talk);
}

WorkTimeState initialWorkTime() => const WorkTimeState();

DayTimeSummary summarizeDay(
  WorkTimeState state,
  String recruiterId,
  DateTime now,
) {
  final ranges = {
    for (final activity in WorkActivity.values)
      activity: <(DateTime, DateTime)>[],
  };
  for (final shift in state.shifts) {
    if (shift.recruiterId != recruiterId) continue;
    for (final segment in shift.segments) {
      final range = _rangeOnDay(shift, segment, now);
      if (range != null) ranges[segment.activity]!.add(range);
    }
  }
  return DayTimeSummary({
    for (final activity in WorkActivity.values)
      activity: _merged(ranges[activity]!),
  });
}

/// Time from a segment that started today, inside the shift that owns it.
///
/// A segment that started yesterday stays on yesterday. Two copies of the
/// same minute are counted once.
(DateTime, DateTime)? _rangeOnDay(
  WorkShift shift,
  WorkSegment segment,
  DateTime now,
) {
  final dayStart = DateTime(now.year, now.month, now.day);
  if (segment.startedAt.isBefore(dayStart) || !segment.startedAt.isBefore(now)) {
    return null;
  }
  final segmentEnd = segment.endedAt ?? now;
  final shiftEnd = shift.endedAt != null && shift.endedAt!.isBefore(now)
      ? shift.endedAt!
      : now;
  var from = segment.startedAt.isBefore(shift.startedAt)
      ? shift.startedAt
      : segment.startedAt;
  var to = segmentEnd.isAfter(shiftEnd) ? shiftEnd : segmentEnd;
  if (to.isAfter(now)) to = now;
  if (!to.isAfter(from)) return null;
  return (from, to);
}

Duration _merged(List<(DateTime, DateTime)> ranges) {
  final ordered = [
    for (final range in ranges)
      if (range.$2.isAfter(range.$1)) range,
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  if (ordered.isEmpty) return Duration.zero;
  var total = Duration.zero;
  var cursor = ordered.first.$1;
  var end = ordered.first.$2;
  for (final range in ordered.skip(1)) {
    if (!range.$1.isAfter(end)) {
      if (range.$2.isAfter(end)) end = range.$2;
      continue;
    }
    total += end.difference(cursor);
    cursor = range.$1;
    end = range.$2;
  }
  return total + end.difference(cursor);
}

DateTime calendarDayStart(DateTime now) => DateTime(now.year, now.month, now.day);

/// An open shift from a previous calendar day should be closed at today's start.
bool shiftBelongsToPreviousDay(WorkShift shift, DateTime now) {
  return shift.endedAt == null && shift.startedAt.isBefore(calendarDayStart(now));
}

WorkTimeState? startShift(
  WorkTimeState state,
  String recruiterId,
  DateTime now, {
  WorkActivity activity = WorkActivity.idle,
}) {
  if (state.isClockedIn(recruiterId)) return null;
  final id = _stamp('shift', now);
  return WorkTimeState(
    shifts: [
      ...state.shifts,
      WorkShift(
        id: id,
        recruiterId: recruiterId,
        startedAt: now,
        segments: [
          WorkSegment(
            id: _stamp('seg', now),
            activity: activity,
            startedAt: now,
          ),
        ],
      ),
    ],
  );
}

/// Ends the open shift at [at], including a call segment.
///
/// Time after the app leaves the foreground is not work time.
WorkTimeState? closeShiftAt(WorkTimeState state, String recruiterId, DateTime at) {
  final shift = state.openShiftFor(recruiterId);
  if (shift == null) return null;
  return _replaceOpen(
    state,
    shift.replaceSegments([
      for (final segment in shift.segments) segment.stopAt(at),
    ], endedAt: at.isBefore(shift.startedAt) ? shift.startedAt : at),
  );
}

WorkTimeState? endShift(WorkTimeState state, String recruiterId, DateTime now) {
  final shift = state.openShiftFor(recruiterId);
  final current = shift?.openSegment;
  if (shift == null || current == null || current.activity.ownedByCall) {
    return null;
  }
  return _replaceOpen(
    state,
    shift.replaceSegments([
      for (final segment in shift.segments) segment.close(now),
    ], endedAt: now),
  );
}

WorkTimeState? beginBreak(
  WorkTimeState state,
  String recruiterId,
  DateTime now,
  String reason,
) {
  final trimmed = reason.trim();
  if (trimmed.isEmpty) return null;
  final shift = state.openShiftFor(recruiterId);
  final current = shift?.openSegment;
  if (shift == null || current == null) return null;
  if (current.activity.ownedByCall ||
      current.activity == WorkActivity.breakTime) {
    return null;
  }
  return _switchActivity(
    state,
    shift,
    WorkActivity.breakTime,
    now,
    breakReason: trimmed,
  );
}

WorkTimeState? resumeFromBreak(
  WorkTimeState state,
  String recruiterId,
  DateTime now,
) {
  final shift = state.openShiftFor(recruiterId);
  final current = shift?.openSegment;
  if (shift == null || current?.activity != WorkActivity.breakTime) return null;
  return _switchActivity(state, shift, WorkActivity.idle, now);
}

WorkTimeState? markActivity(
  WorkTimeState state,
  String recruiterId,
  DateTime now,
  WorkActivity activity,
) {
  if (activity != WorkActivity.idle && activity != WorkActivity.review) {
    return null;
  }
  final shift = state.openShiftFor(recruiterId);
  final current = shift?.openSegment;
  if (shift == null || current == null) return null;
  if (current.activity.ownedByCall ||
      current.activity == WorkActivity.breakTime) {
    return null;
  }
  return _switchActivity(state, shift, activity, now);
}

WorkActivity? activityForCallPhase(CallPhase phase) {
  return switch (phase) {
    CallPhase.dialing || CallPhase.ringing => WorkActivity.dialing,
    CallPhase.connected => WorkActivity.talk,
    CallPhase.ended || CallPhase.dispositionRequired => WorkActivity.afterCall,
    CallPhase.idle || CallPhase.completed => null,
  };
}

/// Writes the phone-dialer window: dialing until connect, talk until hang-up,
/// then an open after-call segment.
WorkTimeState applyReportedCall(
  WorkTimeState state,
  String recruiterId, {
  required DateTime openedAt,
  DateTime? connectedAt,
  required DateTime endedAt,
}) {
  final end = endedAt.isBefore(openedAt) ? openedAt : endedAt;
  final talkAt = connectedAt != null && !connectedAt.isAfter(end)
      ? connectedAt
      : null;
  final window = _reportedWindow(openedAt: openedAt, talkAt: talkAt, end: end);
  final shift = state.openShiftFor(recruiterId);
  if (shift != null && _reportedWindowMatches(shift, openedAt, talkAt, end)) {
    return state;
  }
  if (shift == null) {
    return WorkTimeState(
      shifts: [
        ...state.shifts,
        WorkShift(
          id: _stamp('shift', openedAt),
          recruiterId: recruiterId,
          startedAt: window.first.startedAt,
          segments: window,
        ),
      ],
    );
  }
  final kept = <WorkSegment>[];
  for (final segment in shift.segments) {
    if (!segment.startedAt.isBefore(openedAt)) continue;
    final ended = segment.endedAt;
    if (ended == null || ended.isAfter(openedAt)) {
      kept.add(segment.close(openedAt));
    } else {
      kept.add(segment);
    }
  }
  return _replaceOpen(state, shift.replaceSegments([...kept, ...window]));
}

bool _reportedWindowMatches(
  WorkShift shift,
  DateTime openedAt,
  DateTime? talkAt,
  DateTime end,
) {
  bool has(WorkActivity activity, DateTime start, DateTime stop) {
    return shift.segments.any((segment) {
      final ended = segment.endedAt;
      return segment.activity == activity &&
          !segment.startedAt.isBefore(openedAt) &&
          segment.startedAt.difference(start).abs() <=
              const Duration(seconds: 2) &&
          ended != null &&
          ended.difference(stop).abs() <= const Duration(seconds: 2);
    });
  }

  if (talkAt != null && talkAt.isAfter(openedAt)) {
    return has(WorkActivity.dialing, openedAt, talkAt) &&
        has(WorkActivity.talk, talkAt, end);
  }
  if (talkAt != null) return has(WorkActivity.talk, openedAt, end);
  return has(WorkActivity.dialing, openedAt, end);
}

List<WorkSegment> _reportedWindow({
  required DateTime openedAt,
  required DateTime? talkAt,
  required DateTime end,
}) {
  final window = <WorkSegment>[];
  void add(WorkActivity activity, DateTime startedAt, DateTime? endedAt) {
    if (endedAt != null && !endedAt.isAfter(startedAt)) return;
    window.add(
      WorkSegment(
        id: _stamp('seg', startedAt),
        activity: activity,
        startedAt: startedAt,
        endedAt: endedAt,
      ),
    );
  }

  if (talkAt != null && talkAt.isAfter(openedAt)) {
    add(WorkActivity.dialing, openedAt, talkAt);
    add(WorkActivity.talk, talkAt, end);
  } else if (talkAt != null) {
    add(WorkActivity.talk, openedAt, end);
  } else {
    add(WorkActivity.dialing, openedAt, end);
  }
  add(WorkActivity.afterCall, end, null);
  return window;
}

WorkTimeState applyCallPhase(
  WorkTimeState state,
  CallPhase phase,
  DateTime now,
  String recruiterId,
) {
  final mapped = activityForCallPhase(phase);
  if (mapped != null) {
    if (!state.isClockedIn(recruiterId)) {
      return startShift(state, recruiterId, now, activity: mapped) ?? state;
    }
    final shift = state.openShiftFor(recruiterId);
    if (shift == null) return state;
    return _switchActivity(state, shift, mapped, now);
  }
  final shift = state.openShiftFor(recruiterId);
  final current = shift?.openSegment;
  if (shift == null || current == null || !current.activity.ownedByCall) {
    return state;
  }
  return _switchActivity(state, shift, WorkActivity.idle, now);
}

WorkTimeState _switchActivity(
  WorkTimeState state,
  WorkShift shift,
  WorkActivity activity,
  DateTime now, {
  String? breakReason,
}) {
  final current = shift.openSegment;
  if (current == null || current.activity == activity) return state;
  final closed = [
    for (final segment in shift.segments)
      if (segment.id == current.id) segment.close(now) else segment,
  ];
  final next = shift.replaceSegments([
    ...closed,
    WorkSegment(
      id: _stamp('seg', now),
      activity: activity,
      startedAt: now,
      breakReason: breakReason,
    ),
  ]);
  return _replaceOpen(state, next);
}

WorkTimeState _replaceOpen(WorkTimeState state, WorkShift next) {
  return WorkTimeState(
    shifts: [
      for (final shift in state.shifts)
        if (shift.id == next.id) next else shift,
    ],
  );
}

var _ids = 0;

String _stamp(String prefix, DateTime now) {
  _ids += 1;
  return '${prefix}_${now.microsecondsSinceEpoch}_$_ids';
}

