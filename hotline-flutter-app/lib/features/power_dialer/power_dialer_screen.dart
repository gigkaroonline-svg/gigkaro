import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_confirm_dialog.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/mock/mock_repository.dart';
import '../call/call_session.dart';
import '../call/call_session_controller.dart';
import '../call/disposition_form.dart';
import '../dialer/pending_call.dart';
import '../dialer/place_call.dart';
import '../offline/connection_banner.dart';
import '../offline/connectivity.dart';
import '../queue/queue_detail.dart';
import '../session/demo_role_controller.dart';
import '../settings/hotline_preferences.dart';
import 'power_dialer.dart';

class PowerDialerScreen extends ConsumerStatefulWidget {
  const PowerDialerScreen({super.key});

  @override
  ConsumerState<PowerDialerScreen> createState() => _PowerDialerScreenState();
}

class _PowerDialerScreenState extends ConsumerState<PowerDialerScreen> {
  String? _queueId;
  Duration? _delay;

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(powerDialerProvider);
    if (session.phase == PowerDialerPhase.summary) {
      return ContentFrame(child: _Summary(session: session));
    }
    if (session.isLive) {
      return ContentFrame(child: const _ActiveSession());
    }
    final prefs = ref.watch(hotlinePreferencesProvider);
    return ContentFrame(
      child: _Setup(
        queueId: _queueId ?? prefs.defaultQueueId,
        delay: _delay ?? prefs.nextCallDelay,
        onQueue: (id) {
          setState(() => _queueId = id);
          ref.read(hotlinePreferencesProvider.notifier).setDefaultQueue(id);
        },
        onDelay: (delay) {
          setState(() => _delay = delay);
          ref.read(hotlinePreferencesProvider.notifier).setNextCallDelay(delay);
        },
      ),
    );
  }
}

class _Setup extends ConsumerWidget {
  const _Setup({
    required this.queueId,
    required this.delay,
    required this.onQueue,
    required this.onDelay,
  });

  final String? queueId;
  final Duration delay;
  final ValueChanged<String> onQueue;
  final ValueChanged<Duration> onDelay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final snapshot = ref.watch(mockRepositoryProvider);
    final recruiter = ref.watch(currentRecruiterProvider);
    final call = ref.watch(callSessionProvider);
    final options = powerQueueOptions(snapshot, recruiter.id);
    final selected = options.any((option) => option.id == queueId)
        ? queueId
        : options.where((option) => option.openCount > 0).firstOrNull?.id;
    final chosen = options.where((option) => option.id == selected).firstOrNull;
    final ready = chosen?.openCount ?? 0;
    final blocked = call.blocksNewCall;
    final offline = ref.watch(connectivityProvider).blocksNetwork;

    return ListView(
      primary: true,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text('Power dialer', style: text.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Select a queue and a pause between calls. One simulated call runs at a time, and the next number waits until the outcome is saved.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        Text('Delay before the next call', style: text.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in powerDialDelays)
              ChoiceChip(
                key: ValueKey('power-delay-${option.inSeconds}'),
                label: Text('${option.inSeconds} seconds'),
                selected: option == delay,
                onSelected: (_) => onDelay(option),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Queue', style: text.titleSmall),
        const SizedBox(height: 8),
        if (options.isEmpty)
          const AppCard(
            child: EmptyState(
              icon: Icons.inbox_outlined,
              title: 'No queue assigned',
              message:
                  'This recruiter has no calling list to start a session from.',
              compact: true,
            ),
          )
        else
          for (final option in options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                key: ValueKey('power-queue-${option.id}'),
                onTap: () => onQueue(option.id),
                child: Row(
                  children: [
                    Icon(
                      option.id == selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: option.id == selected
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(option.name, style: text.titleSmall),
                          const SizedBox(height: 2),
                          Text(
                            '${option.jobTitle} · ${option.company}',
                            style: text.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      plural(option.openCount, 'candidate', 'candidates'),
                      style: text.labelLarge?.copyWith(
                        color: option.openCount == 0
                            ? AppColors.textMuted
                            : AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        const SizedBox(height: 8),
        Text(
          ready == 0
              ? 'No candidates are waiting in this queue.'
              : '${plural(ready, 'candidate', 'candidates')} ready.',
          style: text.titleMedium,
        ),
        const SizedBox(height: 12),
        if (blocked)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Finish the current call before starting a session.',
              style: text.bodyMedium?.copyWith(color: AppColors.dangerText),
            ),
          ),
        if (offline) const ConnectionActionNote(message: phoneServiceNote),
        FilledButton.icon(
          key: const ValueKey('power-start'),
          onPressed: blocked || selected == null || ready == 0
              ? null
              : () {
                  ref
                      .read(powerDialerProvider.notifier)
                      .startSession(queueId: selected, delay: delay);
                },
          icon: const Icon(Icons.play_arrow_outlined),
          label: const Text('Start Session'),
        ),
      ],
    );
  }
}

class _ActiveSession extends ConsumerWidget {
  const _ActiveSession();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(powerDialerProvider);
    final call = ref.watch(callSessionProvider);
    final logging =
        call.phase == CallPhase.ended ||
        call.phase == CallPhase.dispositionRequired;
    final candidate = session.current;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: _SessionBar(session: session, call: call),
        ),
        Expanded(
          child: logging
              ? DispositionForm(key: ValueKey(call.callRecordId))
              : _Stage(session: session, call: call, candidate: candidate),
        ),
      ],
    );
  }
}

class _SessionBar extends ConsumerWidget {
  const _SessionBar({required this.session, required this.call});

  final PowerDialerSession session;
  final CallSession call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final offline = ref.watch(connectivityProvider).blocksNetwork;
    final canSkip =
        !offline &&
        session.current != null &&
        (call.phase == CallPhase.idle || call.phase == CallPhase.completed);
    final notice = offline
        ? phoneServiceNote
        : session.endAfterCurrent
        ? 'This session ends after you save the outcome.'
        : session.pauseAfterCurrent
        ? 'Pausing after this call.'
        : session.phase == PowerDialerPhase.paused
        ? 'Paused. The next call waits until you resume.'
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(session.positionLabel, style: text.headlineSmall),
                  Text(
                    session.queueName ?? 'Power dialer',
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              key: const ValueKey('power-end'),
              onPressed: () => _end(context, ref, call),
              child: const Text('End session'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Count(label: 'Completed', value: '${session.completed}'),
            _Count(label: 'Remaining', value: '${session.remaining}'),
            _Count(label: 'Connected', value: '${session.connected}'),
            _Count(label: 'Callbacks', value: '${session.callbacks}'),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (session.phase == PowerDialerPhase.paused)
              FilledButton.icon(
                key: const ValueKey('power-resume'),
                onPressed: offline
                    ? null
                    : () => ref.read(powerDialerProvider.notifier).resume(),
                icon: const Icon(Icons.play_arrow_outlined),
                label: const Text('Resume'),
              )
            else
              OutlinedButton.icon(
                key: const ValueKey('power-pause'),
                onPressed: () => ref.read(powerDialerProvider.notifier).pause(),
                icon: const Icon(Icons.pause_outlined),
                label: Text(
                  session.phase == PowerDialerPhase.countdown
                      ? 'Pause'
                      : 'Pause after current call',
                ),
              ),
            if (canSkip)
              OutlinedButton.icon(
                key: const ValueKey('power-skip'),
                onPressed: () => _skip(context, ref),
                icon: const Icon(Icons.skip_next_outlined),
                label: const Text('Skip'),
              ),
          ],
        ),
        if (notice != null) ...[
          const SizedBox(height: 8),
          Text(
            notice,
            style: text.bodyMedium?.copyWith(color: AppColors.warningText),
          ),
        ],
      ],
    );
  }

  Future<void> _end(
    BuildContext context,
    WidgetRef ref,
    CallSession call,
  ) async {
    if (call.blocksNewCall) {
      final confirmed = await showAppConfirmDialog(
        context,
        title: 'End this session?',
        message:
            'This call stays open until you save the outcome. No further candidates will be dialed.',
        confirmLabel: 'End session',
        cancelLabel: 'Keep session',
        destructive: true,
      );
      if (!confirmed || !context.mounted) return;
    }
    ref.read(powerDialerProvider.notifier).endSession();
  }

  Future<void> _skip(BuildContext context, WidgetRef ref) async {
    final reason = await showSkipReasonDialog(context);
    if (reason == null || !context.mounted) return;
    final skipped = ref.read(powerDialerProvider.notifier).skipCurrent(reason);
    if (skipped || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('This candidate could not be skipped.')),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: 148,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          Text(value, style: text.titleMedium),
        ],
      ),
    );
  }
}

class _Stage extends ConsumerWidget {
  const _Stage({
    required this.session,
    required this.call,
    required this.candidate,
  });

  final PowerDialerSession session;
  final CallSession call;
  final PowerDialCandidate? candidate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final person = candidate;
    if (person == null) {
      return const SizedBox.shrink();
    }
    final onCall =
        call.phase == CallPhase.dialing ||
        call.phase == CallPhase.ringing ||
        call.phase == CallPhase.connected;

    return ListView(
      primary: true,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        _CandidateCard(candidate: person, status: _status(call, session)),
        if (!onCall) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const ValueKey('power-call'),
            onPressed: () => placeCandidateCall(
              context,
              ref,
              candidateId: person.candidateId,
              jobId: person.jobId,
              source: CallSource.powerDialer,
              queuePosition: session.index,
            ),
            icon: const Icon(Icons.phone_outlined),
            label: const Text('Call'),
          ),
          const SizedBox(height: 8),
          Text(
            'The next call waits until you tap Call. Hotline does not dial on its own.',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }

  String _status(CallSession call, PowerDialerSession session) {
    if (session.phase == PowerDialerPhase.countdown) return 'Up next';
    if (session.phase == PowerDialerPhase.paused) return 'Paused';
    if (call.candidateId == candidate?.candidateId && call.phase.isVisible) {
      return call.statusLabel;
    }
    return 'Ready';
  }
}

class _CandidateCard extends StatelessWidget {
  const _CandidateCard({required this.candidate, required this.status});

  final PowerDialCandidate candidate;
  final String status;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            status,
            style: text.labelLarge?.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 6),
          Text(candidate.name, style: text.titleLarge),
          const SizedBox(height: 4),
          Text(candidate.phone, style: text.bodyMedium),
          const SizedBox(height: 4),
          Text(
            candidate.role,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          Text(
            candidate.city,
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Summary extends ConsumerWidget {
  const _Summary({required this.session});

  final PowerDialerSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return ListView(
      primary: true,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text('Session summary', style: text.headlineSmall),
        const SizedBox(height: 4),
        Text(session.queueName ?? 'Power dialer', style: text.titleMedium),
        const SizedBox(height: 8),
        Text(
          'Calls were opened in the phone app. Hotline only stored the outcomes you confirmed.',
          style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Count(label: 'Completed', value: '${session.completed}'),
            _Count(label: 'Remaining', value: '${session.remaining}'),
            _Count(label: 'Connected', value: '${session.connected}'),
            _Count(label: 'Callbacks', value: '${session.callbacks}'),
            _Count(label: 'Skipped', value: '${session.skipped}'),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '${plural(session.candidates.length, 'candidate was', 'candidates were')} in this session.',
          style: text.bodyMedium,
        ),
        if (session.remaining > 0) ...[
          const SizedBox(height: 4),
          Text(
            '${plural(session.remaining, 'candidate was', 'candidates were')} not called.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          key: const ValueKey('power-done'),
          onPressed: () =>
              ref.read(powerDialerProvider.notifier).dismissSummary(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
