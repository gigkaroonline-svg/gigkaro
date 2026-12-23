import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../offline/connectivity.dart';

class OfflineEmptyState extends ConsumerWidget {
  const OfflineEmptyState({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.neutralSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wifi_off_outlined,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'This page isn\'t available offline',
            textAlign: TextAlign.center,
            style: text.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Reconnect to load this information.',
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('offline-retry'),
            onPressed: () => ref.read(connectivityProvider.notifier).recover(),
            child: const Text('Retry'),
          ),
          const SizedBox(height: 8),
          TextButton(
            key: const ValueKey('offline-home'),
            onPressed: () => context.go(AppRoutes.home),
            child: const Text('Back to Home'),
          ),
        ],
      ),
    );
  }
}
