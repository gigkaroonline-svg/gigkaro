import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../models/models.dart';
import 'demo_snapshot.dart';
import 'mock_seed.dart';

final mockRepositoryProvider = NotifierProvider<MockRepository, DemoSnapshot>(
  MockRepository.new,
);

/// In-memory workspace shared by every screen.
class MockRepository extends Notifier<DemoSnapshot> {
  @override
  DemoSnapshot build() => DemoSeed.build();

  /// Restores the sample workspace. Preferences and the open call stay with
  /// their own controllers.
  void resetDemo() {
    state = DemoSeed.build();
  }

  void setPresence({required String recruiterId, required Presence presence}) {
    final now = DateTime.now();
    state = state.copyWith(
      sessions: [
        for (final session in state.sessions)
          if (session.recruiterId == recruiterId)
            session.copyWith(presence: presence, lastActiveAt: now)
          else
            session,
      ],
    );
  }

  void markCallStarted({
    required String candidateId,
    required String recruiterId,
  }) {
    final now = DateTime.now();
    state = state.copyWith(
      queues: _mapEntry(state.queues, candidateId, (entry) {
        if (entry.status == QueueEntryStatus.completed ||
            entry.status == QueueEntryStatus.skipped) {
          return entry;
        }
        return entry.copyWith(status: QueueEntryStatus.inProgress);
      }),
      sessions: [
        for (final session in state.sessions)
          if (session.recruiterId == recruiterId)
            session.copyWith(presence: Presence.onCall, lastActiveAt: now)
          else
            session,
      ],
    );
  }

  void recordCall({
    required CallRecord record,
    Duration? followUpAfter,
    DateTime? followUpAt,
  }) {
    if (state.calls.any((call) => call.id == record.id)) return;
    final now = DateTime.now();
    final candidate = state.candidateById(record.candidateId);
    final name = candidate?.name ?? 'Candidate';
    final countsAsAttempt = record.outcome != CallOutcome.cancelled;
    final entry = state.entryForCandidate(record.candidateId);
    final nextAttempts = (entry?.attemptCount ?? 0) + (countsAsAttempt ? 1 : 0);
    final rule = record.disposition == null
        ? null
        : state.ruleFor(record.disposition!, jobId: record.jobId);
    final delay = followUpAfter;
    final due = followUpAt ?? (delay == null ? null : now.add(delay));
    final explicitCallback =
        record.disposition == CallDisposition.callbackRequested &&
        followUpAt != null;
    final scheduleFollowUp =
        due != null &&
        record.disposition != null &&
        (explicitCallback ||
            (record.disposition!.suggestsFollowUp &&
                (rule == null || nextAttempts < rule.maxAttempts)));

    final callbacks = [
      for (final callback in state.callbacks) _settleCallback(callback, record),
    ];
    if (due != null && scheduleFollowUp) {
      callbacks.add(
        Callback(
          id: 'cb_${record.id}',
          recruiterId: record.recruiterId,
          candidateId: record.candidateId,
          jobId: record.jobId,
          dueAt: due,
          reason: explicitCallback
              ? 'Call Back'
              : (rule?.instruction ?? 'Follow up on this call.'),
          status: CallbackStatus.open,
          note: record.note,
        ),
      );
    }

    final timeline = <CommunicationEvent>[
      CommunicationEvent(
        id: 'evt_${record.id}',
        recruiterId: record.recruiterId,
        candidateId: record.candidateId,
        channel: CommunicationChannel.call,
        summary: _callSummary(record, name),
        occurredAt: record.endedAt,
      ),
      if (_interviewSummary(record) case final interview?)
        CommunicationEvent(
          id: 'evt_interview_${record.id}',
          recruiterId: record.recruiterId,
          candidateId: record.candidateId,
          channel: CommunicationChannel.interview,
          summary: interview,
          occurredAt: record.scheduledAt ?? record.endedAt,
        ),
    ];

    final planned = _planActivities(
      state: state,
      record: record,
      rule: rule,
      nextAttempts: nextAttempts,
      countsAsAttempt: countsAsAttempt,
    );

    state = state.copyWith(
      calls: [...state.calls, record],
      callbacks: callbacks,
      communications: [...state.communications, ...timeline],
      activities: [...state.activities, ...planned],
      queues: _mapEntry(state.queues, record.candidateId, (current) {
        if (!countsAsAttempt) {
          if (current.status != QueueEntryStatus.inProgress) return current;
          final revert = current.nextAttemptAt == null
              ? QueueEntryStatus.waiting
              : QueueEntryStatus.callbackScheduled;
          return current.copyWith(status: revert);
        }
        final terminal = record.disposition?.closesQueue ?? false;
        final status = terminal
            ? QueueEntryStatus.completed
            : scheduleFollowUp
            ? QueueEntryStatus.callbackScheduled
            : QueueEntryStatus.waiting;
        final moved = record.disposition == null
            ? null
            : QueueCategory.forDisposition(record.disposition!);
        return current.copyWith(
          attemptCount: nextAttempts,
          status: status,
          category: moved,
          nextAttemptAt: scheduleFollowUp ? due : null,
          clearNextAttempt: !scheduleFollowUp,
        );
      }),
      sessions: [
        for (final session in state.sessions)
          if (session.recruiterId == record.recruiterId)
            session.copyWith(presence: Presence.online, lastActiveAt: now)
          else
            session,
      ],
    );
  }

  /// Removes someone from the live list without placing a call.
  bool skipCandidate({
    required String candidateId,
    required String recruiterId,
    required String reason,
  }) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) return false;
    final entry = state.entryForCandidate(candidateId);
    if (entry == null || !entry.status.isOpen) return false;
    final candidate = state.candidateById(candidateId);
    final name = candidate?.name ?? 'Candidate';
    final now = DateTime.now();
    state = state.copyWith(
      queues: _mapEntry(state.queues, candidateId, (current) {
        if (!current.status.isOpen) return current;
        return current.copyWith(
          status: QueueEntryStatus.skipped,
          skipReason: trimmed,
        );
      }),
      communications: [
        ...state.communications,
        CommunicationEvent(
          id: 'evt_skip_${candidateId}_${now.microsecondsSinceEpoch}',
          recruiterId: recruiterId,
          candidateId: candidateId,
          channel: CommunicationChannel.note,
          summary: 'Skipped $name · $trimmed',
          occurredAt: now,
        ),
      ],
    );
    return true;
  }

  bool addCandidateNote({
    required String candidateId,
    required String recruiterId,
    required String text,
    DateTime? now,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    if (state.candidateById(candidateId) == null) return false;
    final clock = now ?? DateTime.now();
    state = state.copyWith(
      communications: [
        ...state.communications,
        CommunicationEvent(
          id: 'evt_note_${clock.microsecondsSinceEpoch}',
          recruiterId: recruiterId,
          candidateId: candidateId,
          channel: CommunicationChannel.note,
          summary: trimmed,
          occurredAt: clock,
        ),
      ],
    );
    return true;
  }

  bool applyAllocation({
    required String actorId,
    required List<({String entryId, String toRecruiterId})> moves,
    required String reason,
    required String summary,
    DateTime? now,
  }) {
    if (moves.isEmpty || summary.trim().isEmpty) return false;
    final clock = now ?? DateTime.now();
    var queues = [...state.queues];
    final ownerBySlot = <String, String>{};
    var applied = 0;
    var reassigned = false;
    for (final move in moves) {
      final source = _queueWithEntry(queues, move.entryId);
      if (source == null || source.recruiterId == move.toRecruiterId) continue;
      if (source.recruiterId != null) reassigned = true;
      QueueEntry? entry;
      for (final item in source.entries) {
        if (item.id == move.entryId) entry = item;
      }
      if (entry == null) continue;
      final placed = entry;
      final alreadyThere = queues.any(
        (queue) =>
            queue.recruiterId == move.toRecruiterId &&
            queue.jobId == source.jobId &&
            queue.entries.any((item) => item.candidateId == placed.candidateId),
      );
      if (alreadyThere) continue;
      queues = [
        for (final queue in queues)
          if (queue.id == source.id)
            queue.copyWith(
              entries: [
                for (final item in queue.entries)
                  if (item.id != placed.id) item,
              ],
            )
          else
            queue,
      ];
      final destIndex = queues.indexWhere(
        (queue) =>
            queue.recruiterId == move.toRecruiterId &&
            queue.jobId == source.jobId,
      );
      if (destIndex >= 0) {
        final dest = queues[destIndex];
        queues[destIndex] = dest.copyWith(entries: [...dest.entries, placed]);
      } else {
        final job = state.jobById(source.jobId);
        final person = state.recruiterById(move.toRecruiterId);
        var id = 'queue_${move.toRecruiterId}_${source.jobId}';
        if (queues.any((queue) => queue.id == id)) {
          id = '${id}_${clock.microsecondsSinceEpoch}';
        }
        queues.add(
          CallingQueue(
            id: id,
            name:
                '${person?.name ?? 'Recruiter'} · ${job?.title ?? 'Assigned list'}',
            recruiterId: move.toRecruiterId,
            jobId: source.jobId,
            entries: [placed],
          ),
        );
      }
      ownerBySlot['${placed.candidateId}|${source.jobId}'] = move.toRecruiterId;
      applied++;
    }
    if (applied == 0) return false;
    if (reassigned && reason.trim().isEmpty) return false;

    state = state.copyWith(
      queues: queues,
      callbacks: [
        for (final callback in state.callbacks)
          _withOwner(callback, ownerBySlot),
      ],
      activities: [
        for (final activity in state.activities)
          _withActivityOwner(activity, ownerBySlot),
      ],
      managerLog: [
        ManagerLogEntry(
          id: 'mgr_${clock.microsecondsSinceEpoch}',
          actorId: actorId,
          summary: summary.trim(),
          at: clock,
        ),
        ...state.managerLog,
      ],
    );
    return true;
  }

  bool saveDailyTargets({
    required String actorId,
    required List<DailyTarget> targets,
    DateTime? now,
  }) {
    if (targets.isEmpty) return false;
    for (final target in targets) {
      if (target.calls < 0 || target.talkMinutes < 0 || target.interviews < 0) {
        return false;
      }
    }
    final previous = {
      for (final target in state.targets) target.recruiterId: target,
    };
    final changes = <String>[];
    for (final target in targets) {
      final before = previous[target.recruiterId];
      if (before != null && before.sameAs(target)) continue;
      final name = state.recruiterById(target.recruiterId)?.name ?? 'Recruiter';
      changes.add(
        '$name: ${target.calls} calls, ${target.talkMinutes}m talk, ${target.interviews} interviews',
      );
    }
    if (changes.isEmpty) return false;
    final clock = now ?? DateTime.now();
    state = state.copyWith(
      targets: targets,
      managerLog: [
        ManagerLogEntry(
          id: 'mgr_target_${clock.microsecondsSinceEpoch}',
          actorId: actorId,
          summary: 'Daily targets updated. ${changes.join('. ')}',
          at: clock,
        ),
        ...state.managerLog,
      ],
    );
    return true;
  }

  void saveRule(FollowUpRule rule) {
    final trimmed = rule.copyWith(name: rule.name.trim());
    final exists = state.rules.any((item) => item.id == trimmed.id);
    state = state.copyWith(
      rules: [
        for (final item in state.rules)
          if (item.id == trimmed.id) trimmed else item,
        if (!exists) trimmed,
      ],
    );
  }

  /// Runs one pending step locally. Messages stay previews.
  bool simulateActivity(String id, {DateTime? now}) {
    final clock = now ?? DateTime.now();
    final current = _activity(id);
    if (current == null || current.status != FollowUpActivityStatus.pending) {
      return false;
    }
    final rule = _rule(current.ruleId);
    final window = rule?.window ?? const CallingWindow();
    if (!window.contains(clock)) {
      state = state.copyWith(
        activities: _replaceActivity(
          current.copyWith(
            status: FollowUpActivityStatus.failedPreview,
            failureReason:
                'Outside the calling window. Nothing was sent or dialed.',
          ),
        ),
      );
      return true;
    }

    final candidate = state.candidateById(current.candidateId);
    final name = candidate?.name ?? 'Candidate';
    final callbacks = [...state.callbacks];
    final communications = [...state.communications];
    var queues = state.queues;
    final detail = switch (current.action) {
      FollowUpAction.scheduleCall =>
        'Simulated a follow-up call for $name. Nothing was dialed.',
      FollowUpAction.createCallback =>
        'Simulated a callback for $name. It is only on the local list.',
      FollowUpAction.whatsAppJd =>
        current.detail.contains('not sent')
            ? current.detail
            : 'Preview only. This message was not sent.\n\n${current.detail}',
      FollowUpAction.interviewReminder =>
        'Interview reminder preview for $name. Not sent to the candidate.',
    };

    if (current.action == FollowUpAction.createCallback) {
      callbacks.add(
        Callback(
          id: 'cb_${current.id}',
          recruiterId: current.recruiterId,
          candidateId: current.candidateId,
          jobId: current.jobId,
          dueAt: current.dueAt,
          reason: rule?.name ?? 'Follow-up callback',
          status: CallbackStatus.open,
          note: 'Created from a simulated follow-up step.',
        ),
      );
    }
    if (current.action == FollowUpAction.scheduleCall) {
      queues = _mapEntry(queues, current.candidateId, (entry) {
        if (!entry.status.isOpen) return entry;
        return entry.copyWith(
          status: QueueEntryStatus.callbackScheduled,
          nextAttemptAt: current.dueAt,
        );
      });
    }
    communications.add(
      CommunicationEvent(
        id: 'evt_${current.id}',
        recruiterId: current.recruiterId,
        candidateId: current.candidateId,
        channel: switch (current.action) {
          FollowUpAction.whatsAppJd => CommunicationChannel.whatsApp,
          FollowUpAction.interviewReminder => CommunicationChannel.interview,
          _ => CommunicationChannel.note,
        },
        summary: detail,
        occurredAt: clock,
      ),
    );

    state = state.copyWith(
      activities: _replaceActivity(
        current.copyWith(
          status: FollowUpActivityStatus.simulated,
          detail: detail,
          clearFailure: true,
        ),
      ),
      callbacks: callbacks,
      communications: communications,
      queues: queues,
    );
    return true;
  }

  bool createCallback({
    required String recruiterId,
    required String candidateId,
    required String jobId,
    required DateTime dueAt,
    required String reason,
    required DateTime now,
  }) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty || !dueAt.isAfter(now)) return false;
    if (state.candidateById(candidateId) == null ||
        state.jobById(jobId) == null) {
      return false;
    }
    final callback = Callback(
      id: 'cb_new_${now.microsecondsSinceEpoch}',
      recruiterId: recruiterId,
      candidateId: candidateId,
      jobId: jobId,
      dueAt: dueAt,
      reason: trimmed,
      status: CallbackStatus.open,
    );
    final callbacks = [...state.callbacks, callback];
    state = state.copyWith(
      callbacks: callbacks,
      queues: _syncOpenCallback(callbacks, state.queues, candidateId),
    );
    return true;
  }

  bool rescheduleCallback({
    required String callbackId,
    required DateTime dueAt,
    required String reason,
    required String actorId,
    required DateTime now,
  }) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty || !dueAt.isAfter(now)) return false;
    final current = _callback(callbackId);
    if (current == null || current.status != CallbackStatus.open) return false;
    final next = current.copyWith(
      dueAt: dueAt,
      overdueIndicatorCleared: false,
      history: [
        ...current.history,
        CallbackRevision(
          at: now,
          previousDueAt: current.dueAt,
          dueAt: dueAt,
          reason: trimmed,
          actorId: actorId,
        ),
      ],
    );
    final callbacks = [
      for (final callback in state.callbacks)
        if (callback.id == callbackId) next else callback,
    ];
    state = state.copyWith(
      callbacks: callbacks,
      queues: _syncOpenCallback(callbacks, state.queues, current.candidateId),
    );
    return true;
  }

  bool cancelCallback(String callbackId) {
    final current = _callback(callbackId);
    if (current == null || current.status != CallbackStatus.open) return false;
    final callbacks = [
      for (final callback in state.callbacks)
        if (callback.id == callbackId)
          callback.copyWith(status: CallbackStatus.cancelled)
        else
          callback,
    ];
    state = state.copyWith(
      callbacks: callbacks,
      queues: _syncOpenCallback(callbacks, state.queues, current.candidateId),
    );
    return true;
  }

  int clearOverdueIndicators(Iterable<String> ids, DateTime now) {
    final wanted = ids.toSet();
    var cleared = 0;
    final callbacks = [
      for (final callback in state.callbacks)
        if (wanted.contains(callback.id) &&
            callback.status == CallbackStatus.open &&
            callback.dueAt.isBefore(now) &&
            !callback.overdueIndicatorCleared)
          callback.copyWith(overdueIndicatorCleared: true)
        else
          callback,
    ];
    for (var index = 0; index < callbacks.length; index++) {
      if (!identical(callbacks[index], state.callbacks[index])) cleared++;
    }
    if (cleared == 0) return 0;
    state = state.copyWith(callbacks: callbacks);
    return cleared;
  }

  Callback? _callback(String id) {
    for (final callback in state.callbacks) {
      if (callback.id == id) return callback;
    }
    return null;
  }

  bool cancelActivity(String id) {
    final current = _activity(id);
    if (current == null || current.status != FollowUpActivityStatus.pending) {
      return false;
    }
    state = state.copyWith(
      activities: _replaceActivity(
        current.copyWith(status: FollowUpActivityStatus.cancelled),
      ),
    );
    return true;
  }

  FollowUpActivity? _activity(String id) {
    for (final item in state.activities) {
      if (item.id == id) return item;
    }
    return null;
  }

  FollowUpRule? _rule(String id) {
    for (final item in state.rules) {
      if (item.id == id) return item;
    }
    return null;
  }

  List<FollowUpActivity> _replaceActivity(FollowUpActivity next) {
    return [
      for (final item in state.activities)
        if (item.id == next.id) next else item,
    ];
  }
}

CallingQueue? _queueWithEntry(List<CallingQueue> queues, String entryId) {
  for (final queue in queues) {
    for (final entry in queue.entries) {
      if (entry.id == entryId) return queue;
    }
  }
  return null;
}

Callback _withOwner(Callback callback, Map<String, String> owners) {
  if (callback.status != CallbackStatus.open) return callback;
  final owner = owners['${callback.candidateId}|${callback.jobId}'];
  if (owner == null) return callback;
  return callback.copyWith(recruiterId: owner);
}

FollowUpActivity _withActivityOwner(
  FollowUpActivity activity,
  Map<String, String> owners,
) {
  if (activity.status != FollowUpActivityStatus.pending) return activity;
  final owner = owners['${activity.candidateId}|${activity.jobId}'];
  if (owner == null) return activity;
  return activity.copyWith(recruiterId: owner);
}

Callback _settleCallback(Callback callback, CallRecord record) {
  if (callback.status != CallbackStatus.open) return callback;
  if (callback.candidateId != record.candidateId) return callback;
  if (callback.jobId != record.jobId) return callback;
  return callback.copyWith(
    status: CallbackStatus.completed,
    resultCallId: record.id,
  );
}

List<CallingQueue> _syncOpenCallback(
  List<Callback> callbacks,
  List<CallingQueue> queues,
  String candidateId,
) {
  final open = [
    for (final callback in callbacks)
      if (callback.candidateId == candidateId &&
          callback.status == CallbackStatus.open)
        callback,
  ]..sort((a, b) => a.dueAt.compareTo(b.dueAt));
  return _mapEntry(queues, candidateId, (entry) {
    if (entry.status == QueueEntryStatus.inProgress ||
        entry.status == QueueEntryStatus.completed ||
        entry.status == QueueEntryStatus.skipped) {
      return entry;
    }
    if (open.isEmpty) {
      if (entry.status != QueueEntryStatus.callbackScheduled) return entry;
      return entry.copyWith(
        status: QueueEntryStatus.waiting,
        clearNextAttempt: true,
      );
    }
    return entry.copyWith(
      status: QueueEntryStatus.callbackScheduled,
      nextAttemptAt: open.first.dueAt,
    );
  });
}

List<CallingQueue> _mapEntry(
  List<CallingQueue> queues,
  String candidateId,
  QueueEntry Function(QueueEntry entry) update,
) {
  return [
    for (final queue in queues)
      queue.copyWith(
        entries: [
          for (final entry in queue.entries)
            if (entry.candidateId == candidateId) update(entry) else entry,
        ],
      ),
  ];
}

String _callSummary(CallRecord record, String name) {
  final base = switch (record.outcome) {
    CallOutcome.connected => 'Spoke with $name',
    CallOutcome.busy => '$name was busy',
    CallOutcome.noAnswer => 'No answer from $name',
    CallOutcome.failed => 'Call to $name failed',
    CallOutcome.unreachable => 'Could not reach $name',
    CallOutcome.cancelled => 'Cancelled the call to $name',
  };
  final reported = record.recruiterReported ? 'Recruiter reported' : null;
  final disposition = record.disposition;
  final detail = [
    ?reported,
    if (disposition != null) disposition.label,
    if (record.dispositionReason != null) record.dispositionReason,
    if (record.expectedSalary != null) 'Expected ${record.expectedSalary}',
    if (record.preferredLocation != null) 'Prefers ${record.preferredLocation}',
  ];
  if (detail.isEmpty) return base;
  return '$base · ${detail.join(' · ')}';
}

String? _interviewSummary(CallRecord record) {
  final disposition = record.disposition;
  if (disposition != CallDisposition.interviewScheduled &&
      disposition != CallDisposition.interviewCompleted) {
    return null;
  }
  if (disposition == CallDisposition.interviewCompleted) {
    return 'Interview completed';
  }
  final when = record.scheduledAt;
  final parts = [
    'Interview scheduled',
    if (when != null) formatSchedule(when),
    if (record.scheduleMode != null) record.scheduleMode,
    if (record.schedulePlace != null) record.schedulePlace,
  ];
  return parts.join(' · ');
}

List<FollowUpActivity> _planActivities({
  required DemoSnapshot state,
  required CallRecord record,
  required FollowUpRule? rule,
  required int nextAttempts,
  required bool countsAsAttempt,
}) {
  if (!countsAsAttempt || rule == null || !rule.enabled) return const [];
  if (record.disposition == null || nextAttempts >= rule.maxAttempts) {
    return const [];
  }
  final candidate = state.candidateById(record.candidateId);
  final recruiter = state.recruiterById(record.recruiterId);
  final job = state.jobById(record.jobId);
  var cursor = record.endedAt;
  final planned = <FollowUpActivity>[];
  for (final step in rule.steps) {
    final raw = cursor.add(step.delay);
    final dueAt = rule.window.place(raw);
    planned.add(
      FollowUpActivity(
        id: 'fua_${record.id}_${step.id}',
        ruleId: rule.id,
        stepId: step.id,
        recruiterId: record.recruiterId,
        candidateId: record.candidateId,
        jobId: record.jobId,
        action: step.action,
        dueAt: dueAt,
        status: FollowUpActivityStatus.pending,
        detail: _activityDetail(
          action: step.action,
          candidateName: candidate?.name ?? 'Candidate',
          recruiterName: recruiter?.name ?? 'Recruiter',
          job: job,
        ),
      ),
    );
    cursor = dueAt;
  }
  return planned;
}

String _activityDetail({
  required FollowUpAction action,
  required String candidateName,
  required String recruiterName,
  required Job? job,
}) {
  return switch (action) {
    FollowUpAction.scheduleCall =>
      'Another call will be offered in the queue when this step is simulated. Nothing is dialed automatically.',
    FollowUpAction.createCallback =>
      'A callback is added to the local list only when this step is simulated.',
    FollowUpAction.interviewReminder =>
      'Interview reminder preview for $candidateName. Not sent to the candidate.',
    FollowUpAction.whatsAppJd => whatsAppJdPreview(
      candidateName: candidateName,
      recruiterName: recruiterName,
      jobTitle: job?.title,
      company: job?.company,
      city: job?.city,
      salary: job?.salaryBand,
    ),
  };
}
