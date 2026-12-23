import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/activity_row.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/candidate_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../core/widgets/metric_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/activity_session.dart';
import '../../data/models/callback.dart';
import '../../data/models/calling_queue.dart';
import '../auth/portal_auth.dart';
import '../callbacks/callback_board.dart';
import '../callbacks/hotline_callback_controller.dart';
import '../call/call_actions.dart';
import '../call/call_session.dart';
import '../call/call_session_controller.dart';
import '../session/demo_role_controller.dart';
import '../queue/hotline_queue_controller.dart';
import '../queue/queue_board.dart';
import '../queue/queue_card.dart';
import '../queue/queue_detail_screen.dart';
import 'dashboard_charts.dart';
import 'home_activity.dart';
import 'home_stats.dart';
import 'home_view.dart';
import 'productivity.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(homeViewProvider);
    final account = ref.watch(portalAccountProvider);
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final period = ref.watch(dashboardSelectionProvider).resolve(DateTime.now());
    final stats = account == null ? null : ref.watch(homeStatsProvider);
    final metrics = account == null
        ? switch (view) {
            RecruiterHomeView(:final metrics) => metrics,
            ManagerHomeView(:final metrics) => metrics,
          }
        : stats!.when(
            data: (data) => recruiterMetricViews(data.toReport(period)),
            loading: () => recruiterMetricViews(emptyProductivity(period)),
            error: (_, _) => recruiterMetricViews(emptyProductivity(period)),
          );

    return ContentFrame(
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (account != null && notification.metrics.extentAfter < 480) {
            ref.read(homeActivityProvider.notifier).loadMore();
          }
          return false;
        },
        child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 8, padding, 32),
        children: [
          _Greeting(view: view),
          const SizedBox(height: 20),
          _MetricGrid(metrics: metrics),
          const SizedBox(height: 28),
          switch (view) {
            RecruiterHomeView() => _RecruiterBody(view: view),
            ManagerHomeView() => _ManagerBody(view: view),
          },
        ],
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.view});

  final HomeView view;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final recruiter = view.recruiter;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                view.greeting,
                style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
              ),
              Text(
                recruiter.name,
                key: const Key('home-recruiter-name'),
                style: text.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                '${recruiter.title} · ${recruiter.city} · ${recruiter.teamName}',
                style: text.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        AvatarInitials(initials: initialsFor(recruiter.name), size: 48),
      ],
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.metrics});

  final List<MetricView> metrics;

  Widget _metricCard(BuildContext context, MetricView metric) {
    return MetricCard(
      label: metric.label,
      value: metric.value,
      footnote: metric.footnote,
      icon: metric.icon,
      accent: metric.accent,
      onTap: metric.detail.isEmpty
          ? null
          : () => showMetricDetail(context, metric),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 900 ? 4 : (width >= 280 ? 2 : 1);
        const gap = 12.0;
        return Column(
          children: [
            for (var start = 0; start < metrics.length; start += columns) ...[
              if (start > 0) const SizedBox(height: gap),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (
                      var column = 0;
                      column < columns && start + column < metrics.length;
                      column++
                    ) ...[
                      if (column > 0) const SizedBox(width: gap),
                      Expanded(
                        child: _metricCard(context, metrics[start + column]),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _RecruiterBody extends ConsumerWidget {
  const _RecruiterBody({required this.view});

  final RecruiterHomeView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(portalAccountProvider);
    final period = ref.watch(dashboardSelectionProvider).resolve(DateTime.now());
    final stats = account == null ? null : ref.watch(homeStatsProvider);
    final report = account == null
        ? view.report
        : stats!.maybeWhen(
            data: (data) => data.toReport(period),
            orElse: () => emptyProductivity(period),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _PeriodSelector(),
        const SizedBox(height: 12),
        _StartCalling(),
        const SizedBox(height: 28),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 860;
            final charts = wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: HourlyCallsChart(hours: report.hours),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: OutcomeChart(statuses: report.statuses),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      HourlyCallsChart(hours: report.hours),
                      const SizedBox(height: 16),
                      OutcomeChart(statuses: report.statuses),
                    ],
                  );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                charts,
                const SizedBox(height: 28),
                _UpNext(view: view),
                const SizedBox(height: 28),
                _Callbacks(view: view),
                const SizedBox(height: 28),
                HomeActivitySection(items: view.activity),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PeriodSelector extends ConsumerWidget {
  const _PeriodSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selection = ref.watch(dashboardSelectionProvider);
    const rows = [
      [DashboardPreset.today, DashboardPreset.yesterday],
      [DashboardPreset.week, DashboardPreset.month],
      [DashboardPreset.custom],
    ];
    return Column(
      key: const Key('home-period-filters'),
      children: [
        for (var index = 0; index < rows.length; index++) ...[
          if (index > 0) const SizedBox(height: 8),
          Row(
            children: [
              for (var chip = 0; chip < rows[index].length; chip++) ...[
                if (chip > 0) const SizedBox(width: 8),
                Expanded(
                  child: _PeriodChip(
                    label: rows[index][chip].label,
                    selected: selection.preset == rows[index][chip],
                    onTap: () => _select(context, ref, rows[index][chip]),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _select(
    BuildContext context,
    WidgetRef ref,
    DashboardPreset preset,
  ) async {
    if (preset != DashboardPreset.custom) {
      ref.read(dashboardSelectionProvider.notifier).select(preset);
      return;
    }
    final now = DateTime.now();
    final current = ref.read(dashboardSelectionProvider);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
      initialDateRange: current.customStart == null || current.customEnd == null
          ? DateTimeRange(start: startOfDay(now), end: startOfDay(now))
          : DateTimeRange(start: current.customStart!, end: current.customEnd!),
    );
    if (picked == null) return;
    ref
        .read(dashboardSelectionProvider.notifier)
        .setCustom(picked.start, picked.end);
  }
}

class _PeriodChip extends StatelessWidget {
  const _PeriodChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primarySoft : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 40,
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: selected ? AppColors.primaryDark : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StartCalling extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: () => _start(context, ref),
        icon: const Icon(Icons.play_arrow_outlined),
        label: const Text('Start calling'),
      ),
    );
  }

  void _start(BuildContext context, WidgetRef ref) {
    final account = ref.read(portalAccountProvider);
    if (account != null) {
      final live = ref.read(hotlineQueueProvider);
      final board = live.boardFor(const QueueQuery());
      if (live.loading && live.rows.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your queue is still loading.')),
        );
        return;
      }
      if (board.callable.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No one is waiting in your queue.')),
        );
        return;
      }
      handOffQueue(
        context,
        ref,
        rows: board.rows,
        label: 'My queue',
        portal: true,
      );
      return;
    }
    final recruiter = ref.read(currentRecruiterProvider);
    final board = buildQueueBoard(
      snapshot: ref.read(mockRepositoryProvider),
      recruiterId: recruiter.id,
      now: DateTime.now(),
      query: const QueueQuery(),
    );
    if (board.callable.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No one is waiting in your queue.')),
      );
      return;
    }
    handOffQueue(context, ref, rows: board.rows, label: 'My queue');
  }
}

List<QueueRow> _liveUpNextRows(HotlineQueueState live) {
  final waiting = [
    for (final row in live.rows)
      if (row.entry.status == QueueEntryStatus.waiting) row,
  ]..sort((a, b) {
    final attempts = a.entry.attemptCount.compareTo(b.entry.attemptCount);
    if (attempts != 0) return attempts;
    return a.entry.priority.compareTo(b.entry.priority);
  });
  return waiting.take(3).toList();
}

List<CallbackPreview> _liveCallbacks(List<PortalCallback> items) {
  final now = DateTime.now();
  final open = [
    for (final item in items)
      if (item.status == CallbackStatus.open) item,
  ]..sort((a, b) => a.dueAt.compareTo(b.dueAt));
  return [
    for (final item in open.take(4))
      CallbackPreview(
        candidateId: item.id,
        jobId: item.id,
        name: item.candidateName,
        reason: item.reason,
        whenLabel: formatDue(item.dueAt, now),
        tone: item.dueAt.isBefore(now) ? StatusTone.warning : StatusTone.info,
        toneLabel: item.dueAt.isBefore(now) ? 'Overdue' : 'Scheduled',
        phone: item.phone,
        jobTitle: item.jobTitle,
        company: item.company,
        portal: true,
      ),
  ];
}

class _UpNext extends ConsumerWidget {
  const _UpNext({required this.view});

  final RecruiterHomeView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(callSessionProvider);
    final account = ref.watch(portalAccountProvider);
    final live = ref.watch(hotlineQueueProvider);
    final rows = account == null ? const <QueueRow>[] : _liveUpNextRows(live);
    final previews = account == null ? view.upNext : const <CandidatePreview>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Up next',
          actionLabel: 'Queue',
          onAction: () => context.go(AppRoutes.queue),
        ),
        const SizedBox(height: 8),
        if (account != null && live.loading && live.rows.isEmpty)
          const AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.hourglass_empty,
              title: 'Loading queue',
              message: 'Pulling the people waiting on your list.',
            ),
          )
        else if (account != null && rows.isEmpty)
          const AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.list_alt_outlined,
              title: 'Queue is clear',
              message: 'No waiting candidates on your lists right now.',
            ),
          )
        else if (account != null)
          for (var index = 0; index < rows.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            _QueueUpNext(row: rows[index], session: session),
          ]
        else if (previews.isEmpty)
          const AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.list_alt_outlined,
              title: 'Queue is clear',
              message: 'No waiting candidates on your lists right now.',
            ),
          )
        else
          for (var index = 0; index < previews.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            _CandidateTile(preview: previews[index], session: session),
          ],
      ],
    );
  }
}

class _QueueUpNext extends ConsumerWidget {
  const _QueueUpNext({required this.row, required this.session});

  final QueueRow row;
  final CallSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inThisCall =
        session.blocksNewCall && session.candidateId == row.candidate.id;
    return QueueCandidateCard(
      row: row,
      now: DateTime.now(),
      onOpen: () => context.push(
        '${AppRoutes.queue}/candidates/${row.candidate.id}',
      ),
      onCall: inThisCall
          ? null
          : () {
              ref.read(hotlineQueueProvider.notifier).start(row.candidate.id);
              startSimulatedCall(
                context,
                ref,
                candidateId: row.candidate.id,
                jobId: row.job.id,
                rawPhone: row.candidate.phone,
                candidateName: row.candidate.name,
                jobTitle: row.job.title,
                company: row.job.company,
              );
            },
    );
  }
}

class _CandidateTile extends ConsumerWidget {
  const _CandidateTile({required this.preview, required this.session});

  final CandidatePreview preview;
  final CallSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inThisCall =
        session.blocksNewCall && session.candidateId == preview.candidateId;
    return CandidateCard(
      name: preview.name,
      phone: preview.phone,
      meta: preview.meta,
      chipLabel: preview.chipLabel,
      chipTone: preview.chipTone,
      callLabel: inThisCall ? 'In call' : 'Call',
      onCall: inThisCall
          ? null
          : () {
              if (preview.portal) {
                ref
                    .read(hotlineQueueProvider.notifier)
                    .start(preview.candidateId);
              }
              startSimulatedCall(
                context,
                ref,
                candidateId: preview.candidateId,
                jobId: preview.jobId,
                rawPhone: preview.portal ? preview.phone : null,
                candidateName: preview.portal ? preview.name : null,
                jobTitle: preview.portal ? preview.jobTitle : null,
                company: preview.portal ? preview.company : null,
              );
            },
      onTap: () => context.push(
        preview.portal
            ? '${AppRoutes.queue}/candidates/${preview.candidateId}'
            : AppRoutes.candidate(preview.candidateId),
      ),
    );
  }
}

class _Callbacks extends ConsumerWidget {
  const _Callbacks({required this.view});

  final RecruiterHomeView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(portalAccountProvider);
    final live = ref.watch(hotlineCallbacksProvider);
    final previews = account == null
        ? view.callbacks
        : _liveCallbacks(live.items);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Upcoming callbacks',
          actionLabel: 'See all',
          onAction: () => context.go(AppRoutes.callbacks),
        ),
        const SizedBox(height: 8),
        if (account != null && live.loading && live.items.isEmpty)
          const AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.hourglass_empty,
              title: 'Loading callbacks',
              message: 'Pulling the callbacks on your list.',
            ),
          )
        else if (previews.isEmpty)
          const AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.schedule_outlined,
              title: 'No open callbacks',
              message: 'Scheduled follow-ups will show up here.',
            ),
          )
        else
          for (var index = 0; index < previews.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            _CallbackCard(preview: previews[index]),
          ],
      ],
    );
  }
}

class _CallbackCard extends ConsumerWidget {
  const _CallbackCard({required this.preview});

  final CallbackPreview preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final session = ref.watch(callSessionProvider);
    final inThisCall =
        session.blocksNewCall && session.candidateId == preview.candidateId;
    final role = [
      preview.jobTitle,
      preview.company,
    ].where((part) => part.isNotEmpty).join(' · ');
    void open() {
      context.push(
        preview.portal
            ? '${AppRoutes.queue}/candidates/${preview.candidateId}'
            : AppRoutes.candidate(preview.candidateId),
      );
    }

    return AppCard(
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(preview.name, style: text.titleMedium),
          const SizedBox(height: 2),
          Text(
            role.isEmpty ? preview.phone : role,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(preview.reason, style: text.bodySmall),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusChip(
                label: preview.whenLabel,
                tone: preview.tone,
                icon: Icons.schedule_outlined,
              ),
              StatusChip(label: preview.toneLabel, tone: preview.tone),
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
                    onPressed: inThisCall
                        ? null
                        : () {
                            if (preview.portal) {
                              ref
                                  .read(hotlineQueueProvider.notifier)
                                  .start(preview.candidateId);
                            }
                            startSimulatedCall(
                              context,
                              ref,
                              candidateId: preview.candidateId,
                              jobId: preview.jobId,
                              rawPhone: preview.portal ? preview.phone : null,
                              candidateName: preview.portal
                                  ? preview.name
                                  : null,
                              jobTitle: preview.portal
                                  ? preview.jobTitle
                                  : null,
                              company: preview.portal ? preview.company : null,
                            );
                          },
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
                    onPressed: open,
                    child: const Text('View profile'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ManagerBody extends StatelessWidget {
  const _ManagerBody({required this.view});

  final ManagerHomeView view;

  @override
  Widget build(BuildContext context) {
    return HomeActivitySection(items: view.activity);
  }
}

class HomeActivitySection extends ConsumerStatefulWidget {
  const HomeActivitySection({required this.items, super.key});

  final List<ActivityPreview> items;

  @override
  ConsumerState<HomeActivitySection> createState() =>
      _HomeActivitySectionState();
}

class _HomeActivitySectionState extends ConsumerState<HomeActivitySection> {
  ActivityKind? _filter;

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(portalAccountProvider);
    final live = account == null ? null : ref.watch(homeActivityProvider);
    final source = live == null
        ? widget.items
        : activityFromCalls(live.calls, DateTime.now());
    final visible = _filter == null
        ? source
        : source.where((item) => item.kind == _filter).toList();
    final loading = live?.loading ?? false;
    final loadingMore = live?.loadingMore ?? false;
    final failed = live?.error != null;
    if (live != null &&
        live.hasMore &&
        !live.loading &&
        !live.loadingMore &&
        live.error == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final position = Scrollable.maybeOf(context)?.position;
        if (position != null &&
            position.hasContentDimensions &&
            position.extentAfter < 480) {
          ref.read(homeActivityProvider.notifier).loadMore();
        }
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Recent activity'),
        const SizedBox(height: 8),
        FilterBar<ActivityKind?>(
          selected: _filter,
          onSelected: (value) => setState(() => _filter = value),
          options: const [
            FilterOption(value: null, label: 'All'),
            FilterOption(value: ActivityKind.call, label: 'Calls'),
            FilterOption(value: ActivityKind.note, label: 'Notes'),
          ],
        ),
        const SizedBox(height: 8),
        if (loading && visible.isEmpty)
          const AppCard(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (visible.isEmpty)
          AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.history,
              title: 'Nothing in this view',
              message: failed
                  ? 'Recent activity could not be loaded.'
                  : 'Nothing was recorded in this period.',
            ),
          )
        else
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              children: [
                for (var index = 0; index < visible.length; index++) ...[
                  if (index > 0) const ActivityDivider(),
                  ActivityRow(
                    icon: visible[index].kind == ActivityKind.call
                        ? Icons.phone_outlined
                        : Icons.sticky_note_2_outlined,
                    iconColor: visible[index].kind == ActivityKind.call
                        ? AppColors.primary
                        : AppColors.warning,
                    title: visible[index].title,
                    subtitle: visible[index].subtitle,
                    timeLabel: visible[index].timeLabel,
                    onTap: _open(context, visible[index]),
                  ),
                ],
              ],
            ),
          ),
        if (loadingMore)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  VoidCallback? _open(BuildContext context, ActivityPreview item) {
    final queueId = item.queueItemId;
    if (item.portal) {
      if (queueId == null || queueId.isEmpty) return null;
      return () => context.push('${AppRoutes.queue}/candidates/$queueId');
    }
    if (item.candidateId.isEmpty) return null;
    return () => context.push(AppRoutes.candidate(item.candidateId));
  }
}
