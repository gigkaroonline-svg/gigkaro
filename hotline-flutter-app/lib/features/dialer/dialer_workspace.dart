import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/candidate_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/mock/demo_snapshot.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/models.dart';
import '../auth/portal_auth.dart';
import '../call/call_session.dart';
import '../call/call_session_controller.dart';
import '../queue/hotline_queue_api.dart';
import '../session/demo_role_controller.dart';
import 'hotline_call_controller.dart';
import '../queue/queue_dial_banner.dart';
import '../offline/connection_banner.dart';
import '../offline/connectivity.dart';
import 'dial_pad.dart';
import 'dialer_lookup.dart';
import 'phone_format.dart';
import 'place_call.dart';

class DialerWorkspace extends ConsumerStatefulWidget {
  const DialerWorkspace({super.key});

  @override
  ConsumerState<DialerWorkspace> createState() => _DialerWorkspaceState();
}

class _DialerWorkspaceState extends ConsumerState<DialerWorkspace> {
  var _section = _DialerSection.keypad;
  var _digits = '';

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(callSessionProvider);
    final snapshot = ref.watch(mockRepositoryProvider);
    final recruiter = ref.watch(currentRecruiterProvider);
    final account = ref.watch(portalAccountProvider);
    final liveCalls = ref.watch(hotlineCallsProvider);
    final blocked = session.blocksNewCall;

    return ContentFrame(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 840;
          final keypad = _KeypadPanel(
            digits: _digits,
            blocked: blocked,
            onDigit: _append,
            onBackspace: _backspace,
            onClear: () => setState(() => _digits = ''),
            onPaste: _paste,
            onCall: () => placeManualCall(context, ref, _digits),
          );
          final recents = account == null
              ? _RecentCalls(
                  rows: [
                    for (final call in snapshot.calls.reversed)
                      if (call.recruiterId == recruiter.id)
                        _entryForRecord(snapshot, call, () {
                          if (call.candidateId == UnlistedCall.candidateId) {
                            return;
                          }
                          placeCandidateCall(
                            context,
                            ref,
                            candidateId: call.candidateId,
                            jobId: call.jobId,
                          );
                        }),
                  ],
                )
              : _RecentCalls(
                  loading: liveCalls.loading && liveCalls.items.isEmpty,
                  error: liveCalls.items.isEmpty ? liveCalls.error : null,
                  onRetry: () =>
                      ref.read(hotlineCallsProvider.notifier).reload(),
                  rows: [
                    for (final call in liveCalls.items)
                      _entryForPortal(call, () {
                        final queueId = call.queueItemId;
                        if (queueId == null) return;
                        placeCandidateCall(
                          context,
                          ref,
                          candidateId: queueId,
                          jobId: queueId,
                          rawPhone: call.phone,
                          candidateName: call.candidateName,
                          jobTitle: call.jobTitle,
                          company: call.company,
                        );
                      }),
                  ],
                );

          final sections = SegmentedButton<_DialerSection>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: _DialerSection.keypad,
                label: Text('Keypad'),
              ),
              ButtonSegment(
                value: _DialerSection.recents,
                label: Text('Recents'),
              ),
            ],
            selected: {_section},
            onSelectionChanged: (value) {
              setState(() => _section = value.first);
            },
          );

          if (wide) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const QueueDialBanner(),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(width: 380, child: keypad),
                        const SizedBox(width: 24),
                        Expanded(child: ListView(children: [recents])),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const QueueDialBanner(),
                sections,
                const SizedBox(height: 12),
                Expanded(
                  child: switch (_section) {
                    _DialerSection.keypad => keypad,
                    _DialerSection.recents => ListView(
                      padding: const EdgeInsets.only(top: 4),
                      children: [recents],
                    ),
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _append(String digit) {
    if (_digits.length >= 10) return;
    setState(() => _digits += digit);
  }

  void _backspace() {
    if (_digits.isEmpty) return;
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final pasted = localMobileDigits(data?.text ?? '');
    if (pasted.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No mobile number found to paste.')),
      );
      return;
    }
    setState(() => _digits = pasted);
  }
}

enum _DialerSection { keypad, recents }

class _KeypadPanel extends ConsumerWidget {
  const _KeypadPanel({
    required this.digits,
    required this.blocked,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
    required this.onPaste,
    required this.onCall,
  });

  final String digits;
  final bool blocked;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final Future<void> Function() onPaste;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(mockRepositoryProvider);
    final match = candidateForNumber(snapshot, digits);
    final job = jobForCandidate(snapshot, match?.id);
    final text = Theme.of(context).textTheme;
    final offline = ref.watch(connectivityProvider).blocksNetwork;
    final ready = isCompleteMobile(digits) && !blocked;

    final number = GestureDetector(
      onLongPress: onPaste,
      child: Text(
        digits.isEmpty ? 'Enter a mobile number' : formatIndianMobile(digits),
        textAlign: TextAlign.center,
        style: text.headlineSmall?.copyWith(
          color: digits.isEmpty ? AppColors.textMuted : AppColors.text,
          fontWeight: FontWeight.w600,
          letterSpacing: digits.isEmpty ? 0 : 0.4,
        ),
      ),
    );
    final detail = Text(
      match == null
          ? (isCompleteMobile(digits)
                ? 'No candidate on this number'
                : 'Indian mobile · +91')
          : '${match.name}${job == null ? '' : ' · ${job.company}'}',
      textAlign: TextAlign.center,
      style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
    );
    final pad = DialPad(
      onDigit: onDigit,
      bottomLeft: IconButton(
        tooltip: 'Delete',
        onPressed: digits.isEmpty ? null : onBackspace,
        onLongPress: digits.isEmpty ? null : onClear,
        icon: const Icon(Icons.backspace_outlined),
      ),
      bottomRight: IconButton(
        tooltip: 'Paste number',
        onPressed: onPaste,
        icon: const Icon(Icons.content_paste_outlined),
      ),
    );
    final call = SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        onPressed: ready ? onCall : null,
        icon: const Icon(Icons.phone_outlined),
        label: const Text('Call'),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final fill = constraints.maxHeight.isFinite;
        final cluster = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            number,
            const SizedBox(height: 4),
            detail,
            const SizedBox(height: 20),
            pad,
          ],
        );
        final stack = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (offline) const ConnectionActionNote(message: phoneServiceNote),
            if (fill)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(width: constraints.maxWidth, child: cluster),
                ),
              )
            else
              cluster,
            SizedBox(height: fill ? 16 : 24),
            call,
          ],
        );
        return stack;
      },
    );
  }
}

class _RecentEntry {
  const _RecentEntry({
    required this.name,
    required this.phone,
    required this.jobLabel,
    required this.startedAt,
    required this.talkTime,
    required this.outcomeLabel,
    required this.outcome,
    this.onCall,
  });

  final String name;
  final String phone;
  final String jobLabel;
  final DateTime startedAt;
  final Duration talkTime;
  final String outcomeLabel;
  final CallOutcome outcome;
  final VoidCallback? onCall;
}

_RecentEntry _entryForRecord(
  DemoSnapshot snapshot,
  CallRecord call,
  VoidCallback onCall,
) {
  final candidate = snapshot.candidateById(call.candidateId);
  final listed = candidate != null && candidate.id != UnlistedCall.candidateId;
  final job = snapshot.jobById(call.jobId);
  return _RecentEntry(
    name: listed ? candidate.name : 'Unknown number',
    phone: listed
        ? candidate.phone
        : formatIndianMobile(call.dialedNumber ?? ''),
    jobLabel: job == null ? 'Not on a job' : '${job.title} · ${job.company}',
    startedAt: call.startedAt,
    talkTime: call.talkTime,
    outcomeLabel: call.disposition?.label ?? call.outcome.label,
    outcome: call.outcome,
    onCall: listed ? onCall : null,
  );
}

_RecentEntry _entryForPortal(PortalRecentCall call, VoidCallback onCall) {
  return _RecentEntry(
    name: call.candidateName,
    phone: formatIndianMobile(call.phone),
    jobLabel: call.jobLabel,
    startedAt: call.startedAt,
    talkTime: call.talkTime,
    outcomeLabel: call.outcomeLabel,
    outcome: call.lineOutcome,
    onCall: call.queueItemId == null ? null : onCall,
  );
}

class _RecentCalls extends StatelessWidget {
  const _RecentCalls({
    required this.rows,
    this.loading = false,
    this.error,
    this.onRetry,
  });

  final List<_RecentEntry> rows;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Recent calls', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        if (loading)
          const EmptyState(
            icon: Icons.hourglass_empty,
            title: 'Loading recent calls',
            message: 'Pulling the calls you have saved.',
            compact: true,
          )
        else if (error != null)
          EmptyState(
            icon: Icons.cloud_off_outlined,
            title: 'Recent calls are unavailable',
            message: error!,
            compact: true,
            action: onRetry == null
                ? null
                : TextButton(onPressed: onRetry, child: const Text('Try again')),
          )
        else if (rows.isEmpty)
          const EmptyState(
            icon: Icons.history,
            title: 'No calls yet',
            message: 'Save a call status and it shows up here.',
            compact: true,
          )
        else
          for (final row in rows.take(20)) _RecentRow(entry: row, now: now),
      ],
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.entry, required this.now});

  final _RecentEntry entry;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final duration = entry.talkTime == Duration.zero
        ? '—'
        : formatDuration(entry.talkTime);
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          child: Row(
            children: [
              AvatarInitials(initials: initialsFor(entry.name)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.name, style: text.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      entry.jobLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${entry.phone} · ${formatAgo(entry.startedAt, now)} · $duration',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(label: entry.outcomeLabel, tone: _tone(entry.outcome)),
              IconButton(
                tooltip: entry.onCall == null ? 'Unknown number' : 'Call again',
                onPressed: entry.onCall,
                icon: const Icon(Icons.phone_outlined),
              ),
            ],
          ),
        ),
      ),
    );
  }

  StatusTone _tone(CallOutcome outcome) {
    return switch (outcome) {
      CallOutcome.connected => StatusTone.success,
      CallOutcome.busy || CallOutcome.noAnswer => StatusTone.warning,
      CallOutcome.failed || CallOutcome.unreachable => StatusTone.danger,
      CallOutcome.cancelled => StatusTone.neutral,
    };
  }
}
