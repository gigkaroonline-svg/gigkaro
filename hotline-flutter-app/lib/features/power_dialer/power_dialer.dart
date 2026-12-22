import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/demo_snapshot.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/models.dart';
import '../call/call_session.dart';
import '../call/call_session_controller.dart';
import '../offline/connectivity.dart';
import '../session/demo_role_controller.dart';

const powerDialDelays = <Duration>[
  Duration(seconds: 5),
  Duration(seconds: 10),
  Duration(seconds: 15),
  Duration(seconds: 30),
];

enum PowerDialerPhase { setup, active, countdown, paused, summary }

class PowerQueueOption {
  const PowerQueueOption({
    required this.id,
    required this.name,
    required this.jobTitle,
    required this.company,
    required this.openCount,
  });

  final String id;
  final String name;
  final String jobTitle;
  final String company;
  final int openCount;
}

class PowerDialCandidate {
  const PowerDialCandidate({
    required this.candidateId,
    required this.jobId,
    required this.name,
    required this.phone,
    required this.jobTitle,
    required this.company,
    required this.city,
  });

  final String candidateId;
  final String jobId;
  final String name;
  final String phone;
  final String jobTitle;
  final String company;
  final String city;

  String get role => '$jobTitle · $company';
}

class PowerDialerSession {
  const PowerDialerSession({
    this.phase = PowerDialerPhase.setup,
    this.queueId,
    this.queueName,
    this.delay = const Duration(seconds: 10),
    this.candidates = const [],
    this.index = 0,
    this.completed = 0,
    this.connected = 0,
    this.callbacks = 0,
    this.skipped = 0,
    this.pauseAfterCurrent = false,
    this.endAfterCurrent = false,
    this.countdownLeft,
    this.loggedCallIds = const [],
  });

  final PowerDialerPhase phase;
  final String? queueId;
  final String? queueName;
  final Duration delay;
  final List<PowerDialCandidate> candidates;
  final int index;
  final int completed;
  final int connected;
  final int callbacks;
  final int skipped;
  final bool pauseAfterCurrent;
  final bool endAfterCurrent;
  final int? countdownLeft;
  final List<String> loggedCallIds;

  bool get isLive {
    return phase == PowerDialerPhase.active ||
        phase == PowerDialerPhase.countdown ||
        phase == PowerDialerPhase.paused;
  }

  PowerDialCandidate? get current {
    if (index < 0 || index >= candidates.length) return null;
    return candidates[index];
  }

  int get remaining {
    final left = candidates.length - completed;
    return left < 0 ? 0 : left;
  }

  String get positionLabel {
    if (candidates.isEmpty) return '0 of 0';
    final shown = index >= candidates.length ? candidates.length : index + 1;
    return '$shown of ${candidates.length}';
  }

  PowerDialerSession copyWith({
    PowerDialerPhase? phase,
    String? queueId,
    String? queueName,
    Duration? delay,
    List<PowerDialCandidate>? candidates,
    int? index,
    int? completed,
    int? connected,
    int? callbacks,
    int? skipped,
    bool? pauseAfterCurrent,
    bool? endAfterCurrent,
    int? countdownLeft,
    bool clearCountdown = false,
    List<String>? loggedCallIds,
  }) {
    return PowerDialerSession(
      phase: phase ?? this.phase,
      queueId: queueId ?? this.queueId,
      queueName: queueName ?? this.queueName,
      delay: delay ?? this.delay,
      candidates: candidates ?? this.candidates,
      index: index ?? this.index,
      completed: completed ?? this.completed,
      connected: connected ?? this.connected,
      callbacks: callbacks ?? this.callbacks,
      skipped: skipped ?? this.skipped,
      pauseAfterCurrent: pauseAfterCurrent ?? this.pauseAfterCurrent,
      endAfterCurrent: endAfterCurrent ?? this.endAfterCurrent,
      countdownLeft: clearCountdown
          ? null
          : (countdownLeft ?? this.countdownLeft),
      loggedCallIds: loggedCallIds ?? this.loggedCallIds,
    );
  }
}

List<PowerQueueOption> powerQueueOptions(
  DemoSnapshot snapshot,
  String recruiterId,
) {
  final options = <PowerQueueOption>[];
  for (final queue in snapshot.queues) {
    if (queue.recruiterId != recruiterId) continue;
    final job = snapshot.jobById(queue.jobId);
    if (job == null) continue;
    options.add(
      PowerQueueOption(
        id: queue.id,
        name: queue.name,
        jobTitle: job.title,
        company: job.company,
        openCount: queue.entries.where((entry) => entry.status.isOpen).length,
      ),
    );
  }
  options.sort((a, b) => a.name.compareTo(b.name));
  return options;
}

List<PowerDialCandidate> candidatesForQueue(
  DemoSnapshot snapshot,
  CallingQueue queue,
) {
  final job = snapshot.jobById(queue.jobId);
  if (job == null) return const [];
  final open =
      [
        for (final entry in queue.entries)
          if (entry.status.isOpen) entry,
      ]..sort((a, b) {
        final ranked = a.priority.compareTo(b.priority);
        if (ranked != 0) return ranked;
        final aName = snapshot.candidateById(a.candidateId)?.name ?? '';
        final bName = snapshot.candidateById(b.candidateId)?.name ?? '';
        return aName.compareTo(bName);
      });
  return [
    for (final entry in open)
      if (snapshot.candidateById(entry.candidateId) case final candidate?)
        PowerDialCandidate(
          candidateId: candidate.id,
          jobId: job.id,
          name: candidate.name,
          phone: candidate.phone,
          jobTitle: job.title,
          company: job.company,
          city: candidate.city,
        ),
  ];
}

final powerDialerProvider =
    NotifierProvider<PowerDialerController, PowerDialerSession>(
      PowerDialerController.new,
    );

class PowerDialerController extends Notifier<PowerDialerSession> {
  Timer? _tick;

  @override
  PowerDialerSession build() {
    ref.onDispose(_cancelCountdown);
    ref.listen(callSessionProvider, (previous, next) {
      _onCall(previous, next);
    });
    ref.listen(connectivityProvider, (previous, next) {
      final blocked = next.blocksNetwork;
      final wasBlocked = previous?.blocksNetwork ?? false;
      if (blocked && !wasBlocked) holdForOffline();
    });
    return const PowerDialerSession();
  }

  bool startSession({required String queueId, required Duration delay}) {
    if (state.isLive) return false;
    final call = ref.read(callSessionProvider);
    if (call.blocksNewCall) return false;
    final snapshot = ref.read(mockRepositoryProvider);
    final recruiter = ref.read(currentRecruiterProvider);
    final queue = snapshot.queues
        .where((item) => item.id == queueId)
        .firstOrNull;
    if (queue == null || queue.recruiterId != recruiter.id) return false;
    final people = candidatesForQueue(snapshot, queue);
    if (people.isEmpty) return false;
    final seconds = delay.inSeconds < 1 ? 1 : delay.inSeconds;
    state = PowerDialerSession(
      phase: PowerDialerPhase.active,
      queueId: queue.id,
      queueName: queue.name,
      delay: Duration(seconds: seconds),
      candidates: people,
    );
    return true;
  }

  /// Stops the countdown, or waits for the open call to be logged first.
  /// Returns true when the summary is already on screen.
  bool endSession() {
    if (!state.isLive) return false;
    final call = ref.read(callSessionProvider);
    if (call.blocksNewCall) {
      _cancelCountdown();
      state = state.copyWith(
        endAfterCurrent: true,
        pauseAfterCurrent: false,
        phase: PowerDialerPhase.active,
        clearCountdown: true,
      );
      return false;
    }
    _enterSummary(state);
    return true;
  }

  void pause() {
    if (!state.isLive || state.phase == PowerDialerPhase.paused) return;
    if (state.phase == PowerDialerPhase.countdown) {
      _cancelCountdown();
      state = state.copyWith(
        phase: PowerDialerPhase.paused,
        pauseAfterCurrent: false,
        clearCountdown: true,
      );
      return;
    }
    state = state.copyWith(pauseAfterCurrent: !state.pauseAfterCurrent);
  }

  void resume() {
    if (state.phase != PowerDialerPhase.paused) return;
    if (ref.read(connectivityProvider).blocksNetwork) return;
    if (state.current == null) {
      _enterSummary(state);
      return;
    }
    if (ref.read(callSessionProvider).blocksNewCall) return;
    _armCountdown();
  }

  bool skipCurrent(String reason) {
    if (!state.isLive) return false;
    if (ref.read(connectivityProvider).blocksNetwork) return false;
    final current = state.current;
    if (current == null || reason.trim().isEmpty) return false;
    if (ref.read(callSessionProvider).blocksNewCall) return false;
    final recruiter = ref.read(currentRecruiterProvider);
    final skipped = ref
        .read(mockRepositoryProvider.notifier)
        .skipCandidate(
          candidateId: current.candidateId,
          recruiterId: recruiter.id,
          reason: reason,
        );
    if (!skipped) return false;
    _cancelCountdown();
    final advanced = state.copyWith(
      completed: state.completed + 1,
      skipped: state.skipped + 1,
      index: state.index + 1,
      pauseAfterCurrent: false,
      clearCountdown: true,
    );
    if (advanced.current == null || state.endAfterCurrent) {
      _enterSummary(advanced);
      return true;
    }
    if (state.phase == PowerDialerPhase.paused) {
      state = advanced.copyWith(phase: PowerDialerPhase.paused);
      return true;
    }
    state = advanced;
    _armCountdown();
    return true;
  }

  void dismissSummary() {
    if (state.phase != PowerDialerPhase.summary) return;
    _cancelCountdown();
    state = const PowerDialerSession();
  }

  /// Clears the session and any countdown. Used when demo data is restored.
  void reset() {
    _cancelCountdown();
    state = const PowerDialerSession();
  }

  void _onCall(CallSession? previous, CallSession next) {
    if (!state.isLive) return;
    if (next.phase != CallPhase.completed) return;
    if (previous?.phase == CallPhase.completed) return;
    final callId = next.callRecordId;
    final current = state.current;
    if (callId == null || current == null) return;
    if (next.candidateId != current.candidateId) return;
    if (state.loggedCallIds.contains(callId)) return;

    final stopForEnd = state.endAfterCurrent;
    final hold =
        state.pauseAfterCurrent || state.phase == PowerDialerPhase.paused;
    final advanced = state.copyWith(
      completed: state.completed + 1,
      connected:
          state.connected + (next.outcome == CallOutcome.connected ? 1 : 0),
      callbacks:
          state.callbacks +
          (next.disposition == CallDisposition.callbackRequested ? 1 : 0),
      index: state.index + 1,
      loggedCallIds: [...state.loggedCallIds, callId],
      pauseAfterCurrent: false,
      clearCountdown: true,
    );
    if (stopForEnd || advanced.current == null) {
      _enterSummary(advanced);
      return;
    }
    if (hold) {
      _cancelCountdown();
      state = advanced.copyWith(phase: PowerDialerPhase.paused);
      return;
    }
    state = advanced;
    _armCountdown();
  }

  void holdForOffline() {
    if (!state.isLive) return;
    if (state.phase == PowerDialerPhase.countdown) {
      _cancelCountdown();
      state = state.copyWith(
        phase: PowerDialerPhase.paused,
        clearCountdown: true,
      );
      return;
    }
    if (state.phase == PowerDialerPhase.active && !state.pauseAfterCurrent) {
      state = state.copyWith(pauseAfterCurrent: true);
    }
  }

  void _armCountdown() {
    _cancelCountdown();
    state = state.copyWith(
      phase: PowerDialerPhase.active,
      clearCountdown: true,
    );
  }

  void _enterSummary(PowerDialerSession source) {
    _cancelCountdown();
    state = source.copyWith(
      phase: PowerDialerPhase.summary,
      pauseAfterCurrent: false,
      endAfterCurrent: false,
      clearCountdown: true,
    );
  }

  void _cancelCountdown() {
    _tick?.cancel();
    _tick = null;
  }
}
