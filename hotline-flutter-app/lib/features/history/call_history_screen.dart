import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/content_frame.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_bar.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/models.dart';
import '../auth/portal_auth.dart';
import '../dialer/phone_format.dart';
import '../session/demo_role_controller.dart';
import '../settings/hotline_preferences.dart';
import 'call_history.dart';
import 'hotline_history_controller.dart';

class CallHistoryScreen extends ConsumerStatefulWidget {
  const CallHistoryScreen({super.key});

  @override
  ConsumerState<CallHistoryScreen> createState() => _CallHistoryScreenState();
}

class _CallHistoryScreenState extends ConsumerState<CallHistoryScreen> {
  var _tab = CallHistoryTab.all;
  var _query = '';
  String? _jobId;
  String? _recruiterId;
  Timer? _searchTimer;
  static const _any = '__any__';

  @override
  void dispose() {
    _searchTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(portalAccountProvider);
    final live = account == null ? null : ref.watch(hotlineHistoryProvider);
    final snapshot = ref.watch(mockRepositoryProvider);
    final recruiter = ref.watch(currentRecruiterProvider);
    final role = ref.watch(demoRoleProvider);
    final prefs = ref.watch(hotlinePreferencesProvider);
    final board = live == null
        ? buildCallHistory(
            snapshot: snapshot,
            recruiter: recruiter,
            role: role,
            tab: _tab,
            query: _query,
            jobId: _jobId,
            recruiterId: _recruiterId,
          )
        : CallHistoryBoard(
            rows: live.rows,
            counts: live.counts,
            jobs: const [],
            recruiters: const [],
          );
    final text = Theme.of(context).textTheme;
    final padding = prefs.compactLists
        ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
        : const EdgeInsets.all(16);

    return ContentFrame(
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (live != null && notification.metrics.extentAfter < 480) {
            ref.read(hotlineHistoryProvider.notifier).loadMore();
          }
          return false;
        },
        child: ListView(
        primary: true,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            live == null
                ? 'Calls saved on this device. Search by name, number, job, or outcome.'
                : 'Calls saved on your account. Search by name, number, job, or status.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('history-search'),
            decoration: const InputDecoration(
              hintText: 'Search history',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (value) {
              setState(() => _query = value);
              if (live == null) return;
              _searchTimer?.cancel();
              _searchTimer = Timer(const Duration(milliseconds: 350), () {
                ref.read(hotlineHistoryProvider.notifier).apply(query: value);
              });
            },
          ),
          const SizedBox(height: 12),
          FilterBar<CallHistoryTab>(
            selected: _tab,
            onSelected: (tab) {
              setState(() => _tab = tab);
              if (live != null) {
                ref.read(hotlineHistoryProvider.notifier).apply(tab: tab);
              }
            },
            options: [
              for (final tab in CallHistoryTab.values)
                FilterOption(
                  value: tab,
                  label: '${tab.label} ${board.counts[tab] ?? 0}',
                ),
            ],
          ),
          if (live == null) ...[
            const SizedBox(height: 12),
            Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (role != RecruiterRole.recruiter)
                _FilterMenu(
                  label: 'Recruiter',
                  value: _recruiterId ?? _any,
                  options: {
                    _any: 'Any recruiter',
                    for (final person in board.recruiters)
                      person.id: person.name,
                  },
                  onChanged: (value) => setState(() {
                    _recruiterId = value == _any ? null : value;
                  }),
                ),
              _FilterMenu(
                label: 'Job',
                value: _jobId ?? _any,
                options: {
                  _any: 'Any job',
                  for (final job in board.jobs) job.id: job.title,
                },
                onChanged: (value) => setState(() {
                  _jobId = value == _any ? null : value;
                }),
              ),
            ],
          ),
          ],
          const SizedBox(height: 16),
          if (live?.loading == true && board.rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (board.rows.isEmpty)
            AppCard(
              child: EmptyState(
                icon: Icons.history,
                title: 'No calls in this view',
                message: live == null
                    ? 'Completed simulated calls show up here with their outcome and disposition.'
                    : live.error ?? 'Saved calls show up here with their status.',
                compact: true,
              ),
            )
          else
            for (final row in board.rows) ...[
              _HistoryCard(
                row: row,
                padding: padding,
                showPhone: prefs.showPhoneNumbers,
                onOpen: () => context.push(AppRoutes.call(row.id)),
              ),
              const SizedBox(height: 8),
            ],
          if (live?.loadingMore == true)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.row,
    required this.padding,
    required this.showPhone,
    required this.onOpen,
  });

  final CallHistoryRow row;
  final EdgeInsets padding;
  final bool showPhone;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      key: ValueKey('history-call-${row.id}'),
      onTap: onOpen,
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusChip(label: row.directionLabel, tone: StatusTone.info),
              if (row.missed)
                const StatusChip(label: 'Missed', tone: StatusTone.warning),
              StatusChip(label: row.outcomeLabel, tone: StatusTone.neutral),
              StatusChip(label: row.dispositionLabel, tone: StatusTone.neutral),
            ],
          ),
          const SizedBox(height: 8),
          Text(row.candidateName, style: text.titleSmall),
          if (showPhone && row.phone.isNotEmpty)
            Text(
              row.portal ? formatIndianMobile(row.phone) : row.phone,
              key: ValueKey('history-phone-${row.id}'),
              style: text.bodySmall,
            ),
          Text(row.jobLine, style: text.bodyMedium),
          Text(row.recruiterName, style: text.bodySmall),
          const SizedBox(height: 4),
          Text(row.whenLabel, style: text.bodySmall),
          Text(row.durationLabel, style: text.bodySmall),
        ],
      ),
    );
  }
}

class _FilterMenu extends StatelessWidget {
  const _FilterMenu({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: DropdownButtonFormField<String>(
        key: ValueKey('history-$label-$value'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final option in options.entries)
            DropdownMenuItem(
              value: option.key,
              child: Text(option.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (selected) {
          if (selected != null) onChanged(selected);
        },
      ),
    );
  }
}
