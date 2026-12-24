import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/models/recruiter.dart';
import '../auth/portal_auth.dart';
import '../working_time/hotline_work_api.dart';
import '../working_time/work_time.dart';
import 'hotline_team.dart';
import 'hotline_team_controller.dart';

class PortalTeamScreen extends ConsumerStatefulWidget {
  const PortalTeamScreen({super.key});

  @override
  ConsumerState<PortalTeamScreen> createState() => _PortalTeamScreenState();
}

class _PortalTeamScreenState extends ConsumerState<PortalTeamScreen> {
  final _search = TextEditingController();
  String? _role;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(portalAccountProvider);
    final team = ref.watch(hotlineTeamProvider);
    final presence =
        ref.watch(hotlineWorkTeamProvider).asData?.value ?? const [];
    final byId = {for (final person in presence) person.recruiterId: person};
    final reports = [
      for (final person in team.people)
        if (person.id != account?.id) person,
    ];
    final query = _search.text.trim().toLowerCase();
    final visible = [
      for (final person in reports)
        if (_role == null || person.role == _role)
          if (query.isEmpty ||
              person.name.toLowerCase().contains(query) ||
              person.email.toLowerCase().contains(query))
            person,
    ];
    final roles = {for (final person in reports) person.role}.toList()
      ..sort(
        (a, b) =>
            orgLevelForPortal(a).rank.compareTo(orgLevelForPortal(b).rank),
      );
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;

    return ContentFrame(
      child: RefreshIndicator(
        onRefresh: () async {
          await ref.read(hotlineTeamProvider.notifier).reload();
          ref.invalidate(hotlineWorkTeamProvider);
          try {
            await ref.read(hotlineWorkTeamProvider.future);
          } catch (_) {}
        },
        child: ListView(
          primary: true,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
          children: [
            Text(
              'People who report to you, with their shift today.',
              style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            if (team.loading && team.people.isEmpty)
              const AppCard(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else if (reports.isEmpty)
              AppCard(
                child: EmptyState(
                  compact: true,
                  icon: Icons.groups_outlined,
                  title: team.error == null
                      ? 'No one reports to you'
                      : 'Team could not be loaded',
                  message: team.error ?? 'People in your branch show up here.',
                  action: team.error == null
                      ? null
                      : TextButton(
                          onPressed: () =>
                              ref.read(hotlineTeamProvider.notifier).reload(),
                          child: const Text('Try again'),
                        ),
                ),
              )
            else ...[
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search name or email',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              if (roles.length > 1) ...[
                const SizedBox(height: 12),
                FilterBar<String?>(
                  wrap: true,
                  selected: _role,
                  onSelected: (value) => setState(() => _role = value),
                  options: [
                    const FilterOption(value: null, label: 'All'),
                    for (final role in roles)
                      FilterOption(
                        value: role,
                        label: orgLevelForPortal(role).label,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Text(
                plural(visible.length, 'person', 'people'),
                style: text.titleMedium,
              ),
              const SizedBox(height: 8),
              if (visible.isEmpty)
                const AppCard(
                  child: EmptyState(
                    compact: true,
                    icon: Icons.group_off_outlined,
                    title: 'No matching people',
                    message: 'Try another name, email, or role.',
                  ),
                )
              else
                for (final person in visible) ...[
                  _PersonCard(person: person, presence: byId[person.id]),
                  const SizedBox(height: 12),
                ],
            ],
          ],
        ),
      ),
    );
  }
}

class _PersonCard extends StatelessWidget {
  const _PersonCard({required this.person, required this.presence});

  final HotlineTeamMember person;
  final WorkPresence? presence;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final detail = [
      person.roleLabel,
      if (person.email.isNotEmpty) person.email,
    ].join(' · ');
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(person.name, style: text.titleMedium),
                const SizedBox(height: 2),
                Text(detail, style: text.bodyMedium),
                if (presence != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    displayBreakReason(presence!.breakReason).isEmpty
                        ? '${formatDuration(Duration(seconds: presence!.todaySeconds))} today'
                        : '${displayBreakReason(presence!.breakReason)} · ${formatDuration(Duration(seconds: presence!.todaySeconds))} today',
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (presence != null) ...[
            const SizedBox(width: 12),
            StatusChip(
              label: presence!.statusLabel,
              tone: switch (presence!.status) {
                'on_call' => StatusTone.info,
                'break' => StatusTone.warning,
                'working' => StatusTone.success,
                _ => StatusTone.neutral,
              },
            ),
          ],
        ],
      ),
    );
  }
}
