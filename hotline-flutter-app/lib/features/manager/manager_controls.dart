import '../../core/format/formatters.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/models/models.dart';
import '../candidates/candidate_directory.dart';
import '../home/productivity.dart';

enum AllocationMode { manual, equal }

class AssignmentRow {
  const AssignmentRow({
    required this.entryId,
    required this.candidateId,
    required this.candidateName,
    required this.phone,
    required this.jobId,
    required this.jobTitle,
    required this.recruiterId,
    required this.recruiterName,
    required this.open,
  });

  final String entryId;
  final String candidateId;
  final String candidateName;
  final String phone;
  final String jobId;
  final String jobTitle;
  final String? recruiterId;
  final String recruiterName;
  final bool open;
}

class AllocationMove {
  const AllocationMove({required this.row, required this.to});

  final AssignmentRow row;
  final Recruiter to;
}

class AllocationPreview {
  const AllocationPreview({required this.moves, this.error});

  final List<AllocationMove> moves;
  final String? error;

  bool get canSave => error == null && moves.isNotEmpty;
}

class OverdueCallbackRow {
  const OverdueCallbackRow({
    required this.callback,
    required this.candidateName,
    required this.recruiterName,
    required this.jobTitle,
  });

  final Callback callback;
  final String candidateName;
  final String recruiterName;
  final String jobTitle;
}

class PaceRow {
  const PaceRow({
    required this.recruiterId,
    required this.name,
    required this.attempts,
    required this.callTarget,
    required this.talkTime,
    required this.talkTarget,
    required this.interviews,
    required this.interviewTarget,
  });

  final String recruiterId;
  final String name;
  final int attempts;
  final int callTarget;
  final Duration talkTime;
  final Duration talkTarget;
  final int interviews;
  final int interviewTarget;
}

class HistoryRow {
  const HistoryRow({
    required this.call,
    required this.candidateName,
    required this.recruiterName,
    required this.recordingLabel,
  });

  final CallRecord call;
  final String candidateName;
  final String recruiterName;
  final String recordingLabel;
}

class ControlsExport {
  const ControlsExport({required this.title, required this.lines});

  final String title;
  final List<String> lines;
}

const controlsExportNote =
    'Preview only. Nothing is saved, downloaded, or sent.';

int openWorkload(DemoSnapshot snapshot, String recruiterId) {
  return snapshot
      .entriesForRecruiter(recruiterId)
      .where((entry) => entry.status.isOpen)
      .length;
}

List<Recruiter> fieldRecruiters(DemoSnapshot snapshot) {
  final people = snapshot.recruiters
      .where((person) => person.role == RecruiterRole.recruiter)
      .toList();
  people.sort((a, b) => a.name.compareTo(b.name));
  return people;
}

List<AssignmentRow> assignmentRows(DemoSnapshot snapshot) {
  final rows = <AssignmentRow>[];
  for (final queue in snapshot.queues) {
    final job = snapshot.jobById(queue.jobId);
    if (job == null) continue;
    final owner = snapshot.recruiterById(queue.recruiterId);
    for (final entry in queue.entries) {
      final candidate = snapshot.candidateById(entry.candidateId);
      if (candidate == null) continue;
      rows.add(
        AssignmentRow(
          entryId: entry.id,
          candidateId: candidate.id,
          candidateName: candidate.name,
          phone: candidate.phone,
          jobId: job.id,
          jobTitle: job.title,
          recruiterId: queue.recruiterId,
          recruiterName: owner?.name ?? 'Unassigned',
          open: entry.status.isOpen,
        ),
      );
    }
  }
  rows.sort((a, b) => a.candidateName.compareTo(b.candidateName));
  return rows;
}

bool assignmentMatches(AssignmentRow row, String search) {
  final query = search.trim().toLowerCase();
  if (query.isEmpty) return true;
  if (row.candidateName.toLowerCase().contains(query)) return true;
  if (row.phone.toLowerCase().contains(query)) return true;
  final digits = query.replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return false;
  return row.phone.replaceAll(RegExp(r'\D'), '').contains(digits);
}

AllocationPreview buildAllocation({
  required List<AssignmentRow> selected,
  required List<Recruiter> recruiters,
  required AllocationMode mode,
  required String reason,
}) {
  if (selected.isEmpty) {
    return const AllocationPreview(
      moves: [],
      error: 'Select at least one candidate.',
    );
  }
  if (recruiters.isEmpty) {
    return const AllocationPreview(moves: [], error: 'Choose a recruiter.');
  }
  if (mode == AllocationMode.manual && recruiters.length != 1) {
    return const AllocationPreview(
      moves: [],
      error: 'Manual assignment uses one recruiter.',
    );
  }
  if (mode == AllocationMode.equal && recruiters.length < 2) {
    return const AllocationPreview(
      moves: [],
      error: 'Equal distribution needs at least two recruiters.',
    );
  }

  final owners = [...recruiters]..sort((a, b) => a.name.compareTo(b.name));
  final people = [...selected]
    ..sort((a, b) => a.candidateName.compareTo(b.candidateName));
  final moves = <AllocationMove>[];
  for (var index = 0; index < people.length; index++) {
    final row = people[index];
    final owner = mode == AllocationMode.manual
        ? owners.single
        : owners[index % owners.length];
    if (owner.id == row.recruiterId) continue;
    moves.add(AllocationMove(row: row, to: owner));
  }
  if (moves.isEmpty) {
    return const AllocationPreview(
      moves: [],
      error: 'Those candidates are already with the selected recruiters.',
    );
  }
  final reassignment = moves.any((move) => move.row.recruiterId != null);
  if (reassignment && reason.trim().isEmpty) {
    return const AllocationPreview(
      moves: [],
      error: 'Add a reason for the reassignment.',
    );
  }
  return AllocationPreview(moves: moves);
}

List<OverdueCallbackRow> overdueCallbacks(DemoSnapshot snapshot, DateTime now) {
  final rows = <OverdueCallbackRow>[];
  for (final callback in snapshot.callbacks) {
    if (callback.status != CallbackStatus.open ||
        !callback.dueAt.isBefore(now)) {
      continue;
    }
    rows.add(
      OverdueCallbackRow(
        callback: callback,
        candidateName:
            snapshot.candidateById(callback.candidateId)?.name ?? 'Candidate',
        recruiterName:
            snapshot.recruiterById(callback.recruiterId)?.name ?? 'Recruiter',
        jobTitle: snapshot.jobById(callback.jobId)?.title ?? 'Job',
      ),
    );
  }
  rows.sort((a, b) => a.callback.dueAt.compareTo(b.callback.dueAt));
  return rows;
}

List<PaceRow> recruiterPace(DemoSnapshot snapshot, DateTime now) {
  final period = const DashboardSelection(
    preset: DashboardPreset.today,
  ).resolve(now);
  final targets = {
    for (final target in snapshot.targets) target.recruiterId: target,
  };
  return [
    for (final person in fieldRecruiters(snapshot))
      _pace(snapshot, person, period, targets[person.id]),
  ];
}

PaceRow _pace(
  DemoSnapshot snapshot,
  Recruiter person,
  DashboardPeriod period,
  DailyTarget? target,
) {
  final calls = [
    for (final call in snapshot.calls)
      if (call.recruiterId == person.id && period.contains(call.startedAt))
        call,
  ];
  var talk = Duration.zero;
  final interviews = <String>{};
  for (final call in calls) {
    talk += call.talkTime;
    if (call.disposition == CallDisposition.interviewScheduled) {
      interviews.add(call.candidateId);
    }
  }
  return PaceRow(
    recruiterId: person.id,
    name: person.name,
    attempts: calls.length,
    callTarget: target?.calls ?? 0,
    talkTime: talk,
    talkTarget: Duration(minutes: target?.talkMinutes ?? 0),
    interviews: interviews.length,
    interviewTarget: target?.interviews ?? 0,
  );
}

List<HistoryRow> teamHistory(DemoSnapshot snapshot, {String? recruiterId}) {
  final rows = <HistoryRow>[];
  for (final call in snapshot.calls) {
    if (recruiterId != null && call.recruiterId != recruiterId) continue;
    rows.add(
      HistoryRow(
        call: call,
        candidateName:
            snapshot.candidateById(call.candidateId)?.name ?? 'Candidate',
        recruiterName:
            snapshot.recruiterById(call.recruiterId)?.name ?? 'Recruiter',
        recordingLabel: recordingAvailable(call)
            ? 'Recording available'
            : 'No recording',
      ),
    );
  }
  rows.sort((a, b) => b.call.endedAt.compareTo(a.call.endedAt));
  return rows;
}

ControlsExport buildControlsExport(DemoSnapshot snapshot, DateTime now) {
  final overdue = overdueCallbacks(snapshot, now);
  final pace = recruiterPace(snapshot, now);
  return ControlsExport(
    title: 'Manager controls · ${formatDay(now)}',
    lines: [
      controlsExportNote,
      '${overdue.length} overdue callbacks',
      for (final row in pace)
        '${row.name}: ${row.attempts} of ${row.callTarget} calls · ${formatDuration(row.talkTime)} of ${formatDuration(row.talkTarget)} talk · ${row.interviews} of ${row.interviewTarget} interviews',
    ],
  );
}

String allocationSummary(List<AllocationMove> moves, String reason) {
  final grouped = <String, List<String>>{};
  for (final move in moves) {
    grouped.putIfAbsent(move.to.name, () => []).add(move.row.candidateName);
  }
  final parts = [
    for (final name in grouped.keys.toList()..sort())
      '$name receives ${grouped[name]!.join(', ')}',
  ];
  final trimmed = reason.trim();
  final detail = parts.join('. ');
  if (trimmed.isEmpty) return detail;
  return '$detail. Reason: $trimmed';
}
