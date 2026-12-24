import 'package:intl/intl.dart';

import '../../core/format/formatters.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/models/models.dart';
import '../home/productivity.dart';

const jobCohortTooltip =
    'Counts people assigned to this job in the selected dates, recruiter, and source. A person who reaches a later stage still counts in each earlier stage.';

enum JobFunnelStage {
  assigned('Assigned'),
  called('Called'),
  connected('Connected'),
  interested('Interested'),
  interviewScheduled('Interview scheduled'),
  attended('Attended'),
  selected('Selected'),
  joined('Joined');

  const JobFunnelStage(this.label);

  final String label;
}

enum AssignmentWindow {
  all('All time'),
  sevenDays('Last 7 days'),
  thirtyDays('Last 30 days'),
  custom('Custom');

  const AssignmentWindow(this.label);

  final String label;
}

class JobCallingQuery {
  const JobCallingQuery({
    this.recruiterId,
    this.source,
    this.assignedFrom,
    this.assignedUntil,
  });

  final String? recruiterId;
  final String? source;

  /// Inclusive start of the assignment window.
  final DateTime? assignedFrom;

  /// Exclusive end of the assignment window.
  final DateTime? assignedUntil;

  bool containsAssignment(DateTime appliedAt) {
    if (assignedFrom != null && appliedAt.isBefore(assignedFrom!)) return false;
    if (assignedUntil != null && !appliedAt.isBefore(assignedUntil!)) {
      return false;
    }
    return true;
  }
}

class JobSummary {
  const JobSummary({
    required this.job,
    required this.status,
    required this.recruiterNames,
    required this.assigned,
    this.showCohort = true,
  });

  final Job job;
  final String status;
  final List<String> recruiterNames;
  final int assigned;
  final bool showCohort;
}

String assignedJobStatusLabel(String? status) {
  return switch (status) {
    'published' => 'Open',
    'archived' => 'Archived',
    'drafted' => 'Draft',
    'pendingApproval' => 'Pending',
    'rejected' => 'Rejected',
    _ => 'Open',
  };
}

List<JobSummary> assignedJobSummariesFromJson(Map<String, Object?> json) {
  final data = json['data'];
  if (data is! Map) return const [];
  final rows = data['jobs'];
  if (rows is! List) return const [];
  return [
    for (final row in rows)
      if (row is Map) _assignedSummary(Map<String, Object?>.from(row)),
  ].whereType<JobSummary>().toList();
}

JobSummary? _assignedSummary(Map<String, Object?> row) {
  final id = row['id']?.toString().trim() ?? '';
  final title = row['title']?.toString().trim() ?? '';
  if (id.isEmpty || title.isEmpty) return null;
  final status = assignedJobStatusLabel(row['status']?.toString());
  return JobSummary(
    job: Job(
      id: id,
      title: title,
      company: row['companyName']?.toString().trim() ?? '',
      city: row['location']?.toString().trim() ?? '',
      employmentType: '',
      openings: status == 'Open' ? 1 : 0,
      shift: '',
      experienceLabel: '',
      salaryBand: '',
    ),
    status: status,
    recruiterNames: const [],
    assigned: 0,
    showCohort: false,
  );
}

class FunnelStep {
  const FunnelStep({
    required this.stage,
    required this.count,
    required this.candidateIds,
    this.conversionPercent,
  });

  final JobFunnelStage stage;
  final int count;
  final List<String> candidateIds;

  /// Share of the previous stage. Null on the first stage, and when the
  /// previous stage is empty.
  final int? conversionPercent;
}

class CallingDay {
  const CallingDay({
    required this.day,
    required this.label,
    required this.attempts,
    required this.connectedCalls,
  });

  final DateTime day;
  final String label;
  final int attempts;
  final int connectedCalls;
}

class DispositionCount {
  const DispositionCount({required this.label, required this.attempts});

  final String label;
  final int attempts;
}

class RecruiterContribution {
  const RecruiterContribution({
    required this.recruiterId,
    required this.name,
    required this.attempts,
    required this.candidatesCalled,
    required this.connectedCandidates,
    required this.talkTime,
    required this.interviews,
    required this.joinings,
  });

  final String recruiterId;
  final String name;
  final int attempts;
  final int candidatesCalled;
  final int connectedCandidates;
  final Duration talkTime;
  final int interviews;
  final int joinings;
}

class StageCandidate {
  const StageCandidate({
    required this.candidate,
    required this.recruiterName,
    required this.assignedAt,
    required this.furthest,
  });

  final Candidate candidate;
  final String recruiterName;
  final DateTime assignedAt;
  final JobFunnelStage furthest;
}

class JobCallingReport {
  const JobCallingReport({
    required this.job,
    required this.status,
    required this.recruiterNames,
    required this.steps,
    required this.attempts,
    required this.talkTime,
    required this.callsPerInterview,
    required this.callsPerJoining,
    required this.activity,
    required this.dispositions,
    required this.contributions,
    required this.sources,
    required this.recruiters,
  });

  final Job job;
  final String status;
  final List<String> recruiterNames;
  final List<FunnelStep> steps;
  final int attempts;
  final Duration talkTime;
  final double? callsPerInterview;
  final double? callsPerJoining;
  final List<CallingDay> activity;
  final List<DispositionCount> dispositions;
  final List<RecruiterContribution> contributions;
  final List<String> sources;
  final List<Recruiter> recruiters;

  FunnelStep step(JobFunnelStage stage) {
    return steps.firstWhere((item) => item.stage == stage);
  }

  int get candidatesCalled => step(JobFunnelStage.called).count;

  int get connectedCandidates => step(JobFunnelStage.connected).count;
}

String jobStatusLabel(Job job) => job.openings > 0 ? 'Open' : 'Closed';

String formatStageConversion(int? percent) {
  if (percent == null) return metricEmDash;
  return '$percent%';
}

String formatCallsPerOutcome(double? value) {
  if (value == null) return metricEmDash;
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(1);
}

JobCallingQuery queryForWindow({
  required AssignmentWindow window,
  required DateTime now,
  DateTime? customStart,
  DateTime? customEnd,
  String? recruiterId,
  String? source,
}) {
  final today = startOfDay(now);
  final DateTime? from;
  final DateTime? until;
  switch (window) {
    case AssignmentWindow.all:
      from = null;
      until = null;
    case AssignmentWindow.sevenDays:
      from = today.subtract(const Duration(days: 6));
      until = today.add(const Duration(days: 1));
    case AssignmentWindow.thirtyDays:
      from = today.subtract(const Duration(days: 29));
      until = today.add(const Duration(days: 1));
    case AssignmentWindow.custom:
      if (customStart == null || customEnd == null) {
        from = null;
        until = null;
      } else {
        final start = startOfDay(
          customStart.isBefore(customEnd) ? customStart : customEnd,
        );
        final end = startOfDay(
          customStart.isBefore(customEnd) ? customEnd : customStart,
        );
        from = start;
        until = end.add(const Duration(days: 1));
      }
  }
  return JobCallingQuery(
    recruiterId: recruiterId,
    source: source,
    assignedFrom: from,
    assignedUntil: until,
  );
}

List<JobSummary> jobSummaries(DemoSnapshot snapshot) {
  final summaries = [
    for (final job in snapshot.jobs)
      JobSummary(
        job: job,
        status: jobStatusLabel(job),
        recruiterNames: _recruiterNames(snapshot, job.id),
        assigned: _assignments(
          snapshot,
          job.id,
          const JobCallingQuery(),
        ).length,
      ),
  ];
  summaries.sort((a, b) => a.job.title.compareTo(b.job.title));
  return summaries;
}

JobCallingReport? buildJobCalling({
  required DemoSnapshot snapshot,
  required String jobId,
  required JobCallingQuery query,
}) {
  final job = snapshot.jobById(jobId);
  if (job == null) return null;
  final members = _assignments(snapshot, jobId, query);
  final memberIds = {for (final member in members) member.candidate.id};
  final calls = [
    for (final call in snapshot.calls)
      if (call.jobId == jobId && memberIds.contains(call.candidateId))
        if (query.recruiterId == null || call.recruiterId == query.recruiterId)
          call,
  ];
  final callsByCandidate = <String, List<CallRecord>>{};
  for (final call in calls) {
    callsByCandidate.putIfAbsent(call.candidateId, () => []).add(call);
  }
  final ranked = [
    for (final member in members)
      _RankedMember(
        member: member,
        rank: _stageRank(callsByCandidate[member.candidate.id] ?? const []),
      ),
  ];
  final steps = [
    for (final stage in JobFunnelStage.values)
      FunnelStep(
        stage: stage,
        count: ranked.where((item) => item.rank >= stage.index).length,
        candidateIds: [
          for (final item in ranked)
            if (item.rank >= stage.index) item.member.candidate.id,
        ],
      ),
  ];
  final withConversion = [
    for (var index = 0; index < steps.length; index++)
      FunnelStep(
        stage: steps[index].stage,
        count: steps[index].count,
        candidateIds: steps[index].candidateIds,
        conversionPercent: index == 0
            ? null
            : _percent(steps[index].count, steps[index - 1].count),
      ),
  ];
  final interviews = withConversion
      .firstWhere((step) => step.stage == JobFunnelStage.interviewScheduled)
      .count;
  final joinings = withConversion
      .firstWhere((step) => step.stage == JobFunnelStage.joined)
      .count;
  var talk = Duration.zero;
  for (final call in calls) {
    talk += call.talkTime;
  }
  return JobCallingReport(
    job: job,
    status: jobStatusLabel(job),
    recruiterNames: _recruiterNames(snapshot, jobId),
    steps: withConversion,
    attempts: calls.length,
    talkTime: talk,
    callsPerInterview: interviews == 0 ? null : calls.length / interviews,
    callsPerJoining: joinings == 0 ? null : calls.length / joinings,
    activity: _activity(calls),
    dispositions: _dispositions(calls),
    contributions: _contributions(snapshot, members, calls),
    sources: _sources(snapshot, jobId),
    recruiters: _jobRecruiters(snapshot, jobId),
  );
}

List<StageCandidate> stageCandidates(
  DemoSnapshot snapshot,
  JobCallingReport report,
  JobFunnelStage stage,
) {
  final ids = report.step(stage).candidateIds.toSet();
  final members = _assignments(
    snapshot,
    report.job.id,
    const JobCallingQuery(),
  ).where((member) => ids.contains(member.candidate.id));
  final rows = [
    for (final member in members)
      StageCandidate(
        candidate: member.candidate,
        recruiterName: member.recruiterName,
        assignedAt: member.assignedAt,
        furthest: _furthest(report, member.candidate.id),
      ),
  ];
  rows.sort((a, b) => a.candidate.name.compareTo(b.candidate.name));
  return rows;
}

class _Assignment {
  const _Assignment({
    required this.candidate,
    required this.assignedAt,
    required this.recruiterId,
    required this.recruiterName,
  });

  final Candidate candidate;
  final DateTime assignedAt;
  final String? recruiterId;
  final String recruiterName;
}

class _RankedMember {
  const _RankedMember({required this.member, required this.rank});

  final _Assignment member;
  final int rank;
}

List<_Assignment> _assignments(
  DemoSnapshot snapshot,
  String jobId,
  JobCallingQuery query,
) {
  final byCandidate = <String, _Assignment>{};
  for (final queue in snapshot.queues) {
    if (queue.jobId != jobId) continue;
    if (query.recruiterId != null && queue.recruiterId != query.recruiterId) {
      continue;
    }
    for (final entry in queue.entries) {
      if (!query.containsAssignment(entry.appliedAt)) continue;
      final candidate = snapshot.candidateById(entry.candidateId);
      if (candidate == null) continue;
      if (query.source != null && candidate.source != query.source) continue;
      final current = byCandidate[candidate.id];
      if (current != null && !entry.appliedAt.isBefore(current.assignedAt)) {
        continue;
      }
      final recruiter = snapshot.recruiterById(queue.recruiterId);
      byCandidate[candidate.id] = _Assignment(
        candidate: candidate,
        assignedAt: entry.appliedAt,
        recruiterId: queue.recruiterId,
        recruiterName: recruiter?.name ?? 'Unassigned',
      );
    }
  }
  final members = byCandidate.values.toList();
  members.sort((a, b) => a.candidate.name.compareTo(b.candidate.name));
  return members;
}

JobFunnelStage _furthest(JobCallingReport report, String candidateId) {
  var furthest = JobFunnelStage.assigned;
  for (final step in report.steps) {
    if (step.candidateIds.contains(candidateId)) furthest = step.stage;
  }
  return furthest;
}

int _stageRank(List<CallRecord> calls) {
  var rank = JobFunnelStage.assigned.index;
  for (final call in calls) {
    if (rank < JobFunnelStage.called.index) {
      rank = JobFunnelStage.called.index;
    }
    if (call.outcome == CallOutcome.connected &&
        rank < JobFunnelStage.connected.index) {
      rank = JobFunnelStage.connected.index;
    }
    final fromDisposition = switch (call.disposition) {
      CallDisposition.joined => JobFunnelStage.joined.index,
      CallDisposition.notJoined => JobFunnelStage.selected.index,
      CallDisposition.interviewCompleted => JobFunnelStage.attended.index,
      CallDisposition.interviewScheduled =>
        JobFunnelStage.interviewScheduled.index,
      CallDisposition.interested => JobFunnelStage.interested.index,
      _ => JobFunnelStage.assigned.index,
    };
    if (fromDisposition > rank) rank = fromDisposition;
  }
  return rank;
}

int? _percent(int count, int previous) {
  if (previous == 0) return null;
  return ((count / previous) * 100).round();
}

List<String> _recruiterNames(DemoSnapshot snapshot, String jobId) {
  final names = <String>{};
  for (final queue in snapshot.queues) {
    if (queue.jobId != jobId || queue.entries.isEmpty) continue;
    final name = snapshot.recruiterById(queue.recruiterId)?.name;
    if (name != null) names.add(name);
  }
  final sorted = names.toList()..sort();
  return sorted;
}

List<Recruiter> _jobRecruiters(DemoSnapshot snapshot, String jobId) {
  final people = <String, Recruiter>{};
  for (final queue in snapshot.queues) {
    if (queue.jobId != jobId) continue;
    final person = snapshot.recruiterById(queue.recruiterId);
    if (person != null) people[person.id] = person;
  }
  final list = people.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  return list;
}

List<String> _sources(DemoSnapshot snapshot, String jobId) {
  final sources = <String>{};
  for (final member in _assignments(snapshot, jobId, const JobCallingQuery())) {
    sources.add(member.candidate.source);
  }
  final list = sources.toList()..sort();
  return list;
}

List<CallingDay> _activity(List<CallRecord> calls) {
  final byDay = <DateTime, List<CallRecord>>{};
  for (final call in calls) {
    final day = startOfDay(call.startedAt);
    byDay.putIfAbsent(day, () => []).add(call);
  }
  final days = byDay.keys.toList()..sort();
  return [
    for (final day in days)
      CallingDay(
        day: day,
        label: DateFormat('d MMM').format(day),
        attempts: byDay[day]!.length,
        connectedCalls: byDay[day]!
            .where((call) => call.outcome == CallOutcome.connected)
            .length,
      ),
  ];
}

List<DispositionCount> _dispositions(List<CallRecord> calls) {
  final counts = <DispositionCount>[
    for (final disposition in CallDisposition.values)
      DispositionCount(
        label: disposition.label,
        attempts: calls.where((call) => call.disposition == disposition).length,
      ),
  ].where((item) => item.attempts > 0).toList();
  final missing = calls.where((call) => call.disposition == null).length;
  if (missing > 0) {
    counts.add(DispositionCount(label: 'Not recorded', attempts: missing));
  }
  return counts;
}

List<RecruiterContribution> _contributions(
  DemoSnapshot snapshot,
  List<_Assignment> members,
  List<CallRecord> calls,
) {
  final ids = <String>{
    for (final member in members)
      if (member.recruiterId != null) member.recruiterId!,
    for (final call in calls) call.recruiterId,
  };
  final rows = [
    for (final id in ids)
      _contribution(
        snapshot,
        id,
        calls.where((call) => call.recruiterId == id),
      ),
  ];
  rows.sort((a, b) {
    final byAttempts = b.attempts.compareTo(a.attempts);
    if (byAttempts != 0) return byAttempts;
    return a.name.compareTo(b.name);
  });
  return rows;
}

RecruiterContribution _contribution(
  DemoSnapshot snapshot,
  String recruiterId,
  Iterable<CallRecord> calls,
) {
  final list = calls.toList();
  final called = <String>{};
  final connected = <String>{};
  final interviews = <String>{};
  final joinings = <String>{};
  var talk = Duration.zero;
  for (final call in list) {
    called.add(call.candidateId);
    talk += call.talkTime;
    if (call.outcome == CallOutcome.connected) connected.add(call.candidateId);
    if (call.disposition == CallDisposition.interviewScheduled ||
        call.disposition == CallDisposition.interviewCompleted ||
        call.disposition == CallDisposition.notJoined ||
        call.disposition == CallDisposition.joined) {
      interviews.add(call.candidateId);
    }
    if (call.disposition == CallDisposition.joined) {
      joinings.add(call.candidateId);
    }
  }
  return RecruiterContribution(
    recruiterId: recruiterId,
    name: snapshot.recruiterById(recruiterId)?.name ?? 'Recruiter',
    attempts: list.length,
    candidatesCalled: called.length,
    connectedCandidates: connected.length,
    talkTime: talk,
    interviews: interviews.length,
    joinings: joinings.length,
  );
}
