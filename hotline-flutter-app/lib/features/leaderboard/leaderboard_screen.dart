import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/candidate_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../data/mock/mock_repository.dart';
import '../home/productivity.dart';
import '../session/demo_role_controller.dart';
import 'leaderboard.dart';
import 'leaderboard_controller.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(mockRepositoryProvider);
    final selection = ref.watch(leaderboardSelectionProvider);
    final current = ref.watch(currentRecruiterProvider);
    final board = buildLeaderboard(
      snapshot: snapshot,
      now: DateTime.now(),
      selection: selection,
    );
    final teams = leaderboardTeams(snapshot);
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;
    final controller = ref.read(leaderboardSelectionProvider.notifier);

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text(
            'Separate rankings for one metric at a time. There is no combined score.',
            style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Text('Metric', style: text.titleSmall),
          const SizedBox(height: 8),
          FilterBar<LeaderboardMetric>(
            selected: selection.metric,
            onSelected: controller.setMetric,
            options: [
              for (final metric in LeaderboardMetric.values)
                FilterOption(value: metric, label: metric.label),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            leaderboardNote(selection.metric),
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Text('Period', style: text.titleSmall),
          const SizedBox(height: 8),
          FilterBar<DashboardPreset>(
            selected: selection.period,
            onSelected: controller.setPeriod,
            options: [
              for (final period in leaderboardPeriods)
                FilterOption(value: period, label: period.label),
            ],
          ),
          const SizedBox(height: 16),
          Text('Team', style: text.titleSmall),
          const SizedBox(height: 8),
          FilterBar<String?>(
            selected: selection.teamName,
            onSelected: controller.setTeam,
            options: [
              const FilterOption(value: null, label: 'All teams'),
              for (final team in teams) FilterOption(value: team, label: team),
            ],
          ),
          const SizedBox(height: 16),
          Text('Minimum attempts', style: text.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Recruiters with fewer attempts stay on the list without a rank.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          FilterBar<int>(
            selected: selection.minimumAttempts,
            onSelected: controller.setMinimum,
            options: [
              for (final minimum in leaderboardMinimumChoices)
                FilterOption(value: minimum, label: '$minimum'),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            board.ranked.isEmpty
                ? 'Ranked'
                : plural(
                    board.ranked.length,
                    'ranked recruiter',
                    'ranked recruiters',
                  ),
            style: text.titleMedium,
          ),
          const SizedBox(height: 8),
          if (board.ranked.isEmpty)
            const AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.groups_outlined,
                title: 'No ranked recruiters',
                message:
                    'Nobody in this team has enough attempts in the selected period.',
              ),
            )
          else
            _RankCard(
              entries: board.ranked,
              currentId: current.id,
              onOpen: (id) => context.push('${AppRoutes.leaderboard}/$id'),
            ),
          if (board.belowMinimum.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text('Under the minimum', style: text.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Fewer than ${board.minimumAttempts} attempts in ${board.period.label}.',
              style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            _RankCard(
              entries: board.belowMinimum,
              currentId: current.id,
              onOpen: (id) => context.push('${AppRoutes.leaderboard}/$id'),
            ),
          ],
        ],
      ),
    );
  }
}

class _RankCard extends StatelessWidget {
  const _RankCard({
    required this.entries,
    required this.currentId,
    required this.onOpen,
  });

  final List<LeaderboardEntry> entries;
  final String currentId;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          for (var index = 0; index < entries.length; index++) ...[
            if (index > 0) const Divider(height: 1),
            _RankRow(
              entry: entries[index],
              you: entries[index].recruiter.id == currentId,
              onTap: () => onOpen(entries[index].recruiter.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.entry, required this.you, required this.onTap});

  final LeaderboardEntry entry;
  final bool you;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final recruiter = entry.recruiter;
    final desk = recruiter.desk?.label;
    final team = desk == null
        ? recruiter.teamName
        : '$desk · ${recruiter.teamName}';
    return Material(
      color: you ? AppColors.primarySoft : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  entry.rank?.toString() ?? metricEmDash,
                  style: text.titleMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              AvatarInitials(initials: initialsFor(recruiter.name), size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(recruiter.name, style: text.titleSmall),
                    Text(team, style: text.bodySmall),
                    if (you)
                      Text(
                        'You',
                        style: text.labelLarge?.copyWith(
                          color: AppColors.primaryDark,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 148,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(entry.valueLabel, style: text.titleMedium),
                    Text(
                      entry.supportLabel,
                      textAlign: TextAlign.end,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
