import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../home/productivity.dart';
import 'call_analytics.dart';

class CallsOverTimeChart extends StatelessWidget {
  const CallsOverTimeChart({
    required this.buckets,
    required this.grain,
    required this.onGrain,
    required this.onBucket,
    super.key,
  });

  final List<TimeBucket> buckets;
  final AnalyticsGrain grain;
  final ValueChanged<AnalyticsGrain> onGrain;
  final ValueChanged<TimeBucket> onBucket;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final attempts = buckets.fold<int>(
      0,
      (sum, bucket) => sum + bucket.attempts,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Calls and connections', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Each point is call attempts that started in that ${grain.label.toLowerCase()}. Connected is the line result, not a person count.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final option in AnalyticsGrain.values)
                ChoiceChip(
                  label: Text(option.label),
                  selected: option == grain,
                  onSelected: (_) => onGrain(option),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _Legend(
            items: [
              _LegendItem('Attempts', AppColors.primarySoft),
              _LegendItem('Connected', AppColors.success),
            ],
          ),
          const SizedBox(height: 16),
          if (attempts == 0)
            const AnalyticsChartEmpty(
              message: 'No calls match these filters for this range.',
            )
          else
            _VerticalBars(buckets: buckets, onBucket: onBucket),
        ],
      ),
    );
  }
}

class DispositionChart extends StatelessWidget {
  const DispositionChart({
    required this.slices,
    required this.totalAttempts,
    required this.onSlice,
    super.key,
  });

  final List<DispositionSlice> slices;
  final int totalAttempts;
  final ValueChanged<DispositionSlice> onSlice;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final peak = slices.fold<int>(
      0,
      (max, slice) => slice.attempts > max ? slice.attempts : max,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Disposition distribution', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Each bar counts call attempts with that disposition. A person can appear more than once.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          if (totalAttempts == 0 || slices.isEmpty)
            const AnalyticsChartEmpty(message: 'No dispositions in this view.')
          else
            for (final slice in slices) ...[
              _DispositionBar(
                slice: slice,
                peak: peak,
                totalAttempts: totalAttempts,
                onTap: () => onSlice(slice),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class HourActivityChart extends StatelessWidget {
  const HourActivityChart({
    required this.hours,
    required this.onHour,
    super.key,
  });

  final List<HourSlice> hours;
  final ValueChanged<HourSlice> onHour;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final attempts = hours.fold<int>(0, (sum, hour) => sum + hour.calls.length);
    final peak = hours.fold<int>(
      0,
      (max, hour) => hour.hour.attempts > max ? hour.hour.attempts : max,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hour of day', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'The hour the attempt started. Connected sits inside the attempt bar.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          _Legend(
            items: [
              _LegendItem('Attempts', AppColors.primarySoft),
              _LegendItem('Connected', AppColors.success),
            ],
          ),
          const SizedBox(height: 16),
          if (attempts == 0)
            const AnalyticsChartEmpty(message: 'No calls match these filters.')
          else
            SizedBox(
              height: 180,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _Axis(peak: peak),
                  const SizedBox(width: 8),
                  for (final hour in hours)
                    Expanded(
                      child: _HourBar(
                        slice: hour,
                        peak: peak,
                        onTap: () => onHour(hour),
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

class AnalyticsChartEmpty extends StatelessWidget {
  const AnalyticsChartEmpty({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      compact: true,
      icon: Icons.insights_outlined,
      title: 'Nothing to chart',
      message: message,
    );
  }
}

class _VerticalBars extends StatelessWidget {
  const _VerticalBars({required this.buckets, required this.onBucket});

  final List<TimeBucket> buckets;
  final ValueChanged<TimeBucket> onBucket;

  @override
  Widget build(BuildContext context) {
    final peak = buckets.fold<int>(
      0,
      (max, bucket) => bucket.attempts > max ? bucket.attempts : max,
    );
    final scroll = buckets.length > 10;
    return SizedBox(
      height: 200,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _Axis(peak: peak),
          const SizedBox(width: 8),
          Expanded(
            child: scroll
                ? SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (final bucket in buckets)
                          _TimeBar(
                            bucket: bucket,
                            peak: peak,
                            onTap: () => onBucket(bucket),
                          ),
                      ],
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final bucket in buckets)
                        Expanded(
                          child: _TimeBar(
                            bucket: bucket,
                            peak: peak,
                            onTap: () => onBucket(bucket),
                            expand: true,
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

class _TimeBar extends StatelessWidget {
  const _TimeBar({
    required this.bucket,
    required this.peak,
    required this.onTap,
    this.expand = false,
  });

  final TimeBucket bucket;
  final int peak;
  final VoidCallback onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tip =
        '${bucket.label}\n${bucket.attempts} attempts\n${bucket.connected} connected';
    final bar = Column(
      children: [
        Expanded(
          child: _AttemptStack(
            attempts: bucket.attempts,
            connected: bucket.connected,
            peak: peak,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          bucket.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(fontSize: 10),
        ),
      ],
    );
    return Semantics(
      button: true,
      label: tip.replaceAll('\n', ', '),
      child: Tooltip(
        message: tip,
        child: InkWell(
          onTap: onTap,
          child: expand
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: bar,
                )
              : SizedBox(width: 52, child: bar),
        ),
      ),
    );
  }
}

class _HourBar extends StatelessWidget {
  const _HourBar({
    required this.slice,
    required this.peak,
    required this.onTap,
  });

  final HourSlice slice;
  final int peak;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tip =
        '${hourLabel(slice.hour.hour)}\n${slice.hour.attempts} attempts\n${slice.hour.connected} connected';
    return Semantics(
      button: true,
      label: tip.replaceAll('\n', ', '),
      child: Tooltip(
        message: tip,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              children: [
                Expanded(
                  child: _AttemptStack(
                    attempts: slice.hour.attempts,
                    connected: slice.hour.connected,
                    peak: peak,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  slice.hour.hour % 2 == 0 ? hourLabel(slice.hour.hour) : '',
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: text.bodySmall?.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AttemptStack extends StatelessWidget {
  const _AttemptStack({
    required this.attempts,
    required this.connected,
    required this.peak,
  });

  final int attempts;
  final int connected;
  final int peak;

  @override
  Widget build(BuildContext context) {
    if (attempts == 0 || peak == 0) {
      return const SizedBox(width: double.infinity);
    }
    return Align(
      alignment: Alignment.bottomCenter,
      child: FractionallySizedBox(
        heightFactor: (attempts / peak).clamp(0.06, 1),
        widthFactor: 1,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
              ),
              child: SizedBox.expand(),
            ),
            if (connected > 0)
              FractionallySizedBox(
                heightFactor: (connected / attempts).clamp(0.08, 1),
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
    );
  }
}

class _DispositionBar extends StatelessWidget {
  const _DispositionBar({
    required this.slice,
    required this.peak,
    required this.totalAttempts,
    required this.onTap,
  });

  final DispositionSlice slice;
  final int peak;
  final int totalAttempts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final share = totalAttempts == 0
        ? 0
        : ((slice.attempts / totalAttempts) * 100).round();
    final tip =
        '${slice.label}\n${slice.attempts} attempts\n$share% of attempts';
    return Semantics(
      button: true,
      label: tip.replaceAll('\n', ', '),
      child: Tooltip(
        message: tip,
        child: InkWell(
          onTap: onTap,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 520;
              final bar = ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 12,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: peak == 0
                        ? 0
                        : (slice.attempts / peak).clamp(0.04, 1),
                    heightFactor: 1,
                    child: ColoredBox(color: AppColors.primary),
                  ),
                ),
              );
              final count = Text('${slice.attempts}', style: text.labelLarge);
              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${slice.label} · $share%', style: text.bodyMedium),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(child: bar),
                        const SizedBox(width: 8),
                        count,
                      ],
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  SizedBox(
                    width: 168,
                    child: Text(
                      slice.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: bar),
                  const SizedBox(width: 8),
                  SizedBox(width: 36, child: count),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Axis extends StatelessWidget {
  const _Axis({required this.peak});

  final int peak;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10);
    final mid = peak <= 1 ? '' : '${(peak / 2).round()}';
    return SizedBox(
      width: 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('$peak', style: style),
          const Spacer(),
          if (mid.isNotEmpty) Text(mid, style: style),
          if (mid.isNotEmpty) const Spacer(),
          Text('0', style: style),
          const SizedBox(height: 18),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.items});

  final List<_LegendItem> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: item.color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 6),
              Text(item.label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
      ],
    );
  }
}

class _LegendItem {
  const _LegendItem(this.label, this.color);

  final String label;
  final Color color;
}
