import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/candidate_card.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/models.dart';
import '../call/active_call_bar.dart';
import '../call/call_actions.dart';
import '../call/call_session.dart';
import '../call/call_session_controller.dart';
import '../call/disposition_sheet.dart';
import 'caller_id_preview.dart';
import 'dial_pad.dart';
import 'dialer_lookup.dart';
import 'phone_format.dart';
import 'transfer_sheet.dart';

class ActiveCallView extends ConsumerStatefulWidget {
  const ActiveCallView({super.key});

  @override
  ConsumerState<ActiveCallView> createState() => _ActiveCallViewState();
}

class _ActiveCallViewState extends ConsumerState<ActiveCallView> {
  late final TextEditingController _notes;
  var _keypad = false;
  var _tones = '';

  @override
  void initState() {
    super.initState();
    _notes = TextEditingController(
      text: ref.read(callSessionProvider).note ?? '',
    );
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(callSessionProvider);
    final snapshot = ref.watch(mockRepositoryProvider);
    final candidate = snapshot.candidateById(session.candidateId);
    final listed =
        candidate != null && candidate.id != UnlistedCall.candidateId;
    final job = listed ? jobForCandidate(snapshot, candidate.id) : null;
    final name = listed ? candidate.name : 'Unknown number';
    final phone = listed
        ? candidate.phone
        : formatIndianMobile(session.dialedNumber ?? '');
    final transfer = snapshot.recruiterById(session.transferRecruiterId);

    return ContentFrame(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 840;
          final identity = _CandidateContext(
            name: name,
            phone: phone,
            jobTitle: job?.title,
            company: job?.company,
            city: listed ? candidate.city : null,
            detail: listed
                ? '${candidate.currentTitle} · ${candidate.experienceLabel}'
                : 'This number is not on a candidate record.',
            callerId: session.callerIdId,
            notes: wide ? _notesField(session) : null,
            transferName: transfer?.name,
            transferTitle: transfer == null
                ? null
                : '${transfer.title} · ${transfer.city}',
          );
          final controls = _CallControls(
            session: session,
            keypad: _keypad,
            tones: _tones,
            onTone: (key) => setState(() => _tones = '$_tones$key'),
            onToggleKeypad: () => setState(() {
              _keypad = !_keypad;
              if (!_keypad) _tones = '';
            }),
            onMute: () =>
                ref.read(callSessionProvider.notifier).setMuted(!session.muted),
            onSpeaker: () => ref
                .read(callSessionProvider.notifier)
                .setSpeaker(!session.speakerOn),
            onHold: () =>
                ref.read(callSessionProvider.notifier).setHeld(!session.onHold),
            onTransfer: () => showTransferSheet(context),
            onEnd: () => endConnectedCall(context, ref),
            onAccept: () =>
                ref.read(callSessionProvider.notifier).markConnected(),
            onDecline: () =>
                ref.read(callSessionProvider.notifier).declineIncoming(),
            onCancel: () => cancelSimulatedCall(context, ref),
            onLog: () => showDispositionSheet(context),
            onDemo: (outcome) => applyDemoLine(context, ref, outcome),
          );

          if (!wide) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                identity,
                const SizedBox(height: 16),
                controls,
                const SizedBox(height: 20),
                _notesField(session),
              ],
            );
          }

          return Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: SingleChildScrollView(child: identity)),
                const SizedBox(width: 24),
                Expanded(child: SingleChildScrollView(child: controls)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _notesField(CallSession session) {
    final editable =
        session.phase == CallPhase.connected ||
        session.phase == CallPhase.dialing ||
        session.phase == CallPhase.ringing;
    return TextField(
      controller: _notes,
      enabled: editable,
      minLines: 3,
      maxLines: 5,
      maxLength: 280,
      textCapitalization: TextCapitalization.sentences,
      onChanged: ref.read(callSessionProvider.notifier).updateNote,
      decoration: const InputDecoration(
        labelText: 'Call notes',
        hintText: 'Visible only in this demo workspace.',
        alignLabelWithHint: true,
      ),
    );
  }
}

class _CandidateContext extends StatelessWidget {
  const _CandidateContext({
    required this.name,
    required this.phone,
    required this.detail,
    required this.notes,
    this.jobTitle,
    this.company,
    this.city,
    this.callerId,
    this.transferName,
    this.transferTitle,
  });

  final String name;
  final String phone;
  final String? jobTitle;
  final String? company;
  final String? city;
  final String detail;
  final String? callerId;
  final Widget? notes;
  final String? transferName;
  final String? transferTitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final role = [?jobTitle, ?company].join(' · ');

    return Column(
      children: [
        AvatarInitials(initials: initialsFor(name), size: 72),
        const SizedBox(height: 12),
        Text(
          name,
          textAlign: TextAlign.center,
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (role.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            role,
            textAlign: TextAlign.center,
            style: text.titleSmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
        if (city != null) ...[
          const SizedBox(height: 2),
          Text(
            city!,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          phone,
          textAlign: TextAlign.center,
          style: text.titleMedium?.copyWith(letterSpacing: 0.3),
        ),
        const SizedBox(height: 4),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        CallerIdPreview(lockedId: callerId),
        if (transferName != null) ...[
          const SizedBox(height: 12),
          _TransferResult(name: transferName!, title: transferTitle ?? ''),
        ],
        if (notes != null) ...[const SizedBox(height: 16), notes!],
      ],
    );
  }
}

class _TransferResult extends StatelessWidget {
  const _TransferResult({required this.name, required this.title});

  final String name;
  final String title;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.swap_calls, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Simulated transfer', style: text.titleSmall),
                Text(
                  '$name · $title. This line stays with you until you end the call.',
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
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

class _CallControls extends StatelessWidget {
  const _CallControls({
    required this.session,
    required this.keypad,
    required this.tones,
    required this.onTone,
    required this.onToggleKeypad,
    required this.onMute,
    required this.onSpeaker,
    required this.onHold,
    required this.onTransfer,
    required this.onEnd,
    required this.onAccept,
    required this.onDecline,
    required this.onCancel,
    required this.onLog,
    required this.onDemo,
  });

  final CallSession session;
  final bool keypad;
  final String tones;
  final ValueChanged<String> onTone;
  final VoidCallback onToggleKeypad;
  final VoidCallback onMute;
  final VoidCallback onSpeaker;
  final VoidCallback onHold;
  final VoidCallback onTransfer;
  final VoidCallback onEnd;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onCancel;
  final VoidCallback onLog;
  final ValueChanged<CallOutcome> onDemo;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final connected = session.phase == CallPhase.connected;
    final live =
        session.phase == CallPhase.dialing ||
        session.phase == CallPhase.ringing;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (session.showRecording) const _RecordingBadge(),
            if (session.onHold)
              const _StatusPill(
                label: 'On hold',
                color: AppColors.warning,
                background: AppColors.warningSoft,
                foreground: AppColors.warningText,
              ),
            if (!session.showRecording && !session.onHold)
              _StatusPill(
                label: session.statusLabel,
                color: AppColors.primary,
                background: AppColors.primarySoft,
                foreground: AppColors.primaryDark,
              ),
          ],
        ),
        if (session.showRecording) ...[
          const SizedBox(height: 6),
          Text(
            'Simulated status. Audio is not captured.',
            textAlign: TextAlign.center,
            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
        ],
        const SizedBox(height: 12),
        if (connected && session.connectedAt != null)
          Center(
            child: CallElapsedText(
              since: session.connectedAt!,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppColors.successText,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          )
        else if (session.connectedAt != null && session.endedAt != null)
          Center(
            child: Text(
              formatTimer(session.endedAt!.difference(session.connectedAt!)),
              style: text.headlineSmall?.copyWith(
                color: AppColors.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        const SizedBox(height: 16),
        if (session.direction == CallDirection.inbound &&
            session.phase == CallPhase.ringing) ...[
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onDecline,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                  ),
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: session.connectionLost ? null : onAccept,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                  ),
                  child: const Text('Accept'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        if (live && !session.connectionLost) ...[
          Text('Demo line', style: text.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final outcome in const [
                CallOutcome.connected,
                CallOutcome.busy,
                CallOutcome.noAnswer,
                CallOutcome.failed,
              ])
                ActionChip(
                  label: Text(outcome.label),
                  onPressed: () => onDemo(outcome),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (session.direction == CallDirection.outbound)
            TextButton(onPressed: onCancel, child: const Text('Cancel call')),
        ],
        if (session.connectionLost && (live || connected)) ...[
          Text(
            'Connection lost. The line is paused. End the simulation to save notes and a disposition on this device. This is not recorded as a successful call.',
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const ValueKey('end-lost-call'),
            onPressed: onEnd,
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            icon: const Icon(Icons.call_end),
            label: const Text('End simulation'),
          ),
        ],
        if (connected && !session.connectionLost) ...[
          if (keypad) ...[
            Text(
              tones.isEmpty ? 'Keypad tones' : tones,
              textAlign: TextAlign.center,
              style: text.titleLarge?.copyWith(letterSpacing: 2),
            ),
            const SizedBox(height: 8),
            TonePad(onKey: onTone),
            TextButton(
              onPressed: onToggleKeypad,
              child: const Text('Hide keypad'),
            ),
          ] else
            _ControlGrid(
              session: session,
              onMute: onMute,
              onSpeaker: onSpeaker,
              onHold: onHold,
              onKeypad: onToggleKeypad,
              onTransfer: onTransfer,
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onEnd,
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            icon: const Icon(Icons.call_end),
            label: const Text('End call'),
          ),
        ],
        if (session.phase == CallPhase.ended ||
            session.phase == CallPhase.dispositionRequired) ...[
          Text(
            'Log the outcome to finish this simulated call.',
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: onLog, child: const Text('Log outcome')),
        ],
        if (session.phase == CallPhase.completed)
          Text(
            'Call logged',
            textAlign: TextAlign.center,
            style: text.titleMedium?.copyWith(color: AppColors.successText),
          ),
      ],
    );
  }
}

class _ControlGrid extends StatelessWidget {
  const _ControlGrid({
    required this.session,
    required this.onMute,
    required this.onSpeaker,
    required this.onHold,
    required this.onKeypad,
    required this.onTransfer,
  });

  final CallSession session;
  final VoidCallback onMute;
  final VoidCallback onSpeaker;
  final VoidCallback onHold;
  final VoidCallback onKeypad;
  final VoidCallback onTransfer;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceEvenly,
      spacing: 8,
      runSpacing: 12,
      children: [
        _RoundControl(
          label: session.muted ? 'Muted' : 'Mute',
          icon: session.muted ? Icons.mic_off_outlined : Icons.mic_none,
          active: session.muted,
          onPressed: onMute,
        ),
        _RoundControl(
          label: session.speakerOn ? 'Speaker on' : 'Speaker',
          icon: session.speakerOn
              ? Icons.volume_up_outlined
              : Icons.volume_down_outlined,
          active: session.speakerOn,
          onPressed: onSpeaker,
        ),
        _RoundControl(
          label: session.onHold ? 'Holding' : 'Hold',
          icon: Icons.pause_circle_outline,
          active: session.onHold,
          onPressed: onHold,
        ),
        _RoundControl(
          label: 'Keypad',
          icon: Icons.dialpad,
          onPressed: onKeypad,
        ),
        _RoundControl(
          label: 'Transfer',
          icon: Icons.swap_calls,
          active: session.transferRecruiterId != null,
          onPressed: onTransfer,
        ),
      ],
    );
  }
}

class _RoundControl extends StatelessWidget {
  const _RoundControl({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.active = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primaryDark : AppColors.text;
    return SizedBox(
      width: 84,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primarySoft : AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active ? AppColors.primary : AppColors.border,
                    ),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordingBadge extends StatelessWidget {
  const _RecordingBadge();

  @override
  Widget build(BuildContext context) {
    return const _StatusPill(
      label: 'Recording',
      color: AppColors.danger,
      background: AppColors.dangerSoft,
      foreground: AppColors.dangerText,
      dot: true,
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.background,
    required this.foreground,
    this.dot = false,
  });

  final String label;
  final Color color;
  final Color background;
  final Color foreground;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
