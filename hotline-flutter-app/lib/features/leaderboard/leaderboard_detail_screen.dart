import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/metric_card.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/models.dart';
import '../analytics/call_analytics.dart';
import 'leaderboard.dart';
import 'leaderboard_controller.dart';

class LeaderboardDetailScreen extends ConsumerWidget {
  const LeaderboardDetailScreen({required this.recruiterId, super.key});

  final String recruiterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(mockRepositoryProvider);
    final selection = ref.watch(leaderboardSelectionProvider);
    final recruiter = snapshot.recruiterById(recruiterId);
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;

    if (recruiter == null || recruiter.role != RecruiterRole.recruiter) {
      return const ContentFrame(
        child: EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Recruiter not on this board',
          message: 'This person is not in the recruiter rankings.',
        ),
      );
    }

    final board = buildLeaderboard(
      snapshot: snapshot,
      now: DateTime.now(),
      selection: selection,
    );
    final entry = board.entryFor(recruiter.id);
    final period = board.period;
    final calls =
        snapshot.calls
            .where(
              (call) =>
                  call.recruiterId == recruiter.id &&
                  period.contains(call.startedAt),
            )
            .toList()
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    final metrics = entry?.metrics ?? measureCalls(snapshot, calls);
    final desk = recruiter.desk?.label;
    final team = desk == null
        ? recruiter.teamName
        : '$desk · ${recruiter.teamName}';

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text(recruiter.name, style: text.headlineSmall),
          const SizedBox(height: 4),
          Text(
            '$team · ${recruiter.title}',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            '${period.label} · ${selection.metric.label} · Minimum ${selection.minimumAttempts} attempts',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Text(rankSummary(entry, board), style: text.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Each figure below is its own count. They are not added into a score.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          _MetricGrid(metrics: metrics),
          const SizedBox(height: 28),
          Text('Attempts in this period', style: text.titleLarge),
          const SizedBox(height: 8),
          if (calls.isEmpty)
            const AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.phone_disabled_outlined,
                title: 'No attempts',
                message:
                    'No calls were recorded for this recruiter in the period.',
              ),
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  for (final call in calls.take(8)) ...[
                    _CallLine(call: call, snapshot: snapshot),
                    if (call != calls.take(8).last) const Divider(height: 1),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.metrics});

  final SliceMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 840 ? 3 : 2;
        const gap = 12.0;
        final cardWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final metric in LeaderboardMetric.values)
              SizedBox(
                width: cardWidth,
                child: MetricCard(
                  label: metric.label,
                  value: leaderboardValue(metrics, metric),
                  footnote: leaderboardSupport(metrics, metric),
                  icon: _icon(metric),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CallLine extends StatelessWidget {
  const _CallLine({required this.call, required this.snapshot});

  final CallRecord call;
  final DemoSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final name = snapshot.candidateById(call.candidateId)?.name ?? 'Candidate';
    final result = call.disposition?.label ?? call.outcome.label;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(name),
      subtitle: Text(result),
      trailing: Text(formatSchedule(call.startedAt)),
    );
  }
}

IconData _icon(LeaderboardMetric metric) {
  return switch (metric) {
    LeaderboardMetric.calls => Icons.phone_outlined,
    LeaderboardMetric.talkTime => Icons.timer_outlined,
    LeaderboardMetric.connectionRate => Icons.insights_outlined,
    LeaderboardMetric.interested => Icons.thumb_up_outlined,
    LeaderboardMetric.interviews => Icons.event_outlined,
    LeaderboardMetric.joinings => Icons.how_to_reg_outlined,
  };
}
