import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/candidate_card.dart';
import '../../data/mock/mock_repository.dart';
import '../call/call_session_controller.dart';

Future<void> showTransferSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (context) => const _TransferSheet(),
  );
}

class _TransferSheet extends ConsumerWidget {
  const _TransferSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(callSessionProvider);
    final snapshot = ref.watch(mockRepositoryProvider);
    final text = Theme.of(context).textTheme;
    final others = [
      for (final recruiter in snapshot.recruiters)
        if (recruiter.id != session.recruiterId) recruiter,
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Transfer this call', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'A simulated handoff. The line stays on your screen until you end it.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          for (final recruiter in others)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: AvatarInitials(initials: initialsFor(recruiter.name)),
              title: Text(recruiter.name),
              subtitle: Text('${recruiter.title} · ${recruiter.city}'),
              onTap: () {
                final moved = ref
                    .read(callSessionProvider.notifier)
                    .transferTo(recruiter.id);
                Navigator.of(context).pop();
                if (!moved) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Simulated transfer to ${recruiter.name}.'),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
