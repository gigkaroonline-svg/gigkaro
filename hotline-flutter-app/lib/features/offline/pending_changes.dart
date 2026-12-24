import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'connectivity.dart';

enum PendingChangeType {
  candidateNote('Candidate note'),
  callbackCreated('Callback created'),
  callbackRescheduled('Callback rescheduled'),
  callDisposition('Call disposition');

  const PendingChangeType(this.label);

  final String label;
}

enum PendingChangeStatus {
  pending('Pending'),
  syncing('Syncing'),
  synced('Synced'),
  failed('Failed');

  const PendingChangeStatus(this.label);

  final String label;
}

class PendingChange {
  const PendingChange({
    required this.id,
    required this.candidateId,
    required this.candidateName,
    required this.type,
    required this.createdAt,
    required this.detail,
    this.status = PendingChangeStatus.pending,
  });

  final String id;
  final String candidateId;
  final String candidateName;
  final PendingChangeType type;
  final DateTime createdAt;
  final String detail;
  final PendingChangeStatus status;

  PendingChange copyWith({PendingChangeStatus? status}) {
    return PendingChange(
      id: id,
      candidateId: candidateId,
      candidateName: candidateName,
      type: type,
      createdAt: createdAt,
      detail: detail,
      status: status ?? this.status,
    );
  }
}

final pendingChangesProvider =
    NotifierProvider<PendingChangesController, List<PendingChange>>(
      PendingChangesController.new,
    );

class PendingChangesController extends Notifier<List<PendingChange>> {
  @override
  List<PendingChange> build() => const [];

  int get openCount => state
      .where(
        (item) =>
            item.status == PendingChangeStatus.pending ||
            item.status == PendingChangeStatus.failed ||
            item.status == PendingChangeStatus.syncing,
      )
      .length;

  bool hasOpenFor(String candidateId) {
    return state.any(
      (item) =>
          item.candidateId == candidateId &&
          item.status != PendingChangeStatus.synced,
    );
  }

  /// Stores a local edit while the demo is offline. Online edits are not queued.
  /// The same open edit is not inserted again.
  void record({
    required String candidateId,
    required String candidateName,
    required PendingChangeType type,
    required String detail,
  }) {
    if (!ref.read(connectivityProvider).blocksNetwork) return;
    final text = detail.trim();
    if (text.isEmpty) return;
    final duplicate = state.any(
      (item) =>
          item.status != PendingChangeStatus.synced &&
          item.candidateId == candidateId &&
          item.type == type &&
          item.detail == text,
    );
    if (duplicate) return;
    state = [
      PendingChange(
        id: 'chg_${DateTime.now().microsecondsSinceEpoch}',
        candidateId: candidateId,
        candidateName: candidateName,
        type: type,
        createdAt: DateTime.now(),
        detail: text,
      ),
      ...state,
    ];
  }

  void beginSync({String? onlyId}) {
    state = [
      for (final item in state)
        if (_selected(item, onlyId) &&
            item.status == PendingChangeStatus.pending)
          item.copyWith(status: PendingChangeStatus.syncing)
        else
          item,
    ];
  }

  void finishSync({required bool success, String? onlyId}) {
    state = [
      for (final item in state)
        if (_selected(item, onlyId) &&
            item.status == PendingChangeStatus.syncing)
          item.copyWith(
            status: success
                ? PendingChangeStatus.synced
                : PendingChangeStatus.failed,
          )
        else
          item,
    ];
  }

  /// Moves a failed row back to pending and syncs that same row.
  Future<bool> retry(String id) async {
    final index = state.indexWhere((item) => item.id == id);
    if (index < 0) return false;
    final current = state[index];
    if (current.status != PendingChangeStatus.failed) return false;
    state = [
      for (final item in state)
        if (item.id == id)
          item.copyWith(status: PendingChangeStatus.pending)
        else
          item,
    ];
    await ref.read(connectivityProvider.notifier).retryChange(id);
    return true;
  }

  bool _selected(PendingChange item, String? onlyId) {
    return onlyId == null || item.id == onlyId;
  }
}
