import '../../core/format/formatters.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/models/models.dart';

enum CallbackTab {
  today('Today'),
  upcoming('Upcoming'),
  overdue('Overdue'),
  completed('Completed');

  const CallbackTab(this.label);

  final String label;
}

class CallbackCardModel {
  const CallbackCardModel({
    required this.callback,
    required this.candidateName,
    required this.jobTitle,
    required this.company,
    required this.recruiterName,
    required this.scheduleLabel,
    required this.previousOutcome,
    required this.tab,
    required this.showOverdueIndicator,
    required this.historyLines,
    this.phone = '',
    this.portal = false,
  });

  final Callback callback;
  final String candidateName;
  final String jobTitle;
  final String company;
  final String recruiterName;
  final String scheduleLabel;
  final String previousOutcome;
  final CallbackTab tab;
  final bool showOverdueIndicator;
  final List<String> historyLines;
  final String phone;
  final bool portal;

  String get id => callback.id;
  String get role => '$jobTitle · $company';
  bool get isOpen => callback.status == CallbackStatus.open;
}

class CallbackDayGroup {
  const CallbackDayGroup({required this.day, required this.cards});

  final DateTime day;
  final List<CallbackCardModel> cards;

  String get title => '${formatDay(day)} · ${formatTimezone(day)}';
}

class CallbackReminder {
  const CallbackReminder({required this.callbackId, required this.message});

  final String callbackId;
  final String message;
}

class CallbackCreateTarget {
  const CallbackCreateTarget({
    required this.candidateId,
    required this.jobId,
    required this.recruiterId,
    required this.label,
  });

  final String candidateId;
  final String jobId;
  final String recruiterId;
  final String label;

  String get value => '$candidateId|$jobId|$recruiterId';
}

class CallbackBoard {
  const CallbackBoard({
    required this.cards,
    required this.days,
    required this.reminders,
    required this.counts,
    required this.recruiters,
    required this.jobs,
    required this.zoneLabel,
  });

  final List<CallbackCardModel> cards;
  final List<CallbackDayGroup> days;
  final List<CallbackReminder> reminders;
  final Map<CallbackTab, int> counts;
  final List<Recruiter> recruiters;
  final List<Job> jobs;
  final String zoneLabel;
}

Set<String> callbackScopeIds({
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

CallbackTab callbackTab(Callback callback, DateTime now) {
  if (callback.status != CallbackStatus.open) return CallbackTab.completed;
  if (callback.dueAt.isBefore(now)) return CallbackTab.overdue;
  if (isSameDay(callback.dueAt, now)) return CallbackTab.today;
  return CallbackTab.upcoming;
}

CallbackBoard buildCallbackBoard({
  required DemoSnapshot snapshot,
  required Recruiter recruiter,
  required RecruiterRole role,
  required DateTime now,
  required CallbackTab tab,
  required String? recruiterId,
  required String? jobId,
}) {
  final scope = callbackScopeIds(
    snapshot: snapshot,
    recruiter: recruiter,
    role: role,
  );
  final scoped = [
    for (final callback in snapshot.callbacks)
      if (scope.contains(callback.recruiterId)) callback,
  ];
  final recruiters = [
    for (final person in snapshot.recruiters)
      if (scoped.any((callback) => callback.recruiterId == person.id)) person,
  ]..sort((a, b) => a.name.compareTo(b.name));
  final jobs = [
    for (final job in snapshot.jobs)
      if (scoped.any((callback) => callback.jobId == job.id)) job,
  ]..sort((a, b) => a.title.compareTo(b.title));

  final filtered = [
    for (final callback in scoped)
      if (recruiterId == null || callback.recruiterId == recruiterId)
        if (jobId == null || callback.jobId == jobId) callback,
  ];
  final counts = {for (final item in CallbackTab.values) item: 0};
  final cards = <CallbackCardModel>[];
  for (final callback in filtered) {
    final itemTab = callbackTab(callback, now);
    counts[itemTab] = (counts[itemTab] ?? 0) + 1;
    if (itemTab != tab) continue;
    final card = _card(snapshot, callback, now, itemTab);
    if (card != null) cards.add(card);
  }
  cards.sort((a, b) {
    final ranked = a.callback.dueAt.compareTo(b.callback.dueAt);
    if (tab == CallbackTab.completed) return -ranked;
    return ranked;
  });

  final reminders = [
    for (final callback in filtered)
      if (callback.status == CallbackStatus.open &&
          callback.dueAt.isBefore(now) &&
          !callback.overdueIndicatorCleared)
        if (snapshot.candidateById(callback.candidateId) case final candidate?)
          CallbackReminder(
            callbackId: callback.id,
            message:
                'Demo reminder · ${candidate.name} · ${formatDue(callback.dueAt, now)} · ${formatTimezone(callback.dueAt)}',
          ),
  ];

  return CallbackBoard(
    cards: cards,
    days: _days(cards),
    reminders: reminders,
    counts: counts,
    recruiters: recruiters,
    jobs: jobs,
    zoneLabel: formatTimezone(now),
  );
}

List<CallbackCreateTarget> callbackCreateTargets({
  required DemoSnapshot snapshot,
  required Set<String> scope,
}) {
  final targets = <CallbackCreateTarget>[];
  for (final queue in snapshot.queues) {
    final ownerId = queue.recruiterId;
    if (ownerId == null || !scope.contains(ownerId)) continue;
    final owner = snapshot.recruiterById(ownerId);
    final job = snapshot.jobById(queue.jobId);
    if (owner == null || job == null) continue;
    for (final entry in queue.entries) {
      if (!entry.status.isOpen) continue;
      final candidate = snapshot.candidateById(entry.candidateId);
      if (candidate == null) continue;
      targets.add(
        CallbackCreateTarget(
          candidateId: candidate.id,
          jobId: job.id,
          recruiterId: owner.id,
          label: '${candidate.name} · ${job.title} · ${owner.name}',
        ),
      );
    }
  }
  targets.sort((a, b) => a.label.compareTo(b.label));
  return targets;
}

String? previousCallOutcome(DemoSnapshot snapshot, Callback callback) {
  CallRecord? match;
  if (callback.resultCallId != null) {
    for (final call in snapshot.calls) {
      if (call.id == callback.resultCallId) {
        match = call;
        break;
      }
    }
  }
  match ??= _latestCall(snapshot, callback);
  if (match == null) return null;
  final disposition = match.disposition;
  if (disposition == null) return match.outcome.label;
  return '${match.outcome.label} · ${disposition.label}';
}

CallbackCardModel? _card(
  DemoSnapshot snapshot,
  Callback callback,
  DateTime now,
  CallbackTab tab,
) {
  final candidate = snapshot.candidateById(callback.candidateId);
  final job = snapshot.jobById(callback.jobId);
  final owner = snapshot.recruiterById(callback.recruiterId);
  if (candidate == null || job == null || owner == null) return null;
  final overdue = callback.dueAt.isBefore(now);
  return CallbackCardModel(
    callback: callback,
    candidateName: candidate.name,
    jobTitle: job.title,
    company: job.company,
    recruiterName: owner.name,
    scheduleLabel: formatScheduleInZone(callback.dueAt),
    previousOutcome: previousCallOutcome(snapshot, callback) ?? 'No calls yet',
    tab: tab,
    showOverdueIndicator:
        callback.status == CallbackStatus.open &&
        overdue &&
        !callback.overdueIndicatorCleared,
    historyLines: [
      for (final revision in callback.history)
        'Rescheduled from ${formatScheduleInZone(revision.previousDueAt)} · ${revision.reason}',
    ],
    phone: candidate.phone,
  );
}

List<CallbackDayGroup> _days(List<CallbackCardModel> cards) {
  final groups = <CallbackDayGroup>[];
  for (final card in cards) {
    final day = startOfDay(card.callback.dueAt);
    if (groups.isEmpty || !isSameDay(groups.last.day, day)) {
      groups.add(CallbackDayGroup(day: day, cards: [card]));
    } else {
      groups.last.cards.add(card);
    }
  }
  return groups;
}

CallRecord? _latestCall(DemoSnapshot snapshot, Callback callback) {
  CallRecord? latest;
  for (final call in snapshot.calls) {
    if (call.candidateId != callback.candidateId) continue;
    if (call.jobId != callback.jobId) continue;
    if (latest == null || call.endedAt.isAfter(latest.endedAt)) latest = call;
  }
  return latest;
}

/// A callback stored on a hotline queue item.
class PortalCallback {
  const PortalCallback({
    required this.id,
    required this.assigneeId,
    required this.assigneeName,
    required this.candidateName,
    required this.phone,
    required this.jobTitle,
    required this.company,
    required this.dueAt,
    required this.reason,
    required this.status,
    required this.previousOutcome,
    required this.indicatorCleared,
    required this.history,
  });

  final String id;
  final String assigneeId;
  final String assigneeName;
  final String candidateName;
  final String phone;
  final String jobTitle;
  final String company;
  final DateTime dueAt;
  final String reason;
  final CallbackStatus status;
  final String previousOutcome;
  final bool indicatorCleared;
  final List<CallbackRevision> history;
}

CallbackBoard presentHotlineCallbackBoard({
  required List<PortalCallback> items,
  required DateTime now,
  required CallbackTab tab,
  required String? recruiterId,
  required String? jobId,
}) {
  final filtered = [
    for (final item in items)
      if (recruiterId == null || item.assigneeId == recruiterId)
        if (jobId == null || item.jobTitle == jobId) item,
  ];
  final recruiters = <Recruiter>[];
  final jobs = <Job>[];
  final seenPeople = <String>{};
  final seenJobs = <String>{};
  for (final item in filtered) {
    if (seenPeople.add(item.assigneeId)) {
      recruiters.add(
        Recruiter(
          id: item.assigneeId,
          name: item.assigneeName,
          email: '',
          city: '',
          title: '',
          role: RecruiterRole.recruiter,
          orgLevel: OrgLevel.hr,
          teamName: '',
          isSignedInPersona: false,
        ),
      );
    }
    if (item.jobTitle.isNotEmpty && seenJobs.add(item.jobTitle)) {
      jobs.add(
        Job(
          id: item.jobTitle,
          title: item.jobTitle,
          company: item.company,
          city: '',
          employmentType: '',
          openings: 0,
          shift: '',
          experienceLabel: '',
          salaryBand: '',
        ),
      );
    }
  }
  recruiters.sort((a, b) => a.name.compareTo(b.name));
  jobs.sort((a, b) => a.title.compareTo(b.title));

  final counts = {for (final item in CallbackTab.values) item: 0};
  final cards = <CallbackCardModel>[];
  final reminders = <CallbackReminder>[];
  for (final item in filtered) {
    final callback = Callback(
      id: item.id,
      recruiterId: item.assigneeId,
      candidateId: item.id,
      jobId: item.jobTitle,
      dueAt: item.dueAt,
      reason: item.reason,
      status: item.status,
      history: item.history,
      overdueIndicatorCleared: item.indicatorCleared,
    );
    final itemTab = callbackTab(callback, now);
    counts[itemTab] = (counts[itemTab] ?? 0) + 1;
    final overdue = item.dueAt.isBefore(now);
    final showOverdue =
        item.status == CallbackStatus.open &&
        overdue &&
        !item.indicatorCleared;
    if (showOverdue) {
      reminders.add(
        CallbackReminder(
          callbackId: item.id,
          message:
              '${item.candidateName} · ${formatDue(item.dueAt, now)} · ${formatTimezone(item.dueAt)}',
        ),
      );
    }
    if (itemTab != tab) continue;
    cards.add(
      CallbackCardModel(
        callback: callback,
        candidateName: item.candidateName,
        jobTitle: item.jobTitle,
        company: item.company,
        recruiterName: item.assigneeName,
        scheduleLabel: formatScheduleInZone(item.dueAt),
        previousOutcome: item.previousOutcome,
        tab: itemTab,
        showOverdueIndicator: showOverdue,
        historyLines: [
          for (final revision in item.history)
            'Rescheduled from ${formatScheduleInZone(revision.previousDueAt)} · ${revision.reason}',
        ],
        phone: item.phone,
        portal: true,
      ),
    );
  }
  cards.sort((a, b) {
    final ranked = a.callback.dueAt.compareTo(b.callback.dueAt);
    if (tab == CallbackTab.completed) return -ranked;
    return ranked;
  });
  return CallbackBoard(
    cards: cards,
    days: _days(cards),
    reminders: reminders,
    counts: counts,
    recruiters: recruiters,
    jobs: jobs,
    zoneLabel: formatTimezone(now),
  );
}
