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
import '../auth/portal_auth.dart';
import 'assigned_jobs_controller.dart';
import 'job_calling.dart';

class JobsScreen extends ConsumerWidget {
  const JobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(portalAccountProvider);
    final assigned = account == null ? null : ref.watch(assignedJobsProvider);
    final jobs =
        assigned?.jobs ?? jobSummaries(ref.watch(mockRepositoryProvider));
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;

    final list = ListView(
      primary: true,
      physics: assigned == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
      children: [
        Text(
          account == null
              ? 'Open a job to see its assigned cohort, funnel, and calling activity.'
              : 'These are the jobs assigned to you.',
          style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        if (assigned != null && assigned.loading && assigned.jobs.isEmpty)
          const AppCard(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (assigned != null && assigned.jobs.isEmpty)
          AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.work_outline,
              title: assigned.error == null
                  ? 'No assigned jobs'
                  : 'Jobs could not be loaded',
              message:
                  assigned.error ??
                  'Jobs assigned to your account show up here.',
              action: assigned.error == null
                  ? null
                  : TextButton(
                      onPressed: () =>
                          ref.read(assignedJobsProvider.notifier).reload(),
                      child: const Text('Try again'),
                    ),
            ),
          ),
        for (final summary in jobs) ...[
          AppCard(
            onTap: () => context.push(AppRoutes.job(summary.job.id)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(summary.job.title, style: text.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        '${summary.job.company} · ${summary.job.city}',
                        style: text.bodyMedium,
                      ),
                      if (summary.showCohort) ...[
                        const SizedBox(height: 4),
                        Text(
                          summary.recruiterNames.isEmpty
                              ? 'No recruiter assigned'
                              : summary.recruiterNames.join(', '),
                          style: text.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${summary.assigned} assigned',
                          style: text.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                StatusChip(
                  label: summary.status,
                  tone: summary.status == 'Open'
                      ? StatusTone.success
                      : StatusTone.neutral,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );

    return ContentFrame(
      child: assigned == null
          ? list
          : RefreshIndicator(
              onRefresh: () => ref.read(assignedJobsProvider.notifier).reload(),
              child: list,
            ),
    );
  }
}
