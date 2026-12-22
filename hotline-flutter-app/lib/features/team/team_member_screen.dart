import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/metric_card.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_chip.dart';
import '../auth/portal_auth.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/models.dart';
import 'hotline_team.dart';
import 'hotline_team_controller.dart';
import 'team_monitor.dart';
import 'team_monitor_controller.dart';
import 'team_screen.dart';

class TeamMemberScreen extends ConsumerStatefulWidget {
  const TeamMemberScreen({required this.recruiterId, super.key});

  final String recruiterId;

  @override
  ConsumerState<TeamMemberScreen> createState() => _TeamMemberScreenState();
}

class _TeamMemberScreenState extends ConsumerState<TeamMemberScreen> {
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      ref.read(teamMonitorProvider.notifier).tick(DateTime.now());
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
    final recruiterId = widget.recruiterId;
    final snapshot = ref.watch(mockRepositoryProvider);
    final monitor = ref.watch(teamMonitorProvider);
    final recruiter = snapshot.recruiterById(recruiterId);
    final member = monitor.member(recruiterId);
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;

    if (ref.watch(portalAccountProvider) != null) {
      HotlineTeamMember? person;
      for (final row in ref.watch(hotlineTeamProvider).people) {
        if (row.id == recruiterId) person = row;
      }
      if (person != null && person.id != ref.watch(portalAccountProvider)?.id) {
        return ContentFrame(
          child: ListView(
            primary: true,
            padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(person.name, style: text.titleMedium),
                    const SizedBox(height: 4),
                    Text(person.roleLabel, style: text.bodyMedium),
                    if (person.email.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        person.email,
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      }
    }

    if (recruiter == null || member == null) {
      return const ContentFrame(
        child: EmptyState(
          icon: Icons.person_off_outlined,
          title: 'Recruiter not on this monitor',
          message: 'This person is not in the South Pod demo.',
        ),
      );
    }

    final stats = dayStats(snapshot, recruiter.id, monitor.clock);
    final calls =
        snapshot.calls
            .where((call) => call.recruiterId == recruiter.id)
            .toList()
          ..sort((a, b) => b.endedAt.compareTo(a.endedAt));
    final callbacks =
        snapshot.callbacks
            .where(
              (callback) =>
                  callback.recruiterId == recruiter.id &&
                  callback.status == CallbackStatus.open,
            )
            .toList()
          ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    final queue = [
      for (final entry in snapshot.entriesForRecruiter(recruiter.id))
        if (entry.status.isOpen)
          if (snapshot.candidateById(entry.candidateId) case final candidate?)
            (entry, candidate),
    ];

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text(
            '${recruiter.desk?.label ?? recruiter.teamName} · ${recruiter.teamName}. Daily numbers come from shared demo calls. The timeline is the simulated app session, not a live feed.',
            style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          StatusChip(
            label: member.current.status.label,
            tone: monitorTone(member.current.status),
          ),
          const SizedBox(height: 4),
          Text(
            'In status ${formatTimer(member.current.durationUntil(monitor.clock))}',
            style: text.bodySmall,
          ),
          const SizedBox(height: 16),
          _MetricWrap(stats: stats),
          const SizedBox(height: 28),
          const SectionHeader(title: 'Activity timeline'),
          const SizedBox(height: 8),
          _Timeline(spans: member.spans, now: monitor.clock),
          const SizedBox(height: 28),
          const SectionHeader(title: 'Recent calls'),
          const SizedBox(height: 8),
          if (calls.isEmpty)
            const _EmptyLine(
              title: 'No calls yet',
              message: 'Calls recorded for this recruiter will show here.',
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  for (final call in calls.take(5)) ...[
                    _CallLine(call: call, snapshot: snapshot),
                    if (call != calls.take(5).last) const Divider(height: 1),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 28),
          const SectionHeader(title: 'Due callbacks'),
          const SizedBox(height: 8),
          if (callbacks.isEmpty)
            const _EmptyLine(
              title: 'No open callbacks',
              message: 'Scheduled callbacks for this recruiter show here.',
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  for (final callback in callbacks) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        snapshot.candidateById(callback.candidateId)?.name ??
                            'Candidate',
                      ),
                      subtitle: Text(callback.reason),
                      trailing: Text(formatDue(callback.dueAt, monitor.clock)),
                    ),
                    if (callback != callbacks.last) const Divider(height: 1),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 28),
          const SectionHeader(title: 'Assigned queue'),
          const SizedBox(height: 8),
          if (queue.isEmpty)
            const _EmptyLine(
              title: 'Queue is clear',
              message: 'Open assignments for this recruiter show here.',
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(
                children: [
                  for (final item in queue.take(6)) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.$2.name),
                      subtitle: Text(item.$1.category.label),
                      trailing: Text(item.$1.status.label),
                    ),
                    if (item != queue.take(6).last) const Divider(height: 1),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricWrap extends StatelessWidget {
  const _MetricWrap({required this.stats});

  final RecruiterDayStats stats;

  @override
  Widget build(BuildContext context) {
    final cards = [
      (
        'Calls today',
        '${stats.attempts}',
        Icons.phone_outlined,
        MetricAccent.primary,
        'Attempts started today',
      ),
      (
        'Connected calls',
        '${stats.connected}',
        Icons.phone_in_talk_outlined,
        MetricAccent.success,
        'Line result',
      ),
      (
        'Talk time',
        formatDuration(stats.talkTime),
        Icons.timer_outlined,
        MetricAccent.primary,
        'Connected time today',
      ),
      (
        'Interviews scheduled',
        '${stats.interviews}',
        Icons.event_outlined,
        MetricAccent.success,
        'Unique candidates today',
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 840 ? 4 : 2;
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
                  icon: card.$3,
                  accent: card.$4,
                  footnote: card.$5,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.spans, required this.now});

  final List<MonitorSpan> spans;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = spans.fold<int>(
      0,
      (sum, span) => sum + span.durationUntil(now).inSeconds,
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (total == 0)
            Text('No session time yet.', style: text.bodyMedium)
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 14,
                child: Row(
                  children: [
                    for (final span in spans)
                      if (span.durationUntil(now).inSeconds > 0)
                        Expanded(
                          flex: span.durationUntil(now).inSeconds,
                          child: ColoredBox(color: _spanColor(span.status)),
                        ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          for (final span in spans) ...[
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _spanColor(span.status),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(span.status.label, style: text.bodyMedium),
                ),
                Text(
                  formatDuration(span.durationUntil(now)),
                  style: text.bodySmall,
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

class _CallLine extends StatelessWidget {
  const _CallLine({required this.call, required this.snapshot});

  final CallRecord call;
  final DemoSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final name = snapshot.candidateById(call.candidateId)?.name ?? 'Candidate';
    final detail = call.disposition?.label ?? call.outcome.label;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(name),
      subtitle: Text(detail),
      trailing: Text(formatClock(call.endedAt)),
    );
  }
}

class _EmptyLine extends StatelessWidget {
  const _EmptyLine({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: EmptyState(
        compact: true,
        icon: Icons.inbox_outlined,
        title: title,
        message: message,
      ),
    );
  }
}

Color _spanColor(MonitorStatus status) {
  return switch (status) {
    MonitorStatus.available => AppColors.success,
    MonitorStatus.dialing => AppColors.primary,
    MonitorStatus.onCall => AppColors.successText,
    MonitorStatus.afterCall => AppColors.warning,
    MonitorStatus.idle => AppColors.neutralText,
    MonitorStatus.onBreak => AppColors.danger,
    MonitorStatus.offline => AppColors.textMuted,
  };
}
