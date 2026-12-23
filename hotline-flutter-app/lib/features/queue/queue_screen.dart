import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/content_frame.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../core/widgets/metric_card.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/calling_queue.dart';
import '../auth/portal_auth.dart';
import '../call/call_session_controller.dart';
import '../dialer/place_call.dart';
import '../offline/connection_banner.dart';
import '../session/demo_role_controller.dart';
import 'hotline_queue_controller.dart';
import 'queue_board.dart';
import 'queue_card.dart';
import 'queue_detail.dart';
import 'queue_detail_screen.dart';

class QueueScreen extends ConsumerStatefulWidget {
  const QueueScreen({super.key});

  @override
  ConsumerState<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends ConsumerState<QueueScreen> {
  var _ready = false;
  var _query = const QueueQuery();
  String? _selectedId;
  final _search = TextEditingController();
  Timer? _searchTimer;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 420), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _applyLiveQuery(QueueQuery query) {
    _searchTimer?.cancel();
    ref
        .read(hotlineQueueProvider.notifier)
        .applyList(
          category: query.category?.name,
          clearCategory: query.category == null,
          search: query.search,
          metric: query.metric.apiValue,
        );
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(portalAccountProvider);
    final live = ref.watch(hotlineQueueProvider);
    final useLive = account != null;
    final snapshot = ref.watch(mockRepositoryProvider);
    final recruiter = ref.watch(currentRecruiterProvider);
    final now = DateTime.now();
    final board = useLive
        ? live.boardFor(_query)
        : buildQueueBoard(
            snapshot: snapshot,
            recruiterId: recruiter.id,
            now: now,
            query: _query,
          );
    final selected = _selectedId == null
        ? null
        : useLive
        ? live.rowById(_selectedId!)
        : queueRowFor(
            snapshot: snapshot,
            recruiterId: recruiter.id,
            candidateId: _selectedId!,
          );
    final ready = useLive ? !live.loading || live.rows.isNotEmpty : _ready;

    return ContentFrame(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 840;
          final blocked = ref.watch(callSessionProvider).blocksNewCall;
          final list = _QueueList(
            ready: ready,
            board: board,
            query: _query,
            now: now,
            search: _search,
            selectedId: wide ? _selectedId : null,
            showDetailInline: wide && selected != null,
            error: useLive ? live.error : null,
            onRetry: useLive
                ? () => ref.read(hotlineQueueProvider.notifier).reload()
                : null,
            total: useLive ? live.total : board.rows.length,
            loadingMore: useLive && live.loadingMore,
            onLoadMore: useLive && live.hasMore
                ? () => ref.read(hotlineQueueProvider.notifier).loadMore()
                : null,
            onQuery: (query) {
              setState(() => _query = query);
              if (useLive) _applyLiveQuery(query);
            },
            onSearch: (value) {
              final next = _query.copyWith(search: value);
              setState(() => _query = next);
              if (!useLive) return;
              _searchTimer?.cancel();
              _searchTimer = Timer(
                const Duration(milliseconds: 350),
                () => _applyLiveQuery(next),
              );
            },
            onOpen: (row) => _open(context, row, wide),
            onMetric: (metric) =>
                context.push('${AppRoutes.queue}/lists/${metric.name}'),
            onCall: (row) => handOffQueue(
              context,
              ref,
              rows: board.rows,
              focusId: row.candidate.id,
              label: _query.category?.label ?? 'My queue',
              portal: useLive,
            ),
            onStart: board.callable.isEmpty
                ? null
                : () => handOffQueue(
                    context,
                    ref,
                    rows: board.rows,
                    label: _query.category?.label ?? 'My queue',
                    portal: useLive,
                  ),
          );
          final queueList = useLive
              ? RefreshIndicator(
                  onRefresh: () =>
                      ref.read(hotlineQueueProvider.notifier).reload(),
                  child: list,
                )
              : list;

          if (!wide || selected == null) return queueList;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: queueList),
                const SizedBox(width: 16),
                SizedBox(
                  width: 360,
                  child: QueueDetailCard(
                    row: selected,
                    now: now,
                    onCall: blocked
                        ? null
                        : () => handOffQueue(
                            context,
                            ref,
                            rows: board.rows,
                            focusId: selected.candidate.id,
                            label: _query.category?.label ?? 'My queue',
                            portal: useLive,
                          ),
                    onUpdateStatus: () =>
                        openQueueStatusUpdate(context, ref, selected),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _open(BuildContext context, QueueRow row, bool wide) {
    if (wide) {
      setState(() => _selectedId = row.candidate.id);
      return;
    }
    context.push('${AppRoutes.queue}/candidates/${row.candidate.id}');
  }
}

class _QueueList extends StatelessWidget {
  const _QueueList({
    required this.ready,
    required this.board,
    required this.query,
    required this.now,
    required this.search,
    required this.selectedId,
    required this.showDetailInline,
    this.error,
    this.onRetry,
    this.total = 0,
    this.loadingMore = false,
    this.onLoadMore,
    required this.onQuery,
    required this.onSearch,
    required this.onOpen,
    required this.onMetric,
    required this.onCall,
    required this.onStart,
  });

  final bool ready;
  final QueueBoard board;
  final QueueQuery query;
  final DateTime now;
  final TextEditingController search;
  final String? selectedId;
  final bool showDetailInline;
  final String? error;
  final VoidCallback? onRetry;
  final int total;
  final bool loadingMore;
  final VoidCallback? onLoadMore;
  final ValueChanged<QueueQuery> onQuery;
  final ValueChanged<String> onSearch;
  final ValueChanged<QueueRow> onOpen;
  final ValueChanged<QueueMetric> onMetric;
  final ValueChanged<QueueRow> onCall;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final padding = showDetailInline ? 0.0 : 16.0;
    final shown = board.rows.length;
    final countLabel = total > shown
        ? '$shown of $total candidates'
        : plural(shown, 'candidate', 'candidates');
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (onLoadMore != null && notification.metrics.extentAfter < 480) {
          onLoadMore!();
        }
        return false;
      },
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text('My queue', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Work one list at a time. Calls and outcomes update this progress.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          const ConnectionActionNote(message: phoneServiceNote),
          if (!ready)
            const _LoadingPreview()
          else if (error != null && board.pending == 0 && board.rows.isEmpty)
            AppCard(
              child: EmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'Queue could not load',
                message: error!,
                action: onRetry == null
                    ? null
                    : TextButton(
                        onPressed: onRetry,
                        child: const Text('Try again'),
                      ),
              ),
            )
          else ...[
            if (error != null) ...[
              Text(
                error!,
                style: text.bodyMedium?.copyWith(color: AppColors.danger),
              ),
              const SizedBox(height: 12),
            ],
            _Metrics(board: board, onSelected: onMetric),
            const SizedBox(height: 12),
            _Progress(board: board),
            const SizedBox(height: 16),
            TextField(
              controller: search,
              onChanged: onSearch,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search name, role, company, or number',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            FilterBar<QueueCategory?>(
              selected: query.category,
              onSelected: (category) => onQuery(
                category == null
                    ? query.copyWith(clearCategory: true)
                    : query.copyWith(category: category),
              ),
              options: [
                FilterOption(value: null, label: 'All ${board.openCount}'),
                for (final count in board.categoryCounts)
                  FilterOption(
                    value: count.category,
                    label: '${count.category.label} ${count.count}',
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Text(countLabel, style: text.titleMedium)),
                FilledButton.icon(
                  onPressed: onStart,
                  icon: const Icon(Icons.play_arrow_outlined),
                  label: const Text('Start calling'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (board.openCount == 0)
              const AppCard(
                child: EmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'Queue is clear',
                  message:
                      'No candidates are waiting on this recruiter. Completed calls stay in today’s progress.',
                ),
              )
            else if (board.rows.isEmpty)
              AppCard(
                child: EmptyState(
                  icon: query.hasNarrowing
                      ? Icons.search_off_outlined
                      : Icons.filter_alt_outlined,
                  title: query.hasNarrowing
                      ? 'No matching candidates'
                      : 'Nothing in ${query.category?.label ?? 'this list'}',
                  message: query.hasNarrowing
                      ? 'Try another name or number.'
                      : 'This category has no one left to call.',
                  action: query.hasNarrowing || query.category != null
                      ? TextButton(
                          onPressed: () {
                            search.clear();
                            onQuery(const QueueQuery());
                          },
                          child: const Text('Clear filters'),
                        )
                      : null,
                ),
              )
            else
              for (final row in board.rows) ...[
                QueueCandidateCard(
                  row: row,
                  now: now,
                  selected: selectedId == row.candidate.id,
                  onOpen: () => onOpen(row),
                  onCall: () => onCall(row),
                ),
                const SizedBox(height: 12),
              ],
            if (loadingMore)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ],
      ),
    );
  }
}

class _Metrics extends StatelessWidget {
  const _Metrics({required this.board, required this.onSelected});

  final QueueBoard board;
  final ValueChanged<QueueMetric> onSelected;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      (
        QueueMetric.pending,
        '${board.pending}',
        Icons.list_alt_outlined,
        MetricAccent.primary,
        'Still on the live list',
      ),
      (
        QueueMetric.completedToday,
        '${board.completedToday}',
        Icons.check_circle_outline,
        MetricAccent.success,
        'Closed from the queue',
      ),
      (
        QueueMetric.callbacksDue,
        '${board.callbacksDue}',
        Icons.schedule_outlined,
        MetricAccent.warning,
        'Due before midnight',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720 ? 3 : 2;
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
                        child: MetricCard(
                          label: metrics[start + column].$1.label,
                          value: metrics[start + column].$2,
                          icon: metrics[start + column].$3,
                          accent: metrics[start + column].$4,
                          footnote: metrics[start + column].$5,
                          onTap: () => onSelected(metrics[start + column].$1),
                        ),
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

class _Progress extends StatelessWidget {
  const _Progress({required this.board});

  final QueueBoard board;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = board.pending + board.completedToday;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Session progress', style: text.titleSmall)),
              Text(
                total == 0
                    ? 'Nothing queued'
                    : '${board.completedToday} of $total closed',
                style: text.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : board.sessionProgress,
              minHeight: 8,
              backgroundColor: AppColors.primarySoft,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingPreview extends StatelessWidget {
  const _LoadingPreview();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading queue',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 720 ? 3 : 2;
              const gap = 12.0;
              return Column(
                children: [
                  for (var start = 0; start < 3; start += columns) ...[
                    if (start > 0) const SizedBox(height: gap),
                    Row(
                      children: [
                        for (
                          var column = 0;
                          column < columns && start + column < 3;
                          column++
                        ) ...[
                          if (column > 0) const SizedBox(width: gap),
                          const Expanded(child: _Bone(height: 92)),
                        ],
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          const _Bone(height: 72),
          const SizedBox(height: 16),
          const _Bone(height: 48),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Bone(height: 32, width: 64),
              _Bone(height: 32, width: 108),
              _Bone(height: 32, width: 96),
              _Bone(height: 32, width: 88),
            ],
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Expanded(child: _Bone(height: 18)),
              SizedBox(width: 12),
              _Bone(height: 40, width: 148),
            ],
          ),
          const SizedBox(height: 12),
          for (var index = 0; index < 3; index++) ...[
            const _QueueBone(),
            if (index < 2) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _QueueBone extends StatelessWidget {
  const _QueueBone();

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      child: Row(
        children: [
          _Bone(height: 44, width: 44, round: true),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Bone(height: 14, width: 160),
                SizedBox(height: 8),
                _Bone(height: 12, width: 220),
              ],
            ),
          ),
          SizedBox(width: 12),
          _Bone(height: 36, width: 72),
        ],
      ),
    );
  }
}

class _Bone extends StatelessWidget {
  const _Bone({required this.height, this.width, this.round = false});

  final double height;
  final double? width;
  final bool round;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.neutralSoft,
        borderRadius: BorderRadius.circular(
          round ? height / 2 : AppSpacing.radius,
        ),
      ),
    );
  }
}
