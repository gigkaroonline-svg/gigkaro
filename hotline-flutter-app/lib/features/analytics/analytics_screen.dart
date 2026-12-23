import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/filter_bar.dart';
import '../../core/widgets/metric_card.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/models.dart';
import '../home/productivity.dart';
import 'analytics_charts.dart';
import 'analytics_panels.dart';
import 'call_analytics.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  AnalyticsQuery _draft = const AnalyticsQuery();
  AnalyticsQuery _applied = const AnalyticsQuery();
  AnalyticsGrain _grain = AnalyticsGrain.day;
  BreakdownColumn _recruiterSort = BreakdownColumn.attempts;
  BreakdownColumn _companySort = BreakdownColumn.attempts;
  BreakdownColumn _jobSort = BreakdownColumn.attempts;
  bool _recruiterAscending = false;
  bool _companyAscending = false;
  bool _jobAscending = false;

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(mockRepositoryProvider);
    final now = DateTime.now();
    final report = buildCallAnalytics(
      snapshot: snapshot,
      query: _applied,
      now: now,
      grain: _grain,
    );
    final choices = analyticsChoices(snapshot);
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;
    final pending = !_draft.sameAs(_applied);

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text(
            'Counts use the same call records as the rest of Hotline. Attempts count every dial. Interested candidates, interviews, and joinings count each person once.',
            style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          _Filters(
            draft: _draft,
            choices: choices,
            pending: pending,
            showing: report.period.label,
            onChanged: (query) => setState(() => _draft = query),
            onCustomRange: _pickRange,
            onApply: () => setState(() => _applied = _draft),
            onClear: () => setState(() {
              _draft = const AnalyticsQuery();
              _applied = const AnalyticsQuery();
            }),
            onExport: () => showExportPreviewDialog(
              context,
              snapshot: snapshot,
              report: report,
            ),
          ),
          const SizedBox(height: 16),
          _MetricGrid(
            report: report,
            onAttempts: () => _open(
              'Call attempts',
              recordDetail(report.totals),
              report.calls,
            ),
            onConnected: () =>
                _open('Connected calls', recordDetail(report.totals), [
                  for (final call in report.calls)
                    if (call.outcome == CallOutcome.connected) call,
                ]),
            onInterested: () => _open(
              'Interested candidates',
              _uniqueDetail(
                report.totals.interestedCandidates,
                report.interestedNames,
              ),
              [
                for (final call in report.calls)
                  if (call.disposition == CallDisposition.interested) call,
              ],
            ),
            onInterviews: () => _open(
              'Interviews scheduled',
              _uniqueDetail(
                report.totals.interviewsScheduled,
                report.interviewNames,
              ),
              [
                for (final call in report.calls)
                  if (call.disposition == CallDisposition.interviewScheduled)
                    call,
              ],
            ),
            onJoinings: () => _open(
              'Joinings',
              _uniqueDetail(report.totals.joinings, report.joiningNames),
              [
                for (final call in report.calls)
                  if (call.disposition == CallDisposition.joined) call,
              ],
            ),
          ),
          const SizedBox(height: 16),
          CallsOverTimeChart(
            buckets: report.series,
            grain: _grain,
            onGrain: (grain) => setState(() => _grain = grain),
            onBucket: (bucket) => _open(
              bucket.label,
              '${bucket.attempts} call attempts · ${bucket.connected} connected',
              bucket.calls,
            ),
          ),
          const SizedBox(height: 16),
          DispositionChart(
            slices: report.dispositions,
            totalAttempts: report.totals.attempts,
            onSlice: (slice) => _open(
              slice.label,
              '${slice.attempts} call attempts with this disposition',
              slice.calls,
            ),
          ),
          const SizedBox(height: 16),
          HourActivityChart(
            hours: report.hours,
            onHour: (hour) => _open(
              hourLabel(hour.hour.hour),
              '${hour.hour.attempts} call attempts · ${hour.hour.connected} connected',
              hour.calls,
            ),
          ),
          const SizedBox(height: 28),
          BreakdownTable(
            title: 'Recruiter comparison',
            caption:
                'Attempts and connected calls count dials. Interested, interviews, and joinings count unique candidates in that row. Recruiters with no matching attempts stay listed.',
            nameLabel: 'Recruiter',
            rows: sortBreakdown(
              report.recruiters,
              _recruiterSort,
              ascending: _recruiterAscending,
            ),
            sort: _recruiterSort,
            ascending: _recruiterAscending,
            onSort: (column) => _toggle(
              column,
              _recruiterSort,
              _recruiterAscending,
              (sort, ascending) {
                _recruiterSort = sort;
                _recruiterAscending = ascending;
              },
            ),
            onRow: (row) =>
                _open(row.title, recordDetail(row.metrics), row.calls),
          ),
          const SizedBox(height: 28),
          BreakdownTable(
            title: 'Companies',
            caption:
                'Calls grouped by the job’s company, from the same filtered attempts.',
            nameLabel: 'Company',
            rows: sortBreakdown(
              report.companies,
              _companySort,
              ascending: _companyAscending,
            ),
            sort: _companySort,
            ascending: _companyAscending,
            onSort: (column) => _toggle(
              column,
              _companySort,
              _companyAscending,
              (sort, ascending) {
                _companySort = sort;
                _companyAscending = ascending;
              },
            ),
            onRow: (row) =>
                _open(row.title, recordDetail(row.metrics), row.calls),
            emptyTitle: 'No companies in this view',
          ),
          const SizedBox(height: 28),
          BreakdownTable(
            title: 'Jobs',
            caption:
                'Calls grouped by job. The company is shown under the job title.',
            nameLabel: 'Job',
            rows: sortBreakdown(
              report.jobs,
              _jobSort,
              ascending: _jobAscending,
            ),
            sort: _jobSort,
            ascending: _jobAscending,
            onSort: (column) =>
                _toggle(column, _jobSort, _jobAscending, (sort, ascending) {
                  _jobSort = sort;
                  _jobAscending = ascending;
                }),
            onRow: (row) =>
                _open(row.title, recordDetail(row.metrics), row.calls),
            emptyTitle: 'No jobs in this view',
          ),
        ],
      ),
    );
  }

  String _uniqueDetail(int count, List<String> names) {
    final people = plural(count, 'unique candidate', 'unique candidates');
    if (names.isEmpty) return people;
    return '$people · ${names.join(', ')}';
  }

  void _toggle(
    BreakdownColumn column,
    BreakdownColumn current,
    bool ascending,
    void Function(BreakdownColumn sort, bool ascending) apply,
  ) {
    setState(() {
      if (current == column) {
        apply(column, !ascending);
      } else {
        apply(column, column == BreakdownColumn.name);
      }
    });
  }

  void _open(String title, String detail, List<CallRecord> calls) {
    final snapshot = ref.read(mockRepositoryProvider);
    showAnalyticsRecords(
      context,
      title: title,
      detail: detail,
      snapshot: snapshot,
      calls: calls,
    );
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final current = _draft.range;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
      initialDateRange: current.customStart == null || current.customEnd == null
          ? DateTimeRange(start: startOfDay(now), end: startOfDay(now))
          : DateTimeRange(start: current.customStart!, end: current.customEnd!),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _draft = _draft.copy(
        range: DashboardSelection(
          preset: DashboardPreset.custom,
          customStart: picked.start,
          customEnd: picked.end,
        ),
      );
    });
  }
}

class _Filters extends StatelessWidget {
  const _Filters({
    required this.draft,
    required this.choices,
    required this.pending,
    required this.showing,
    required this.onChanged,
    required this.onCustomRange,
    required this.onApply,
    required this.onClear,
    required this.onExport,
  });

  final AnalyticsQuery draft;
  final AnalyticsChoices choices;
  final bool pending;
  final String showing;
  final ValueChanged<AnalyticsQuery> onChanged;
  final VoidCallback onCustomRange;
  final VoidCallback onApply;
  final VoidCallback onClear;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Filters', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Showing $showing. Apply updates the charts and tables.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          if (pending) ...[
            const SizedBox(height: 4),
            Text(
              'Filters are not applied yet.',
              style: text.bodySmall?.copyWith(color: AppColors.warningText),
            ),
          ],
          const SizedBox(height: 12),
          FilterBar<DashboardPreset>(
            selected: draft.range.preset,
            onSelected: (preset) {
              if (preset == DashboardPreset.custom) {
                onCustomRange();
                return;
              }
              onChanged(draft.copy(range: DashboardSelection(preset: preset)));
            },
            options: [
              for (final preset in DashboardPreset.values)
                FilterOption(value: preset, label: preset.label),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _Choice(
                label: 'Recruiter',
                value: draft.recruiterId ?? analyticsAny,
                options: {
                  analyticsAny: 'All recruiters',
                  for (final person in choices.recruiters)
                    person.id: person.name,
                },
                onChanged: (value) => onChanged(
                  draft.copy(recruiterId: value == analyticsAny ? null : value),
                ),
              ),
              _Choice(
                label: 'HM / SHM',
                value: draft.desk?.name ?? analyticsAny,
                options: {
                  analyticsAny: 'HM and SHM',
                  for (final desk in HiringDesk.values) desk.name: desk.label,
                },
                onChanged: (value) => onChanged(
                  draft.copy(
                    desk: value == analyticsAny
                        ? null
                        : HiringDesk.values.byName(value),
                  ),
                ),
              ),
              _Choice(
                label: 'Job',
                value: draft.jobId ?? analyticsAny,
                options: {
                  analyticsAny: 'All jobs',
                  for (final job in choices.jobs) job.id: job.title,
                },
                onChanged: (value) => onChanged(
                  draft.copy(jobId: value == analyticsAny ? null : value),
                ),
              ),
              _Choice(
                label: 'Company',
                value: draft.company ?? analyticsAny,
                options: {
                  analyticsAny: 'All companies',
                  for (final company in choices.companies) company: company,
                },
                onChanged: (value) => onChanged(
                  draft.copy(company: value == analyticsAny ? null : value),
                ),
              ),
              _Choice(
                label: 'Location',
                value: draft.location ?? analyticsAny,
                options: {
                  analyticsAny: 'All locations',
                  for (final city in choices.locations) city: city,
                },
                onChanged: (value) => onChanged(
                  draft.copy(location: value == analyticsAny ? null : value),
                ),
              ),
              _Choice(
                label: 'Candidate source',
                value: draft.source ?? analyticsAny,
                options: {
                  analyticsAny: 'All sources',
                  for (final source in choices.sources) source: source,
                },
                onChanged: (value) => onChanged(
                  draft.copy(source: value == analyticsAny ? null : value),
                ),
              ),
              _Choice(
                label: 'Disposition',
                value: draft.disposition?.name ?? analyticsAny,
                options: {
                  analyticsAny: 'All dispositions',
                  for (final disposition in CallDisposition.values)
                    disposition.name: disposition.label,
                },
                onChanged: (value) => onChanged(
                  draft.copy(
                    disposition: value == analyticsAny
                        ? null
                        : CallDisposition.values.byName(value),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                key: const Key('apply-filters'),
                onPressed: onApply,
                child: const Text('Apply filters'),
              ),
              OutlinedButton(
                key: const Key('clear-filters'),
                onPressed: onClear,
                child: const Text('Clear'),
              ),
              OutlinedButton(
                key: const Key('export-preview'),
                onPressed: onExport,
                child: const Text('Export preview'),
              ),
            ],
          ),
        ],
      ),
    );
  }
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

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({
    required this.report,
    required this.onAttempts,
    required this.onConnected,
    required this.onInterested,
    required this.onInterviews,
    required this.onJoinings,
  });

  final CallAnalyticsReport report;
  final VoidCallback onAttempts;
  final VoidCallback onConnected;
  final VoidCallback onInterested;
  final VoidCallback onInterviews;
  final VoidCallback onJoinings;

  @override
  Widget build(BuildContext context) {
    final totals = report.totals;
    final cards = [
      (
        'Call attempts',
        '${totals.attempts}',
        'Every dial in this view',
        Icons.phone_outlined,
        MetricAccent.primary,
        onAttempts,
      ),
      (
        'Connected calls',
        '${totals.connected}',
        'Line result, not people',
        Icons.phone_in_talk_outlined,
        MetricAccent.success,
        onConnected,
      ),
      (
        'Connection rate',
        formatConnectionRate(totals.connectionRate),
        'Connected ÷ attempts',
        Icons.insights_outlined,
        MetricAccent.success,
        onAttempts,
      ),
      (
        'Talk time',
        formatDuration(totals.talkTime),
        'Connected minutes',
        Icons.timer_outlined,
        MetricAccent.primary,
        onConnected,
      ),
      (
        'Interested candidates',
        '${totals.interestedCandidates}',
        'Unique candidates',
        Icons.thumb_up_outlined,
        MetricAccent.success,
        onInterested,
      ),
      (
        'Interviews scheduled',
        '${totals.interviewsScheduled}',
        'Unique candidates',
        Icons.event_outlined,
        MetricAccent.primary,
        onInterviews,
      ),
      (
        'Joinings',
        '${totals.joinings}',
        'Unique candidates',
        Icons.celebration_outlined,
        MetricAccent.success,
        onJoinings,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : (constraints.maxWidth >= 560 ? 2 : 1);
        const gap = 12.0;
        final cardWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards)
              SizedBox(
                width: cardWidth,
                child: MetricCard(
                  label: card.$1,
                  value: card.$2,
                  footnote: card.$3,
                  icon: card.$4,
                  accent: card.$5,
                  onTap: card.$6,
                ),
              ),
          ],
        );
      },
    );
  }
}
