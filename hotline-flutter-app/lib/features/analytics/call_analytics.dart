import 'package:intl/intl.dart';

import '../../core/format/formatters.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/models/models.dart';
import '../home/productivity.dart';

const analyticsAny = '__any__';

enum AnalyticsGrain {
  day('Day'),
  week('Week'),
  month('Month');

  const AnalyticsGrain(this.label);

  final String label;
}

enum BreakdownColumn {
  name('Name'),
  attempts('Attempts'),
  connected('Connected'),
  rate('Rate'),
  talk('Talk'),
  interested('Interested'),
  interviews('Interviews'),
  joinings('Joinings');

  const BreakdownColumn(this.label);

  final String label;
}

class AnalyticsQuery {
  const AnalyticsQuery({
    this.range = const DashboardSelection(preset: DashboardPreset.month),
    this.recruiterId,
    this.desk,
    this.jobId,
    this.company,
    this.location,
    this.source,
    this.disposition,
  });

  final DashboardSelection range;
  final String? recruiterId;
  final HiringDesk? desk;
  final String? jobId;
  final String? company;
  final String? location;
  final String? source;
  final CallDisposition? disposition;

  bool sameAs(AnalyticsQuery other) {
    return range.preset == other.range.preset &&
        range.customStart == other.range.customStart &&
        range.customEnd == other.range.customEnd &&
        recruiterId == other.recruiterId &&
        desk == other.desk &&
        jobId == other.jobId &&
        company == other.company &&
        location == other.location &&
        source == other.source &&
        disposition == other.disposition;
  }

  AnalyticsQuery copy({
    DashboardSelection? range,
    Object? recruiterId = _keep,
    Object? desk = _keep,
    Object? jobId = _keep,
    Object? company = _keep,
    Object? location = _keep,
    Object? source = _keep,
    Object? disposition = _keep,
  }) {
    return AnalyticsQuery(
      range: range ?? this.range,
      recruiterId: recruiterId == _keep
          ? this.recruiterId
          : recruiterId as String?,
      desk: desk == _keep ? this.desk : desk as HiringDesk?,
      jobId: jobId == _keep ? this.jobId : jobId as String?,
      company: company == _keep ? this.company : company as String?,
      location: location == _keep ? this.location : location as String?,
      source: source == _keep ? this.source : source as String?,
      disposition: disposition == _keep
          ? this.disposition
          : disposition as CallDisposition?,
    );
  }
}

const _keep = Object();

class SliceMetrics {
  const SliceMetrics({
    required this.attempts,
    required this.connected,
    required this.connectionRate,
    required this.talkTime,
    required this.interestedCandidates,
    required this.interviewsScheduled,
    required this.joinings,
  });

  final int attempts;
  final int connected;
  final double? connectionRate;
  final Duration talkTime;
  final int interestedCandidates;
  final int interviewsScheduled;
  final int joinings;
}

class TimeBucket {
  const TimeBucket({
    required this.start,
    required this.label,
    required this.calls,
  });

  final DateTime start;
  final String label;
  final List<CallRecord> calls;

  int get attempts => calls.length;

  int get connected {
    return calls.where((call) => call.outcome == CallOutcome.connected).length;
  }
}

class DispositionSlice {
  const DispositionSlice({required this.disposition, required this.calls});

  final CallDisposition? disposition;
  final List<CallRecord> calls;

  String get label => disposition?.label ?? 'Not recorded';

  int get attempts => calls.length;
}

class HourSlice {
  const HourSlice({required this.hour, required this.calls});

  final HourCount hour;
  final List<CallRecord> calls;
}

class GroupRow {
  const GroupRow({
    required this.title,
    required this.calls,
    required this.metrics,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final List<CallRecord> calls;
  final SliceMetrics metrics;
}

class CallAnalyticsReport {
  const CallAnalyticsReport({
    required this.period,
    required this.calls,
    required this.totals,
    required this.interestedNames,
    required this.interviewNames,
    required this.joiningNames,
    required this.series,
    required this.dispositions,
    required this.hours,
    required this.recruiters,
    required this.companies,
    required this.jobs,
    required this.filterLines,
  });

  final DashboardPeriod period;
  final List<CallRecord> calls;
  final SliceMetrics totals;
  final List<String> interestedNames;
  final List<String> interviewNames;
  final List<String> joiningNames;
  final List<TimeBucket> series;
  final List<DispositionSlice> dispositions;
  final List<HourSlice> hours;
  final List<GroupRow> recruiters;
  final List<GroupRow> companies;
  final List<GroupRow> jobs;
  final List<String> filterLines;
}

class AnalyticsChoices {
  const AnalyticsChoices({
    required this.recruiters,
    required this.jobs,
    required this.companies,
    required this.locations,
    required this.sources,
  });

  final List<Recruiter> recruiters;
  final List<Job> jobs;
  final List<String> companies;
  final List<String> locations;
  final List<String> sources;
}

class AnalyticsExportPreview {
  const AnalyticsExportPreview({
    required this.reportName,
    required this.filters,
    required this.sampleRows,
    required this.totalAttempts,
  });

  final String reportName;
  final List<String> filters;
  final List<String> sampleRows;
  final int totalAttempts;
}

AnalyticsChoices analyticsChoices(DemoSnapshot snapshot) {
  final recruiters =
      snapshot.recruiters
          .where((person) => person.role == RecruiterRole.recruiter)
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));
  final jobs = [...snapshot.jobs]..sort((a, b) => a.title.compareTo(b.title));
  final companies = {for (final job in snapshot.jobs) job.company}.toList()
    ..sort();
  final locations = {
    for (final candidate in snapshot.candidates) candidate.city,
  }.toList()..sort();
  final sources = {
    for (final candidate in snapshot.candidates) candidate.source,
  }.toList()..sort();
  return AnalyticsChoices(
    recruiters: recruiters,
    jobs: jobs,
    companies: companies,
    locations: locations,
    sources: sources,
  );
}

SliceMetrics measureCalls(DemoSnapshot snapshot, List<CallRecord> calls) {
  final connected = calls
      .where((call) => call.outcome == CallOutcome.connected)
      .length;
  return SliceMetrics(
    attempts: calls.length,
    connected: connected,
    connectionRate: calls.isEmpty ? null : connected / calls.length,
    talkTime: calls.fold(Duration.zero, (total, call) => total + call.talkTime),
    interestedCandidates: uniqueCandidateNames(
      snapshot,
      calls,
      CallDisposition.interested,
    ).length,
    interviewsScheduled: uniqueCandidateNames(
      snapshot,
      calls,
      CallDisposition.interviewScheduled,
    ).length,
    joinings: uniqueCandidateNames(
      snapshot,
      calls,
      CallDisposition.joined,
    ).length,
  );
}

bool callMatchesAnalytics(
  DemoSnapshot snapshot,
  CallRecord call,
  AnalyticsQuery query,
  DashboardPeriod period,
) {
  if (!period.contains(call.startedAt)) return false;
  if (query.recruiterId != null && call.recruiterId != query.recruiterId) {
    return false;
  }
  final recruiter = snapshot.recruiterById(call.recruiterId);
  if (query.desk != null && recruiter?.desk != query.desk) return false;
  if (query.jobId != null && call.jobId != query.jobId) return false;
  final job = snapshot.jobById(call.jobId);
  if (query.company != null && job?.company != query.company) return false;
  final candidate = snapshot.candidateById(call.candidateId);
  if (query.location != null && candidate?.city != query.location) return false;
  if (query.source != null && candidate?.source != query.source) return false;
  if (query.disposition != null && call.disposition != query.disposition) {
    return false;
  }
  return true;
}

CallAnalyticsReport buildCallAnalytics({
  required DemoSnapshot snapshot,
  required AnalyticsQuery query,
  required DateTime now,
  AnalyticsGrain grain = AnalyticsGrain.day,
}) {
  final period = query.range.resolve(now);
  final calls =
      snapshot.calls
          .where((call) => callMatchesAnalytics(snapshot, call, query, period))
          .toList()
        ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
  final totals = measureCalls(snapshot, calls);
  final hours = [
    for (final hour in hourCountsFor(calls))
      HourSlice(
        hour: hour,
        calls: [
          for (final call in calls)
            if (call.startedAt.hour == hour.hour) call,
        ],
      ),
  ];
  return CallAnalyticsReport(
    period: period,
    calls: calls,
    totals: totals,
    interestedNames: uniqueCandidateNames(
      snapshot,
      calls,
      CallDisposition.interested,
    ),
    interviewNames: uniqueCandidateNames(
      snapshot,
      calls,
      CallDisposition.interviewScheduled,
    ),
    joiningNames: uniqueCandidateNames(snapshot, calls, CallDisposition.joined),
    series: _series(calls, period, grain, now),
    dispositions: _dispositions(calls),
    hours: hours,
    recruiters: _recruiters(snapshot, query, calls),
    companies: _groups(snapshot, calls, _companyKey),
    jobs: _groups(snapshot, calls, _jobKey),
    filterLines: _filterLines(snapshot, query, period),
  );
}

String analyticsReportName(DashboardPeriod period) {
  return 'Call analytics · ${period.label}';
}

AnalyticsExportPreview buildExportPreview(
  DemoSnapshot snapshot,
  CallAnalyticsReport report, {
  String? reportName,
  int sampleLimit = 5,
}) {
  final name = reportName?.trim();
  return AnalyticsExportPreview(
    reportName: name == null || name.isEmpty
        ? analyticsReportName(report.period)
        : name,
    filters: report.filterLines,
    sampleRows: [
      for (final call in report.calls.take(sampleLimit))
        _sampleRow(snapshot, call),
    ],
    totalAttempts: report.totals.attempts,
  );
}

List<GroupRow> sortBreakdown(
  List<GroupRow> rows,
  BreakdownColumn column, {
  required bool ascending,
}) {
  final sorted = [...rows];
  sorted.sort((a, b) {
    final primary = switch (column) {
      BreakdownColumn.name => a.title.toLowerCase().compareTo(
        b.title.toLowerCase(),
      ),
      BreakdownColumn.attempts => a.metrics.attempts.compareTo(
        b.metrics.attempts,
      ),
      BreakdownColumn.connected => a.metrics.connected.compareTo(
        b.metrics.connected,
      ),
      BreakdownColumn.rate => _compareRate(
        a.metrics.connectionRate,
        b.metrics.connectionRate,
      ),
      BreakdownColumn.talk => a.metrics.talkTime.compareTo(b.metrics.talkTime),
      BreakdownColumn.interested => a.metrics.interestedCandidates.compareTo(
        b.metrics.interestedCandidates,
      ),
      BreakdownColumn.interviews => a.metrics.interviewsScheduled.compareTo(
        b.metrics.interviewsScheduled,
      ),
      BreakdownColumn.joinings => a.metrics.joinings.compareTo(
        b.metrics.joinings,
      ),
    };
    final result = primary == 0
        ? a.title.toLowerCase().compareTo(b.title.toLowerCase())
        : primary;
    return ascending ? result : -result;
  });
  return sorted;
}

List<TimeBucket> _series(
  List<CallRecord> calls,
  DashboardPeriod period,
  AnalyticsGrain grain,
  DateTime now,
) {
  final tomorrow = startOfDay(now).add(const Duration(days: 1));
  final axisEnd = period.end.isBefore(tomorrow) ? period.end : tomorrow;
  final placed = <DateTime, List<CallRecord>>{};
  for (final call in calls) {
    final start = _bucketStart(call.startedAt, grain);
    placed.putIfAbsent(start, () => []).add(call);
  }
  final origin = _bucketStart(period.start, grain);
  final span = axisEnd.difference(origin);
  final fillEmpty = switch (grain) {
    AnalyticsGrain.day => span.inDays <= 62,
    AnalyticsGrain.week => span.inDays <= 370,
    AnalyticsGrain.month => span.inDays <= 800,
  };
  if (fillEmpty && axisEnd.isAfter(origin)) {
    var cursor = origin;
    var guard = 0;
    while (cursor.isBefore(axisEnd) && guard < 400) {
      placed.putIfAbsent(cursor, () => []);
      cursor = _nextBucket(cursor, grain);
      guard++;
    }
  }
  final starts = placed.keys.toList()..sort();
  return [
    for (final start in starts)
      TimeBucket(
        start: start,
        label: _bucketLabel(start, grain, starts),
        calls: placed[start]!,
      ),
  ];
}

List<DispositionSlice> _dispositions(List<CallRecord> calls) {
  final slices = <DispositionSlice>[
    for (final disposition in CallDisposition.values)
      DispositionSlice(
        disposition: disposition,
        calls: [
          for (final call in calls)
            if (call.disposition == disposition) call,
        ],
      ),
  ].where((slice) => slice.attempts > 0).toList();
  final missing = [
    for (final call in calls)
      if (call.disposition == null) call,
  ];
  if (missing.isNotEmpty) {
    slices.add(DispositionSlice(disposition: null, calls: missing));
  }
  return slices;
}

List<GroupRow> _recruiters(
  DemoSnapshot snapshot,
  AnalyticsQuery query,
  List<CallRecord> calls,
) {
  final people = snapshot.recruiters.where((person) {
    if (person.role != RecruiterRole.recruiter) return false;
    if (query.recruiterId != null && person.id != query.recruiterId) {
      return false;
    }
    if (query.desk != null && person.desk != query.desk) return false;
    return true;
  }).toList()..sort((a, b) => a.name.compareTo(b.name));
  return [
    for (final person in people)
      _row(
        snapshot,
        person.name,
        [
          for (final call in calls)
            if (call.recruiterId == person.id) call,
        ],
        subtitle: person.desk == null
            ? person.teamName
            : '${person.desk!.label} · ${person.teamName}',
      ),
  ];
}

typedef _GroupKey = ({String title, String? subtitle});

List<GroupRow> _groups(
  DemoSnapshot snapshot,
  List<CallRecord> calls,
  _GroupKey Function(DemoSnapshot snapshot, CallRecord call) keyOf,
) {
  final groups = <String, List<CallRecord>>{};
  final titles = <String, _GroupKey>{};
  for (final call in calls) {
    final key = keyOf(snapshot, call);
    groups.putIfAbsent(key.title, () => []).add(call);
    titles[key.title] = key;
  }
  final titlesInOrder = titles.keys.toList()..sort();
  return [
    for (final title in titlesInOrder)
      _row(snapshot, title, groups[title]!, subtitle: titles[title]?.subtitle),
  ];
}

GroupRow _row(
  DemoSnapshot snapshot,
  String title,
  List<CallRecord> calls, {
  String? subtitle,
}) {
  return GroupRow(
    title: title,
    subtitle: subtitle,
    calls: calls,
    metrics: measureCalls(snapshot, calls),
  );
}

_GroupKey _companyKey(DemoSnapshot snapshot, CallRecord call) {
  final company = snapshot.jobById(call.jobId)?.company ?? 'Unknown company';
  return (title: company, subtitle: null);
}

_GroupKey _jobKey(DemoSnapshot snapshot, CallRecord call) {
  final job = snapshot.jobById(call.jobId);
  return (title: job?.title ?? 'Unknown job', subtitle: job?.company);
}

List<String> _filterLines(
  DemoSnapshot snapshot,
  AnalyticsQuery query,
  DashboardPeriod period,
) {
  final recruiter = snapshot.recruiterById(query.recruiterId);
  final job = snapshot.jobById(query.jobId);
  return [
    'Date · ${period.label}',
    'Recruiter · ${recruiter?.name ?? 'All recruiters'}',
    'Desk · ${query.desk?.label ?? 'HM and SHM'}',
    'Job · ${job?.title ?? 'All jobs'}',
    'Company · ${query.company ?? 'All companies'}',
    'Location · ${query.location ?? 'All locations'}',
    'Source · ${query.source ?? 'All sources'}',
    'Disposition · ${query.disposition?.label ?? 'All dispositions'}',
  ];
}

String _sampleRow(DemoSnapshot snapshot, CallRecord call) {
  final candidate =
      snapshot.candidateById(call.candidateId)?.name ?? 'Candidate';
  final recruiter =
      snapshot.recruiterById(call.recruiterId)?.name ?? 'Recruiter';
  final job = snapshot.jobById(call.jobId)?.title ?? 'Job';
  final result = call.disposition?.label ?? call.outcome.label;
  return '$candidate · $recruiter · $job · $result · ${formatSchedule(call.startedAt)}';
}

DateTime _bucketStart(DateTime moment, AnalyticsGrain grain) {
  final day = startOfDay(moment);
  return switch (grain) {
    AnalyticsGrain.day => day,
    AnalyticsGrain.week => day.subtract(Duration(days: day.weekday - 1)),
    AnalyticsGrain.month => DateTime(day.year, day.month),
  };
}

DateTime _nextBucket(DateTime start, AnalyticsGrain grain) {
  return switch (grain) {
    AnalyticsGrain.day => start.add(const Duration(days: 1)),
    AnalyticsGrain.week => start.add(const Duration(days: 7)),
    AnalyticsGrain.month => DateTime(start.year, start.month + 1),
  };
}

String _bucketLabel(
  DateTime start,
  AnalyticsGrain grain,
  List<DateTime> starts,
) {
  return switch (grain) {
    AnalyticsGrain.day ||
    AnalyticsGrain.week => DateFormat('d MMM').format(start),
    AnalyticsGrain.month =>
      starts.map((item) => item.year).toSet().length > 1
          ? DateFormat('MMM y').format(start)
          : DateFormat('MMM').format(start),
  };
}

int _compareRate(double? a, double? b) {
  if (a == null && b == null) return 0;
  if (a == null) return -1;
  if (b == null) return 1;
  return a.compareTo(b);
}
