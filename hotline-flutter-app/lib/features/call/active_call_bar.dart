import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/formatters.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/models.dart';
import '../dialer/phone_format.dart';
import 'call_actions.dart';
import 'call_session.dart';
import 'call_session_controller.dart';
import 'disposition_sheet.dart';

class ActiveCallBar extends ConsumerWidget {
  const ActiveCallBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(callSessionProvider);
    if (!session.phase.isVisible) return const SizedBox.shrink();
    final snapshot = ref.watch(mockRepositoryProvider);
    final candidate = snapshot.candidateById(session.candidateId);
    final listed =
        candidate != null && candidate.id != UnlistedCall.candidateId;
    final name = listed ? candidate.name : 'Unknown number';
    final phone = listed
        ? candidate.phone
        : formatIndianMobile(session.dialedNumber ?? '');
    final detail = [
      session.statusLabel,
      if (session.showRecording) 'Recording',
      if (session.muted) 'Muted',
      if (session.speakerOn) 'Speaker',
      if (phone.isNotEmpty) phone,
    ].join(' · ');
    final text = Theme.of(context).textTheme;
    final phaseColor = switch (session.phase) {
      CallPhase.connected => AppColors.success,
      CallPhase.ringing => AppColors.warning,
      CallPhase.dispositionRequired || CallPhase.ended => AppColors.danger,
      CallPhase.completed => AppColors.success,
      _ => AppColors.primary,
    };

    return Material(
      color: AppColors.primarySoft,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: phaseColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: () => context.go(AppRoutes.dialer),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall,
                      ),
                      if (session.phase == CallPhase.connected &&
                          session.connectedAt != null)
                        CallElapsedText(since: session.connectedAt!),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            _CallActions(session: session),
          ],
        ),
      ),
    );
  }
}

class CallElapsedText extends StatefulWidget {
  const CallElapsedText({required this.since, this.style, super.key});

  final DateTime since;
  final TextStyle? style;

  @override
  State<CallElapsedText> createState() => _CallElapsedTextState();
}

class _CallElapsedTextState extends State<CallElapsedText> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = DateTime.now().difference(widget.since);
    return Text(
      formatTimer(elapsed),
      style:
          widget.style ??
          Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(color: AppColors.successText),
    );
  }
}

class _CallActions extends ConsumerWidget {
  const _CallActions({required this.session});

  final CallSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(callSessionProvider.notifier);
    return switch (session.phase) {
      CallPhase.dialing => TextButton(
        onPressed: () => cancelSimulatedCall(context, ref),
        child: const Text('Cancel'),
      ),
      CallPhase.ringing when session.direction == CallDirection.inbound => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: controller.declineIncoming,
            child: const Text('Decline'),
          ),
          FilledButton(
            onPressed: controller.markConnected,
            child: const Text('Accept'),
          ),
        ],
      ),
      CallPhase.ringing => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            onPressed: controller.markConnected,
            child: const Text('Answered'),
          ),
          PopupMenuButton<String>(
            tooltip: 'Other outcomes',
            icon: const Icon(Icons.more_horiz),
            onSelected: (value) {
              switch (value) {
                case 'busy':
                  applyDemoLine(context, ref, CallOutcome.busy);
                case 'no_answer':
                  applyDemoLine(context, ref, CallOutcome.noAnswer);
                case 'failed':
                  applyDemoLine(context, ref, CallOutcome.failed);
                case 'cancel':
                  cancelSimulatedCall(context, ref);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'busy', child: Text('Busy')),
              PopupMenuItem(value: 'no_answer', child: Text('No answer')),
              PopupMenuItem(value: 'failed', child: Text('Failed')),
              PopupMenuItem(value: 'cancel', child: Text('Cancel')),
            ],
          ),
        ],
      ),
      CallPhase.connected => FilledButton(
        style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
        onPressed: () => endConnectedCall(context, ref),
        child: const Text('End call'),
      ),
      CallPhase.ended || CallPhase.dispositionRequired => FilledButton(
        onPressed: () => showDispositionSheet(context),
        child: const Text('Log disposition'),
      ),
      CallPhase.completed => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle_outline, color: AppColors.success),
          const SizedBox(width: 6),
          Text(
            'Saved',
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: AppColors.successText),
          ),
        ],
      ),
      CallPhase.idle => const SizedBox.shrink(),
    };
  }
}
