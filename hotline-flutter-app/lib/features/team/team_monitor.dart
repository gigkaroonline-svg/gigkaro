import '../../data/mock/demo_snapshot.dart';
import '../../data/mock/mock_seed.dart';
import '../../data/models/models.dart';

enum MonitorStatus {
  available('Available'),
  dialing('Dialing / Ringing'),
  onCall('On Call'),
  afterCall('After-call work'),
  idle('Idle'),
  onBreak('On Break'),
  offline('Offline');

  const MonitorStatus(this.label);

  final String label;

  /// Offline is the only status outside the online aggregate.
  bool get isOnline => this != MonitorStatus.offline;
}

const monitorStatuses = <MonitorStatus>[
  MonitorStatus.available,
  MonitorStatus.dialing,
  MonitorStatus.onCall,
  MonitorStatus.afterCall,
  MonitorStatus.idle,
  MonitorStatus.onBreak,
];

class MonitorSpan {
  const MonitorSpan({
    required this.status,
    required this.startedAt,
    this.endedAt,
  });

  final MonitorStatus status;
  final DateTime startedAt;
  final DateTime? endedAt;

  Duration durationUntil(DateTime now) {
    final end = endedAt ?? now;
    final delta = end.difference(startedAt);
    return delta.isNegative ? Duration.zero : delta;
  }

  MonitorSpan close(DateTime now) {
    return MonitorSpan(
      status: status,
      startedAt: startedAt,
      endedAt: endedAt ?? now,
    );
  }
}

class MonitorMember {
  const MonitorMember({required this.recruiterId, required this.spans});

  final String recruiterId;
  final List<MonitorSpan> spans;

  MonitorSpan get current => spans.last;

  MonitorMember changeStatus(MonitorStatus status, DateTime now) {
    if (current.status == status && current.endedAt == null) {
      return this;
    }
    return MonitorMember(
      recruiterId: recruiterId,
      spans: [
        for (final span in spans)
          if (identical(span, current)) span.close(now) else span,
        MonitorSpan(status: status, startedAt: now),
      ],
    );
  }
}

class TeamMonitorState {
  const TeamMonitorState({
    required this.members,
    required this.clock,
    required this.lastRefreshed,
    this.demoRunning = false,
    this.demoStep = 0,
    this.ticksUntilStep = demoInterval,
  });

  final List<MonitorMember> members;
  final DateTime clock;
  final DateTime lastRefreshed;
  final bool demoRunning;
  final int demoStep;
  final int ticksUntilStep;

  static const demoInterval = 5;

  TeamMonitorState copyWith({
    List<MonitorMember>? members,
    DateTime? clock,
    DateTime? lastRefreshed,
    bool? demoRunning,
    int? demoStep,
    int? ticksUntilStep,
  }) {
    return TeamMonitorState(
      members: members ?? this.members,
      clock: clock ?? this.clock,
      lastRefreshed: lastRefreshed ?? this.lastRefreshed,
      demoRunning: demoRunning ?? this.demoRunning,
      demoStep: demoStep ?? this.demoStep,
      ticksUntilStep: ticksUntilStep ?? this.ticksUntilStep,
    );
  }

  MonitorMember? member(String recruiterId) {
    for (final person in members) {
      if (person.recruiterId == recruiterId) return person;
    }
    return null;
  }

  TeamMonitorState tick(DateTime now) {
    if (!demoRunning) return copyWith(clock: now);
    if (ticksUntilStep > 1) {
      return copyWith(clock: now, ticksUntilStep: ticksUntilStep - 1);
    }
    return advance(now);
  }

  TeamMonitorState advance(DateTime now) {
    final step = _demoScript[demoStep % _demoScript.length];
    return copyWith(
      clock: now,
      lastRefreshed: now,
      demoStep: demoStep + 1,
      ticksUntilStep: demoInterval,
      members: [
        for (final person in members)
          if (person.recruiterId == step.$1)
            person.changeStatus(step.$2, now)
          else
            person,
      ],
    );
  }

  TeamMonitorState setDemo(bool running) {
    return copyWith(demoRunning: running, ticksUntilStep: demoInterval);
  }
}

const _demoScript = <(String, MonitorStatus)>[
  (DemoIds.kavya, MonitorStatus.onCall),
  (DemoIds.priya, MonitorStatus.dialing),
  (DemoIds.arjun, MonitorStatus.afterCall),
  (DemoIds.rohan, MonitorStatus.idle),
  (DemoIds.priya, MonitorStatus.onCall),
  (DemoIds.kavya, MonitorStatus.afterCall),
  (DemoIds.arjun, MonitorStatus.available),
  (DemoIds.rohan, MonitorStatus.available),
];

TeamMonitorState seedTeamMonitor(DateTime now) {
  MonitorMember member(
    String id,
    List<(MonitorStatus, int)> history,
    MonitorStatus current,
    int openMinutes,
  ) {
    var cursor = now.subtract(
      Duration(
        minutes: openMinutes + history.fold(0, (sum, step) => sum + step.$2),
      ),
    );
    final spans = <MonitorSpan>[];
    for (final step in history) {
      final end = cursor.add(Duration(minutes: step.$2));
      spans.add(MonitorSpan(status: step.$1, startedAt: cursor, endedAt: end));
      cursor = end;
    }
    spans.add(
      MonitorSpan(
        status: current,
        startedAt: now.subtract(Duration(minutes: openMinutes)),
      ),
    );
    return MonitorMember(recruiterId: id, spans: spans);
  }

  return TeamMonitorState(
    clock: now,
    lastRefreshed: now,
    members: [
      member(
        DemoIds.priya,
        [(MonitorStatus.idle, 20)],
        MonitorStatus.available,
        12,
      ),
      member(
        DemoIds.arjun,
        [(MonitorStatus.dialing, 3)],
        MonitorStatus.onCall,
        4,
      ),
      member(
        DemoIds.kavya,
        [(MonitorStatus.available, 8)],
        MonitorStatus.dialing,
        1,
      ),
      member(
        DemoIds.rohan,
        [(MonitorStatus.idle, 10)],
        MonitorStatus.onBreak,
        18,
      ),
    ],
  );
}

class MonitorSummary {
  const MonitorSummary({required this.counts});

  final Map<MonitorStatus, int> counts;

  int of(MonitorStatus status) => counts[status] ?? 0;

  int get online {
    var total = 0;
    for (final status in MonitorStatus.values) {
      if (status.isOnline) total += of(status);
    }
    return total;
  }
}

MonitorSummary summarizeMonitor(Iterable<MonitorMember> members) {
  final counts = {for (final status in MonitorStatus.values) status: 0};
  for (final person in members) {
    final status = person.current.status;
    counts[status] = counts[status]! + 1;
  }
  return MonitorSummary(counts: counts);
}

class TeamMonitorQuery {
  const TeamMonitorQuery({
    this.search = '',
    this.teamName,
    this.desk,
    this.status,
  });

  final String search;
  final String? teamName;
  final HiringDesk? desk;
  final MonitorStatus? status;

  bool get hasNarrowing {
    return search.trim().isNotEmpty ||
        teamName != null ||
        desk != null ||
        status != null;
  }
}

class MonitorRow {
  const MonitorRow({
    required this.recruiter,
    required this.member,
    required this.stats,
  });

  final Recruiter recruiter;
  final MonitorMember member;
  final RecruiterDayStats stats;
}

class RecruiterDayStats {
  const RecruiterDayStats({
    required this.attempts,
    required this.connected,
    required this.talkTime,
    required this.interviews,
    required this.lastActivity,
  });

  final int attempts;
  final int connected;
  final Duration talkTime;
  final int interviews;
  final DateTime? lastActivity;
}

List<MonitorRow> monitorRows({
  required DemoSnapshot snapshot,
  required TeamMonitorState monitor,
  required TeamMonitorQuery query,
}) {
  final needle = query.search.trim().toLowerCase();
  final rows = <MonitorRow>[];
  for (final person in monitor.members) {
    final recruiter = snapshot.recruiterById(person.recruiterId);
    if (recruiter == null || recruiter.role != RecruiterRole.recruiter) {
      continue;
    }
    if (query.teamName != null && recruiter.teamName != query.teamName) {
      continue;
    }
    if (query.desk != null && recruiter.desk != query.desk) continue;
    if (query.status != null && person.current.status != query.status) {
      continue;
    }
    if (needle.isNotEmpty && !recruiter.name.toLowerCase().contains(needle)) {
      continue;
    }
    rows.add(
      MonitorRow(
        recruiter: recruiter,
        member: person,
        stats: dayStats(snapshot, recruiter.id, monitor.clock),
      ),
    );
  }
  rows.sort((a, b) => a.recruiter.name.compareTo(b.recruiter.name));
  return rows;
}

RecruiterDayStats dayStats(
  DemoSnapshot snapshot,
  String recruiterId,
  DateTime now,
) {
  final calls = [
    for (final call in snapshot.calls)
      if (call.recruiterId == recruiterId && _sameDay(call.startedAt, now))
        call,
  ];
  final connected = [
    for (final call in calls)
      if (call.outcome == CallOutcome.connected) call,
  ];
  final talk = calls.fold<Duration>(
    Duration.zero,
    (total, call) => total + call.talkTime,
  );
  final interviews = <String>{
    for (final call in calls)
      if (call.disposition == CallDisposition.interviewScheduled)
        call.candidateId,
  };
  DateTime? last;
  for (final call in snapshot.calls) {
    if (call.recruiterId != recruiterId) continue;
    if (last == null || call.endedAt.isAfter(last)) last = call.endedAt;
  }
  for (final event in snapshot.communications) {
    if (event.recruiterId != recruiterId) continue;
    if (last == null || event.occurredAt.isAfter(last)) last = event.occurredAt;
  }
  return RecruiterDayStats(
    attempts: calls.length,
    connected: connected.length,
    talkTime: talk,
    interviews: interviews.length,
    lastActivity: last,
  );
}

bool _sameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}
