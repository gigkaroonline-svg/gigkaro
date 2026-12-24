import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import 'handoff_controller.dart';
import 'pending_call.dart';

class PendingUpdateCard extends ConsumerWidget {
  const PendingUpdateCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(handoffProvider).pending;
    if (pending == null) return const SizedBox.shrink();
    final location = GoRouter.of(context).state.uri.path;
    if (location == AppRoutes.callReview) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final later = pending.status == PendingReviewStatus.updateLater;
    return Material(
      color: AppColors.neutralSoft,
      child: InkWell(
        key: const ValueKey('call-update-pending'),
        onTap: () {
          ref.read(handoffProvider.notifier).openStatusForm();
          context.go(AppRoutes.callReview);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              const Icon(Icons.phone_outlined, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Call update pending', style: text.labelLarge),
                    Text(
                      later
                          ? '${pending.candidateName} · Still on call. Tap to update.'
                          : '${pending.candidateName} · Tap to choose a call status.',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
