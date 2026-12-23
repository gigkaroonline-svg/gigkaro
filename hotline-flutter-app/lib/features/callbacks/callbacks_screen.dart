import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/breakpoints.dart';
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
import '../call/call_session.dart';
import '../call/call_session_controller.dart';
import '../dialer/phone_format.dart';
import '../dialer/place_call.dart';
import '../offline/connection_banner.dart';
import '../offline/pending_changes.dart';
import '../queue/hotline_queue_controller.dart';
import '../session/demo_role_controller.dart';
import '../settings/hotline_preferences.dart';
import 'callback_board.dart';
import 'hotline_callback_controller.dart';

String _emptyCallbacks(CallbackBoard board, CallbackTab tab) {
  final elsewhere = [
    for (final other in CallbackTab.values)
      if (other != tab && (board.counts[other] ?? 0) > 0)
        '${board.counts[other]} in ${other.label}',
  ];
  if (elsewhere.isEmpty) {
    return 'Save a call as Call Back, with a later time, and it shows up here.';
  }
  return 'Nothing in ${tab.label}. ${elsewhere.join(', ')}.';
}

class CallbacksScreen extends ConsumerStatefulWidget {
  const CallbacksScreen({super.key});

  @override
  ConsumerState<CallbacksScreen> createState() => _CallbacksScreenState();
}

class _CallbacksScreenState extends ConsumerState<CallbacksScreen> {
  var _tab = CallbackTab.today;
  String? _recruiterId;

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(mockRepositoryProvider);
    final recruiter = ref.watch(currentRecruiterProvider);
    final role = ref.watch(demoRoleProvider);
    final account = ref.watch(portalAccountProvider);
    final live = ref.watch(hotlineCallbacksProvider);
    final remindersOn = ref.watch(hotlinePreferencesProvider).callbackReminders;
    final now = DateTime.now();
    final board = account == null
        ? buildCallbackBoard(
            snapshot: snapshot,
            recruiter: recruiter,
            role: role,
            now: now,
            tab: _tab,
            recruiterId: _recruiterId,
            jobId: null,
          )
        : presentHotlineCallbackBoard(
            items: live.items,
            now: now,
            tab: _tab,
            recruiterId: _recruiterId,
            jobId: null,
          );
    final padding = AppBreakpoints.pagePadding(MediaQuery.sizeOf(context).width);

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          const ConnectionActionNote(message: phoneServiceNote),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              key: const ValueKey('create-callback'),
              onPressed: () =>
                  _create(context, recruiter, live: account != null),
              icon: const Icon(Icons.add),
              label: const Text('Create callback'),
            ),
          ),
          if (remindersOn && board.reminders.isNotEmpty) ...[
            const SizedBox(height: 12),
            _ReminderBanner(reminders: board.reminders, live: account != null),
          ],
          const SizedBox(height: 12),
          FilterBar<CallbackTab>(
            selected: _tab,
            onSelected: (tab) => setState(() => _tab = tab),
            options: [
              for (final tab in CallbackTab.values)
                FilterOption(
                  value: tab,
                  label: '${tab.label} ${board.counts[tab] ?? 0}',
                ),
            ],
          ),
          if (role != RecruiterRole.recruiter) ...[
            const SizedBox(height: 12),
            _FilterMenu(
              label: 'Recruiter',
              value: _recruiterId ?? _any,
              options: {
                _any: 'Any recruiter',
                for (final person in board.recruiters) person.id: person.name,
              },
              onChanged: (value) => setState(() {
                _recruiterId = value == _any ? null : value;
              }),
            ),
          ],
          const SizedBox(height: 16),
          if (account != null && live.loading && live.items.isEmpty)
            const AppCard(
              child: EmptyState(
                icon: Icons.hourglass_empty,
                title: 'Loading callbacks',
                message: 'Pulling the callbacks on your list.',
                compact: true,
              ),
            )
          else if (account != null && live.error != null && live.items.isEmpty)
            AppCard(
              child: EmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'Callbacks are unavailable',
                message: live.error!,
                compact: true,
                action: TextButton(
                  onPressed: () =>
                      ref.read(hotlineCallbacksProvider.notifier).reload(),
                  child: const Text('Try again'),
                ),
              ),
            )
          else if (board.cards.isEmpty)
            AppCard(
              child: EmptyState(
                icon: Icons.phone_callback_outlined,
                title: 'Nothing in this list',
                message: _emptyCallbacks(board, _tab),
                compact: true,
              ),
            )
          else
            for (final card in board.cards) ...[
              _CallbackCard(card: card, live: account != null),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }

  Future<void> _create(
    BuildContext context,
    Recruiter recruiter, {
    required bool live,
  }) async {
    final draft = await showDialog<_CallbackDraft>(
      context: context,
      builder: (context) => const _CreateDialog(),
    );
    if (draft == null || !context.mounted) return;
    if (live) {
      final error = await ref
          .read(hotlineCallbacksProvider.notifier)
          .scheduleByPhone(
            phone: draft.phone,
            dueAt: draft.dueAt,
            name: draft.name,
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error ?? 'Callback scheduled.')),
      );
      return;
    }
    final snapshot = ref.read(mockRepositoryProvider);
    final digits = localMobileDigits(draft.phone);
    final candidate = snapshot.candidates
        .where((item) => localMobileDigits(item.phone) == digits)
        .firstOrNull;
    String? jobId;
    if (candidate != null) {
      for (final queue in snapshot.queues) {
        if (queue.entries.any((entry) => entry.candidateId == candidate.id)) {
          jobId = queue.jobId;
          break;
        }
      }
      jobId ??= snapshot.jobs.firstOrNull?.id;
    }
    var saved = false;
    if (candidate != null && jobId != null) {
      saved = ref.read(mockRepositoryProvider.notifier).createCallback(
        recruiterId: recruiter.id,
        candidateId: candidate.id,
        jobId: jobId,
        dueAt: draft.dueAt,
        reason: 'Call Back',
        now: DateTime.now(),
      );
      if (saved) {
        ref.read(pendingChangesProvider.notifier).record(
          candidateId: candidate.id,
          candidateName: draft.name.isEmpty ? candidate.name : draft.name,
          type: PendingChangeType.callbackCreated,
          detail: formatSchedule(draft.dueAt),
        );
      }
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Callback saved on this device.'
              : 'Enter a 10-digit mobile and a later time.',
        ),
      ),
    );
  }
}

class _ReminderBanner extends ConsumerWidget {
  const _ReminderBanner({required this.reminders, required this.live});

  final List<CallbackReminder> reminders;
  final bool live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('In-app reminders', style: text.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Shown here only. Nothing is sent to a phone or calendar.',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          for (final reminder in reminders)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(reminder.message, style: text.bodyMedium),
            ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const ValueKey('clear-overdue'),
            onPressed: () {
              final ids = reminders.map((reminder) => reminder.callbackId);
              if (live) {
                ref.read(hotlineCallbacksProvider.notifier).clear(ids);
                return;
              }
              ref
                  .read(mockRepositoryProvider.notifier)
                  .clearOverdueIndicators(ids, DateTime.now());
            },
            child: const Text('Clear overdue indicators'),
          ),
        ],
      ),
    );
  }
}

bool _isDefaultCallbackReason(String value) {
  return value.toLowerCase().contains('callback requested');
}

class _CallbackCard extends ConsumerWidget {
  const _CallbackCard({required this.card, required this.live});

  final CallbackCardModel card;
  final bool live;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final callback = card.callback;
    final showOverdue =
        card.showOverdueIndicator &&
        ref.watch(hotlinePreferencesProvider).overdueIndicators;
    final tone = switch (callback.status) {
      CallbackStatus.completed => StatusTone.success,
      CallbackStatus.cancelled => StatusTone.neutral,
      CallbackStatus.open when showOverdue => StatusTone.warning,
      CallbackStatus.open => StatusTone.info,
    };
    final chip = switch (callback.status) {
      CallbackStatus.completed => 'Completed',
      CallbackStatus.cancelled => 'Cancelled',
      CallbackStatus.open when showOverdue => 'Overdue',
      CallbackStatus.open => 'Scheduled',
    };

    return AppCard(
      key: ValueKey('callback-${card.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(card.candidateName, style: text.titleMedium),
          PendingSyncMark(candidateId: card.callback.candidateId),
          if (card.phone.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              formatIndianMobile(card.phone),
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ],
          if (card.jobTitle.trim().isNotEmpty ||
              card.company.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              card.role,
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ],
          if (ref.watch(demoRoleProvider) != RecruiterRole.recruiter) ...[
            const SizedBox(height: 2),
            Text(
              card.recruiterName,
              style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
          if (!_isDefaultCallbackReason(callback.reason)) ...[
            const SizedBox(height: 8),
            Text(callback.reason, style: text.bodyMedium),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusChip(label: chip, tone: tone),
              Text(formatSchedule(callback.dueAt), style: text.labelLarge),
            ],
          ),
          if (card.historyLines.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final line in card.historyLines)
              Text(
                line,
                style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
          ],
          if (!_isDefaultCallbackReason(card.previousOutcome)) ...[
            const SizedBox(height: 4),
            Text(
              'Previous call outcome · ${card.previousOutcome}',
              style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
          const SizedBox(height: 12),
          if (card.isOpen) ...[
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: ValueKey('call-now-${card.id}'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                    ),
                    onPressed: () => _call(context, ref),
                    icon: const Icon(Icons.phone_outlined, size: 18),
                    label: const Text('Call now'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    key: ValueKey('view-${card.id}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                    ),
                    onPressed: () => _openProfile(context),
                    child: const Text('View profile'),
                  ),
                ),
              ],
            ),
          ] else
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                key: ValueKey('view-${card.id}'),
                onPressed: () => _openProfile(context),
                child: const Text('View profile'),
              ),
            ),
        ],
      ),
    );
  }

  void _openProfile(BuildContext context) {
    final callback = card.callback;
    context.push(
      live
          ? '${AppRoutes.queue}/candidates/${callback.candidateId}'
          : AppRoutes.candidate(callback.candidateId),
    );
  }

  void _call(BuildContext context, WidgetRef ref) {
    final candidateId = card.callback.candidateId;
    final jobId = card.callback.jobId;
    if (live) {
      ref.read(hotlineQueueProvider.notifier).start(candidateId);
    }
    placeCandidateCall(
      context,
      ref,
      candidateId: candidateId,
      jobId: jobId,
      rawPhone: live ? card.phone : null,
      candidateName: live ? card.candidateName : null,
      jobTitle: live ? card.jobTitle : null,
      company: live ? card.company : null,
    );
    if (!context.mounted || GoRouter.maybeOf(context) == null) return;
    final session = ref.read(callSessionProvider);
    final onThisCall =
        session.candidateId == candidateId &&
        session.phase != CallPhase.idle &&
        session.phase != CallPhase.completed;
    if (onThisCall) context.go(AppRoutes.dialer);
  }
}

class _CallbackDraft {
  const _CallbackDraft({
    required this.name,
    required this.phone,
    required this.dueAt,
  });

  final String name;
  final String phone;
  final DateTime dueAt;
}

class _CreateDialog extends StatefulWidget {
  const _CreateDialog();

  @override
  State<_CreateDialog> createState() => _CreateDialogState();
}

class _CreateDialogState extends State<_CreateDialog> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  DateTime? _dueAt;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final due = _dueAt;
    return AlertDialog(
      title: const Text('Create callback'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Mobile number'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
              onPressed: _pickTime,
              child: Text(
                due == null ? 'Choose date and time' : formatSchedule(due),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.dangerText),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        FilledButton(
          key: const ValueKey('save-callback'),
          onPressed: _save,
          child: const Text('Save callback'),
        ),
      ],
    );
  }

  Future<void> _pickTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _dueAt ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 120)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt ?? now),
    );
    if (time == null || !mounted) return;
    setState(() {
      _dueAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _error = null;
    });
  }

  void _save() {
    final phone = localMobileDigits(_phone.text);
    final due = _dueAt;
    if (!isCompleteMobile(phone)) {
      setState(() => _error = 'Enter a 10-digit mobile number.');
      return;
    }
    if (due == null || !due.isAfter(DateTime.now())) {
      setState(() => _error = 'Choose a later time.');
      return;
    }
    Navigator.of(context).pop(
      _CallbackDraft(name: _name.text.trim(), phone: phone, dueAt: due),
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
    return DropdownButtonFormField<String>(
        key: ValueKey('$label-$value'),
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
      );
  }
}

const _any = '__any__';
