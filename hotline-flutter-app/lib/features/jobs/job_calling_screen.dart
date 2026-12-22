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
import '../../core/widgets/metric_card.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/mock/mock_repository.dart';
import '../auth/portal_auth.dart';
import 'assigned_jobs_controller.dart';
import 'job_calling.dart';

class JobCallingScreen extends ConsumerStatefulWidget {
  const JobCallingScreen({required this.jobId, super.key});

  final String jobId;

  @override
  ConsumerState<JobCallingScreen> createState() => _JobCallingScreenState();
}

class _JobCallingScreenState extends ConsumerState<JobCallingScreen> {
  AssignmentWindow _window = AssignmentWindow.all;
  DateTime? _customStart;
  DateTime? _customEnd;
  String? _recruiterId;
  String? _source;
  JobFunnelStage _stage = JobFunnelStage.assigned;

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(mockRepositoryProvider);
    final now = DateTime.now();
    final query = queryForWindow(
      window: _window,
      now: now,
      customStart: _customStart,
      customEnd: _customEnd,
      recruiterId: _recruiterId,
      source: _source,
    );
    final report = buildJobCalling(
      snapshot: snapshot,
      jobId: widget.jobId,
      query: query,
    );
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;

    if (report == null) {
      final assigned = _assignedJob(ref, widget.jobId);
      if (assigned != null) {
        final place = [
          assigned.job.company,
          assigned.job.city,
        ].where((part) => part.isNotEmpty).join(' · ');
        return ContentFrame(
          child: ListView(
            primary: true,
            padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(assigned.job.title, style: text.titleMedium),
                    if (place.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(place, style: text.bodyMedium),
                    ],
                    const SizedBox(height: 8),
                    StatusChip(
                      label: assigned.status,
                      tone: assigned.status == 'Open'
                          ? StatusTone.success
                          : StatusTone.neutral,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }
      final signedIn = ref.watch(portalAccountProvider) != null;
      return ContentFrame(
        child: EmptyState(
          icon: Icons.work_off_outlined,
          title: 'Job not in this workspace',
          message: signedIn
              ? 'This job is not assigned to your account.'
              : 'The demo list does not include this role.',
        ),
      );
    }

    final people = stageCandidates(snapshot, report, _stage);
    final assigned = report.step(JobFunnelStage.assigned).count;

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(report.job.title, style: text.headlineSmall),
                    StatusChip(
                      label: report.status,
                      tone: report.status == 'Open'
                          ? StatusTone.success
                          : StatusTone.neutral,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${report.job.company} · ${report.job.city}',
                  style: text.bodyLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  report.recruiterNames.isEmpty
                      ? 'No recruiter assigned'
                      : 'Assigned recruiters · ${report.recruiterNames.join(', ')}',
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${report.job.openings} openings · ${report.job.employmentType}',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Cohort', style: text.titleMedium),
              const SizedBox(width: 4),
              const Tooltip(
                message: jobCohortTooltip,
                child: Icon(Icons.info_outline, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FilterBar<AssignmentWindow>(
            selected: _window,
            onSelected: (value) {
              if (value == AssignmentWindow.custom) {
                _pickRange(now);
                return;
              }
              setState(() => _window = value);
            },
            options: [
              for (final window in AssignmentWindow.values)
                FilterOption(value: window, label: window.label),
            ],
          ),
          if (_window == AssignmentWindow.custom &&
              _customStart != null &&
              _customEnd != null) ...[
            const SizedBox(height: 8),
            Text(
              '${formatDay(_customStart!)} – ${formatDay(_customEnd!)}',
              style: text.bodySmall,
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _Choice(
                label: 'Recruiter',
                value: _recruiterId ?? _any,
                options: {
                  _any: 'All recruiters',
                  for (final person in report.recruiters)
                    person.id: person.name,
                },
                onChanged: (value) => setState(() {
                  _recruiterId = value == _any ? null : value;
                }),
              ),
              _Choice(
                label: 'Source',
                value: _source ?? _any,
                options: {
                  _any: 'All sources',
                  for (final source in report.sources) source: source,
                },
                onChanged: (value) => setState(() {
                  _source = value == _any ? null : value;
                }),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 840 ? 3 : 2;
              final tileWidth =
                  (constraints.maxWidth - (12 * (columns - 1))) / columns;
              final tiles = [
                MetricCard(
                  label: 'Call attempts',
                  value: '${report.attempts}',
                  icon: Icons.phone_outlined,
                  footnote: 'Every dial to this cohort',
                ),
                MetricCard(
                  label: 'Candidates called',
                  value: '${report.candidatesCalled}',
                  icon: Icons.person_outline,
                  footnote: 'People with at least one attempt',
                ),
                MetricCard(
                  label: 'Connected candidates',
                  value: '${report.connectedCandidates}',
                  icon: Icons.phone_in_talk_outlined,
                  accent: MetricAccent.success,
                  footnote: 'People who reached Connected',
                ),
                MetricCard(
                  label: 'Talk time',
                  value: formatDuration(report.talkTime),
                  icon: Icons.timer_outlined,
                  footnote: 'Connected time on those attempts',
                ),
                MetricCard(
                  label: 'Calls per interview',
                  value: formatCallsPerOutcome(report.callsPerInterview),
                  icon: Icons.event_outlined,
                  footnote: 'Attempts ÷ people who reached Interview scheduled',
                ),
                MetricCard(
                  label: 'Calls per joining',
                  value: formatCallsPerOutcome(report.callsPerJoining),
                  icon: Icons.how_to_reg_outlined,
                  footnote: 'Attempts ÷ people who reached Joined',
                ),
              ];
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final tile in tiles)
                    SizedBox(width: tileWidth, child: tile),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          Text('Funnel', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Each count is people in the cohort who reached that stage. Later stages stay inside the earlier counts.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              children: [
                for (final step in report.steps) ...[
                  _FunnelRow(
                    step: step,
                    assigned: assigned,
                    selected: step.stage == _stage,
                    onTap: () => setState(() => _stage = step.stage),
                  ),
                  if (step != report.steps.last) const Divider(height: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Calling activity', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Each bar is call attempts that day. Connected is the line result, not a person count.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          if (report.activity.isEmpty)
            const AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.bar_chart,
                title: 'No calls for this cohort',
                message:
                    'Attempts appear here after someone in the cohort is dialed.',
              ),
            )
          else
            AppCard(child: _ActivityChart(days: report.activity)),
          const SizedBox(height: 20),
          Text('Recruiter contribution', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Attempts count dials. Called, connected, interviews, and joinings count people in that recruiter’s calls.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          if (report.contributions.isEmpty)
            const AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.groups_outlined,
                title: 'No recruiters in this cohort',
                message: 'Assignment owners and callers show up here.',
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 840) {
                  return _ContributionTable(rows: report.contributions);
                }
                return Column(
                  children: [
                    for (final row in report.contributions) ...[
                      _ContributionCard(row: row),
                      const SizedBox(height: 12),
                    ],
                  ],
                );
              },
            ),
          const SizedBox(height: 20),
          Text('Dispositions', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Each bar counts call attempts. A person can appear on more than one bar.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          if (report.dispositions.isEmpty)
            const AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.pie_chart_outline,
                title: 'No dispositions in this view',
                message: 'Saved call results for this cohort show up here.',
              ),
            )
          else
            AppCard(
              child: _DispositionBars(
                rows: report.dispositions,
                total: report.attempts,
              ),
            ),
          const SizedBox(height: 20),
          Text(_stage.label, style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            people.isEmpty
                ? 'Nobody in this cohort has reached this stage.'
                : '${people.length} ${people.length == 1 ? 'candidate' : 'candidates'}',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          if (people.isEmpty)
            const AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.person_search_outlined,
                title: 'No candidates in this stage',
                message: 'Choose another stage or widen the cohort filters.',
              ),
            )
          else
            for (final person in people) ...[
              AppCard(
                onTap: () =>
                    context.push(AppRoutes.candidate(person.candidate.id)),
                child: Row(
                  children: [
                    AvatarInitials(
                      initials: initialsFor(person.candidate.name),
                      size: 36,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(person.candidate.name, style: text.titleSmall),
                          Text(
                            '${person.candidate.phone} · ${person.candidate.source}',
                            style: text.bodySmall,
                          ),
                          Text(
                            '${person.recruiterName} · ${person.furthest.label}',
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
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Future<void> _pickRange(DateTime now) async {
    final today = startOfDay(now);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: today,
      initialDateRange: _customStart != null && _customEnd != null
          ? DateTimeRange(start: _customStart!, end: _customEnd!)
          : DateTimeRange(
              start: today.subtract(const Duration(days: 6)),
              end: today,
            ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _window = AssignmentWindow.custom;
      _customStart = picked.start;
      _customEnd = picked.end;
    });
  }
}

class _FunnelRow extends StatelessWidget {
  const _FunnelRow({
    required this.step,
    required this.assigned,
    required this.selected,
    required this.onTap,
  });

  final FunnelStep step;
  final int assigned;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final conversion = step.stage == JobFunnelStage.assigned
        ? 'Cohort'
        : formatStageConversion(step.conversionPercent);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    step.stage.label,
                    style: text.titleSmall?.copyWith(
                      color: selected ? AppColors.primaryDark : AppColors.text,
                    ),
                  ),
                ),
                Text(conversion, style: text.bodySmall),
                const SizedBox(width: 12),
                Text('${step.count}', style: text.titleSmall),
              ],
            ),
            const SizedBox(height: 6),
            LayoutBuilder(
              builder: (context, constraints) {
                final fraction = assigned == 0 ? 0.0 : step.count / assigned;
                final barWidth = constraints.maxWidth * fraction;
                return Stack(
                  children: [
                    Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.neutralSoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    Container(
                      height: 8,
                      width: barWidth,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary
                            : AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityChart extends StatelessWidget {
  const _ActivityChart({required this.days});

  final List<CallingDay> days;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final peak = days.fold<int>(
      1,
      (max, day) => day.attempts > max ? day.attempts : max,
    );
    return Column(
      children: [
        for (final day in days) ...[
          Row(
            children: [
              SizedBox(
                width: 64,
                child: Text(day.label, style: text.bodySmall),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth * day.attempts / peak;
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        height: 14,
                        width: width < 4 ? 4 : width,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 132,
                child: Text(
                  '${day.attempts} attempts · ${day.connectedCalls} connected',
                  style: text.bodySmall,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _DispositionBars extends StatelessWidget {
  const _DispositionBars({required this.rows, required this.total});

  final List<DispositionCount> rows;
  final int total;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final peak = rows.fold<int>(
      1,
      (max, row) => row.attempts > max ? row.attempts : max,
    );
    return Column(
      children: [
        for (final row in rows) ...[
          Row(
            children: [
              Expanded(child: Text(row.label, style: text.bodyMedium)),
              Text('${row.attempts}', style: text.titleSmall),
            ],
          ),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth * row.attempts / peak;
              return Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  height: 8,
                  width: width < 4 ? 4 : width,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
        ],
        Text(
          '$total call attempts',
          style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _ContributionCard extends StatelessWidget {
  const _ContributionCard({required this.row});

  final RecruiterContribution row;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(row.name, style: text.titleSmall),
          const SizedBox(height: 4),
          Text(
            '${row.attempts} attempts · ${row.candidatesCalled} called',
            style: text.bodyMedium,
          ),
          Text(
            '${row.connectedCandidates} connected · ${formatDuration(row.talkTime)}',
            style: text.bodySmall,
          ),
          Text(
            '${row.interviews} interviews · ${row.joinings} joinings',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ContributionTable extends StatelessWidget {
  const _ContributionTable({required this.rows});

  final List<RecruiterContribution> rows;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final header = text.labelLarge;
    Widget cell(String value, double width, {TextStyle? style}) {
      return SizedBox(
        width: width,
        child: Text(value, style: style ?? text.bodyMedium),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(
                children: [
                  cell('Recruiter', 160, style: header),
                  cell('Attempts', 90, style: header),
                  cell('Called', 80, style: header),
                  cell('Connected', 100, style: header),
                  cell('Talk time', 90, style: header),
                  cell('Interviews', 100, style: header),
                  cell('Joinings', 90, style: header),
                ],
              ),
            ),
            for (final row in rows) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    cell(row.name, 160, style: text.titleSmall),
                    cell('${row.attempts}', 90),
                    cell('${row.candidatesCalled}', 80),
                    cell('${row.connectedCandidates}', 100),
                    cell(formatDuration(row.talkTime), 90),
                    cell('${row.interviews}', 100),
                    cell('${row.joinings}', 90),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

JobSummary? _assignedJob(WidgetRef ref, String jobId) {
  if (ref.watch(portalAccountProvider) == null) return null;
  for (final summary in ref.watch(assignedJobsProvider).jobs) {
    if (summary.job.id == jobId) return summary;
  }
  return null;
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: DropdownButtonFormField<String>(
        key: ValueKey('$label-$value'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final option in options.entries)
            DropdownMenuItem(
              value: option.key,
              child: Text(option.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (selected) {
          if (selected != null) onChanged(selected);
        },
      ),
    );
  }
}

const _any = '__any__';
