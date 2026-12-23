import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/candidate_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../data/mock/mock_repository.dart';
import '../call/call_actions.dart';
import '../dialer/place_call.dart';
import '../call/call_session_controller.dart';
import '../offline/connection_banner.dart';
import '../offline/connectivity.dart';
import '../offline/offline_empty_state.dart';
import '../offline/pending_changes.dart';
import '../session/demo_role_controller.dart';
import 'candidate_directory.dart';

class CandidateDetailScreen extends ConsumerStatefulWidget {
  const CandidateDetailScreen({required this.candidateId, super.key});

  final String candidateId;

  @override
  ConsumerState<CandidateDetailScreen> createState() =>
      _CandidateDetailScreenState();
}

class _CandidateDetailScreenState extends ConsumerState<CandidateDetailScreen> {
  TimelineFilter _filter = TimelineFilter.all;

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(mockRepositoryProvider);
    final candidate = snapshot.candidateById(widget.candidateId);
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();

    if (candidate == null) {
      final offline = ref.watch(connectivityProvider).isOffline;
      return ContentFrame(
        child: offline
            ? const OfflineEmptyState()
            : const EmptyState(
                icon: Icons.person_off_outlined,
                title: 'Candidate not in this workspace',
                message: 'The demo list does not include this profile.',
              ),
      );
    }

    final applications = applicationsFor(snapshot, candidate.id);
    final recruiterName = applications.isEmpty
        ? null
        : applications.first.recruiterName;
    final latest = latestDispositionCall(snapshot, candidate.id);
    final callback = nextCallback(snapshot, candidate.id);
    final session = ref.watch(callSessionProvider);
    final inThisCall =
        session.blocksNewCall && session.candidateId == candidate.id;
    final jobId = applications.isEmpty ? null : applications.first.job.id;
    final timeline = filterTimeline(
      candidateTimeline(snapshot, candidate.id),
      _filter,
    );
    final days = groupTimeline(timeline, now);

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AvatarInitials(
                      initials: initialsFor(candidate.name),
                      size: 48,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(candidate.name, style: text.titleLarge),
                          Text(candidate.phone, style: text.bodyMedium),
                          Text(
                            '${candidate.city} · ${candidate.source}',
                            style: text.bodySmall,
                          ),
                          Text(
                            'Assigned recruiter · ${recruiterName ?? candidateBlank}',
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const ConnectionActionNote(message: phoneServiceNote),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: jobId == null || inThisCall
                          ? null
                          : () => startSimulatedCall(
                              context,
                              ref,
                              candidateId: candidate.id,
                              jobId: jobId,
                            ),
                      icon: const Icon(Icons.phone_outlined),
                      label: Text(inThisCall ? 'In call' : 'Call now'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _addNote(candidate.id, candidate.name),
                      icon: const Icon(Icons.sticky_note_2_outlined),
                      label: const Text('Add note'),
                    ),
                  ],
                ),
                PendingSyncMark(candidateId: candidate.id),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Applications', style: text.titleMedium),
                const SizedBox(height: 8),
                if (applications.isEmpty)
                  Text(
                    'No job is linked yet.',
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  )
                else
                  for (final application in applications)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(application.job.headline, style: text.bodyLarge),
                          Text(application.stage, style: text.bodySmall),
                        ],
                      ),
                    ),
                const Divider(height: 20),
                _Fact(
                  label: 'Latest disposition',
                  value: latest?.disposition?.label ?? candidateBlank,
                ),
                _Fact(
                  label: 'Next callback',
                  value: callback == null
                      ? candidateBlank
                      : '${formatDue(callback.dueAt, now)} · ${callback.reason}',
                ),
                _Fact(label: 'Experience', value: candidate.experienceLabel),
                _Fact(label: 'Notice', value: candidate.noticePeriod),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Communication timeline', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'WhatsApp lines are demo notes. Nothing was sent. Recording markers are not played.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          FilterBar<TimelineFilter>(
            selected: _filter,
            onSelected: (value) => setState(() => _filter = value),
            options: [
              for (final filter in TimelineFilter.values)
                FilterOption(value: filter, label: filter.label),
            ],
          ),
          const SizedBox(height: 12),
          if (days.isEmpty)
            const AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.history,
                title: 'Nothing in this view',
                message:
                    'Calls, notes, messages, and interviews will show here.',
              ),
            )
          else
            for (final day in days) ...[
              Text(day.label, style: text.titleMedium),
              const SizedBox(height: 8),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Column(
                  children: [
                    for (var index = 0; index < day.items.length; index++) ...[
                      if (index > 0) const Divider(height: 1),
                      _EventTile(item: day.items[index]),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
        ],
      ),
    );
  }

  Future<void> _addNote(String candidateId, String candidateName) async {
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => const _NoteDialog(),
    );
    if (saved == null || !mounted) return;
    final recruiter = ref.read(currentRecruiterProvider);
    ref
        .read(mockRepositoryProvider.notifier)
        .addCandidateNote(
          candidateId: candidateId,
          recruiterId: recruiter.id,
          text: saved,
        );
    ref
        .read(pendingChangesProvider.notifier)
        .record(
          candidateId: candidateId,
          candidateName: candidateName,
          type: PendingChangeType.candidateNote,
          detail: saved,
        );
  }
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.item});

  final TimelineItem item;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_icon(item.kind), color: _color(item.kind), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: text.titleSmall),
                for (final line in item.lines)
                  if (line.trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(line, style: text.bodyMedium),
                    ),
                const SizedBox(height: 4),
                Text(
                  '${item.recruiterName} · ${formatSchedule(item.at)}',
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog();

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _text.text.trim().isNotEmpty;
    return AlertDialog(
      title: const Text('Add note'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: TextField(
          controller: _text,
          autofocus: true,
          minLines: 3,
          maxLines: 5,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'What should the next recruiter know?',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: ready
              ? () => Navigator.of(context).pop(_text.text.trim())
              : null,
          child: const Text('Save note'),
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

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
          SizedBox(width: 140, child: Text(label, style: text.bodySmall)),
          Expanded(child: Text(value, style: text.bodyMedium)),
        ],
      ),
    );
  }
}

IconData _icon(TimelineKind kind) {
  return switch (kind) {
    TimelineKind.call => Icons.phone_outlined,
    TimelineKind.message => Icons.chat_bubble_outline,
    TimelineKind.note => Icons.sticky_note_2_outlined,
    TimelineKind.interview => Icons.event_outlined,
    TimelineKind.joining => Icons.how_to_reg_outlined,
  };
}

Color _color(TimelineKind kind) {
  return switch (kind) {
    TimelineKind.call => AppColors.primary,
    TimelineKind.message => AppColors.primaryDark,
    TimelineKind.note => AppColors.warning,
    TimelineKind.interview => AppColors.success,
    TimelineKind.joining => AppColors.successText,
  };
}
