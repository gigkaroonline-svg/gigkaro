import '../../core/format/formatters.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/models/models.dart';
import '../dialer/phone_format.dart';
import '../queue/hotline_queue_api.dart';

enum CallHistoryTab { all, incoming, outgoing, missed }

extension CallHistoryTabLabel on CallHistoryTab {
  String get label {
    return switch (this) {
      CallHistoryTab.all => 'All',
      CallHistoryTab.incoming => 'Incoming',
      CallHistoryTab.outgoing => 'Outgoing',
      CallHistoryTab.missed => 'Missed',
    };
  }
}

bool callMatchesHistoryTab(CallRecord call, CallHistoryTab tab) {
  return switch (tab) {
    CallHistoryTab.all => true,
    CallHistoryTab.incoming => call.incoming,
    CallHistoryTab.outgoing => !call.incoming,
    CallHistoryTab.missed => call.outcome == CallOutcome.noAnswer,
  };
}

class CallHistoryRow {
  const CallHistoryRow({
    required this.call,
    required this.candidateName,
    required this.phone,
    required this.recruiterName,
    required this.jobTitle,
    required this.company,
    required this.durationLabel,
    required this.whenLabel,
    required this.canCall,
    this.portal = false,
  });

  final CallRecord call;
  final String candidateName;
  final String phone;
  final String recruiterName;
  final String jobTitle;
  final String company;
  final String durationLabel;
  final String whenLabel;
  final bool canCall;
  final bool portal;

  String get id => call.id;

  String get outcomeLabel => call.outcome.label;

  String get dispositionLabel => call.disposition?.label ?? 'No disposition';

  String get directionLabel => call.incoming ? 'Incoming' : 'Outgoing';

  bool get missed => call.outcome == CallOutcome.noAnswer;

  String get jobLine => company.isEmpty ? jobTitle : '$jobTitle · $company';
}

class CallHistoryBoard {
  const CallHistoryBoard({
    required this.rows,
    required this.counts,
    required this.jobs,
    required this.recruiters,
  });

  final List<CallHistoryRow> rows;
  final Map<CallHistoryTab, int> counts;
  final List<Job> jobs;
  final List<Recruiter> recruiters;
}

Set<String> historyScopeIds({
  required DemoSnapshot snapshot,
  required Recruiter recruiter,
  required RecruiterRole role,
}) {
  if (role == RecruiterRole.recruiter || !recruiter.orgLevel.seesTeam) {
    return {recruiter.id};
  }
  return subordinateIds(
    people: snapshot.recruiters,
    managerId: recruiter.id,
    depth: recruiter.orgLevel.oversightDepth,
  );
}

CallHistoryBoard buildCallHistory({
  required DemoSnapshot snapshot,
  required Recruiter recruiter,
  required RecruiterRole role,
  required CallHistoryTab tab,
  String query = '',
  String? jobId,
  String? recruiterId,
}) {
  final scope = historyScopeIds(
    snapshot: snapshot,
    recruiter: recruiter,
    role: role,
  );
  final scoped = [
    for (final call in snapshot.calls)
      if (scope.contains(call.recruiterId)) call,
  ];
  final jobIds = {for (final call in scoped) call.jobId};
  final recruiterIds = {for (final call in scoped) call.recruiterId};
  final jobs = [
    for (final job in snapshot.jobs)
      if (jobIds.contains(job.id)) job,
  ];
  final recruiters = [
    for (final person in snapshot.recruiters)
      if (recruiterIds.contains(person.id)) person,
  ];
  final needle = query.trim().toLowerCase();
  final digits = digitsOnly(query);
  final matched = [
    for (final call in scoped)
      if ((jobId == null || call.jobId == jobId) &&
          (recruiterId == null || call.recruiterId == recruiterId))
        _row(snapshot, call),
  ].where((row) => _matches(row, needle, digits)).toList();
  final counts = {
    for (final item in CallHistoryTab.values)
      item: matched
          .where((row) => callMatchesHistoryTab(row.call, item))
          .length,
  };
  final rows =
      matched.where((row) => callMatchesHistoryTab(row.call, tab)).toList()
        ..sort((a, b) => b.call.endedAt.compareTo(a.call.endedAt));
  return CallHistoryBoard(
    rows: rows,
    counts: counts,
    jobs: jobs,
    recruiters: recruiters,
  );
}

CallHistoryRow historyRowFromPortal(PortalRecentCall call) {
  final record = CallRecord(
    id: call.id,
    recruiterId: '',
    candidateId: call.queueItemId ?? '',
    jobId: call.queueItemId ?? '',
    startedAt: call.startedAt,
    endedAt: call.endedAt,
    connectedAt: call.connectedAt,
    outcome: call.lineOutcome,
    disposition: call.disposition,
    note: call.note.trim().isEmpty ? null : call.note.trim(),
    dialedNumber: call.phone,
    incoming: call.incoming,
  );
  final talk = record.talkTime;
  return CallHistoryRow(
    call: record,
    candidateName: call.candidateName,
    phone: call.phone,
    recruiterName: 'You',
    jobTitle: call.jobTitle.trim().isEmpty ? 'No job' : call.jobTitle.trim(),
    company: [
      call.company.trim(),
      dialerSourceLabel(call.source),
    ].where((part) => part.isNotEmpty).join(' · '),
    durationLabel: talk == Duration.zero ? 'No talk time' : formatDuration(talk),
    whenLabel: formatSchedule(call.endedAt),
    canCall: call.phone.trim().isNotEmpty,
    portal: true,
  );
}

CallHistoryRow? historyRowFor(DemoSnapshot snapshot, String callId) {
  final call = snapshot.calls.where((item) => item.id == callId).firstOrNull;
  if (call == null) return null;
  return _row(snapshot, call);
}

CallHistoryRow _row(DemoSnapshot snapshot, CallRecord call) {
  final candidate = snapshot.candidateById(call.candidateId);
  final person = snapshot.recruiterById(call.recruiterId);
  final job = snapshot.jobById(call.jobId);
  final talk = call.talkTime;
  return CallHistoryRow(
    call: call,
    candidateName: candidate?.name ?? 'Unknown number',
    phone: candidate?.phone ?? call.dialedNumber ?? '',
    recruiterName: person?.name ?? 'Recruiter',
    jobTitle: job?.title ?? 'Job',
    company: job?.company ?? '',
    durationLabel: call.recruiterReported
        ? 'Not available · Recruiter reported'
        : talk == Duration.zero
        ? 'No talk time'
        : formatDuration(talk),
    whenLabel: formatScheduleInZone(call.endedAt),
    canCall: candidate != null,
  );
}

bool _matches(CallHistoryRow row, String needle, String digits) {
  if (needle.isEmpty && digits.isEmpty) return true;
  final haystack = [
    row.candidateName,
    row.phone,
    row.recruiterName,
    row.jobTitle,
    row.company,
    row.outcomeLabel,
    row.dispositionLabel,
    row.directionLabel,
    row.call.note ?? '',
  ].join(' ').toLowerCase();
  if (needle.isNotEmpty && haystack.contains(needle)) return true;
  if (digits.isNotEmpty && digitsOnly(row.phone).contains(digits)) return true;
  return false;
}
