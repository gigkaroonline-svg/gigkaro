import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_chip.dart';
import '../auth/portal_auth.dart';
import '../session/demo_role_controller.dart';
import 'hotline_work_api.dart';
import 'work_time.dart';
import 'work_time_controller.dart';

String _segmentTitle(WorkSegment segment) {
  final length = formatDuration(
    segment.durationUntil(segment.endedAt ?? DateTime.now()),
  );
  final reason = displayBreakReason(segment.breakReason);
  if (reason.isEmpty) return '${segment.activity.label} · $length';
  return '${segment.activity.label} · $reason · $length';
}

class WorkingTimeScreen extends ConsumerStatefulWidget {
  const WorkingTimeScreen({super.key});

  @override
  ConsumerState<WorkingTimeScreen> createState() => _WorkingTimeScreenState();
}

class _WorkingTimeScreenState extends ConsumerState<WorkingTimeScreen> {
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _clock = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recruiter = ref.watch(currentRecruiterProvider);
    final work = ref.watch(workTimeProvider);
    final signedIn = ref.watch(portalAccountProvider) != null;
    final now = DateTime.now();
    final shift = work.openShiftFor(recruiter.id);
    final segment = shift?.openSegment;
    final summary = summarizeDay(work, recruiter.id, now);
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;
    final onCall = segment?.activity.ownedByCall ?? false;

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text(
            signedIn
                ? 'Hours are saved on your account. Work starts when you open the app and ends when you leave or at the end of the day. Time outside the app is not counted.'
                : 'Work starts automatically while this app is open and ends when you leave or at the end of the day. This screen does not use device monitoring, screenshots, location, or background tracking.',
            style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          if (work.loading && shift == null)
            const AppCard(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else
            _StatusCard(shift: shift, segment: segment, now: now),
          if (segment?.activity == WorkActivity.breakTime) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () =>
                  _run(ref.read(workTimeProvider.notifier).resumeWork),
              icon: const Icon(Icons.play_arrow_outlined),
              label: const Text('Resume work'),
            ),
          ],
          if (onCall) ...[
            const SizedBox(height: 8),
            Text(
              'The open call owns this segment until the disposition is saved.',
              style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
          if (work.error != null) ...[
            const SizedBox(height: 12),
            Text(
              work.error!,
              style: text.bodyMedium?.copyWith(color: AppColors.danger),
            ),
          ],
          if (!signedIn) ...[
            const SizedBox(height: 20),
            Text('Demo activity', style: text.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Mark idle or candidate review locally. These controls do not read the screen.',
              style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed:
                      shift == null ||
                          onCall ||
                          segment?.activity == WorkActivity.breakTime
                      ? null
                      : () => _run(ref.read(workTimeProvider.notifier).markIdle),
                  child: const Text('Mark idle'),
                ),
                OutlinedButton(
                  onPressed:
                      shift == null ||
                          onCall ||
                          segment?.activity == WorkActivity.breakTime
                      ? null
                      : () =>
                            _run(ref.read(workTimeProvider.notifier).markReview),
                  child: const Text('Candidate review'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 28),
          const SectionHeader(title: 'Today'),
          const SizedBox(height: 8),
          _SummaryCard(summary: summary),
          const SizedBox(height: 28),
          const SectionHeader(title: 'Activity timeline'),
          const SizedBox(height: 8),
          if (shift == null)
            AppCard(
              child: EmptyState(
                compact: true,
                icon: Icons.timeline_outlined,
                title: 'No open session',
                message:
                    'Work starts automatically while this app is open.',
              ),
            )
          else
            _Timeline(segments: shift.segments, now: now),
          if (signedIn && recruiter.orgLevel.seesTeam) ...[
            const SizedBox(height: 28),
            const SectionHeader(title: 'Team today'),
            const SizedBox(height: 8),
            const _TeamToday(),
          ],
        ],
      ),
    );
  }

  void _run(Future<bool> Function() action) {
    unawaited(_finish(action));
  }

  Future<void> _finish(Future<bool> Function() action) async {
    final ok = await action();
    if (ok || !mounted) return;
    final message =
        ref.read(workTimeProvider).error ??
        'That change waits until the call segment is finished.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.shift,
    required this.segment,
    required this.now,
  });

  final WorkShift? shift;
  final WorkSegment? segment;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final onBreak = segment?.activity == WorkActivity.breakTime;
    final label = shift == null
        ? 'Off shift'
        : onBreak
        ? 'On break'
        : 'Working';
    final tone = shift == null
        ? StatusTone.neutral
        : onBreak
        ? StatusTone.warning
        : StatusTone.success;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusChip(label: label, tone: tone),
          const SizedBox(height: 12),
          Text(
            shift == null ? '—' : formatTimer(shift!.durationUntil(now)),
            style: text.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Total session time',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          if (segment != null) ...[
            const SizedBox(height: 12),
            Text(segment!.activity.label, style: text.titleMedium),
            if (displayBreakReason(segment!.breakReason).isNotEmpty)
              Text(displayBreakReason(segment!.breakReason), style: text.bodySmall),
            Text(
              formatTimer(segment!.durationUntil(now)),
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final DayTimeSummary summary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SummaryRow(
            label: 'Total session time',
            value: formatDuration(summary.total),
            emphasize: true,
          ),
          const SizedBox(height: 8),
          _SummaryRow(
            label: 'Calling time',
            value: formatDuration(summary.calling),
            caption:
                'Dialing / ringing plus talk time. Already included above.',
          ),
          const Divider(height: 24),
          for (final activity in WorkActivity.values) ...[
            _SummaryRow(
              label: activity.label,
              value: formatDuration(summary.of(activity)),
              color: workActivityColor(activity),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            'Break time is shown on its own row and is not included in the total. Calling time is not added again.',
            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.caption,
    this.color,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final String? caption;
  final Color? color;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (color != null) ...[
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: emphasize ? text.titleSmall : text.bodyMedium),
              if (caption != null)
                Text(
                  caption!,
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        Text(value, style: emphasize ? text.titleMedium : text.bodyMedium),
      ],
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.segments, required this.now});

  final List<WorkSegment> segments;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = segments.fold<int>(
      0,
      (sum, segment) => sum + segment.durationUntil(now).inSeconds,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (total == 0)
            Text(
              'This session just started.',
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 16,
                child: Row(
                  children: [
                    for (final segment in segments)
                      if (segment.durationUntil(now).inSeconds > 0)
                        Expanded(
                          flex: segment.durationUntil(now).inSeconds,
                          child: ColoredBox(
                            color: workActivityColor(segment.activity),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              for (final activity in WorkActivity.values)
                _LegendDot(
                  label: activity.label,
                  color: workActivityColor(activity),
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (final segment in segments) ...[
            const Divider(height: 16),
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: workActivityColor(segment.activity),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _segmentTitle(segment),
                        style: text.bodyMedium,
                      ),
                      Text(
                        '${formatClock(segment.startedAt)} – ${segment.endedAt == null ? 'Now' : formatClock(segment.endedAt!)}',
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  formatDuration(segment.durationUntil(now)),
                  style: text.bodySmall,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TeamToday extends ConsumerWidget {
  const _TeamToday();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final team = ref.watch(hotlineWorkTeamProvider);
    final text = Theme.of(context).textTheme;
    return team.when(
      loading: () => const AppCard(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (_, _) => const AppCard(
        child: EmptyState(
          compact: true,
          icon: Icons.groups_outlined,
          title: 'Team hours unavailable',
          message: 'The working hours for your branch could not be loaded.',
        ),
      ),
      data: (people) {
        if (people.isEmpty) {
          return const AppCard(
            child: EmptyState(
              compact: true,
              icon: Icons.groups_outlined,
              title: 'No one in this branch',
              message: 'People you can see will show their shift here.',
            ),
          );
        }
        return Column(
          children: [
            for (final person in people) ...[
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(person.name, style: text.titleSmall),
                          const SizedBox(height: 4),
                          Text(
                            displayBreakReason(person.breakReason).isEmpty
                                ? '${formatDuration(Duration(seconds: person.todaySeconds))} today'
                                : '${displayBreakReason(person.breakReason)} · ${formatDuration(Duration(seconds: person.todaySeconds))} today',
                            style: text.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusChip(
                      label: person.statusLabel,
                      tone: switch (person.status) {
                        'on_call' => StatusTone.info,
                        'break' => StatusTone.warning,
                        'working' => StatusTone.success,
                        _ => StatusTone.neutral,
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

Color workActivityColor(WorkActivity activity) {
  return switch (activity) {
    WorkActivity.dialing => AppColors.primary,
    WorkActivity.talk => AppColors.success,
    WorkActivity.afterCall => AppColors.warning,
    WorkActivity.review => AppColors.primaryDark,
    WorkActivity.breakTime => AppColors.danger,
    WorkActivity.idle => AppColors.neutralText,
  };
}
