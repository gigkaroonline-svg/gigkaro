import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/widgets/metric_card.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/models.dart';
import '../session/demo_role_controller.dart';
import 'productivity.dart';

final dashboardSelectionProvider =
    NotifierProvider<DashboardSelectionController, DashboardSelection>(
      DashboardSelectionController.new,
    );

class DashboardSelectionController extends Notifier<DashboardSelection> {
  @override
  DashboardSelection build() => const DashboardSelection();

  void select(DashboardPreset preset) {
    state = DashboardSelection(
      preset: preset,
      customStart: state.customStart,
      customEnd: state.customEnd,
    );
  }

  void setCustom(DateTime start, DateTime end) {
    state = DashboardSelection(
      preset: DashboardPreset.custom,
      customStart: startOfDay(start),
      customEnd: startOfDay(end),
    );
  }
}

final homeViewProvider = Provider<HomeView>((ref) {
  return buildHomeView(
    snapshot: ref.watch(mockRepositoryProvider),
    recruiter: ref.watch(currentRecruiterProvider),
    role: ref.watch(demoRoleProvider),
    now: DateTime.now(),
    selection: ref.watch(dashboardSelectionProvider),
  );
});

sealed class HomeView {
  const HomeView({
    required this.greeting,
    required this.dateLabel,
    required this.recruiter,
  });

  final String greeting;
  final String dateLabel;
  final Recruiter recruiter;
}

class RecruiterHomeView extends HomeView {
  const RecruiterHomeView({
    required super.greeting,
    required super.dateLabel,
    required super.recruiter,
    required this.metrics,
    required this.report,
    required this.upNext,
    required this.callbacks,
    required this.activity,
  });

  final List<MetricView> metrics;
  final ProductivityReport report;
  final List<CandidatePreview> upNext;
  final List<CallbackPreview> callbacks;
  final List<ActivityPreview> activity;
}

class ManagerHomeView extends HomeView {
  const ManagerHomeView({
    required super.greeting,
    required super.dateLabel,
    required super.recruiter,
    required this.metrics,
    required this.team,
    required this.attention,
    required this.activity,
  });

  final List<MetricView> metrics;
  final List<TeamMemberPreview> team;
  final List<AttentionPreview> attention;
  final List<ActivityPreview> activity;
}

class MetricView {
  const MetricView({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    this.footnote,
    this.detail = '',
    this.detailLines = const [],
  });

  final String label;
  final String value;
  final IconData icon;
  final MetricAccent accent;
  final String? footnote;
  final String detail;
  final List<String> detailLines;
}

class CandidatePreview {
  const CandidatePreview({
    required this.candidateId,
    required this.jobId,
    required this.name,
    required this.phone,
    required this.meta,
    required this.chipLabel,
    required this.chipTone,
    this.jobTitle,
    this.company,
    this.portal = false,
  });

  final String candidateId;
  final String jobId;
  final String name;
  final String phone;
  final String meta;
  final String chipLabel;
  final StatusTone chipTone;
  final String? jobTitle;
  final String? company;
  final bool portal;
}

class CallbackPreview {
  const CallbackPreview({
    required this.candidateId,
    required this.jobId,
    required this.name,
    required this.reason,
    required this.whenLabel,
    required this.tone,
    required this.toneLabel,
    this.phone = '',
    this.jobTitle = '',
    this.company = '',
    this.portal = false,
  });

  final String candidateId;
  final String jobId;
  final String name;
  final String reason;
  final String whenLabel;
  final StatusTone tone;
  final String toneLabel;
  final String phone;
  final String jobTitle;
  final String company;
  final bool portal;
}

enum ActivityKind { call, note }

class ActivityPreview {
  const ActivityPreview({
    required this.candidateId,
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.kind,
    required this.occurredAt,
    this.queueItemId,
    this.portal = false,
  });

  final String candidateId;
  final String title;
  final String subtitle;
  final String timeLabel;
  final ActivityKind kind;
  final DateTime occurredAt;
  final String? queueItemId;
  final bool portal;
}

class TeamMemberPreview {
  const TeamMemberPreview({
    required this.name,
    required this.detail,
    required this.presence,
    required this.stats,
  });

  final String name;
  final String detail;
  final Presence presence;
  final String stats;
}

class AttentionPreview {
  const AttentionPreview({
    required this.title,
    required this.subtitle,
    required this.tone,
  });

  final String title;
  final String subtitle;
  final StatusTone tone;
}

HomeView buildHomeView({
  required DemoSnapshot snapshot,
  required Recruiter recruiter,
  required RecruiterRole role,
  required DateTime now,
  DashboardSelection selection = const DashboardSelection(),
}) {
  if (role == RecruiterRole.recruiter) {
    return _recruiterView(snapshot, recruiter, now, selection);
  }
  return _managerView(
    snapshot,
    recruiter,
    now,
    greetingFor(now),
    formatDay(now),
  );
}

List<MetricView> recruiterMetricViews(ProductivityReport report) {
  final average = report.connected == 0
      ? Duration.zero
      : Duration(seconds: report.talkTime.inSeconds ~/ report.connected);
  return [
    MetricView(
      label: 'Call attempts',
      value: '${report.attempts}',
      icon: Icons.phone_outlined,
      accent: MetricAccent.primary,
      footnote: 'Every attempt in this period',
      detail: 'Total call attempts whose start time falls in the selected period.',
      detailLines: ['${report.attempts} attempts'],
    ),
    MetricView(
      label: 'Connected calls',
      value: '${report.connected}',
      icon: Icons.phone_in_talk_outlined,
      accent: MetricAccent.success,
      footnote: 'Line result, not a disposition',
      detail:
          'Attempts in this period with a connected line result. This is separate from recruiter dispositions such as Interested.',
      detailLines: ['${report.connected} connected of ${report.attempts}'],
    ),
    MetricView(
      label: 'Talk time',
      value: formatDuration(report.talkTime),
      icon: Icons.timer_outlined,
      accent: MetricAccent.primary,
      footnote: report.connected == 0
          ? 'No connected calls'
          : '${formatDuration(average)} average',
      detail: 'Sum of connected talk time on attempts in this period.',
      detailLines: [
        formatDuration(report.talkTime),
        if (report.connected > 0) '${formatDuration(average)} average',
      ],
    ),
    MetricView(
      label: 'First and last call',
      value: formatFirstCall(report.firstCallAt, report.lastCallAt),
      icon: Icons.schedule_outlined,
      accent: MetricAccent.primary,
      footnote: report.lastCallAt == null
          ? 'No calls in this period'
          : 'Last ${formatSchedule(report.lastCallAt!)}',
      detail: 'The earliest and latest attempt started in this period.',
      detailLines: [
        if (report.firstCallAt == null)
          'No calls in this period'
        else ...[
          'First ${formatSchedule(report.firstCallAt!)}${report.firstCallName == null ? '' : ' · ${report.firstCallName}'}',
          'Last ${formatSchedule(report.lastCallAt!)}${report.lastCallName == null ? '' : ' · ${report.lastCallName}'}',
        ],
      ],
    ),
    MetricView(
      label: 'Calls per hour',
      value: formatCallsPerHour(report.callsPerHour),
      icon: Icons.speed_outlined,
      accent: MetricAccent.primary,
      footnote: 'Attempts ÷ session hours',
      detail:
          'Call attempts divided by tracked session time that overlaps this period. A session shorter than a minute, or no overlap, shows an em dash.',
      detailLines: [
        '${report.attempts} attempts',
        report.sessionTime < const Duration(minutes: 1)
            ? 'No tracked session hours'
            : '${formatDuration(report.sessionTime)} tracked',
      ],
    ),
    MetricView(
      label: 'Connection rate',
      value: formatConnectionRate(report.connectionRate),
      icon: Icons.insights_outlined,
      accent: MetricAccent.success,
      footnote: report.attempts == 0
          ? 'No attempts in this period'
          : '${report.connected} of ${report.attempts} connected',
      detail:
          'Connected attempts divided by total attempts. An em dash means there were no attempts to divide by.',
      detailLines: [
        '${report.connected} connected',
        '${report.attempts} attempts',
      ],
    ),
    _outcomeMetric(
      label: 'Interested candidates',
      count: report.interestedCandidates,
      names: report.interestedNames,
      icon: Icons.thumb_up_outlined,
      accent: MetricAccent.success,
    ),
    _outcomeMetric(
      label: 'Interviews scheduled',
      count: report.interviewsScheduled,
      names: report.interviewNames,
      icon: Icons.event_outlined,
      accent: MetricAccent.primary,
    ),
  ];
}

RecruiterHomeView _recruiterView(
  DemoSnapshot snapshot,
  Recruiter recruiter,
  DateTime now,
  DashboardSelection selection,
) {
  final report = buildProductivity(
    snapshot: snapshot,
    recruiterId: recruiter.id,
    now: now,
    selection: selection,
  );

  return RecruiterHomeView(
    greeting: greetingFor(now),
    dateLabel: report.period.label,
    recruiter: recruiter,
    report: report,
    metrics: recruiterMetricViews(report),
    upNext: _upNext(snapshot, recruiter.id),
    callbacks: _callbackPreviews(
      snapshot,
      (snapshot.callbacks.where((callback) {
        return callback.recruiterId == recruiter.id &&
            callback.status == CallbackStatus.open;
      }).toList()..sort((a, b) => a.dueAt.compareTo(b.dueAt))),
      now,
    ),
    activity: _activity(
      snapshot,
      {recruiter.id},
      now,
      from: report.period.start,
      until: report.period.end,
    ),
  );
}

MetricView _outcomeMetric({
  required String label,
  required int count,
  required List<String> names,
  required IconData icon,
  required MetricAccent accent,
}) {
  return MetricView(
    label: label,
    value: '$count',
    icon: icon,
    accent: accent,
    footnote: 'Unique candidates',
    detail:
        'Unique candidates with this outcome recorded in the selected period. The count is not limited to calls placed on one calendar day, and it does not mean each outcome was produced by that day’s dialing.',
    detailLines: names.isEmpty ? const ['None recorded in this period'] : names,
  );
}

ManagerHomeView _managerView(
  DemoSnapshot snapshot,
  Recruiter recruiter,
  DateTime now,
  String greeting,
  String dateLabel,
) {
  final teamIds = subordinateIds(
    people: snapshot.recruiters,
    managerId: recruiter.id,
    depth: recruiter.orgLevel.oversightDepth,
  );
  final team = snapshot.recruiters
      .where((person) => teamIds.contains(person.id))
      .toList();
  final today = snapshot.calls
      .where(
        (call) =>
            teamIds.contains(call.recruiterId) &&
            isSameDay(call.startedAt, now),
      )
      .toList();
  final yesterdayDay = now.subtract(const Duration(days: 1));
  final yesterday = snapshot.calls
      .where(
        (call) =>
            teamIds.contains(call.recruiterId) &&
            isSameDay(call.startedAt, yesterdayDay),
      )
      .length;
  final connects = today
      .where((call) => call.outcome == CallOutcome.connected)
      .length;
  final rate = today.isEmpty ? 0 : ((connects / today.length) * 100).round();
  final onCalls = team
      .where(
        (person) => snapshot.sessionFor(person.id)?.presence == Presence.onCall,
      )
      .length;
  final waiting = snapshot.queues
      .where((queue) => teamIds.contains(queue.recruiterId))
      .expand((queue) => queue.entries)
      .where(
        (entry) =>
            entry.status == QueueEntryStatus.waiting ||
            entry.status == QueueEntryStatus.callbackScheduled,
      )
      .length;

  final members =
      team.map((person) {
        final calls = _callsFor(snapshot, person.id, now);
        final personConnects = calls
            .where((call) => call.outcome == CallOutcome.connected)
            .length;
        final presence =
            snapshot.sessionFor(person.id)?.presence ?? Presence.offline;
        return TeamMemberPreview(
          name: person.name,
          detail: '${person.title} · ${person.city}',
          presence: presence,
          stats:
              '${plural(calls.length, 'call', 'calls')} · ${plural(personConnects, 'connect', 'connects')}',
        );
      }).toList()..sort((a, b) {
        final rank = _presenceRank(
          a.presence,
        ).compareTo(_presenceRank(b.presence));
        if (rank != 0) return rank;
        return a.name.compareTo(b.name);
      });

  return ManagerHomeView(
    greeting: greeting,
    dateLabel: dateLabel,
    recruiter: recruiter,
    metrics: [
      MetricView(
        label: 'Team calls',
        value: '${today.length}',
        icon: Icons.phone_outlined,
        accent: MetricAccent.primary,
        footnote: _deltaFootnote(today.length, yesterday),
      ),
      MetricView(
        label: 'Connect rate',
        value: '$rate%',
        icon: Icons.phone_in_talk_outlined,
        accent: MetricAccent.success,
        footnote: '${plural(connects, 'connect', 'connects')} today',
      ),
      MetricView(
        label: 'On calls',
        value: '$onCalls',
        icon: Icons.headset_mic_outlined,
        accent: onCalls > 0 ? MetricAccent.success : MetricAccent.primary,
        footnote: 'Live recruiter sessions',
      ),
      MetricView(
        label: 'Queue waiting',
        value: '$waiting',
        icon: Icons.list_alt_outlined,
        accent: MetricAccent.primary,
        footnote: 'South Pod, including callbacks',
      ),
    ],
    team: members,
    attention: _attention(snapshot, team, teamIds, now),
    activity: _activity(snapshot, teamIds, now),
  );
}

List<AttentionPreview> _attention(
  DemoSnapshot snapshot,
  List<Recruiter> team,
  Set<String> teamIds,
  DateTime now,
) {
  final items = <AttentionPreview>[];
  final overdue = snapshot.callbacks.where((callback) {
    return teamIds.contains(callback.recruiterId) &&
        callback.status == CallbackStatus.open &&
        callback.dueAt.isBefore(now);
  }).toList();
  if (overdue.isNotEmpty) {
    final names = overdue
        .map((callback) => snapshot.recruiterById(callback.recruiterId)?.name)
        .whereType<String>()
        .toSet()
        .toList();
    final verb = names.length == 1 ? 'has' : 'have';
    items.add(
      AttentionPreview(
        title: plural(overdue.length, 'overdue callback', 'overdue callbacks'),
        subtitle: '${names.join(', ')} $verb a callback past its time.',
        tone: StatusTone.warning,
      ),
    );
  }

  final unassigned = snapshot.queues
      .where((queue) => queue.recruiterId == null)
      .expand((queue) => queue.entries)
      .where((entry) => entry.status != QueueEntryStatus.completed)
      .length;
  if (unassigned > 0) {
    items.add(
      AttentionPreview(
        title: plural(
          unassigned,
          'unassigned candidate',
          'unassigned candidates',
        ),
        subtitle: 'Still sitting in the shared pool.',
        tone: StatusTone.info,
      ),
    );
  }

  final away = team.where((person) {
    return snapshot.sessionFor(person.id)?.presence == Presence.away;
  }).toList();
  if (away.isNotEmpty) {
    items.add(
      AttentionPreview(
        title: away.length == 1
            ? '${away.first.name.split(' ').first} is away'
            : '${away.length} recruiters are away',
        subtitle: away.map((person) => person.name).join(', '),
        tone: StatusTone.warning,
      ),
    );
  }
  return items;
}

List<CallRecord> _callsFor(
  DemoSnapshot snapshot,
  String recruiterId,
  DateTime day,
) {
  return snapshot.calls
      .where(
        (call) =>
            call.recruiterId == recruiterId && isSameDay(call.startedAt, day),
      )
      .toList();
}

List<CandidatePreview> _upNext(DemoSnapshot snapshot, String recruiterId) {
  final entries =
      snapshot
          .entriesForRecruiter(recruiterId)
          .where((entry) => entry.status == QueueEntryStatus.waiting)
          .toList()
        ..sort((a, b) {
          final attempts = a.attemptCount.compareTo(b.attemptCount);
          if (attempts != 0) return attempts;
          final priority = a.priority.compareTo(b.priority);
          if (priority != 0) return priority;
          return a.candidateId.compareTo(b.candidateId);
        });

  return [
    for (final entry in entries.take(3))
      if (snapshot.candidateById(entry.candidateId) case final candidate?)
        if (snapshot.queueForCandidate(entry.candidateId) case final queue?)
          if (snapshot.jobById(queue.jobId) case final job?)
            CandidatePreview(
              candidateId: candidate.id,
              jobId: job.id,
              name: candidate.name,
              phone: candidate.phone,
              meta: '${job.company} · ${candidate.city} · ${candidate.source}',
              chipLabel: entry.attemptCount == 0
                  ? 'New'
                  : 'Try ${entry.attemptCount + 1}',
              chipTone: entry.attemptCount == 0
                  ? StatusTone.info
                  : StatusTone.warning,
            ),
  ];
}

List<CallbackPreview> _callbackPreviews(
  DemoSnapshot snapshot,
  List<Callback> callbacks,
  DateTime now,
) {
  final visible = callbacks.take(4);
  return [
    for (final callback in visible)
      if (snapshot.candidateById(callback.candidateId) case final candidate?)
        CallbackPreview(
          candidateId: candidate.id,
          jobId: callback.jobId,
          name: candidate.name,
          reason: callback.reason,
          whenLabel: formatDue(callback.dueAt, now),
          tone: callback.dueAt.isBefore(now)
              ? StatusTone.warning
              : StatusTone.info,
          toneLabel: callback.dueAt.isBefore(now) ? 'Overdue' : 'Scheduled',
        ),
  ];
}

List<ActivityPreview> _activity(
  DemoSnapshot snapshot,
  Set<String> recruiterIds,
  DateTime now, {
  DateTime? from,
  DateTime? until,
}) {
  final events = snapshot.communications.where((event) {
    if (!recruiterIds.contains(event.recruiterId)) return false;
    if (from != null && event.occurredAt.isBefore(from)) return false;
    if (until != null && !event.occurredAt.isBefore(until)) {
      return false;
    }
    return true;
  }).toList()..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
  return [
    for (final event in events.take(6))
      ActivityPreview(
        candidateId: event.candidateId,
        title: event.summary,
        subtitle: _activitySubtitle(snapshot, event),
        timeLabel: formatAgo(event.occurredAt, now),
        kind: event.channel == CommunicationChannel.call
            ? ActivityKind.call
            : ActivityKind.note,
        occurredAt: event.occurredAt,
      ),
  ];
}

String _activitySubtitle(DemoSnapshot snapshot, CommunicationEvent event) {
  final queue = snapshot.queueForCandidate(event.candidateId);
  final job = snapshot.jobById(queue?.jobId);
  final role = job?.title ?? 'General';
  return '${event.channel.label} · $role';
}

String _deltaFootnote(int today, int yesterday) {
  final delta = today - yesterday;
  if (delta == 0) return 'Same as yesterday';
  if (delta > 0) return '$delta more than yesterday';
  return '${delta.abs()} fewer than yesterday';
}

int _presenceRank(Presence presence) {
  return switch (presence) {
    Presence.onCall => 0,
    Presence.online => 1,
    Presence.away => 2,
    Presence.offline => 3,
  };
}
