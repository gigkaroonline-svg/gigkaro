import 'dart:async';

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
import '../../data/models/recruiter.dart';
import '../auth/portal_auth.dart';
import '../offline/connectivity.dart';
import 'portal_team.dart';
import 'team_monitor.dart';
import 'team_monitor_controller.dart';

class TeamScreen extends ConsumerStatefulWidget {
  const TeamScreen({super.key});

  @override
  ConsumerState<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends ConsumerState<TeamScreen> {
  final _search = TextEditingController();
  Timer? _clock;
  String? _team;
  HiringDesk? _desk;
  MonitorStatus? _status;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (ref.read(portalAccountProvider) != null) return;
      if (ref.read(connectivityProvider).blocksNetwork) return;
      ref.read(teamMonitorProvider.notifier).tick(DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _clock = null;
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(portalAccountProvider) != null) {
      return const PortalTeamScreen();
    }
    final snapshot = ref.watch(mockRepositoryProvider);
    final monitor = ref.watch(teamMonitorProvider);
    final query = TeamMonitorQuery(
      search: _search.text,
      teamName: _team,
      desk: _desk,
      status: _status,
    );
    final rows = monitorRows(
      snapshot: snapshot,
      monitor: monitor,
      query: query,
    );
    final summary = summarizeMonitor(monitor.members);
    final teams = {
      for (final person in monitor.members)
        ?snapshot.recruiterById(person.recruiterId)?.teamName,
    }.toList()..sort();
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;
    final offline = ref.watch(connectivityProvider).blocksNetwork;

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text(
            'A local demo of app-session status for the South Pod. Online is the count of people in a session. It is not a separate status, and nothing here is a live monitor.',
            style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Run demo'),
                  subtitle: Text(
                    offline
                        ? 'Connect to the internet to refresh live team status.'
                        : 'Plays a fixed sequence of status changes on this device.',
                  ),
                  value: monitor.demoRunning,
                  onChanged: offline
                      ? null
                      : (value) => ref
                            .read(teamMonitorProvider.notifier)
                            .setDemo(value),
                ),
                Text(
                  'Last refreshed ${formatSchedule(monitor.lastRefreshed)}',
                  style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SummaryGrid(
            summary: summary,
            selected: _status,
            onStatus: (status) => setState(() => _status = status),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search recruiter',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MenuFilter(
                label: _team ?? 'Team',
                onSelected: (value) => setState(() {
                  _team = value == _any ? null : value;
                }),
                entries: [
                  const PopupMenuItem(value: _any, child: Text('Any team')),
                  for (final team in teams)
                    PopupMenuItem(value: team, child: Text(team)),
                ],
              ),
              _MenuFilter(
                label: _status?.label ?? 'Status',
                onSelected: (value) => setState(() {
                  _status = value == _any
                      ? null
                      : MonitorStatus.values.byName(value);
                }),
                entries: [
                  const PopupMenuItem(value: _any, child: Text('Any status')),
                  for (final status in monitorStatuses)
                    PopupMenuItem(
                      value: status.name,
                      child: Text(status.label),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilterBar<HiringDesk?>(
            selected: _desk,
            onSelected: (value) => setState(() => _desk = value),
            options: const [
              FilterOption(value: null, label: 'All'),
              FilterOption(value: HiringDesk.hm, label: 'HM'),
              FilterOption(value: HiringDesk.shm, label: 'SHM'),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            plural(rows.length, 'recruiter', 'recruiters'),
            style: text.titleMedium,
          ),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            const AppCard(
              child: EmptyState(
                icon: Icons.group_off_outlined,
                title: 'No matching recruiters',
                message: 'Try another name, team, HM or SHM desk, or status.',
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 840) {
                  return _MonitorTable(
                    rows: rows,
                    now: monitor.clock,
                    onOpen: (id) => context.push('${AppRoutes.team}/$id'),
                  );
                }
                return Column(
                  children: [
                    for (final row in rows) ...[
                      _MonitorCard(
                        row: row,
                        now: monitor.clock,
                        onOpen: () => context.push(
                          '${AppRoutes.team}/${row.recruiter.id}',
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({
    required this.summary,
    required this.selected,
    required this.onStatus,
  });

  final MonitorSummary summary;
  final MonitorStatus? selected;
  final ValueChanged<MonitorStatus?> onStatus;

  @override
  Widget build(BuildContext context) {
    final cards = [
      _SummaryItem(
        label: 'Online',
        value: '${summary.online}',
        icon: Icons.groups_outlined,
        accent: MetricAccent.primary,
        footnote: 'Everyone in a session',
        onTap: () => onStatus(null),
      ),
      for (final status in monitorStatuses)
        _SummaryItem(
          label: status.label,
          value: '${summary.of(status)}',
          icon: _statusIcon(status),
          accent: _statusAccent(status),
          footnote: selected == status ? 'Filter on' : 'Tap to filter',
          onTap: () => onStatus(selected == status ? null : status),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 900
            ? 4
            : (constraints.maxWidth >= 280 ? 2 : 1);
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
                  label: card.label,
                  value: card.value,
                  footnote: card.footnote,
                  icon: card.icon,
                  accent: card.accent,
                  onTap: card.onTap,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SummaryItem {
  const _SummaryItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    required this.footnote,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final MetricAccent accent;
  final String footnote;
  final VoidCallback onTap;
}

class _MonitorTable extends StatelessWidget {
  const _MonitorTable({
    required this.rows,
    required this.now,
    required this.onOpen,
  });

  final List<MonitorRow> rows;
  final DateTime now;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 980),
        child: AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            children: [
              _TableRow(
                name: Text('Recruiter', style: text.labelLarge),
                team: Text('Team', style: text.labelLarge),
                status: Text('Status', style: text.labelLarge),
                calls: Text('Calls', style: text.labelLarge),
                connected: Text('Connected', style: text.labelLarge),
                talk: Text('Talk', style: text.labelLarge),
                interviews: Text('Interviews', style: text.labelLarge),
                activity: Text('Last activity', style: text.labelLarge),
              ),
              for (final row in rows) ...[
                const Divider(height: 1),
                InkWell(
                  onTap: () => onOpen(row.recruiter.id),
                  child: _TableRow(
                    name: _PersonLabel(recruiter: row.recruiter),
                    team: Text(
                      _teamLabel(row.recruiter),
                      style: text.bodyMedium,
                    ),
                    status: _StatusLabel(row: row, now: now),
                    calls: Text(
                      '${row.stats.attempts}',
                      style: text.bodyMedium,
                    ),
                    connected: Text(
                      '${row.stats.connected}',
                      style: text.bodyMedium,
                    ),
                    talk: Text(
                      formatDuration(row.stats.talkTime),
                      style: text.bodyMedium,
                    ),
                    interviews: Text(
                      '${row.stats.interviews}',
                      style: text.bodyMedium,
                    ),
                    activity: Text(
                      row.stats.lastActivity == null
                          ? '—'
                          : formatAgo(row.stats.lastActivity!, now),
                      style: text.bodySmall,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.name,
    required this.team,
    required this.status,
    required this.calls,
    required this.connected,
    required this.talk,
    required this.interviews,
    required this.activity,
  });

  final Widget name;
  final Widget team;
  final Widget status;
  final Widget calls;
  final Widget connected;
  final Widget talk;
  final Widget interviews;
  final Widget activity;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          SizedBox(width: 220, child: name),
          SizedBox(width: 130, child: team),
          SizedBox(width: 190, child: status),
          SizedBox(width: 64, child: calls),
          SizedBox(width: 88, child: connected),
          SizedBox(width: 72, child: talk),
          SizedBox(width: 88, child: interviews),
          SizedBox(width: 110, child: activity),
        ],
      ),
    );
  }
}

class _MonitorCard extends StatelessWidget {
  const _MonitorCard({
    required this.row,
    required this.now,
    required this.onOpen,
  });

  final MonitorRow row;
  final DateTime now;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PersonLabel(recruiter: row.recruiter),
          const SizedBox(height: 8),
          Text(_teamLabel(row.recruiter), style: text.bodySmall),
          const SizedBox(height: 8),
          _StatusLabel(row: row, now: now),
          const SizedBox(height: 12),
          Text(
            '${row.stats.attempts} calls · ${row.stats.connected} connected · ${formatDuration(row.stats.talkTime)} talk · ${row.stats.interviews} interviews',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 4),
          Text(
            row.stats.lastActivity == null
                ? 'No activity yet'
                : 'Last activity ${formatAgo(row.stats.lastActivity!, now)}',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _PersonLabel extends StatelessWidget {
  const _PersonLabel({required this.recruiter});

  final Recruiter recruiter;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AvatarInitials(initials: initialsFor(recruiter.name), size: 36),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                recruiter.name,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                recruiter.title,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.row, required this.now});

  final MonitorRow row;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final status = row.member.current.status;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        StatusChip(label: status.label, tone: monitorTone(status)),
        Text(
          formatTimer(row.member.current.durationUntil(now)),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _MenuFilter extends StatelessWidget {
  const _MenuFilter({
    required this.label,
    required this.entries,
    required this.onSelected,
  });

  final String label;
  final List<PopupMenuEntry<String>> entries;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: onSelected,
      itemBuilder: (context) => entries,
      child: Chip(
        label: Text(label),
        avatar: const Icon(Icons.arrow_drop_down, size: 18),
      ),
    );
  }
}

const _any = '__any__';

String _teamLabel(Recruiter recruiter) {
  final desk = recruiter.desk?.label;
  if (desk == null) return recruiter.teamName;
  return '$desk · ${recruiter.teamName}';
}

IconData _statusIcon(MonitorStatus status) {
  return switch (status) {
    MonitorStatus.available => Icons.check_circle_outline,
    MonitorStatus.dialing => Icons.ring_volume_outlined,
    MonitorStatus.onCall => Icons.phone_in_talk_outlined,
    MonitorStatus.afterCall => Icons.edit_note_outlined,
    MonitorStatus.idle => Icons.hourglass_empty,
    MonitorStatus.onBreak => Icons.free_breakfast_outlined,
    MonitorStatus.offline => Icons.cloud_off_outlined,
  };
}

MetricAccent _statusAccent(MonitorStatus status) {
  return switch (status) {
    MonitorStatus.available || MonitorStatus.onCall => MetricAccent.success,
    MonitorStatus.dialing => MetricAccent.primary,
    MonitorStatus.afterCall || MonitorStatus.onBreak => MetricAccent.warning,
    MonitorStatus.idle || MonitorStatus.offline => MetricAccent.primary,
  };
}

StatusTone monitorTone(MonitorStatus status) {
  return switch (status) {
    MonitorStatus.available || MonitorStatus.onCall => StatusTone.success,
    MonitorStatus.dialing => StatusTone.info,
    MonitorStatus.afterCall => StatusTone.warning,
    MonitorStatus.onBreak => StatusTone.danger,
    MonitorStatus.idle || MonitorStatus.offline => StatusTone.neutral,
  };
}
