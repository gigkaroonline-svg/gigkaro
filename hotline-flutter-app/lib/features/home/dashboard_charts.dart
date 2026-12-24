import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../data/models/call_disposition.dart';
import '../home/home_view.dart';
import 'productivity.dart';

class HourlyCallsChart extends StatelessWidget {
  const HourlyCallsChart({required this.hours, super.key});

  final List<HourCount> hours;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final peak = hours.fold<int>(
      0,
      (max, hour) => hour.attempts > max ? hour.attempts : max,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Calls by hour', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Each bar is the hour the attempt started.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          if (peak == 0)
            Text(
              'No calls in this period.',
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            )
          else
            SizedBox(
              height: 160,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final hour in hours)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: _HourBar(hour: hour, peak: peak),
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

class _HourBar extends StatelessWidget {
  const _HourBar({required this.hour, required this.peak});

  final HourCount hour;
  final int peak;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: hour.attempts == 0
                ? const SizedBox(width: double.infinity)
                : FractionallySizedBox(
                    heightFactor: (hour.attempts / peak).clamp(0.04, 1),
                    widthFactor: 1,
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                          ),
                          child: SizedBox.expand(),
                        ),
                        if (hour.connected > 0)
                          FractionallySizedBox(
                            heightFactor: (hour.connected / hour.attempts)
                                .clamp(0.08, 1),
                            widthFactor: 1,
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.success,
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(6),
                                ),
                              ),
                              child: SizedBox.expand(),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          hour.hour % 2 == 0 ? hourLabel(hour.hour) : '',
          maxLines: 1,
          overflow: TextOverflow.clip,
          style: text.bodySmall?.copyWith(fontSize: 10),
        ),
      ],
    );
  }
}

class OutcomeChart extends StatelessWidget {
  const OutcomeChart({required this.statuses, super.key});

  final List<StatusCount> statuses;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final peak = statuses.fold<int>(
      0,
      (max, item) => item.count > max ? item.count : max,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Call status', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Statuses saved on calls in this period.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          if (peak == 0)
            Text(
              'No status saved in this period.',
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            )
          else
            for (final item in statuses) ...[
              Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      item.status.label,
                      maxLines: 2,
                      style: text.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 4,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        minHeight: 10,
                        value: item.count == 0 ? 0 : item.count / peak,
                        backgroundColor: AppColors.neutralSoft,
                        color: _statusColor(item.status),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${item.count}',
                      textAlign: TextAlign.end,
                      style: text.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

Color _statusColor(CallDisposition status) {
  return switch (status) {
    CallDisposition.interested ||
    CallDisposition.inProgression => AppColors.success,
    CallDisposition.notInterested ||
    CallDisposition.notRelevant ||
    CallDisposition.wrongNumber ||
    CallDisposition.dnd ||
    CallDisposition.alreadyEmployed => AppColors.danger,
    CallDisposition.notReachable ||
    CallDisposition.ringingNotReachable ||
    CallDisposition.switchedOff ||
    CallDisposition.salaryIssue ||
    CallDisposition.locationIssue => AppColors.warning,
    CallDisposition.callbackRequested => AppColors.primary,
    CallDisposition.schedule ||
    CallDisposition.interviewScheduled ||
    CallDisposition.interviewCompleted ||
    CallDisposition.joined ||
    CallDisposition.notJoined => AppColors.primaryDark,
  };
}

void showMetricDetail(BuildContext context, MetricView metric) {
  final text = Theme.of(context).textTheme;
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(metric.label, style: text.titleLarge),
              const SizedBox(height: 4),
              Text(metric.value, style: text.headlineMedium),
              const SizedBox(height: 12),
              Text(metric.detail, style: text.bodyMedium),
              const SizedBox(height: 12),
              for (final line in metric.detailLines)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(line, style: text.bodyMedium),
                ),
            ],
          ),
        ),
      );
    },
  );
}
