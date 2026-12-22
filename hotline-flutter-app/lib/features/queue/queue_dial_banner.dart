import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../data/mock/mock_repository.dart';
import '../call/call_session_controller.dart';
import '../dialer/place_call.dart';
import 'hotline_queue_controller.dart';
import 'queue_dial_list.dart';

class QueueDialBanner extends ConsumerWidget {
  const QueueDialBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(queueDialListProvider);
    if (list == null) return const SizedBox.shrink();
    final snapshot = ref.watch(mockRepositoryProvider);
    final next = list.nextOpen(snapshot);
    final remaining = list.remaining(snapshot);
    final text = Theme.of(context).textTheme;
    final blocked = ref.watch(callSessionProvider).blocksNewCall;

    final role = next == null
        ? ''
        : [
            next.jobTitle?.trim() ?? '',
            next.company?.trim() ?? '',
          ].where((part) => part.isNotEmpty).join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Next call · ${list.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelLarge?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                if (next != null)
                  Text(
                    '$remaining waiting',
                    style: text.labelLarge?.copyWith(color: AppColors.primary),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              next?.name ?? 'Queue list finished',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.titleMedium,
            ),
            const SizedBox(height: 2),
            Text(
              next == null
                  ? 'Everyone in this pass is done or skipped.'
                  : (role.isEmpty ? 'Ready to call' : role),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            if (next == null)
              SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: () =>
                      ref.read(queueDialListProvider.notifier).clear(),
                  child: const Text('Dismiss'),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      onPressed: blocked
                          ? null
                          : () {
                              if (next.portal) {
                                ref
                                    .read(hotlineQueueProvider.notifier)
                                    .start(next.candidateId);
                              }
                              placeCandidateCall(
                                context,
                                ref,
                                candidateId: next.candidateId,
                                jobId: next.jobId,
                                rawPhone: next.portal ? next.phone : null,
                                candidateName: next.portal ? next.name : null,
                                jobTitle: next.portal ? next.jobTitle : null,
                                company: next.portal ? next.company : null,
                              );
                            },
                      icon: const Icon(Icons.phone_outlined, size: 18),
                      label: const Text('Call next'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      onPressed: () =>
                          ref.read(queueDialListProvider.notifier).clear(),
                      child: const Text('Dismiss'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
