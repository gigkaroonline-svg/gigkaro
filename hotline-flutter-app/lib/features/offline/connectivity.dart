import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pending_changes.dart';

enum ConnectionPhase { online, offline, reconnecting, syncing }

enum SyncPreview { success, failure }

class ConnectivityState {
  const ConnectivityState({
    this.phase = ConnectionPhase.online,
    this.showBackOnline = false,
    this.nextSync = SyncPreview.success,
    required this.snapshotAt,
  });

  final ConnectionPhase phase;
  final bool showBackOnline;
  final SyncPreview nextSync;

  /// When the local dashboard snapshot was last marked current.
  final DateTime snapshotAt;

  bool get isOnline => phase == ConnectionPhase.online;

  bool get isOffline => phase == ConnectionPhase.offline;

  /// Sign-in, calls, messages, and live refresh need a steady connection.
  bool get blocksNetwork => phase != ConnectionPhase.online;

  ConnectivityState copyWith({
    ConnectionPhase? phase,
    bool? showBackOnline,
    SyncPreview? nextSync,
    DateTime? snapshotAt,
  }) {
    return ConnectivityState(
      phase: phase ?? this.phase,
      showBackOnline: showBackOnline ?? this.showBackOnline,
      nextSync: nextSync ?? this.nextSync,
      snapshotAt: snapshotAt ?? this.snapshotAt,
    );
  }
}

/// How long each simulated reconnect or sync step stays on screen.
final connectionStepDelayProvider = Provider<Duration>((ref) {
  return const Duration(milliseconds: 520);
});

final backOnlineDurationProvider = Provider<Duration>((ref) {
  return const Duration(milliseconds: 1600);
});

final connectivityProvider =
    NotifierProvider<ConnectivityController, ConnectivityState>(
      ConnectivityController.new,
    );

class ConnectivityController extends Notifier<ConnectivityState> {
  Timer? _hideTimer;
  var _generation = 0;

  @override
  ConnectivityState build() {
    ref.onDispose(() => _hideTimer?.cancel());
    return ConnectivityState(snapshotAt: DateTime.now());
  }

  /// Matches the demo session loaded at startup. Online does not flash a banner.
  void applySession(bool offline) {
    if (offline) {
      holdOffline();
    } else if (state.phase != ConnectionPhase.online) {
      recover();
    }
  }

  void holdOffline() {
    _cancelSequence();
    state = state.copyWith(
      phase: ConnectionPhase.offline,
      showBackOnline: false,
    );
  }

  void holdReconnecting() {
    _cancelSequence();
    state = state.copyWith(
      phase: ConnectionPhase.reconnecting,
      showBackOnline: false,
    );
  }

  void recover() {
    _cancelSequence();
    final wasDown = state.phase != ConnectionPhase.online;
    state = state.copyWith(
      phase: ConnectionPhase.online,
      showBackOnline: wasDown,
      snapshotAt: DateTime.now(),
    );
    if (wasDown) _scheduleHide();
  }

  /// Reconnecting, then syncing, then online. Pending edits stay in memory.
  Future<void> runSync(SyncPreview preview) {
    return _sync(preview: preview, onlyId: null);
  }

  Future<void> retryChange(String id) {
    return _sync(preview: SyncPreview.success, onlyId: id);
  }

  Future<void> _sync({required SyncPreview preview, required String? onlyId}) {
    final generation = ++_generation;
    _hideTimer?.cancel();
    state = state.copyWith(
      phase: ConnectionPhase.reconnecting,
      showBackOnline: false,
      nextSync: preview,
    );
    final run = _finishSync(generation, preview, onlyId);
    return run;
  }

  Future<void> _finishSync(
    int generation,
    SyncPreview preview,
    String? onlyId,
  ) async {
    final step = ref.read(connectionStepDelayProvider);
    await Future<void>.delayed(step);
    if (!ref.mounted || generation != _generation) return;
    state = state.copyWith(phase: ConnectionPhase.syncing);
    ref.read(pendingChangesProvider.notifier).beginSync(onlyId: onlyId);
    await Future<void>.delayed(step);
    if (!ref.mounted || generation != _generation) return;
    ref
        .read(pendingChangesProvider.notifier)
        .finishSync(success: preview == SyncPreview.success, onlyId: onlyId);
    state = state.copyWith(
      phase: ConnectionPhase.online,
      showBackOnline: true,
      snapshotAt: DateTime.now(),
    );
    _scheduleHide();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(ref.read(backOnlineDurationProvider), () {
      if (!ref.mounted || !state.showBackOnline) return;
      state = state.copyWith(showBackOnline: false);
    });
  }

  void _cancelSequence() {
    _generation++;
    _hideTimer?.cancel();
    _hideTimer = null;
  }
}
