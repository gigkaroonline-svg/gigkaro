import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/content_frame.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/call_record.dart';
import '../auth/portal_auth.dart';
import '../call/call_session_controller.dart';
import '../call/disposition_draft.dart';
import '../dialer/place_call.dart';
import '../session/demo_role_controller.dart';
import 'hotline_queue_controller.dart';
import 'queue_board.dart';
import 'queue_detail.dart';
import 'queue_dial_list.dart';

class QueueDetailScreen extends ConsumerWidget {
  const QueueDetailScreen({required this.candidateId, super.key});

  final String candidateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(portalAccountProvider);
    final live = ref.watch(hotlineQueueProvider);
    final snapshot = ref.watch(mockRepositoryProvider);
    final recruiter = ref.watch(currentRecruiterProvider);
    final row = account != null
        ? live.rowById(candidateId) ??
              ref.watch(queueRowLookupProvider)[candidateId]
        : queueRowFor(
            snapshot: snapshot,
            recruiterId: recruiter.id,
            candidateId: candidateId,
          );
    if (row == null) {
      if (account != null && live.loading) {
        return const ContentFrame(
          child: EmptyState(
            icon: Icons.hourglass_empty,
            title: 'Loading queue',
            message: 'Pulling this candidate from your list.',
          ),
        );
      }
      return const ContentFrame(
        child: EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Not on your queue',
          message: 'This candidate is not assigned to the signed-in recruiter.',
        ),
      );
    }

    final now = DateTime.now();
    return ContentFrame(
      child: ListView(
        primary: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          QueueDetailBody(
            row: row,
            now: now,
            onCall: () => handOffQueue(
              context,
              ref,
              rows: [row],
              focusId: row.candidate.id,
              label: row.entry.category.label,
              portal: account != null,
            ),
            onUpdateStatus: () => openQueueStatusUpdate(context, ref, row),
          ),
        ],
      ),
    );
  }
}

Future<void> handOffQueue(
  BuildContext context,
  WidgetRef ref, {
  required List<QueueRow> rows,
  required String label,
  String? focusId,
  bool portal = false,
}) async {
  final blocked = ref.read(callSessionProvider).blocksNewCall;
  ref
      .read(queueDialListProvider.notifier)
      .assign(label: label, rows: rows, focusId: focusId, portal: portal);
  final next = ref.read(queueDialListProvider)?.targets.firstOrNull;
  if (next == null) return;
  if (portal) {
    await ref.read(hotlineQueueProvider.notifier).start(next.candidateId);
  }
  if (!context.mounted) return;
  await placeCandidateCall(
    context,
    ref,
    candidateId: next.candidateId,
    jobId: next.jobId,
    rawPhone: portal ? next.phone : null,
    candidateName: portal ? next.name : null,
    jobTitle: portal ? next.jobTitle : null,
    company: portal ? next.company : null,
  );
  if (blocked || !context.mounted) return;
  context.go(AppRoutes.dialer);
}

void openQueueStatusUpdate(BuildContext context, WidgetRef ref, QueueRow row) {
  final recordId = row.lastCall?.id ?? 'queue_${row.entry.id}';
  final opened = ref.read(callSessionProvider.notifier).beginReportedReview(
    candidateId: row.candidate.id,
    jobId: row.job.id,
    outcome: row.lastCall?.outcome ?? CallOutcome.connected,
    recordId: recordId,
    dialedNumber: row.candidate.phone,
    openedAt: row.lastCall?.startedAt ?? DateTime.now(),
    endedAt: row.lastCall?.endedAt,
    note: row.lastCall?.note,
    revising: true,
  );
  if (!opened) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Finish the current call first.')),
    );
    return;
  }
  final draft = ref.read(dispositionDraftProvider.notifier);
  draft.bind(recordId, seedNote: row.lastCall?.note ?? '');
  final disposition = row.lastCall?.disposition;
  if (disposition != null) draft.setDisposition(disposition);
  context.go(AppRoutes.callReview);
}
