import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/mock_repository.dart';
import '../../data/models/models.dart';
import '../auth/portal_auth.dart';
import '../dialer/company_caller_id.dart';
import '../dialer/hotline_call_controller.dart';
import '../queue/hotline_queue_api.dart';
import '../queue/hotline_queue_controller.dart';
import '../queue/queue_dial_list.dart';
import '../callbacks/hotline_callback_controller.dart';
import '../offline/connectivity.dart';
import '../offline/pending_changes.dart';
import '../session/demo_role_controller.dart';
import 'call_session.dart';
import 'disposition_draft.dart';

final callSessionProvider =
    NotifierProvider<CallSessionController, CallSession>(
      CallSessionController.new,
    );

class CallSessionController extends Notifier<CallSession> {
  Timer? _phaseTimer;
  String? portalError;

  @override
  CallSession build() {
    ref.onDispose(() => _phaseTimer?.cancel());
    ref.listen(connectivityProvider, (previous, next) {
      final blocked = next.blocksNetwork;
      final wasBlocked = previous?.blocksNetwork ?? false;
      if (blocked && !wasBlocked) markConnectionLost();
      if (!blocked && wasBlocked) clearConnectionLost();
    });
    return const CallSession();
  }

  bool start({
    required String candidateId,
    required String jobId,
    String? dialedNumber,
    CallDirection direction = CallDirection.outbound,
  }) {
    if (state.blocksNewCall) return false;
    if (ref.read(connectivityProvider).blocksNetwork) return false;
    _phaseTimer?.cancel();
    final recruiter = ref.read(currentRecruiterProvider);
    final recordId = 'call_${DateTime.now().microsecondsSinceEpoch}';
    final incoming = direction == CallDirection.inbound;
    state = CallSession(
      phase: incoming ? CallPhase.ringing : CallPhase.dialing,
      direction: direction,
      candidateId: candidateId,
      jobId: jobId,
      recruiterId: recruiter.id,
      callerIdId: ref.read(selectedCallerIdProvider),
      dialedNumber: dialedNumber,
      startedAt: DateTime.now(),
      callRecordId: recordId,
    );
    ref
        .read(mockRepositoryProvider.notifier)
        .markCallStarted(candidateId: candidateId, recruiterId: recruiter.id);
    if (!incoming) {
      _phaseTimer = Timer(CallSimulationTiming.dialing, () {
        if (!ref.mounted || state.phase != CallPhase.dialing) return;
        state = state.copyWith(phase: CallPhase.ringing);
      });
    }
    return true;
  }

  /// Demo control. Works during dialing or ringing, including before the
  /// automatic move to ringing.
  bool applyDemoLine(CallOutcome outcome) {
    if (state.connectionLost) return false;
    final phase = state.phase;
    if (phase != CallPhase.dialing && phase != CallPhase.ringing) return false;
    if (outcome == CallOutcome.cancelled) return false;
    _phaseTimer?.cancel();
    if (outcome == CallOutcome.connected) {
      state = state.copyWith(
        phase: CallPhase.connected,
        connectedAt: DateTime.now(),
        onHold: false,
      );
      return true;
    }
    state = state.copyWith(
      phase: CallPhase.ended,
      outcome: outcome,
      endedAt: DateTime.now(),
      onHold: false,
    );
    _scheduleDisposition();
    _prepareDraft();
    return true;
  }

  bool markConnected() {
    if (state.connectionLost) return false;
    if (state.phase != CallPhase.ringing) return false;
    _phaseTimer?.cancel();
    state = state.copyWith(
      phase: CallPhase.connected,
      connectedAt: DateTime.now(),
      onHold: false,
    );
    return true;
  }

  bool setMuted(bool value) => _setLine(muted: value);

  bool setSpeaker(bool value) => _setLine(speakerOn: value);

  bool setHeld(bool value) => _setLine(onHold: value);

  void updateNote(String value) {
    if (!state.phase.isVisible) return;
    state = state.copyWith(note: value);
  }

  bool transferTo(String recruiterId) {
    if (state.phase != CallPhase.connected) return false;
    if (recruiterId == state.recruiterId) return false;
    state = state.copyWith(transferRecruiterId: recruiterId);
    return true;
  }

  Future<bool> declineIncoming() async {
    if (state.direction != CallDirection.inbound ||
        state.phase != CallPhase.ringing) {
      return false;
    }
    if (!cancel()) return false;
    return submitDisposition();
  }

  bool markBusy() => _finishEarly(CallOutcome.busy, fromRingingOnly: true);

  bool markNoAnswer() =>
      _finishEarly(CallOutcome.noAnswer, fromRingingOnly: true);

  bool markFailed() {
    final phase = state.phase;
    if (phase != CallPhase.dialing && phase != CallPhase.ringing) return false;
    return _finishEarly(CallOutcome.failed, fromRingingOnly: false);
  }

  bool cancel() {
    final phase = state.phase;
    if (phase != CallPhase.dialing && phase != CallPhase.ringing) return false;
    return _finishEarly(CallOutcome.cancelled, fromRingingOnly: false);
  }

  bool endConnected() {
    final lost = state.connectionLost;
    final canEnd =
        state.phase == CallPhase.connected ||
        (lost &&
            (state.phase == CallPhase.dialing ||
                state.phase == CallPhase.ringing));
    if (!canEnd) return false;
    _phaseTimer?.cancel();
    state = state.copyWith(
      phase: CallPhase.ended,
      outcome: lost ? CallOutcome.failed : CallOutcome.connected,
      endedAt: DateTime.now(),
      connectionLost: false,
    );
    _scheduleDisposition();
    _prepareDraft();
    return true;
  }

  Future<bool> submitDisposition({
    CallDisposition? disposition,
    String? note,
    Duration? followUpAfter,
    DateTime? followUpAt,
    DateTime? scheduledAt,
    String? scheduleMode,
    String? schedulePlace,
    String? dispositionReason,
    String? expectedSalary,
    String? preferredLocation,
    String? candidateName,
    String? company,
    String? source,
  }) async {
    portalError = null;
    final phase = state.phase;
    if (phase != CallPhase.ended && phase != CallPhase.dispositionRequired) {
      return false;
    }
    final outcome = state.outcome;
    final candidateId = state.candidateId;
    final jobId = state.jobId;
    final recruiterId = state.recruiterId;
    final startedAt = state.startedAt;
    if (outcome == null ||
        candidateId == null ||
        jobId == null ||
        recruiterId == null ||
        startedAt == null) {
      return false;
    }
    if (outcome != CallOutcome.cancelled && disposition == null) return false;

    _phaseTimer?.cancel();
    final endedAt = state.endedAt ?? DateTime.now();
    final record = CallRecord(
      id: state.callRecordId ?? 'call_${endedAt.microsecondsSinceEpoch}',
      recruiterId: recruiterId,
      candidateId: candidateId,
      jobId: jobId,
      startedAt: startedAt,
      connectedAt: state.connectedAt,
      endedAt: endedAt,
      outcome: outcome,
      disposition: disposition,
      note: _blankToNull(note),
      dialedNumber: state.dialedNumber,
      scheduledAt: scheduledAt,
      scheduleMode: _blankToNull(scheduleMode),
      schedulePlace: _blankToNull(schedulePlace),
      dispositionReason: _blankToNull(dispositionReason),
      expectedSalary: _blankToNull(expectedSalary),
      preferredLocation: _blankToNull(preferredLocation),
      incoming: state.direction == CallDirection.inbound,
      recruiterReported: state.recruiterReported,
    );
    ref
        .read(mockRepositoryProvider.notifier)
        .recordCall(
          record: record,
          followUpAfter: followUpAfter,
          followUpAt: followUpAt,
        );
    portalError = await _writePortalQueue(
      record: record,
      nextAttemptAt: followUpAt ?? scheduledAt,
      candidateName: candidateName,
      company: company,
      source: source,
    );
    if (!ref.mounted) return portalError == null;
    if (portalError != null) return false;
    if (disposition != null) {
      final name =
          ref.read(mockRepositoryProvider).candidateById(candidateId)?.name ??
          'Unknown number';
      ref
          .read(pendingChangesProvider.notifier)
          .record(
            candidateId: candidateId,
            candidateName: name,
            type: PendingChangeType.callDisposition,
            detail: record.note == null
                ? disposition.label
                : '${disposition.label} · ${record.note}',
          );
    }
    state = state.copyWith(
      phase: CallPhase.completed,
      disposition: disposition,
      note: record.note,
      endedAt: endedAt,
    );
    _phaseTimer = Timer(CallSimulationTiming.completedVisible, () {
      if (!ref.mounted || state.phase != CallPhase.completed) return;
      state = const CallSession();
    });
    return true;
  }

  /// Drops the saved-call pause so the next queued call can start immediately.
  void releaseToIdle() {
    if (state.phase != CallPhase.completed) return;
    _phaseTimer?.cancel();
    state = const CallSession();
  }

  /// Pauses a live simulated line. Does not record a successful connection.
  void markConnectionLost() {
    final phase = state.phase;
    final live =
        phase == CallPhase.dialing ||
        phase == CallPhase.ringing ||
        phase == CallPhase.connected;
    if (!live || state.connectionLost) return;
    _phaseTimer?.cancel();
    state = state.copyWith(connectionLost: true);
  }

  void clearConnectionLost() {
    if (!state.connectionLost) return;
    state = state.copyWith(connectionLost: false);
  }

  Future<String?> _writePortalQueue({
    required CallRecord record,
    DateTime? nextAttemptAt,
    String? candidateName,
    String? company,
    String? source,
  }) async {
    final account = ref.read(portalAccountProvider);
    if (account == null) return null;
    if (state.revising &&
        record.disposition != null &&
        RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(record.id)) {
      return _reviseSavedCall(record, company: company, source: source);
    }
    final queue = ref.read(hotlineQueueProvider.notifier);
    final candidateId = record.candidateId;
    if (!queue.canWrite(candidateId)) {
      final error = await _logRecentCall(
        record,
        candidateName: candidateName,
        company: company,
        source: source,
      );
      if (!ref.mounted) return error;
      if (error == null) {
        await ref.read(hotlineCallsProvider.notifier).reload();
      }
      return _scheduleDirectCallback(
        record,
        loggedError: error,
        nextAttemptAt: nextAttemptAt,
        candidateName: candidateName,
        company: company,
        source: source,
      );
    }
    ref.read(queueDialListProvider.notifier).markDone(candidateId);
    if (record.disposition == null) {
      await queue.release(candidateId);
      return null;
    }
    final error = await queue.saveOutcome(
      id: candidateId,
      disposition: record.disposition!.name,
      note: record.note,
      nextAttemptAt: record.disposition!.needsSchedule ? nextAttemptAt : null,
      clientCallId: record.id,
      startedAt: record.startedAt,
      endedAt: record.endedAt,
      connectedAt: record.connectedAt,
      lineOutcome: record.outcome.name,
      dialedNumber: record.dialedNumber,
      incoming: record.incoming,
      revise: state.revising,
      callId: state.revising ? record.id : null,
    );
    if (!ref.mounted) return error;
    if (error == 'Queue item not found.') {
      queue.clearError();
      final logged = await _logRecentCall(
        record,
        candidateName: candidateName,
        company: company,
        source: source,
      );
      if (!ref.mounted) return logged;
      if (logged == null) {
        await ref.read(hotlineCallsProvider.notifier).reload();
      }
      return _scheduleDirectCallback(
        record,
        loggedError: logged,
        nextAttemptAt: nextAttemptAt,
        candidateName: candidateName,
        company: company,
        source: source,
      );
    }
    await ref.read(hotlineCallbacksProvider.notifier).reload();
    await ref.read(hotlineCallsProvider.notifier).reload();
    return error;
  }

  Future<String?> _scheduleDirectCallback(
    CallRecord record, {
    required String? loggedError,
    DateTime? nextAttemptAt,
    String? candidateName,
    String? company,
    String? source,
  }) async {
    if (record.disposition != CallDisposition.callbackRequested) return loggedError;
    if (loggedError != null) return loggedError;
    final account = ref.read(portalAccountProvider);
    if (account == null) return null;
    final snapshot = ref.read(mockRepositoryProvider);
    final candidate = snapshot.candidateById(record.candidateId);
    final phone = (record.dialedNumber ?? candidate?.phone)?.trim() ?? '';
    if (phone.isEmpty) {
      return 'This call has no phone number, so it was not added to Callbacks.';
    }
    if (nextAttemptAt == null) return 'Choose a time for the callback.';
    final typed = candidateName?.trim() ?? '';
    final known = candidate?.name.trim() ?? '';
    final name = typed.isNotEmpty
        ? typed
        : (known.isEmpty || known == 'Unknown number' ? '' : known);
    try {
      await ref.read(hotlineQueueApiProvider).createCallbackByPhone(
        token: account.accessToken,
        phone: phone,
        dueAt: nextAttemptAt,
        name: name,
        company: company ?? '',
        source: source ?? '',
      );
      if (!ref.mounted) return null;
      await ref.read(hotlineCallbacksProvider.notifier).reload();
      await ref.read(hotlineQueueProvider.notifier).reload();
      return null;
    } on HotlineQueueException catch (error) {
      return error.message;
    } catch (_) {
      return 'The callback could not be saved.';
    }
  }

  Future<String?> _reviseSavedCall(
    CallRecord record, {
    String? company,
    String? source,
  }) async {
    final account = ref.read(portalAccountProvider);
    final disposition = record.disposition;
    if (account == null || disposition == null) return null;
    try {
      await ref.read(hotlineQueueApiProvider).reviseCall(
        token: account.accessToken,
        id: record.id,
        disposition: disposition.name,
        note: record.note,
        nextAttemptAt: disposition.needsSchedule ? record.scheduledAt : null,
        company: company,
        source: source,
      );
      if (!ref.mounted) return null;
      await ref.read(hotlineCallsProvider.notifier).reload();
      return null;
    } on HotlineQueueException catch (error) {
      return error.message;
    } catch (_) {
      return 'The call status could not be saved on the server.';
    }
  }

  Future<String?> _logRecentCall(
    CallRecord record, {
    String? candidateName,
    String? company,
    String? source,
  }) async {
    final account = ref.read(portalAccountProvider);
    if (account == null) return null;
    final snapshot = ref.read(mockRepositoryProvider);
    final candidate = snapshot.candidateById(record.candidateId);
    final job = snapshot.jobById(record.jobId);
    final typed = candidateName?.trim() ?? '';
    final name = typed.isNotEmpty
        ? typed
        : (candidate?.name ?? 'Unknown number');
    final typedCompany = company?.trim() ?? '';
    final knownCompany = (job?.company ?? '').trim();
    final savedCompany = typedCompany.isNotEmpty ? typedCompany : knownCompany;
    final savedSource = source?.trim() ?? '';
    final phone = record.dialedNumber ?? candidate?.phone;
    if (phone == null || phone.trim().isEmpty) {
      return 'This call has no phone number, so it was not added to Recents.';
    }
    try {
      await ref.read(hotlineQueueApiProvider).logCall(
        token: account.accessToken,
        draft: PortalRecentCallDraft(
          clientCallId: record.id,
          candidateName: name,
          phone: phone,
          startedAt: record.startedAt,
          endedAt: record.endedAt,
          connectedAt: record.connectedAt,
          jobTitle: job?.title,
          company: savedCompany.isEmpty ? null : savedCompany,
          source: savedSource.isEmpty ? null : savedSource,
          lineOutcome: record.outcome.name,
          disposition: record.disposition?.name,
          note: record.note,
          dialedNumber: record.dialedNumber ?? phone,
          incoming: record.incoming,
        ),
      );
      return null;
    } on HotlineQueueException catch (error) {
      return error.message;
    } catch (_) {
      return 'The call could not be added to Recents.';
    }
  }

  /// Opens the disposition step for a recruiter-reported phone-dialer handoff.
  /// [connectedAt] and [endedAt] are the off-hook and hang-up times when the
  /// phone reported them. Talk time is the gap between those two.
  bool beginReportedReview({
    required String candidateId,
    required String jobId,
    required CallOutcome outcome,
    required String recordId,
    required String dialedNumber,
    required DateTime openedAt,
    DateTime? connectedAt,
    DateTime? endedAt,
    String? note,
    bool revising = false,
  }) {
    final live =
        state.phase == CallPhase.dialing ||
        state.phase == CallPhase.ringing ||
        state.phase == CallPhase.connected;
    if (live && state.callRecordId != recordId) return false;
    if (state.recruiterReported &&
        state.phase == CallPhase.dispositionRequired &&
        state.callRecordId == recordId) {
      final ended = endedAt ?? state.endedAt ?? DateTime.now();
      final connected = connectedAt != null && !connectedAt.isAfter(ended)
          ? connectedAt
          : state.connectedAt;
      if (connected == state.connectedAt && ended == state.endedAt) return true;
      state = state.copyWith(connectedAt: connected, endedAt: ended);
      return true;
    }
    _phaseTimer?.cancel();
    final recruiter = ref.read(currentRecruiterProvider);
    final ended = endedAt ?? DateTime.now();
    final connected = connectedAt != null && !connectedAt.isAfter(ended)
        ? connectedAt
        : null;
    state = CallSession(
      phase: CallPhase.dispositionRequired,
      candidateId: candidateId,
      jobId: jobId,
      recruiterId: recruiter.id,
      dialedNumber: dialedNumber,
      startedAt: openedAt,
      connectedAt: connected,
      endedAt: ended,
      outcome: outcome,
      note: note,
      callRecordId: recordId,
      recruiterReported: true,
      revising: revising,
    );
    _prepareDraft();
    return true;
  }

  /// Clears the simulated call and any pending phase timer.
  void reset() {
    _phaseTimer?.cancel();
    _phaseTimer = null;
    state = const CallSession();
  }

  bool _setLine({bool? muted, bool? speakerOn, bool? onHold}) {
    if (state.phase != CallPhase.connected) return false;
    state = state.copyWith(muted: muted, speakerOn: speakerOn, onHold: onHold);
    return true;
  }

  bool _finishEarly(CallOutcome outcome, {required bool fromRingingOnly}) {
    final phase = state.phase;
    if (fromRingingOnly && phase != CallPhase.ringing) return false;
    if (!fromRingingOnly &&
        phase != CallPhase.dialing &&
        phase != CallPhase.ringing) {
      return false;
    }
    _phaseTimer?.cancel();
    state = state.copyWith(
      phase: CallPhase.ended,
      outcome: outcome,
      endedAt: DateTime.now(),
    );
    _scheduleDisposition();
    _prepareDraft();
    return true;
  }

  void _prepareDraft() {
    final id = state.callRecordId;
    if (id == null) return;
    ref
        .read(dispositionDraftProvider.notifier)
        .bind(id, seedNote: state.note ?? '');
  }

  void _scheduleDisposition() {
    _phaseTimer = Timer(CallSimulationTiming.endedPause, () {
      if (!ref.mounted || state.phase != CallPhase.ended) return;
      state = state.copyWith(phase: CallPhase.dispositionRequired);
    });
  }
}

String? _blankToNull(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}
