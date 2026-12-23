import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/content_frame.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/call_disposition.dart';
import '../auth/portal_auth.dart';
import '../call/call_session_controller.dart';
import '../session/demo_role_controller.dart';
import 'hotline_queue_api.dart';
import 'hotline_queue_controller.dart';
import 'queue_board.dart';
import 'queue_card.dart';
import 'queue_detail_screen.dart';

class QueueMetricScreen extends ConsumerStatefulWidget {
  const QueueMetricScreen({required this.metricName, super.key});

  final String metricName;

  @override
  ConsumerState<QueueMetricScreen> createState() => _QueueMetricScreenState();
}

class _QueueMetricScreenState extends ConsumerState<QueueMetricScreen> {
  final _search = TextEditingController();
  var _loading = false;
  var _loadingMore = false;
  var _page = 1;
  var _hasMore = false;
  String? _error;
  CallDisposition? _status;
  List<QueueRow> _liveRows = const [];

  QueueMetric? get _metric {
    for (final metric in QueueMetric.values) {
      if (metric.name == widget.metricName) return metric;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    final account = ref.read(portalAccountProvider);
    if (account != null && _metric != null) {
      _load(account.accessToken);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load(String token) async {
    final metric = _metric;
    if (metric == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final payload = await ref.read(hotlineQueueApiProvider).list(
        token: token,
        page: 1,
        limit: 50,
        metric: metric.apiValue,
        disposition: _status?.name,
      );
      if (!mounted) return;
      ref.read(queueRowLookupProvider.notifier).remember(payload.rows);
      setState(() {
        _loading = false;
        _liveRows = payload.rows;
        _page = payload.page == 0 ? 1 : payload.page;
        _hasMore = payload.hasMore;
      });
    } on HotlineQueueException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'These candidates could not be loaded.';
      });
    }
  }

  Future<void> _loadMore(String token) async {
    final metric = _metric;
    if (metric == null || _loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final payload = await ref.read(hotlineQueueApiProvider).list(
        token: token,
        page: _page + 1,
        limit: 50,
        metric: metric.apiValue,
        disposition: _status?.name,
      );
      if (!mounted) return;
      ref.read(queueRowLookupProvider.notifier).remember(payload.rows);
      final seen = _liveRows.map((row) => row.entry.id).toSet();
      setState(() {
        _loadingMore = false;
        _liveRows = [
          ..._liveRows,
          for (final row in payload.rows)
            if (seen.add(row.entry.id)) row,
        ];
        _page = payload.page == 0 ? _page + 1 : payload.page;
        _hasMore = payload.hasMore;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final metric = _metric;
    final text = Theme.of(context).textTheme;
    if (metric == null) {
      return const ContentFrame(
        child: EmptyState(
          icon: Icons.filter_alt_off_outlined,
          title: 'Unknown list',
          message: 'This queue group is not available.',
        ),
      );
    }

    final account = ref.watch(portalAccountProvider);
    final now = DateTime.now();
    final rows = account == null
        ? buildQueueBoard(
            snapshot: ref.watch(mockRepositoryProvider),
            recruiterId: ref.watch(currentRecruiterProvider).id,
            now: now,
            query: QueueQuery(
              metric: metric,
              outcome: _status?.label,
            ),
          ).rows
        : _liveRows;
    final query = _search.text.trim().toLowerCase();
    final shown = [
      for (final row in rows)
        if (query.isEmpty ||
            row.candidate.name.toLowerCase().contains(query) ||
            row.candidate.phone.toLowerCase().contains(query) ||
            row.job.title.toLowerCase().contains(query) ||
            row.job.company.toLowerCase().contains(query))
          row,
    ];
    final blocked = ref.watch(callSessionProvider).blocksNewCall;

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(metric.label, style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            _blurb(metric),
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search name, phone, job, or company',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          if (metric == QueueMetric.completedToday) ...[
            const SizedBox(height: 12),
            FilterBar<CallDisposition?>(
              selected: _status,
              onSelected: (status) {
                setState(() => _status = status);
                final token = account?.accessToken;
                if (token != null) _load(token);
              },
              options: [
                const FilterOption(value: null, label: 'All statuses'),
                for (final status in CallDisposition.values)
                  FilterOption(value: status, label: status.label),
              ],
            ),
          ],
          const SizedBox(height: 16),
          if (_loading && shown.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null && shown.isEmpty)
            AppCard(
              child: EmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'List could not load',
                message: _error!,
                action: account == null
                    ? null
                    : TextButton(
                        onPressed: () => _load(account.accessToken),
                        child: const Text('Try again'),
                      ),
              ),
            )
          else if (shown.isEmpty)
            AppCard(
              child: EmptyState(
                icon: Icons.person_search_outlined,
                title: query.isEmpty && _status == null
                    ? 'No candidates'
                    : 'No matching candidates',
                message: _status != null
                    ? 'Nobody completed today is marked ${_status!.label}.'
                    : query.isEmpty
                    ? 'Nobody is in ${metric.label.toLowerCase()} right now.'
                    : 'Try another name or number.',
              ),
            )
          else ...[
            Text(
              plural(shown.length, 'candidate', 'candidates'),
              style: text.titleMedium,
            ),
            const SizedBox(height: 12),
            for (final row in shown) ...[
              QueueCandidateCard(
                row: row,
                now: now,
                onOpen: () {
                  ref.read(queueRowLookupProvider.notifier).remember([row]);
                  context.push(
                    '${AppRoutes.queue}/candidates/${row.candidate.id}',
                  );
                },
                onCall: blocked
                    ? null
                    : () => handOffQueue(
                        context,
                        ref,
                        rows: shown,
                        focusId: row.candidate.id,
                        label: metric.label,
                        portal: account != null,
                      ),
              ),
              const SizedBox(height: 12),
            ],
            if (_hasMore && account != null)
              OutlinedButton(
                onPressed: _loadingMore
                    ? null
                    : () => _loadMore(account.accessToken),
                child: Text(_loadingMore ? 'Loading…' : 'Load more'),
              ),
          ],
        ],
      ),
    );
  }

  String _blurb(QueueMetric metric) {
    return switch (metric) {
      QueueMetric.pending => 'Candidates still waiting on your live list.',
      QueueMetric.completedToday => 'Candidates closed from the queue today.',
      QueueMetric.callbacksDue => 'Candidates with a callback due before midnight.',
    };
  }
}
