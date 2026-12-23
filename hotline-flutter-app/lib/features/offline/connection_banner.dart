import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import 'connectivity.dart';
import 'pending_changes.dart';

/// Sits in the shell column under the app bar and call bar.
class ConnectionBanner extends ConsumerWidget {
  const ConnectionBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connection = ref.watch(connectivityProvider);
    if (connection.isOffline) {
      return const _Banner(
        bannerKey: ValueKey('offline-status'),
        icon: Icons.cloud_off_outlined,
        title: 'You\'re offline. Viewing locally available data.',
        detail: 'Changes are kept for this demo session',
        progress: false,
      );
    }
    if (connection.phase == ConnectionPhase.reconnecting) {
      return const _Banner(
        bannerKey: ValueKey('connection-reconnecting'),
        icon: Icons.wifi_find_outlined,
        title: 'Reconnecting…',
        progress: true,
      );
    }
    if (connection.phase == ConnectionPhase.syncing) {
      return const _Banner(
        bannerKey: ValueKey('connection-syncing'),
        icon: Icons.sync_outlined,
        title: 'Updating changes…',
        progress: true,
      );
    }
    if (connection.showBackOnline) {
      return const _Banner(
        bannerKey: ValueKey('connection-back-online'),
        icon: Icons.cloud_done_outlined,
        title: 'Back online',
        progress: false,
      );
    }
    return const SizedBox.shrink();
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.bannerKey,
    required this.icon,
    required this.title,
    required this.progress,
    this.detail,
  });

  final Key bannerKey;
  final IconData icon;
  final String title;
  final String? detail;
  final bool progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      key: bannerKey,
      color: AppColors.neutralSoft,
      child: InkWell(
        onTap: () => context.go(AppRoutes.pendingChanges),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.text),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: text.bodySmall?.copyWith(color: AppColors.text),
                    ),
                    if (detail != null)
                      Text(
                        detail!,
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (progress) ...[
                const SizedBox(width: 8),
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ConnectionActionNote extends ConsumerWidget {
  const ConnectionActionNote({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(connectivityProvider).blocksNetwork) {
      return const SizedBox.shrink();
    }
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.wifi_off_outlined,
            size: 18,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: text.bodySmall?.copyWith(color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

class PendingSyncMark extends ConsumerWidget {
  const PendingSyncMark({required this.candidateId, super.key});

  final String candidateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref
        .watch(pendingChangesProvider)
        .any(
          (item) =>
              item.candidateId == candidateId &&
              item.status != PendingChangeStatus.synced,
        );
    if (!open) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Semantics(
        label: 'Pending sync. This edit is a simulated offline change.',
        child: _PendingLabel(candidateId: candidateId),
      ),
    );
  }
}

class _PendingLabel extends StatelessWidget {
  const _PendingLabel({required this.candidateId});

  final String candidateId;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('pending-sync-$candidateId'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.warningSoft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule_outlined, size: 14, color: AppColors.warningText),
          SizedBox(width: 4),
          Text(
            'Pending sync',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.warningText,
            ),
          ),
        ],
      ),
    );
  }
}
