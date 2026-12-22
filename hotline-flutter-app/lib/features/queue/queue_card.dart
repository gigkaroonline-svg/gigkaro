import 'package:flutter/material.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/calling_queue.dart';
import 'queue_board.dart';

class QueueCandidateCard extends StatelessWidget {
  const QueueCandidateCard({
    required this.row,
    required this.now,
    required this.onOpen,
    this.onCall,
    this.selected = false,
    super.key,
  });

  final QueueRow row;
  final DateTime now;
  final bool selected;
  final VoidCallback onOpen;
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final candidate = row.candidate;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(
          color: selected ? AppColors.primary : Colors.transparent,
          width: 2,
        ),
      ),
      child: AppCard(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(candidate.name, style: text.titleMedium),
            const SizedBox(height: 2),
            Text(
              '${candidate.phone} · ${row.job.title} · ${candidate.city}',
              style: text.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${row.job.company} · ${row.lastContact(now)} · ${plural(row.entry.attemptCount, 'attempt', 'attempts')}',
              style: text.bodySmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusChip(
                  label: row.entry.category.label,
                  tone: StatusTone.info,
                ),
                if (row.lastCall?.disposition != null)
                  StatusChip(
                    label: row.lastCall!.disposition!.label,
                    tone: StatusTone.neutral,
                  ),
                StatusChip(
                  label: row.nextAction(now),
                  tone: StatusTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      onPressed: onCall,
                      icon: const Icon(Icons.phone_outlined, size: 18),
                      label: const Text('Call now'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      onPressed: onOpen,
                      child: const Text('View profile'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
