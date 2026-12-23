import '../../core/format/formatters.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/models/models.dart';
import '../analytics/call_analytics.dart';
import '../home/productivity.dart';

enum LeaderboardMetric {
  calls('Total calls'),
  talkTime('Talk time'),
  connectionRate('Connection rate'),
  interested('Interested candidates'),
  interviews('Interviews scheduled'),
  joinings('Joinings');

  const LeaderboardMetric(this.label);

  final String label;
}

const leaderboardPeriods = [
  DashboardPreset.today,
  DashboardPreset.week,
  DashboardPreset.month,
];

const leaderboardMinimumChoices = [1, 5, 10, 20];

class LeaderboardSelection {
  const LeaderboardSelection({
    this.period = DashboardPreset.today,
    this.metric = LeaderboardMetric.calls,
    this.teamName,
    this.minimumAttempts = 5,
  });

  final DashboardPreset period;
  final LeaderboardMetric metric;
  final String? teamName;
  final int minimumAttempts;
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.recruiter,
    required this.metrics,
    required this.valueLabel,
    required this.supportLabel,
    this.rank,
  });

  final Recruiter recruiter;
  final SliceMetrics metrics;
  final String valueLabel;
  final String supportLabel;
  final int? rank;

  bool get ranked => rank != null;
}

class LeaderboardBoard {
  const LeaderboardBoard({
    required this.period,
    required this.metric,
    required this.minimumAttempts,
    required this.ranked,
    required this.belowMinimum,
  });

  final DashboardPeriod period;
  final LeaderboardMetric metric;
  final int minimumAttempts;
  final List<LeaderboardEntry> ranked;
  final List<LeaderboardEntry> belowMinimum;

  LeaderboardEntry? entryFor(String recruiterId) {
    for (final entry in ranked) {
      if (entry.recruiter.id == recruiterId) return entry;
    }
    for (final entry in belowMinimum) {
      if (entry.recruiter.id == recruiterId) return entry;
    }
    return null;
  }
}

String leaderboardNote(LeaderboardMetric metric) {
  return switch (metric) {
    LeaderboardMetric.calls =>
      'Total calls counts every attempt in the period.',
    LeaderboardMetric.talkTime =>
      'Talk time is the connected duration on those attempts.',
    LeaderboardMetric.connectionRate =>
      'Connection rate is connected calls divided by total calls.',
    LeaderboardMetric.interested =>
      'Interested candidates counts each person once, not each interested call.',
    LeaderboardMetric.interviews =>
      'Interviews scheduled counts each person once.',
    LeaderboardMetric.joinings => 'Joinings counts each person once.',
  };
}

String leaderboardValue(SliceMetrics metrics, LeaderboardMetric metric) {
  return switch (metric) {
    LeaderboardMetric.calls => '${metrics.attempts}',
    LeaderboardMetric.talkTime => formatDuration(metrics.talkTime),
    LeaderboardMetric.connectionRate => formatConnectionRate(
      metrics.connectionRate,
    ),
    LeaderboardMetric.interested => '${metrics.interestedCandidates}',
    LeaderboardMetric.interviews => '${metrics.interviewsScheduled}',
    LeaderboardMetric.joinings => '${metrics.joinings}',
  };
}

String leaderboardSupport(SliceMetrics metrics, LeaderboardMetric metric) {
  return switch (metric) {
    LeaderboardMetric.calls => '${metrics.connected} connected',
    LeaderboardMetric.talkTime => plural(
      metrics.attempts,
      'attempt',
      'attempts',
    ),
    LeaderboardMetric.connectionRate =>
      '${metrics.connected} connected · ${metrics.attempts} calls',
    LeaderboardMetric.interested ||
    LeaderboardMetric.interviews ||
    LeaderboardMetric.joinings => plural(
      metrics.attempts,
      'attempt',
      'attempts',
    ),
  };
}

List<String> leaderboardTeams(DemoSnapshot snapshot) {
  return {
    for (final person in snapshot.recruiters)
      if (person.role == RecruiterRole.recruiter) person.teamName,
  }.toList()..sort();
}

LeaderboardBoard buildLeaderboard({
  required DemoSnapshot snapshot,
  required DateTime now,
  required LeaderboardSelection selection,
}) {
  final period = DashboardSelection(preset: selection.period).resolve(now);
  final people = snapshot.recruiters.where((person) {
    if (person.role != RecruiterRole.recruiter) return false;
    if (selection.teamName != null && person.teamName != selection.teamName) {
      return false;
    }
    return true;
  }).toList();

  final eligible = <({Recruiter recruiter, SliceMetrics metrics, num key})>[];
  final short = <({Recruiter recruiter, SliceMetrics metrics})>[];
  for (final person in people) {
    final calls = [
      for (final call in snapshot.calls)
        if (call.recruiterId == person.id && period.contains(call.startedAt))
          call,
    ];
    final metrics = measureCalls(snapshot, calls);
    if (metrics.attempts < selection.minimumAttempts) {
      short.add((recruiter: person, metrics: metrics));
    } else {
      eligible.add((
        recruiter: person,
        metrics: metrics,
        key: _sortKey(metrics, selection.metric),
      ));
    }
  }

  eligible.sort((a, b) {
    final byValue = b.key.compareTo(a.key);
    if (byValue != 0) return byValue;
    return a.recruiter.name.compareTo(b.recruiter.name);
  });
  short.sort((a, b) => a.recruiter.name.compareTo(b.recruiter.name));

  var placed = 0;
  num? lastKey;
  var lastRank = 0;
  final ranked = <LeaderboardEntry>[];
  for (final row in eligible) {
    placed++;
    final rank = lastKey != null && lastKey == row.key ? lastRank : placed;
    lastKey = row.key;
    lastRank = rank;
    ranked.add(
      LeaderboardEntry(
        recruiter: row.recruiter,
        metrics: row.metrics,
        rank: rank,
        valueLabel: leaderboardValue(row.metrics, selection.metric),
        supportLabel: leaderboardSupport(row.metrics, selection.metric),
      ),
    );
  }

  return LeaderboardBoard(
    period: period,
    metric: selection.metric,
    minimumAttempts: selection.minimumAttempts,
    ranked: ranked,
    belowMinimum: [
      for (final row in short)
        LeaderboardEntry(
          recruiter: row.recruiter,
          metrics: row.metrics,
          valueLabel: leaderboardValue(row.metrics, selection.metric),
          supportLabel: leaderboardSupport(row.metrics, selection.metric),
        ),
    ],
  );
}

num _sortKey(SliceMetrics metrics, LeaderboardMetric metric) {
  return switch (metric) {
    LeaderboardMetric.calls => metrics.attempts,
    LeaderboardMetric.talkTime => metrics.talkTime.inSeconds,
    LeaderboardMetric.connectionRate => metrics.connectionRate ?? -1,
    LeaderboardMetric.interested => metrics.interestedCandidates,
    LeaderboardMetric.interviews => metrics.interviewsScheduled,
    LeaderboardMetric.joinings => metrics.joinings,
  };
}

String rankSummary(LeaderboardEntry? entry, LeaderboardBoard board) {
  if (entry == null) {
    return 'This recruiter is outside the selected team.';
  }
  if (entry.rank == null) {
    final attempts = plural(entry.metrics.attempts, 'attempt', 'attempts');
    final verb = entry.metrics.attempts == 1 ? 'is' : 'are';
    return 'Not ranked. $attempts $verb under the minimum of ${board.minimumAttempts}.';
  }
  final field = plural(board.ranked.length, 'recruiter', 'recruiters');
  return 'Rank ${entry.rank} of $field for ${board.metric.label.toLowerCase()}.';
}
