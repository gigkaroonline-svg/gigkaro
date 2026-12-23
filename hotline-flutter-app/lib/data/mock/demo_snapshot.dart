import '../models/models.dart';

class DemoSnapshot {
  const DemoSnapshot({
    required this.recruiters,
    required this.candidates,
    required this.jobs,
    required this.calls,
    required this.callbacks,
    required this.sessions,
    required this.communications,
    required this.rules,
    required this.activities,
    required this.queues,
    this.targets = const [],
    this.managerLog = const [],
  });

  final List<Recruiter> recruiters;
  final List<Candidate> candidates;
  final List<Job> jobs;
  final List<CallRecord> calls;
  final List<Callback> callbacks;
  final List<ActivitySession> sessions;
  final List<CommunicationEvent> communications;
  final List<FollowUpRule> rules;
  final List<FollowUpActivity> activities;
  final List<CallingQueue> queues;
  final List<DailyTarget> targets;
  final List<ManagerLogEntry> managerLog;

  DemoSnapshot copyWith({
    List<Recruiter>? recruiters,
    List<Candidate>? candidates,
    List<Job>? jobs,
    List<CallRecord>? calls,
    List<Callback>? callbacks,
    List<ActivitySession>? sessions,
    List<CommunicationEvent>? communications,
    List<FollowUpRule>? rules,
    List<FollowUpActivity>? activities,
    List<CallingQueue>? queues,
    List<DailyTarget>? targets,
    List<ManagerLogEntry>? managerLog,
  }) {
    return DemoSnapshot(
      recruiters: recruiters ?? this.recruiters,
      candidates: candidates ?? this.candidates,
      jobs: jobs ?? this.jobs,
      calls: calls ?? this.calls,
      callbacks: callbacks ?? this.callbacks,
      sessions: sessions ?? this.sessions,
      communications: communications ?? this.communications,
      rules: rules ?? this.rules,
      activities: activities ?? this.activities,
      queues: queues ?? this.queues,
      targets: targets ?? this.targets,
      managerLog: managerLog ?? this.managerLog,
    );
  }

  Recruiter? recruiterById(String? id) =>
      _first(recruiters, id, (item) => item.id);

  Candidate? candidateById(String? id) =>
      _first(candidates, id, (item) => item.id);

  Job? jobById(String? id) => _first(jobs, id, (item) => item.id);

  ActivitySession? sessionFor(String recruiterId) {
    for (final session in sessions) {
      if (session.recruiterId == recruiterId) return session;
    }
    return null;
  }

  FollowUpRule? ruleFor(CallDisposition disposition, {String? jobId}) {
    FollowUpRule? anyJob;
    for (final rule in rules) {
      if (!rule.enabled || rule.trigger != disposition) continue;
      if (rule.jobId == null) {
        anyJob ??= rule;
      } else if (rule.jobId == jobId) {
        return rule;
      }
    }
    return anyJob;
  }

  QueueEntry? entryForCandidate(String candidateId) {
    for (final queue in queues) {
      for (final entry in queue.entries) {
        if (entry.candidateId == candidateId) return entry;
      }
    }
    return null;
  }

  CallingQueue? queueForCandidate(String candidateId) {
    for (final queue in queues) {
      for (final entry in queue.entries) {
        if (entry.candidateId == candidateId) return queue;
      }
    }
    return null;
  }

  Iterable<QueueEntry> entriesForRecruiter(String recruiterId) sync* {
    for (final queue in queues) {
      if (queue.recruiterId == recruiterId) yield* queue.entries;
    }
  }

  Recruiter personaFor(RecruiterRole role) {
    for (final recruiter in recruiters) {
      if (recruiter.isSignedInPersona && recruiter.role == role) {
        return recruiter;
      }
    }
    throw StateError('No demo persona for ${role.label}');
  }
}

T? _first<T>(List<T> items, String? id, String Function(T item) readId) {
  if (id == null) return null;
  for (final item in items) {
    if (readId(item) == id) return item;
  }
  return null;
}
