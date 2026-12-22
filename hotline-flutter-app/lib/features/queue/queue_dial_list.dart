import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/demo_snapshot.dart';
import 'queue_board.dart';

class QueueDialTarget {
  const QueueDialTarget({
    required this.candidateId,
    required this.jobId,
    required this.name,
    this.phone,
    this.jobTitle,
    this.company,
    this.portal = false,
  });

  final String candidateId;
  final String jobId;
  final String name;
  final String? phone;
  final String? jobTitle;
  final String? company;
  final bool portal;
}

class QueueDialList {
  const QueueDialList({required this.label, required this.targets});

  final String label;
  final List<QueueDialTarget> targets;

  QueueDialTarget? nextOpen(DemoSnapshot snapshot) {
    for (final target in targets) {
      if (_callable(snapshot, target)) return target;
    }
    return null;
  }

  QueueDialTarget? nextAfter(DemoSnapshot snapshot, String currentId) {
    if (targets.isEmpty) return null;
    final index = targets.indexWhere(
      (target) => target.candidateId == currentId,
    );
    final start = index < 0 ? 0 : index + 1;
    for (var offset = 0; offset < targets.length; offset++) {
      final target = targets[(start + offset) % targets.length];
      if (target.candidateId == currentId) continue;
      if (_callable(snapshot, target)) return target;
    }
    return null;
  }

  int remaining(DemoSnapshot snapshot) {
    var count = 0;
    for (final target in targets) {
      if (_callable(snapshot, target)) count++;
    }
    return count;
  }

  bool _callable(DemoSnapshot snapshot, QueueDialTarget target) {
    if (target.portal) return true;
    final entry = snapshot.entryForCandidate(target.candidateId);
    return entry != null && entry.status.isOpen;
  }
}

final queueDialListProvider =
    NotifierProvider<QueueDialListController, QueueDialList?>(
      QueueDialListController.new,
    );

class QueueDialListController extends Notifier<QueueDialList?> {
  @override
  QueueDialList? build() => null;

  void assign({
    required String label,
    required List<QueueRow> rows,
    String? focusId,
    bool portal = false,
  }) {
    final targets = [
      for (final row in rows)
        QueueDialTarget(
          candidateId: row.candidate.id,
          jobId: row.job.id,
          name: row.candidate.name,
          phone: row.candidate.phone,
          jobTitle: row.job.title,
          company: row.job.company,
          portal: portal,
        ),
    ];
    if (targets.isEmpty) {
      state = null;
      return;
    }
    final index = focusId == null
        ? 0
        : targets.indexWhere((target) => target.candidateId == focusId);
    final ordered = index <= 0
        ? targets
        : [...targets.sublist(index), ...targets.sublist(0, index)];
    state = QueueDialList(label: label, targets: ordered);
  }

  void clear() => state = null;

  void markDone(String candidateId) {
    final current = state;
    if (current == null) return;
    final targets = [
      for (final target in current.targets)
        if (target.candidateId != candidateId) target,
    ];
    state = targets.isEmpty
        ? null
        : QueueDialList(label: current.label, targets: targets);
  }
}
