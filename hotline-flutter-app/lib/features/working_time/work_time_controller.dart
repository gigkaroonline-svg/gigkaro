import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/portal_auth.dart';
import '../call/call_session.dart';
import '../call/call_session_controller.dart';
import '../dialer/handoff_controller.dart';
import '../session/demo_role_controller.dart';
import 'hotline_work_api.dart';
import 'work_time.dart';

const _leftForegroundKey = 'work_left_foreground_at_v1';

final workForegroundStoreProvider = Provider<WorkForegroundStore>(
  (ref) => WorkForegroundStore(),
);

class WorkForegroundStore {
  DateTime? _memory;
  var _memoryOnly = false;

  Future<SharedPreferences?> _prefs() async {
    if (_memoryOnly) return null;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      _memoryOnly = true;
      return null;
    }
  }

  Future<DateTime?> read() async {
    final prefs = await _prefs();
    final raw = prefs?.getString(_leftForegroundKey);
    if (raw == null) return _memory;
    return DateTime.tryParse(raw) ?? _memory;
  }

  Future<void> write(DateTime? at) async {
    _memory = at;
    final prefs = await _prefs();
    if (prefs == null) return;
    if (at == null) {
      await prefs.remove(_leftForegroundKey);
      return;
    }
    await prefs.setString(_leftForegroundKey, at.toUtc().toIso8601String());
  }
}

final workTimeProvider = NotifierProvider<WorkTimeController, WorkTimeState>(
  WorkTimeController.new,
);

class WorkTimeController extends Notifier<WorkTimeState> {
  var _ticket = 0;
  var _foreground = true;
  var _ensuring = false;
  Timer? _dayBoundary;

  @override
  WorkTimeState build() {
    final generation = ++_ticket;
    ref.listen(callSessionProvider, (previous, next) {
      if (previous?.phase == next.phase &&
          previous?.callRecordId == next.callRecordId &&
          previous?.startedAt == next.startedAt &&
          previous?.connectedAt == next.connectedAt &&
          previous?.endedAt == next.endedAt) {
        return;
      }
      _applyCall(next);
    });
    final account = ref.watch(portalAccountProvider);
    if (!Platform.environment.containsKey('FLUTTER_TEST')) {
      final beat = Timer.periodic(const Duration(seconds: 45), (_) {
        unawaited(this.beat());
      });
      _scheduleDayBoundary();
      ref.onDispose(() {
        beat.cancel();
        _dayBoundary?.cancel();
      });
    }
    if (account == null) {
      Future<void>.microtask(() async {
        if (generation != _ticket) return;
        await _beginTodayIfNeeded();
      });
      return initialWorkTime();
    }
    final token = account.accessToken;
    Future<void>.microtask(() async {
      await _applyStoredClose();
      if (generation != _ticket) return;
      await _refresh(token, generation);
      if (generation != _ticket) return;
      await _beginTodayIfNeeded();
    });
    return const WorkTimeState(loading: true);
  }

  /// Opens today's shift while the app is in use, and closes a shift left open
  /// from a previous calendar day.
  Future<void> _beginTodayIfNeeded() async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    if (_ensuring || !_foreground) return;
    _ensuring = true;
    try {
      await _endPreviousDay();
      if (!_foreground || state.isClockedIn(_recruiterId())) return;
      await startWork();
    } finally {
      _ensuring = false;
    }
  }

  Future<void> _endPreviousDay() async {
    final recruiterId = _recruiterId();
    final shift = state.openShiftFor(recruiterId);
    final now = DateTime.now();
    if (shift == null || !shiftBelongsToPreviousDay(shift, now)) return;
    final boundary = calendarDayStart(now);
    if (!_live) {
      _commit(closeShiftAt(state, recruiterId, boundary));
      return;
    }
    await _remote(
      (token) => ref
          .read(hotlineWorkApiProvider)
          .pause(token: token, at: boundary),
    );
  }

  void _scheduleDayBoundary() {
    _dayBoundary?.cancel();
    final now = DateTime.now();
    final next = calendarDayStart(now).add(const Duration(days: 1));
    _dayBoundary = Timer(next.difference(now), () {
      unawaited(_rollDay());
    });
  }

  /// Ends the shift at midnight and starts the next day if the app is open.
  Future<void> _rollDay() async {
    final recruiterId = _recruiterId();
    final boundary = calendarDayStart(DateTime.now());
    final shift = state.openShiftFor(recruiterId);
    if (shift != null && shift.startedAt.isBefore(boundary)) {
      if (!_live) {
        _commit(closeShiftAt(state, recruiterId, boundary));
      } else {
        await _remote(
          (token) => ref
              .read(hotlineWorkApiProvider)
              .pause(token: token, at: boundary),
        );
      }
    }
    if (_foreground) await startWork();
    if (!Platform.environment.containsKey('FLUTTER_TEST')) {
      _scheduleDayBoundary();
    }
  }

  /// Tells the server the open shift is still in the foreground.
  Future<void> beat() async {
    if (!_foreground || !_live) return;
    final activity = state.openShiftFor(_recruiterId())?.openSegment?.activity;
    if (activity == null) return;
    final account = ref.read(portalAccountProvider);
    if (account == null) return;
    try {
      final next = await ref.read(hotlineWorkApiProvider).beat(
        token: account.accessToken,
        activity: activity.name,
      );
      if (next != null) state = next;
    } catch (_) {}
  }

  /// Stops the open shift when the recruiter leaves the app.
  ///
  /// A live phone call keeps the shift open until they return or the app is
  /// opened again later. Hours spent with the app closed are not work time.
  Future<void> leaveForeground() async {
    _foreground = false;
    final at = DateTime.now();
    await ref.read(workForegroundStoreProvider).write(at);
    if (_onLiveCall()) return;
    await _closeAt(at);
  }

  /// Applies a close that was saved when the app last left the foreground.
  Future<void> returnedToForeground() async {
    _foreground = true;
    if (_onLiveCall()) {
      await ref.read(workForegroundStoreProvider).write(null);
      await _beginTodayIfNeeded();
      return;
    }
    await _applyStoredClose();
    await _beginTodayIfNeeded();
  }

  bool _onLiveCall() {
    final phase = ref.read(callSessionProvider).phase;
    if (phase == CallPhase.dialing ||
        phase == CallPhase.ringing ||
        phase == CallPhase.connected) {
      return true;
    }
    final handoff = ref.read(handoffProvider);
    return handoff.pending != null && handoff.launchedThisProcess;
  }

  Future<void> _applyStoredClose() async {
    final at = await ref.read(workForegroundStoreProvider).read();
    if (at == null) return;
    await _closeAt(at);
  }

  Future<void> _closeAt(DateTime at) async {
    final recruiterId = _recruiterId();
    _commit(closeShiftAt(state, recruiterId, at));
    if (!_live) {
      await ref.read(workForegroundStoreProvider).write(null);
      return;
    }
    final closed = await _remote(
      (token) => ref.read(hotlineWorkApiProvider).pause(token: token, at: at),
    );
    if (closed) {
      await ref.read(workForegroundStoreProvider).write(null);
    }
  }

  Future<bool> startWork() {
    if (!_live) {
      return Future.value(
        _commit(startShift(state, _recruiterId(), DateTime.now())),
      );
    }
    return _remote((token) => ref.read(hotlineWorkApiProvider).start(token: token));
  }

  Future<bool> endWork() {
    if (!_live) {
      return Future.value(
        _commit(endShift(state, _recruiterId(), DateTime.now())),
      );
    }
    return _remote((token) => ref.read(hotlineWorkApiProvider).end(token: token));
  }

  Future<bool> startBreak(String reason) {
    if (!_live) {
      return Future.value(
        _commit(beginBreak(state, _recruiterId(), DateTime.now(), reason)),
      );
    }
    return _remote(
      (token) => ref
          .read(hotlineWorkApiProvider)
          .startBreak(token: token, reason: reason),
    );
  }

  /// Ends a break. If the server already closed that break, opens a fresh
  /// shift so Go online does not stay stuck on the offline popup.
  Future<bool> resumeWork() async {
    if (!_live) {
      final resumed = _commit(
        resumeFromBreak(state, _recruiterId(), DateTime.now()),
      );
      if (resumed) return true;
      return startWork();
    }
    final resumed = await _remote(
      (token) => ref.read(hotlineWorkApiProvider).resume(token: token),
    );
    if (resumed) return true;
    return startWork();
  }

  Future<bool> markIdle() => _mark(WorkActivity.idle);

  Future<bool> markReview() => _mark(WorkActivity.review);

  Future<bool> _mark(WorkActivity activity) {
    if (!_live) {
      return Future.value(
        _commit(markActivity(state, _recruiterId(), DateTime.now(), activity)),
      );
    }
    return _remote(
      (token) => ref
          .read(hotlineWorkApiProvider)
          .mark(token: token, activity: activity.name),
    );
  }

  bool get _live => ref.read(portalAccountProvider) != null;

  void _applyCall(CallSession next) {
    final recruiterId = next.recruiterId ?? _recruiterId();
    final now = DateTime.now();
    final openedAt = next.startedAt;
    if (next.recruiterReported &&
        next.phase == CallPhase.dispositionRequired &&
        openedAt != null) {
      final endedAt = next.endedAt ?? now;
      state = applyReportedCall(
        state,
        recruiterId,
        openedAt: openedAt,
        connectedAt: next.connectedAt,
        endedAt: endedAt,
      );
      final account = ref.read(portalAccountProvider);
      if (account == null) return;
      unawaited(
        _pushPhase(
          account.accessToken,
          WorkActivity.afterCall.name,
          openedAt: openedAt,
          connectedAt: next.connectedAt,
          endedAt: endedAt,
        ),
      );
      return;
    }
    final mapped = activityForCallPhase(next.phase);
    final current = state.openShiftFor(recruiterId)?.openSegment?.activity;
    if (mapped != null && mapped == current) return;
    if (mapped == null && (current == null || !current.ownedByCall)) return;
    state = applyCallPhase(state, next.phase, now, recruiterId);
    final account = ref.read(portalAccountProvider);
    if (account == null) return;
    final activity = mapped ?? WorkActivity.idle;
    unawaited(_pushPhase(account.accessToken, activity.name));
  }

  Future<void> _refresh(String token, int ticket) async {
    try {
      final next = await ref.read(hotlineWorkApiProvider).load(token: token);
      if (ticket != _ticket) return;
      if (ref.read(portalAccountProvider)?.accessToken != token) return;
      state = next;
    } catch (error) {
      if (ticket != _ticket) return;
      state = WorkTimeState(shifts: state.shifts, error: _message(error));
    }
  }

  Future<void> _pushPhase(
    String token,
    String activity, {
    DateTime? openedAt,
    DateTime? connectedAt,
    DateTime? endedAt,
  }) async {
    final ticket = ++_ticket;
    try {
      final next = await ref.read(hotlineWorkApiProvider).phase(
        token: token,
        activity: activity,
        openedAt: openedAt,
        connectedAt: connectedAt,
        endedAt: endedAt,
      );
      if (ticket != _ticket) return;
      state = next;
    } catch (error) {
      if (ticket != _ticket) return;
      state = WorkTimeState(shifts: state.shifts, error: _message(error));
    }
  }

  Future<bool> _remote(Future<WorkTimeState> Function(String token) call) async {
    final account = ref.read(portalAccountProvider);
    if (account == null) return false;
    final ticket = ++_ticket;
    try {
      final next = await call(account.accessToken);
      if (ticket != _ticket) return true;
      state = next;
      return true;
    } catch (error) {
      if (ticket == _ticket) {
        state = WorkTimeState(shifts: state.shifts, error: _message(error));
      }
      return false;
    }
  }

  bool _commit(WorkTimeState? next) {
    if (next == null) return false;
    state = next;
    return true;
  }

  String _recruiterId() => ref.read(currentRecruiterProvider).id;

  String _message(Object error) {
    if (error is HotlineWorkException) return error.message;
    return 'Working time could not be saved.';
  }
}
