import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/content_frame.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/call_record.dart';
import '../auth/portal_auth.dart';
import '../call/call_session.dart';
import '../call/call_session_controller.dart';
import '../call/disposition_draft.dart';
import '../dialer/phone_format.dart';
import '../dialer/place_call.dart';
import '../queue/hotline_queue_controller.dart';
import 'hotline_history_controller.dart';
import '../offline/connection_banner.dart';
import '../offline/connectivity.dart';
import '../offline/offline_empty_state.dart';
import '../settings/hotline_preferences.dart';
import 'call_history.dart';
import '../candidates/candidate_directory.dart';

bool _canUpdateStatus(CallHistoryRow row) {
  return row.portal && row.phone.trim().isNotEmpty;
}

String _recordingMessage(CallRecord call, bool offline) {
  if (!recordingAvailable(call)) {
    return 'No recording is saved on this device.';
  }
  if (offline) {
    return 'Connect to the internet to open this recording.';
  }
  return 'A demo marker only. Nothing is stored or played.';
}

class CallDetailScreen extends ConsumerWidget {
  const CallDetailScreen({required this.callId, super.key});

  final String callId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(portalAccountProvider);
    final snapshot = ref.watch(mockRepositoryProvider);
    final prefs = ref.watch(hotlinePreferencesProvider);
    final row = account == null
        ? historyRowFor(snapshot, callId)
        : ref.watch(hotlineHistoryProvider).rowFor(callId);
    if (row == null) {
      final offline = ref.watch(connectivityProvider).isOffline;
      return ContentFrame(
        child: offline
            ? const OfflineEmptyState()
            : EmptyState(
                icon: Icons.history,
                title: 'Call not found',
                message: account == null
                    ? 'This call is no longer in the demo workspace.'
                    : 'This call is not in the loaded history.',
              ),
      );
    }

    final text = Theme.of(context).textTheme;
    final offline = ref.watch(connectivityProvider).blocksNetwork;
    final call = row.call;
    final note = call.note?.trim();
    final details = <String>[
      if (call.dispositionReason?.trim().isNotEmpty ?? false)
        call.dispositionReason!.trim(),
      if (call.scheduledAt != null)
        'Scheduled ${formatScheduleInZone(call.scheduledAt!)}',
      if (call.schedulePlace?.trim().isNotEmpty ?? false)
        call.schedulePlace!.trim(),
      if (call.scheduleMode?.trim().isNotEmpty ?? false)
        call.scheduleMode!.trim(),
      if (call.expectedSalary?.trim().isNotEmpty ?? false)
        'Expected salary ${call.expectedSalary!.trim()}',
      if (call.preferredLocation?.trim().isNotEmpty ?? false)
        'Preferred location ${call.preferredLocation!.trim()}',
    ];

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(row.candidateName, style: text.headlineSmall),
          if (prefs.showPhoneNumbers && row.phone.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              row.portal ? formatIndianMobile(row.phone) : row.phone,
              style: text.bodyLarge,
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusChip(label: row.directionLabel, tone: StatusTone.info),
              if (row.missed)
                const StatusChip(label: 'Missed', tone: StatusTone.warning),
              StatusChip(label: row.outcomeLabel, tone: StatusTone.neutral),
              StatusChip(label: row.dispositionLabel, tone: StatusTone.neutral),
            ],
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Line(label: 'Job', value: row.jobLine),
                _Line(label: 'Recruiter', value: row.recruiterName),
                _Line(label: 'When', value: row.whenLabel),
                _Line(label: 'Duration', value: row.durationLabel),
                _Line(label: 'Outcome', value: row.outcomeLabel),
                _Line(label: 'Disposition', value: row.dispositionLabel),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Notes', style: text.titleSmall),
                const SizedBox(height: 8),
                Text(
                  note == null || note.isEmpty
                      ? 'No note was saved on this call.'
                      : note,
                  style: text.bodyMedium,
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final line in details)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(line, style: text.bodyMedium),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Recording', style: text.titleSmall),
                const SizedBox(height: 8),
                Text(
                  _recordingMessage(call, offline),
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_canUpdateStatus(row)) ...[
            OutlinedButton.icon(
              key: const ValueKey('update-status'),
              onPressed: () => _updateStatus(context, ref, row),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Update status'),
            ),
            const SizedBox(height: 8),
          ],
          const ConnectionActionNote(message: phoneServiceNote),
          FilledButton.icon(
            key: const ValueKey('call-again'),
            onPressed: row.canCall ? () => _callAgain(context, ref, row) : null,
            icon: const Icon(Icons.call_outlined),
            label: const Text('Call again'),
          ),
        ],
      ),
    );
  }

  void _updateStatus(BuildContext context, WidgetRef ref, CallHistoryRow row) {
    final disposition = row.call.disposition;
    final opened = ref.read(callSessionProvider.notifier).beginReportedReview(
      candidateId: row.call.candidateId,
      jobId: row.call.jobId,
      outcome: row.call.outcome,
      recordId: row.call.id,
      dialedNumber: row.phone,
      openedAt: row.call.startedAt,
      endedAt: row.call.endedAt,
      connectedAt: row.call.connectedAt,
      note: row.call.note,
      revising: true,
    );
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Finish the current call first.')),
      );
      return;
    }
    final draft = ref.read(dispositionDraftProvider.notifier);
    draft.bind(row.call.id, seedNote: row.call.note ?? '');
    if (disposition != null) draft.setDisposition(disposition);
    context.go(AppRoutes.callReview);
  }

  void _callAgain(BuildContext context, WidgetRef ref, CallHistoryRow row) {
    if (row.portal && row.call.candidateId.isNotEmpty) {
      ref.read(hotlineQueueProvider.notifier).start(row.call.candidateId);
    }
    placeCandidateCall(
      context,
      ref,
      candidateId: row.call.candidateId.isEmpty
          ? UnlistedCall.candidateId
          : row.call.candidateId,
      jobId: row.call.jobId.isEmpty ? UnlistedCall.jobId : row.call.jobId,
      rawPhone: row.phone,
      candidateName: row.candidateName,
      jobTitle: row.jobTitle,
      company: row.company,
    );
    if (!context.mounted || GoRouter.maybeOf(context) == null) return;
    final session = ref.read(callSessionProvider);
    final started =
        session.candidateId == row.call.candidateId &&
        session.phase != CallPhase.idle &&
        session.phase != CallPhase.completed;
    if (started) context.go(AppRoutes.dialer);
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          Expanded(child: Text(value, style: text.bodyMedium)),
        ],
      ),
    );
  }
}
