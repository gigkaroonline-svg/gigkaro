import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/status_chip.dart';
import 'pending_changes.dart';

class PendingChangesScreen extends ConsumerWidget {
  const PendingChangesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final changes = ref.watch(pendingChangesProvider);
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;
    final open = changes
        .where(
          (item) =>
              item.status == PendingChangeStatus.pending ||
              item.status == PendingChangeStatus.failed ||
              item.status == PendingChangeStatus.syncing,
        )
        .length;

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text('Pending changes', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            open == 1
                ? '1 change still on this device'
                : '$open changes still on this device',
            style: text.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Simulated sync. Nothing leaves this device. Changes are kept for this demo session.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          if (changes.isEmpty)
            const EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'No pending changes',
              message:
                  'Notes, callbacks, and dispositions you save offline show up here.',
            )
          else
            for (final change in changes) ...[
              _ChangeCard(change: change),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

class _ChangeCard extends ConsumerWidget {
  const _ChangeCard({required this.change});

  final PendingChange change;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final failed = change.status == PendingChangeStatus.failed;
    return AppCard(
      key: ValueKey('pending-${change.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(change.candidateName, style: text.titleSmall),
              StatusChip(
                label: change.status.label,
                tone: _tone(change.status),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(change.type.label, style: text.bodyMedium),
          const SizedBox(height: 2),
          Text(
            formatSchedule(change.createdAt),
            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          Text('Preview', style: text.labelLarge),
          const SizedBox(height: 4),
          Text(change.detail, style: text.bodyMedium),
          if (failed) ...[
            const SizedBox(height: 8),
            Text(
              'This change is still on the device. Retry uses the same row.',
              style: text.bodySmall?.copyWith(color: AppColors.dangerText),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: ValueKey('retry-${change.id}'),
              onPressed: () =>
                  ref.read(pendingChangesProvider.notifier).retry(change.id),
              child: const Text('Retry'),
            ),
          ],
        ],
      ),
    );
  }

  StatusTone _tone(PendingChangeStatus status) {
    return switch (status) {
      PendingChangeStatus.pending => StatusTone.warning,
      PendingChangeStatus.syncing => StatusTone.info,
      PendingChangeStatus.synced => StatusTone.success,
      PendingChangeStatus.failed => StatusTone.danger,
    };
  }
}
