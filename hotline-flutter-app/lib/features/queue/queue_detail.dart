import 'package:flutter/material.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/candidate_card.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/calling_queue.dart';
import 'queue_board.dart';

class QueueDetailBody extends StatelessWidget {
  const QueueDetailBody({
    required this.row,
    required this.now,
    required this.onCall,
    this.onUpdateStatus,
    super.key,
  });

  final QueueRow row;
  final DateTime now;
  final VoidCallback? onCall;
  final VoidCallback? onUpdateStatus;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final candidate = row.candidate;
    final job = row.job;
    final entry = row.entry;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AvatarInitials(initials: initialsFor(candidate.name), size: 56),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(candidate.name, style: text.titleLarge),
                  const SizedBox(height: 2),
                  Text(
                    candidate.phone,
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusChip(label: entry.category.label, tone: StatusTone.info),
            StatusChip(
              label: entry.status.label,
              tone: _statusTone(entry.status),
            ),
          ],
        ),
        if (entry.category == QueueCategory.aiQualified) ...[
          const SizedBox(height: 8),
          Text(
            'AI-qualified is a demo label. Nothing is scored in this workspace.',
            style: text.bodySmall,
          ),
        ],
        const SizedBox(height: 16),
        Text(job.headline, style: text.titleMedium),
        const SizedBox(height: 4),
        Text(
          '${job.city} · ${job.salaryBand}',
          style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        _Line(label: 'Location', value: candidate.city),
        _Line(label: 'Current role', value: candidate.currentTitle),
        _Line(label: 'Experience', value: candidate.experienceLabel),
        _Line(label: 'Notice', value: candidate.noticePeriod),
        _Line(
          label: 'Attempts',
          value: plural(entry.attemptCount, 'attempt', 'attempts'),
        ),
        _Line(label: 'Last contact', value: row.lastContact(now)),
        _Line(label: 'Last outcome', value: row.outcomeLabel()),
        _Line(label: 'Next action', value: row.nextAction(now)),
        _Line(label: 'Applied', value: formatAgo(entry.appliedAt, now)),
        if (entry.skipReason != null)
          _Line(label: 'Skip reason', value: entry.skipReason!),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: onCall,
          icon: const Icon(Icons.phone_outlined),
          label: const Text('Call now'),
        ),
        if (onUpdateStatus != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onUpdateStatus,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Update status'),
          ),
        ],
      ],
    );
  }
}

class QueueDetailCard extends StatelessWidget {
  const QueueDetailCard({
    required this.row,
    required this.now,
    required this.onCall,
    this.onUpdateStatus,
    super.key,
  });

  final QueueRow row;
  final DateTime now;
  final VoidCallback? onCall;
  final VoidCallback? onUpdateStatus;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 24),
      children: [
        AppCard(
          child: QueueDetailBody(
            row: row,
            now: now,
            onCall: onCall,
            onUpdateStatus: onUpdateStatus,
          ),
        ),
      ],
    );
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
          SizedBox(width: 110, child: Text(label, style: text.bodySmall)),
          Expanded(child: Text(value, style: text.bodyMedium)),
        ],
      ),
    );
  }
}

StatusTone _statusTone(QueueEntryStatus status) {
  return switch (status) {
    QueueEntryStatus.waiting => StatusTone.info,
    QueueEntryStatus.inProgress => StatusTone.success,
    QueueEntryStatus.callbackScheduled => StatusTone.warning,
    QueueEntryStatus.completed ||
    QueueEntryStatus.skipped => StatusTone.neutral,
  };
}

const skipReasons = [
  'Already speaking with another recruiter',
  'Asked to try another day',
  'Role is not a match',
  'Number is not working',
];

Future<String?> showSkipReasonDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (context) => const _SkipReasonDialog(),
  );
}

class _SkipReasonDialog extends StatefulWidget {
  const _SkipReasonDialog();

  @override
  State<_SkipReasonDialog> createState() => _SkipReasonDialogState();
}

class _SkipReasonDialogState extends State<_SkipReasonDialog> {
  String? _reason;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Skip this candidate?'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'They leave the live list. The reason stays on the record.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            RadioGroup<String>(
              groupValue: _reason,
              onChanged: (value) => setState(() => _reason = value),
              child: Column(
                children: [
                  for (final reason in skipReasons)
                    RadioListTile<String>(
                      value: reason,
                      contentPadding: EdgeInsets.zero,
                      title: Text(reason),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _reason == null
              ? null
              : () => Navigator.of(context).pop(_reason),
          child: const Text('Skip candidate'),
        ),
      ],
    );
  }
}
