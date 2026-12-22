import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/follow_up_activity.dart';
import '../../data/models/follow_up_rule.dart';
import '../offline/connection_banner.dart';
import '../offline/connectivity.dart';
import '../session/demo_role_controller.dart';

class FollowUpActivityScreen extends ConsumerStatefulWidget {
  const FollowUpActivityScreen({super.key});

  @override
  ConsumerState<FollowUpActivityScreen> createState() =>
      _FollowUpActivityScreenState();
}

class _FollowUpActivityScreenState
    extends ConsumerState<FollowUpActivityScreen> {
  FollowUpActivityStatus? _status;

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(mockRepositoryProvider);
    final recruiter = ref.watch(currentRecruiterProvider);
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;
    final mine = [
      for (final item in snapshot.activities)
        if (item.recruiterId == recruiter.id) item,
    ]..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    final visible = [
      for (final item in mine)
        if (_status == null || item.status == _status) item,
    ];

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text(
            'Scheduled for ${recruiter.name}. Simulate runs one step on this device. Messages stay previews and are not sent.',
            style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          const ConnectionActionNote(
            message: 'Connect to the internet to send a message.',
          ),
          FilterBar<FollowUpActivityStatus?>(
            selected: _status,
            onSelected: (value) => setState(() => _status = value),
            options: [
              const FilterOption(value: null, label: 'All'),
              for (final status in FollowUpActivityStatus.values)
                FilterOption(value: status, label: status.label),
            ],
          ),
          const SizedBox(height: 16),
          if (visible.isEmpty)
            EmptyState(
              icon: Icons.event_busy_outlined,
              title: mine.isEmpty
                  ? 'No scheduled follow-ups'
                  : 'Nothing in this state',
              message: mine.isEmpty
                  ? 'Saving a matching disposition adds pending steps here.'
                  : 'Try another status to see the rest of the list.',
            )
          else
            for (final item in visible) ...[
              _ActivityCard(
                item: item,
                candidateName:
                    snapshot.candidateById(item.candidateId)?.name ??
                    'Candidate',
                jobLabel: snapshot.jobById(item.jobId)?.headline ?? 'Role',
                ruleName: _ruleName(snapshot.rules, item.ruleId),
                onSimulate: item.status == FollowUpActivityStatus.pending
                    ? () => _simulate(item.id)
                    : null,
                onCancel: item.status == FollowUpActivityStatus.pending
                    ? () => _cancel(item.id)
                    : null,
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  void _simulate(String id) {
    if (ref.read(connectivityProvider).blocksNetwork) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connect to the internet to send a message.'),
        ),
      );
      return;
    }
    final ok = ref.read(mockRepositoryProvider.notifier).simulateActivity(id);
    if (!mounted) return;
    FollowUpActivity? activity;
    for (final item in ref.read(mockRepositoryProvider).activities) {
      if (item.id == id) activity = item;
    }
    final failed = activity?.status == FollowUpActivityStatus.failedPreview;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          !ok
              ? 'This step is no longer pending.'
              : failed
              ? 'Preview failed. Nothing was sent or dialed.'
              : 'Simulated locally. Nothing was sent or dialed.',
        ),
      ),
    );
  }

  void _cancel(String id) {
    ref.read(mockRepositoryProvider.notifier).cancelActivity(id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Step cancelled. Nothing was sent.')),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.item,
    required this.candidateName,
    required this.jobLabel,
    required this.ruleName,
    required this.onSimulate,
    required this.onCancel,
  });

  final FollowUpActivity item;
  final String candidateName;
  final String jobLabel;
  final String ruleName;
  final VoidCallback? onSimulate;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final preview =
        item.action == FollowUpAction.whatsAppJd ||
        item.action == FollowUpAction.interviewReminder;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(candidateName, style: text.titleMedium),
              StatusChip(label: item.status.label, tone: _tone(item.status)),
              if (preview)
                const StatusChip(
                  label: 'Not sent',
                  tone: StatusTone.warning,
                  icon: Icons.visibility_outlined,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '$jobLabel · $ruleName',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(item.action.label, style: text.bodyMedium),
          const SizedBox(height: 2),
          Text(
            formatSchedule(item.dueAt),
            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          if (item.failureReason != null) ...[
            const SizedBox(height: 8),
            Text(
              item.failureReason!,
              style: text.bodyMedium?.copyWith(color: AppColors.dangerText),
            ),
          ],
          const SizedBox(height: 8),
          Text(item.detail, style: text.bodyMedium),
          if (onSimulate != null || onCancel != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onSimulate != null)
                  FilledButton(
                    onPressed: onSimulate,
                    child: const Text('Simulate'),
                  ),
                if (onCancel != null)
                  OutlinedButton(
                    onPressed: onCancel,
                    child: const Text('Cancel'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

StatusTone _tone(FollowUpActivityStatus status) {
  return switch (status) {
    FollowUpActivityStatus.pending => StatusTone.info,
    FollowUpActivityStatus.simulated => StatusTone.success,
    FollowUpActivityStatus.cancelled => StatusTone.neutral,
    FollowUpActivityStatus.failedPreview => StatusTone.danger,
  };
}

String _ruleName(List<FollowUpRule> rules, String id) {
  for (final rule in rules) {
    if (rule.id == id) return rule.name;
  }
  return 'Follow-up rule';
}
