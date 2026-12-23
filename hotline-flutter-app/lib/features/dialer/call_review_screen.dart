import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../call/call_session.dart';
import '../call/call_session_controller.dart';
import '../call/disposition_form.dart';
import '../queue/hotline_queue_controller.dart';
import 'handoff_controller.dart';
import 'pending_call.dart';
import 'phone_format.dart';
import 'place_call.dart';

class CallReviewScreen extends ConsumerWidget {
  const CallReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final handoff = ref.watch(handoffProvider);
    final session = ref.watch(callSessionProvider);
    final pending = handoff.pending;
    final logging =
        session.recruiterReported &&
        (session.phase == CallPhase.ended ||
            session.phase == CallPhase.dispositionRequired);
    if (logging) return const DispositionForm();
    if (pending != null && session.phase != CallPhase.completed) {
      return _OpenCallStatus(pendingId: pending.id);
    }
    final next = handoff.nextCandidate;
    if (next != null) return _NextCandidate(prompt: next);
    return const _ReturnToDialer();
  }
}

class _ReturnToDialer extends StatefulWidget {
  const _ReturnToDialer();

  @override
  State<_ReturnToDialer> createState() => _ReturnToDialerState();
}

class _ReturnToDialerState extends State<_ReturnToDialer> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final router = GoRouter.maybeOf(context);
      if (router == null) return;
      if (router.state.uri.path != AppRoutes.callReview) return;
      router.go(AppRoutes.dialer);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _OpenCallStatus extends ConsumerStatefulWidget {
  const _OpenCallStatus({required this.pendingId});

  final String pendingId;

  @override
  ConsumerState<_OpenCallStatus> createState() => _OpenCallStatusState();
}

class _OpenCallStatusState extends ConsumerState<_OpenCallStatus> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(handoffProvider.notifier).openStatusForm();
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(callSessionProvider);
    final ready =
        session.recruiterReported &&
        session.callRecordId == widget.pendingId &&
        (session.phase == CallPhase.ended ||
            session.phase == CallPhase.dispositionRequired);
    if (ready) return const DispositionForm();
    return const ContentFrame(
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _NextCandidate extends ConsumerWidget {
  const _NextCandidate({required this.prompt});

  final NextCandidatePrompt prompt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final padding = AppBreakpoints.pagePadding(MediaQuery.sizeOf(context).width);
    final phone = prompt.phone.trim().isEmpty
        ? ''
        : formatIndianMobile(prompt.phone);
    final role = [
      prompt.jobTitle.trim(),
      prompt.company.trim(),
    ].where((part) => part.isNotEmpty).join(' · ');
    return ContentFrame(
      child: ListView(
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Next call',
                        style: text.labelLarge?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    if (prompt.waiting > 0)
                      Text(
                        '${prompt.waiting} waiting',
                        style: text.labelLarge?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  prompt.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium,
                ),
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    phone,
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (role.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    role,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const ValueKey('next-candidate-call'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: () => _call(context, ref),
                  icon: const Icon(Icons.phone_outlined, size: 18),
                  label: const Text('Call now'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                  onPressed: () {
                    ref.read(handoffProvider.notifier).clearNext();
                    context.go(AppRoutes.dialer);
                  },
                  child: const Text('Not now'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _call(BuildContext context, WidgetRef ref) {
    ref.read(handoffProvider.notifier).clearNext();
    if (prompt.portal) {
      ref.read(hotlineQueueProvider.notifier).start(prompt.candidateId);
    }
    placeCandidateCall(
      context,
      ref,
      candidateId: prompt.candidateId,
      jobId: prompt.jobId,
      source: CallSource.queue,
      rawPhone: prompt.phone.trim().isEmpty ? null : prompt.phone,
      candidateName: prompt.name,
      jobTitle: prompt.jobTitle.trim().isEmpty ? null : prompt.jobTitle,
      company: prompt.company.trim().isEmpty ? null : prompt.company,
    );
  }
}
