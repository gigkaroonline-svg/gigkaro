import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/follow_up_rule.dart';

class FollowUpRulesScreen extends ConsumerWidget {
  const FollowUpRulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(mockRepositoryProvider);
    final rules = snapshot.rules;
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text(
            'Rules stay on this device. Saving a disposition can schedule local steps. Nothing is sent, dialed, or run in the background.',
            style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => context.push(AppRoutes.followUpNew),
                icon: const Icon(Icons.add),
                label: const Text('New rule'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push(AppRoutes.followUpActivity),
                icon: const Icon(Icons.event_note_outlined),
                label: const Text('Scheduled activity'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (rules.isEmpty)
            const EmptyState(
              icon: Icons.schedule_outlined,
              title: 'No follow-up rules',
              message:
                  'Add a rule to preview what should happen after a disposition.',
            )
          else
            for (final rule in rules) ...[
              _RuleCard(
                rule: rule,
                jobLabel: rule.jobId == null
                    ? 'Any job'
                    : (snapshot.jobById(rule.jobId)?.headline ??
                          'Selected job'),
                onOpen: () => context.push(AppRoutes.followUpRule(rule.id)),
                onEnabled: (enabled) {
                  ref
                      .read(mockRepositoryProvider.notifier)
                      .saveRule(rule.copyWith(enabled: enabled));
                },
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.rule,
    required this.jobLabel,
    required this.onOpen,
    required this.onEnabled,
  });

  final FollowUpRule rule;
  final String jobLabel;
  final VoidCallback onOpen;
  final ValueChanged<bool> onEnabled;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: InkWell(
              onTap: onOpen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(rule.name, style: text.titleMedium),
                      StatusChip(
                        label: rule.enabled ? 'Enabled' : 'Disabled',
                        tone: rule.enabled
                            ? StatusTone.success
                            : StatusTone.neutral,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${rule.trigger.label} · $jobLabel · ${rule.window.label}',
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(rule.instruction, style: text.bodyMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Up to ${rule.maxAttempts} attempts',
                    style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
          Switch(value: rule.enabled, onChanged: onEnabled),
        ],
      ),
    );
  }
}
