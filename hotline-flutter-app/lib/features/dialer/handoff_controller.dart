import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/mock_repository.dart';
import '../../data/models/call_record.dart';
import '../session/demo_role_controller.dart';
import '../call/call_session.dart';
import '../call/call_session_controller.dart';
import 'pending_call.dart';
import 'pending_call_store.dart';
import 'phone_dialer.dart';

enum HandoffOpen { opened, invalidNumber, unavailable, failed, duplicate }

class HandoffState {
  const HandoffState({
    this.pending,
    this.openReview = false,
    this.launchedThisProcess = false,
    this.presentedFor,
    this.nextCandidate,
    this.launchCount = 0,
  });

  final PendingCallContext? pending;
  final bool openReview;
  final bool launchedThisProcess;
  final String? presentedFor;
  final NextCandidatePrompt? nextCandidate;

  /// Dialer opens. These are not confirmed call attempts.
  final int launchCount;

  bool get blocksAnother => pending != null;

  HandoffState copyWith({
    PendingCallContext? pending,
    bool clearPending = false,
    bool? openReview,
    bool? launchedThisProcess,
    String? presentedFor,
    bool clearPresented = false,
    NextCandidatePrompt? nextCandidate,
    bool clearNext = false,
    int? launchCount,
  }) {
    return HandoffState(
      pending: clearPending ? null : (pending ?? this.pending),
      openReview: openReview ?? this.openReview,
      launchedThisProcess: launchedThisProcess ?? this.launchedThisProcess,
      presentedFor: clearPresented ? null : (presentedFor ?? this.presentedFor),
      nextCandidate: clearNext ? null : (nextCandidate ?? this.nextCandidate),
      launchCount: launchCount ?? this.launchCount,
    );
  }
}

final handoffProvider = NotifierProvider<HandoffController, HandoffState>(
  HandoffController.new,
);

class HandoffController extends Notifier<HandoffState> {
  var _opening = false;
  var _restored = false;
  var _callEnded = false;
  DateTime? _offHookAt;
  DateTime? _idleAt;

  @override
  HandoffState build() {
    dialerChannel.setMethodCallHandler((call) async {
      if (call.method == 'callEnded') {
        final args = call.arguments;
        DateTime? offHook;
        DateTime? idle;
        if (args is Map) {
          offHook = _epochMillis(args['offHookAt']);
          idle = _epochMillis(args['idleAt']);
        }
        noteCallEnded(offHookAt: offHook, idleAt: idle);
      }
    });
    ref.onDispose(() {
      dialerChannel.setMethodCallHandler(null);
    });
    return const HandoffState();
  }

  Future<void> restore() async {
    if (_restored || !ref.mounted) return;
    _restored = true;
    final saved = await ref.read(pendingCallStoreProvider).read();
    if (!ref.mounted || saved == null || state.pending != null) return;
    state = state.copyWith(pending: saved, launchedThisProcess: false);
  }

  Future<HandoffOpen> open({
    required String candidateId,
    required String jobId,
    required CallSource source,
    int? queuePosition,
    String? rawPhone,
    String? candidateName,
    String? jobTitle,
    String? company,
  }) async {
    _callEnded = false;
    if (_opening || state.pending != null) return HandoffOpen.duplicate;
    if (ref.read(callSessionProvider).blocksNewCall) {
      return HandoffOpen.duplicate;
    }
    final snapshot = ref.read(mockRepositoryProvider);
    final candidate = snapshot.candidateById(candidateId);
    final job = snapshot.jobById(jobId);
    final phoneRaw = rawPhone ?? candidate?.phone ?? '';
    final tel = telUriFor(phoneRaw);
    if (tel == null) return HandoffOpen.invalidNumber;

    _opening = true;
    final recruiter = ref.read(currentRecruiterProvider);
    final pending = PendingCallContext(
      id: 'handoff_${DateTime.now().microsecondsSinceEpoch}',
      candidateId: candidateId,
      candidateName: candidateName ?? candidate?.name ?? 'Unknown number',
      phone: tel.replaceFirst('tel:', ''),
      jobId: jobId,
      jobTitle: jobTitle ?? job?.title ?? 'No job',
      company: company ?? job?.company ?? '',
      recruiterId: recruiter.id,
      source: source,
      queuePosition: queuePosition,
      openedAt: DateTime.now(),
    );
    await ref.read(pendingCallStoreProvider).write(pending);
    state = state.copyWith(
      pending: pending,
      clearNext: true,
      clearPresented: true,
      openReview: false,
      launchedThisProcess: true,
    );
    final launch = await ref.read(phoneDialerProvider).open(tel);
    _opening = false;
    if (!ref.mounted) return HandoffOpen.failed;
    if (launch != DialerLaunch.opened) {
      await ref.read(pendingCallStoreProvider).write(null);
      if (!ref.mounted) return HandoffOpen.failed;
      state = state.copyWith(clearPending: true, launchedThisProcess: false);
      return launch == DialerLaunch.unavailable
          ? HandoffOpen.unavailable
          : HandoffOpen.failed;
    }
    state = state.copyWith(launchCount: state.launchCount + 1);
    return HandoffOpen.opened;
  }

  /// The phone app reported that the placed call has ended.
  /// [offHookAt] and [idleAt] are the line-off-hook and hang-up instants.
  void noteCallEnded({DateTime? offHookAt, DateTime? idleAt}) {
    if (offHookAt != null) _offHookAt = offHookAt;
    if (idleAt != null) _idleAt = idleAt;
    _callEnded = true;
    final pending = state.pending;
    if (pending == null || !state.launchedThisProcess) return;
    if (pending.status == PendingReviewStatus.updateLater) return;
    final session = ref.read(callSessionProvider);
    if (session.recruiterReported &&
        session.phase == CallPhase.dispositionRequired &&
        session.callRecordId == pending.id) {
      _callEnded = false;
      final connectedAt = _offHookAt;
      final endedAt = _idleAt;
      if (connectedAt == null && endedAt == null) return;
      _offHookAt = null;
      _idleAt = null;
      ref.read(callSessionProvider.notifier).beginReportedReview(
        candidateId: pending.candidateId,
        jobId: pending.jobId,
        outcome: session.outcome ?? CallOutcome.connected,
        recordId: pending.id,
        dialedNumber: pending.phone,
        openedAt: pending.openedAt,
        connectedAt: connectedAt,
        endedAt: endedAt,
        note: session.note ?? pending.draftNotes,
      );
      return;
    }
    _callEnded = false;
    final connectedAt = _offHookAt;
    final endedAt = _idleAt;
    _offHookAt = null;
    _idleAt = null;
    _presentDisposition(pending, connectedAt: connectedAt, endedAt: endedAt);
  }

  void _presentDisposition(
    PendingCallContext pending, {
    DateTime? connectedAt,
    DateTime? endedAt,
  }) {
    final reviewing = pending.copyWith(status: PendingReviewStatus.reviewing);
    ref.read(callSessionProvider.notifier).beginReportedReview(
      candidateId: reviewing.candidateId,
      jobId: reviewing.jobId,
      outcome: CallOutcome.connected,
      recordId: reviewing.id,
      dialedNumber: reviewing.phone,
      openedAt: reviewing.openedAt,
      connectedAt: connectedAt,
      endedAt: endedAt,
      note: reviewing.draftNotes,
    );
    state = state.copyWith(
      pending: reviewing,
      openReview: true,
      presentedFor: reviewing.id,
    );
    final saved = reviewing;
    Future<void>(() async {
      if (!ref.mounted) return;
      await ref.read(pendingCallStoreProvider).write(saved);
    });
  }

  /// Called when Hotline returns to the foreground. Hang-up and a manual
  /// return both open the call-status form. The line-result picker is not shown.
  void onAppResumed() {
    if (_callEnded) {
      noteCallEnded();
      return;
    }
    final pending = state.pending;
    if (pending == null || !state.launchedThisProcess) return;
    if (pending.status == PendingReviewStatus.updateLater) return;
    if (state.presentedFor == pending.id) return;
    final session = ref.read(callSessionProvider);
    if (session.recruiterReported &&
        session.phase == CallPhase.dispositionRequired &&
        session.callRecordId == pending.id) {
      return;
    }
    _presentDisposition(pending);
  }

  /// Opens the status form for the pending handoff so a save can be recorded.
  void openStatusForm() {
    final pending = state.pending;
    if (pending == null) return;
    _presentDisposition(
      pending,
      connectedAt: _offHookAt,
      endedAt: _idleAt,
    );
  }

  void markReviewOpened() {
    if (!state.openReview) return;
    state = state.copyWith(openReview: false);
  }

  Future<void> setDraftNotes(String notes) async {
    final pending = state.pending;
    if (pending == null) return;
    final next = pending.copyWith(draftNotes: notes);
    await ref.read(pendingCallStoreProvider).write(next);
    if (!ref.mounted) return;
    state = state.copyWith(pending: next);
  }

  Future<void> choose(ReportedLine line) async {
    final pending = state.pending;
    if (pending == null) return;
    if (line == ReportedLine.notPlaced) {
      await didNotPlace();
      return;
    }
    if (line == ReportedLine.stillOnCall) {
      await updateLater();
      return;
    }
    final outcome = line.outcome;
    if (outcome == null) return;
    final reviewing = pending.copyWith(status: PendingReviewStatus.reviewing);
    await ref.read(pendingCallStoreProvider).write(reviewing);
    if (!ref.mounted) return;
    state = state.copyWith(pending: reviewing, openReview: false);
    ref
        .read(callSessionProvider.notifier)
        .beginReportedReview(
          candidateId: reviewing.candidateId,
          jobId: reviewing.jobId,
          outcome: outcome,
          recordId: reviewing.id,
          dialedNumber: reviewing.phone,
          openedAt: reviewing.openedAt,
          note: reviewing.draftNotes,
        );
  }

  Future<void> updateLater() async {
    final pending = state.pending;
    if (pending == null) return;
    final next = pending.copyWith(status: PendingReviewStatus.updateLater);
    await ref.read(pendingCallStoreProvider).write(next);
    if (!ref.mounted) return;
    state = state.copyWith(
      pending: next,
      openReview: false,
      launchedThisProcess: false,
    );
  }

  Future<void> didNotPlace() async {
    await ref.read(pendingCallStoreProvider).write(null);
    if (!ref.mounted) return;
    state = state.copyWith(
      clearPending: true,
      openReview: false,
      launchedThisProcess: false,
      clearPresented: true,
    );
  }

  Future<void> completeSaved() async {
    await ref.read(pendingCallStoreProvider).write(null);
    if (!ref.mounted) return;
    state = state.copyWith(
      clearPending: true,
      openReview: false,
      launchedThisProcess: false,
      clearPresented: true,
    );
  }

  void showNext(NextCandidatePrompt prompt) {
    state = state.copyWith(nextCandidate: prompt);
  }

  void clearNext() {
    if (state.nextCandidate == null) return;
    state = state.copyWith(clearNext: true);
  }
}

DateTime? _epochMillis(Object? raw) {
  final millis = switch (raw) {
    int value => value,
    num value => value.toInt(),
    _ => null,
  };
  if (millis == null || millis <= 0) return null;
  return DateTime.fromMillisecondsSinceEpoch(millis);
}
