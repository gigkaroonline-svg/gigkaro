import '../../core/format/formatters.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/models/models.dart';

const candidateBlank = '—';
const notInQueueStatus = 'Not in a queue';

class CandidateQuery {
  const CandidateQuery({
    this.search = '',
    this.jobId,
    this.recruiterId,
    this.location,
    this.status,
  });

  final String search;
  final String? jobId;
  final String? recruiterId;
  final String? location;
  final String? status;
}

class CandidateApplication {
  const CandidateApplication({
    required this.job,
    required this.stage,
    this.recruiterName,
  });

  final Job job;
  final String stage;
  final String? recruiterName;
}

class CandidateRow {
  const CandidateRow({
    required this.candidate,
    required this.applications,
    required this.status,
    required this.recruiterName,
    required this.latestDisposition,
  });

  final Candidate candidate;
  final List<CandidateApplication> applications;
  final String status;
  final String? recruiterName;
  final String? latestDisposition;

  String get jobTitle =>
      applications.isEmpty ? candidateBlank : applications.first.job.title;
}

enum TimelineKind { call, message, note, interview, joining }

enum TimelineFilter {
  all('All'),
  calls('Calls'),
  messages('Messages'),
  notes('Notes'),
  interviews('Interviews');

  const TimelineFilter(this.label);

  final String label;
}

class TimelineItem {
  const TimelineItem({
    required this.id,
    required this.kind,
    required this.at,
    required this.recruiterName,
    required this.title,
    required this.lines,
    this.demoOnly = false,
  });

  final String id;
  final TimelineKind kind;
  final DateTime at;
  final String recruiterName;
  final String title;
  final List<String> lines;
  final bool demoOnly;
}

class TimelineDay {
  const TimelineDay({required this.label, required this.items});

  final String label;
  final List<TimelineItem> items;
}

class CandidateChoices {
  const CandidateChoices({
    required this.jobs,
    required this.recruiters,
    required this.locations,
    required this.statuses,
  });

  final List<Job> jobs;
  final List<Recruiter> recruiters;
  final List<String> locations;
  final List<String> statuses;
}

bool recordingAvailable(CallRecord call) {
  if (call.recruiterReported) return false;
  return call.outcome == CallOutcome.connected &&
      call.talkTime >= const Duration(minutes: 3);
}

CandidateChoices candidateChoices(DemoSnapshot snapshot) {
  final jobs = [...snapshot.jobs]..sort((a, b) => a.title.compareTo(b.title));
  final recruiters =
      snapshot.recruiters
          .where((person) => person.role == RecruiterRole.recruiter)
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));
  final locations = {
    for (final candidate in snapshot.candidates) candidate.city,
  }.toList()..sort();
  return CandidateChoices(
    jobs: jobs,
    recruiters: recruiters,
    locations: locations,
    statuses: [
      for (final status in QueueEntryStatus.values) status.label,
      notInQueueStatus,
    ],
  );
}

List<CandidateApplication> applicationsFor(
  DemoSnapshot snapshot,
  String candidateId,
) {
  final applications = <CandidateApplication>[];
  final seen = <String>{};
  for (final queue in snapshot.queues) {
    for (final entry in queue.entries) {
      if (entry.candidateId != candidateId || !seen.add(queue.jobId)) continue;
      final job = snapshot.jobById(queue.jobId);
      if (job == null) continue;
      applications.add(
        CandidateApplication(
          job: job,
          stage: '${entry.category.label} · ${entry.status.label}',
          recruiterName: snapshot.recruiterById(queue.recruiterId)?.name,
        ),
      );
    }
  }
  for (final call in snapshot.calls) {
    if (call.candidateId != candidateId || !seen.add(call.jobId)) continue;
    final job = snapshot.jobById(call.jobId);
    if (job == null) continue;
    applications.add(
      CandidateApplication(
        job: job,
        stage: 'Called',
        recruiterName: snapshot.recruiterById(call.recruiterId)?.name,
      ),
    );
  }
  return applications;
}

List<CandidateRow> candidateRows(DemoSnapshot snapshot, CandidateQuery query) {
  final rows = <CandidateRow>[];
  for (final candidate in snapshot.candidates) {
    if (!_matchesSearch(candidate, query.search)) continue;
    if (query.location != null && candidate.city != query.location) continue;
    final applications = applicationsFor(snapshot, candidate.id);
    if (query.jobId != null &&
        applications.every((item) => item.job.id != query.jobId)) {
      continue;
    }
    final recruiterName = _assignedRecruiter(snapshot, candidate.id);
    if (query.recruiterId != null) {
      final id = _assignedRecruiterId(snapshot, candidate.id);
      if (id != query.recruiterId) continue;
    }
    final status = _statusLabel(snapshot, candidate.id);
    if (query.status != null && status != query.status) continue;
    rows.add(
      CandidateRow(
        candidate: candidate,
        applications: applications,
        status: status,
        recruiterName: recruiterName,
        latestDisposition: _latestDisposition(snapshot, candidate.id),
      ),
    );
  }
  rows.sort((a, b) => a.candidate.name.compareTo(b.candidate.name));
  return rows;
}

CallRecord? latestDispositionCall(DemoSnapshot snapshot, String candidateId) {
  final calls =
      snapshot.calls
          .where(
            (call) =>
                call.candidateId == candidateId && call.disposition != null,
          )
          .toList()
        ..sort((a, b) => b.endedAt.compareTo(a.endedAt));
  return calls.isEmpty ? null : calls.first;
}

Callback? nextCallback(DemoSnapshot snapshot, String candidateId) {
  final open =
      snapshot.callbacks
          .where(
            (callback) =>
                callback.candidateId == candidateId &&
                callback.status == CallbackStatus.open,
          )
          .toList()
        ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
  if (open.isEmpty) return null;
  return open.first;
}

List<TimelineItem> candidateTimeline(
  DemoSnapshot snapshot,
  String candidateId,
) {
  final items = <TimelineItem>[];
  final interviewCallIds = <String>{};
  for (final event in snapshot.communications) {
    if (event.candidateId != candidateId) continue;
    if (event.channel == CommunicationChannel.call) continue;
    if (event.id.startsWith('evt_interview_')) {
      interviewCallIds.add(event.id.replaceFirst('evt_interview_', ''));
    }
    final kind = switch (event.channel) {
      CommunicationChannel.whatsApp ||
      CommunicationChannel.sms ||
      CommunicationChannel.email => TimelineKind.message,
      CommunicationChannel.interview => TimelineKind.interview,
      CommunicationChannel.note => TimelineKind.note,
      CommunicationChannel.call => TimelineKind.call,
    };
    final demo = kind == TimelineKind.message;
    items.add(
      TimelineItem(
        id: event.id,
        kind: kind,
        at: event.occurredAt,
        recruiterName: _recruiterName(snapshot, event.recruiterId),
        title: demo ? '${event.channel.label} · Demo' : event.channel.label,
        lines: [
          event.summary,
          if (demo) 'Demo only. This message was not sent.',
        ],
        demoOnly: demo,
      ),
    );
  }

  for (final call in snapshot.calls) {
    if (call.candidateId != candidateId) continue;
    final recruiter = _recruiterName(snapshot, call.recruiterId);
    items.add(
      TimelineItem(
        id: call.id,
        kind: TimelineKind.call,
        at: call.endedAt,
        recruiterName: recruiter,
        title: call.incoming ? 'Incoming call' : 'Outgoing call',
        lines: [
          call.recruiterReported
              ? 'Duration · Not available'
              : 'Duration · ${call.talkTime == Duration.zero ? 'No connected time' : formatDuration(call.talkTime)}',
          call.recruiterReported
              ? 'Line result · ${call.outcome.label} · Recruiter reported'
              : 'Line result · ${call.outcome.label}',
          if (call.disposition != null)
            'Disposition · ${call.disposition!.label}',
          if (call.note != null) call.note!,
          recordingAvailable(call)
              ? 'Recording available. Nothing is stored or played in this demo.'
              : 'No recording.',
        ],
      ),
    );
    final interview =
        call.disposition == CallDisposition.interviewScheduled ||
        call.disposition == CallDisposition.interviewCompleted;
    if (interview && !interviewCallIds.contains(call.id)) {
      items.add(
        TimelineItem(
          id: 'interview_${call.id}',
          kind: TimelineKind.interview,
          at: call.scheduledAt ?? call.endedAt,
          recruiterName: recruiter,
          title: call.disposition!.label,
          lines: [
            if (call.scheduledAt != null) formatSchedule(call.scheduledAt!),
            if (call.scheduleMode != null) call.scheduleMode!,
            if (call.schedulePlace != null) call.schedulePlace!,
            if (call.note != null) call.note!,
          ],
        ),
      );
    }
    if (call.disposition == CallDisposition.joined ||
        call.disposition == CallDisposition.notJoined) {
      items.add(
        TimelineItem(
          id: 'joining_${call.id}',
          kind: TimelineKind.joining,
          at: call.endedAt,
          recruiterName: recruiter,
          title: 'Joining update',
          lines: [call.disposition!.label, if (call.note != null) call.note!],
        ),
      );
    }
  }

  items.sort((a, b) => b.at.compareTo(a.at));
  return items;
}

List<TimelineItem> filterTimeline(
  List<TimelineItem> items,
  TimelineFilter filter,
) {
  return [
    for (final item in items)
      if (_shows(item, filter)) item,
  ];
}

List<TimelineDay> groupTimeline(List<TimelineItem> items, DateTime now) {
  final groups = <TimelineDay>[];
  for (final item in items) {
    final label = _dayLabel(item.at, now);
    if (groups.isEmpty || groups.last.label != label) {
      groups.add(TimelineDay(label: label, items: [item]));
    } else {
      groups.last.items.add(item);
    }
  }
  return groups;
}

bool _shows(TimelineItem item, TimelineFilter filter) {
  return switch (filter) {
    TimelineFilter.all => true,
    TimelineFilter.calls => item.kind == TimelineKind.call,
    TimelineFilter.messages => item.kind == TimelineKind.message,
    TimelineFilter.notes => item.kind == TimelineKind.note,
    TimelineFilter.interviews => item.kind == TimelineKind.interview,
  };
}

String _dayLabel(DateTime at, DateTime now) {
  if (isSameDay(at, now)) return 'Today';
  final yesterday = now.subtract(const Duration(days: 1));
  if (isSameDay(at, yesterday)) return 'Yesterday';
  return formatDay(at);
}

bool _matchesSearch(Candidate candidate, String raw) {
  final query = raw.trim().toLowerCase();
  if (query.isEmpty) return true;
  if (candidate.name.toLowerCase().contains(query)) return true;
  if (candidate.phone.toLowerCase().contains(query)) return true;
  final digits = query.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return false;
  return candidate.phone.replaceAll(RegExp(r'\D'), '').contains(digits);
}

String _statusLabel(DemoSnapshot snapshot, String candidateId) {
  final entry = snapshot.entryForCandidate(candidateId);
  return entry?.status.label ?? notInQueueStatus;
}

String? _assignedRecruiterId(DemoSnapshot snapshot, String candidateId) {
  final queue = snapshot.queueForCandidate(candidateId);
  if (queue?.recruiterId != null) return queue!.recruiterId;
  final calls =
      snapshot.calls.where((call) => call.candidateId == candidateId).toList()
        ..sort((a, b) => b.endedAt.compareTo(a.endedAt));
  return calls.isEmpty ? null : calls.first.recruiterId;
}

String? _assignedRecruiter(DemoSnapshot snapshot, String candidateId) {
  return snapshot
      .recruiterById(_assignedRecruiterId(snapshot, candidateId))
      ?.name;
}

String? _latestDisposition(DemoSnapshot snapshot, String candidateId) {
  return latestDispositionCall(snapshot, candidateId)?.disposition?.label;
}

String _recruiterName(DemoSnapshot snapshot, String recruiterId) {
  return snapshot.recruiterById(recruiterId)?.name ?? 'Recruiter';
}
