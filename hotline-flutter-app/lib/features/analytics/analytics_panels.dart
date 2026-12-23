import 'package:flutter/material.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/models/models.dart';
import '../home/productivity.dart';
import 'call_analytics.dart';

class BreakdownTable extends StatelessWidget {
  const BreakdownTable({
    required this.title,
    required this.caption,
    required this.nameLabel,
    required this.rows,
    required this.sort,
    required this.ascending,
    required this.onSort,
    required this.onRow,
    this.emptyTitle = 'No rows in this view',
    this.emptyMessage = 'Nothing in the shared calls matches these filters.',
    super.key,
  });

  final String title;
  final String caption;
  final String nameLabel;
  final List<GroupRow> rows;
  final BreakdownColumn sort;
  final bool ascending;
  final ValueChanged<BreakdownColumn> onSort;
  final ValueChanged<GroupRow> onRow;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: text.titleLarge),
        const SizedBox(height: 4),
        Text(
          caption,
          style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        if (rows.isEmpty)
          AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.table_rows_outlined,
              title: emptyTitle,
              message: emptyMessage,
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Column(
                children: [
                  _Header(
                    nameLabel: nameLabel,
                    sort: sort,
                    ascending: ascending,
                    onSort: onSort,
                  ),
                  for (final row in rows) ...[
                    const Divider(height: 1),
                    InkWell(
                      onTap: () => onRow(row),
                      child: _DataRow(row: row),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.nameLabel,
    required this.sort,
    required this.ascending,
    required this.onSort,
  });

  final String nameLabel;
  final BreakdownColumn sort;
  final bool ascending;
  final ValueChanged<BreakdownColumn> onSort;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          _SortButton(
            width: 200,
            label: nameLabel,
            column: BreakdownColumn.name,
            sort: sort,
            ascending: ascending,
            onSort: onSort,
          ),
          _SortButton(
            width: 88,
            label: 'Attempts',
            column: BreakdownColumn.attempts,
            sort: sort,
            ascending: ascending,
            onSort: onSort,
          ),
          _SortButton(
            width: 96,
            label: 'Connected',
            column: BreakdownColumn.connected,
            sort: sort,
            ascending: ascending,
            onSort: onSort,
          ),
          _SortButton(
            width: 72,
            label: 'Rate',
            column: BreakdownColumn.rate,
            sort: sort,
            ascending: ascending,
            onSort: onSort,
          ),
          _SortButton(
            width: 72,
            label: 'Talk',
            column: BreakdownColumn.talk,
            sort: sort,
            ascending: ascending,
            onSort: onSort,
          ),
          _SortButton(
            width: 96,
            label: 'Interested',
            column: BreakdownColumn.interested,
            sort: sort,
            ascending: ascending,
            onSort: onSort,
          ),
          _SortButton(
            width: 100,
            label: 'Interviews',
            column: BreakdownColumn.interviews,
            sort: sort,
            ascending: ascending,
            onSort: onSort,
          ),
          _SortButton(
            width: 88,
            label: 'Joinings',
            column: BreakdownColumn.joinings,
            sort: sort,
            ascending: ascending,
            onSort: onSort,
          ),
        ],
      ),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({
    required this.width,
    required this.label,
    required this.column,
    required this.sort,
    required this.ascending,
    required this.onSort,
  });

  final double width;
  final String label;
  final BreakdownColumn column;
  final BreakdownColumn sort;
  final bool ascending;
  final ValueChanged<BreakdownColumn> onSort;

  @override
  Widget build(BuildContext context) {
    final active = sort == column;
    final icon = active
        ? (ascending ? Icons.arrow_upward : Icons.arrow_downward)
        : null;
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: () => onSort(column),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: active ? AppColors.primaryDark : null,
                  ),
                ),
              ),
              if (icon != null) ...[
                const SizedBox(width: 2),
                Icon(icon, size: 14, color: AppColors.primaryDark),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({required this.row});

  final GroupRow row;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final metrics = row.metrics;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 200,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.title, style: text.titleSmall),
                if (row.subtitle != null)
                  Text(row.subtitle!, style: text.bodySmall),
              ],
            ),
          ),
          _Cell('${metrics.attempts}', 88),
          _Cell('${metrics.connected}', 96),
          _Cell(formatConnectionRate(metrics.connectionRate), 72),
          _Cell(formatDuration(metrics.talkTime), 72),
          _Cell('${metrics.interestedCandidates}', 96),
          _Cell('${metrics.interviewsScheduled}', 100),
          _Cell('${metrics.joinings}', 88),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.value, this.width);

  final String value;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
    );
  }
}

void showAnalyticsRecords(
  BuildContext context, {
  required String title,
  required String detail,
  required DemoSnapshot snapshot,
  required List<CallRecord> calls,
}) {
  final ordered = [...calls]
    ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final text = Theme.of(context).textTheme;
      return FractionallySizedBox(
        heightFactor: 0.72,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.titleLarge),
              const SizedBox(height: 4),
              Text(
                detail,
                style: text.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ordered.isEmpty
                    ? const EmptyState(
                        icon: Icons.phone_disabled_outlined,
                        title: 'No matching calls',
                        message:
                            'This slice has no attempts in the current filters.',
                      )
                    : ListView(
                        children: [
                          for (final call in ordered)
                            _RecordTile(call: call, snapshot: snapshot),
                        ],
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.call, required this.snapshot});

  final CallRecord call;
  final DemoSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final candidate =
        snapshot.candidateById(call.candidateId)?.name ?? 'Candidate';
    final recruiter =
        snapshot.recruiterById(call.recruiterId)?.name ?? 'Recruiter';
    final job = snapshot.jobById(call.jobId);
    final result = call.disposition?.label ?? call.outcome.label;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(candidate),
      subtitle: Text(
        '$recruiter · ${job?.title ?? 'Job'}\n$result · ${job?.company ?? 'Company'}',
      ),
      isThreeLine: true,
      trailing: Text(formatSchedule(call.startedAt)),
    );
  }
}

Future<void> showExportPreviewDialog(
  BuildContext context, {
  required DemoSnapshot snapshot,
  required CallAnalyticsReport report,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => _ExportDialog(snapshot: snapshot, report: report),
  );
}

class _ExportDialog extends StatefulWidget {
  const _ExportDialog({required this.snapshot, required this.report});

  final DemoSnapshot snapshot;
  final CallAnalyticsReport report;

  @override
  State<_ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<_ExportDialog> {
  late final TextEditingController _name = TextEditingController(
    text: analyticsReportName(widget.report.period),
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preview = buildExportPreview(
      widget.snapshot,
      widget.report,
      reportName: _name.text,
    );
    final text = Theme.of(context).textTheme;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Export preview', style: text.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Preview only. Nothing is saved, downloaded, or sent to a report service.',
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _name,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Report name'),
                ),
                const SizedBox(height: 16),
                Text('Filters', style: text.titleSmall),
                const SizedBox(height: 8),
                for (final line in preview.filters)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(line, style: text.bodyMedium),
                  ),
                const SizedBox(height: 12),
                Text(
                  preview.totalAttempts == 0
                      ? 'Sample rows'
                      : 'Sample rows · ${preview.sampleRows.length} of ${preview.totalAttempts} attempts',
                  style: text.titleSmall,
                ),
                const SizedBox(height: 8),
                if (preview.sampleRows.isEmpty)
                  Text(
                    'No rows match these filters.',
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  )
                else
                  for (final row in preview.sampleRows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(row, style: text.bodyMedium),
                    ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String recordDetail(SliceMetrics metrics) {
  return '${metrics.attempts} call attempts · ${metrics.connected} connected · ${formatConnectionRate(metrics.connectionRate)} connection rate. Interested ${metrics.interestedCandidates}, interviews ${metrics.interviewsScheduled}, and joinings ${metrics.joinings} are unique candidates.';
}
