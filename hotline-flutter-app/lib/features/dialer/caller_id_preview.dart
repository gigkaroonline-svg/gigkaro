import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import 'company_caller_id.dart';

class CallerIdPreview extends ConsumerWidget {
  const CallerIdPreview({this.lockedId, super.key});

  /// When set, shows the number used for the current call.
  final String? lockedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = lockedId ?? ref.watch(selectedCallerIdProvider);
    final callerId = companyCallerIdById(id);
    final text = Theme.of(context).textTheme;
    final locked = lockedId != null;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: locked ? null : () => _pick(context, ref),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.badge_outlined, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Candidate sees',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      callerId.candidateFacing,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Your mobile stays hidden.',
                      style: text.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (!locked)
                const Icon(Icons.expand_more, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pick(BuildContext context, WidgetRef ref) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => const _CallerIdSheet(),
    );
  }
}

class _CallerIdSheet extends ConsumerWidget {
  const _CallerIdSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedCallerIdProvider);
    final text = Theme.of(context).textTheme;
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
          Text('Company caller ID', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Candidates see the company desk. Recruiter mobiles are not listed.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          for (final callerId in CompanyCallerIds.all)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                selected == callerId.id
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: selected == callerId.id
                    ? AppColors.primary
                    : AppColors.textMuted,
              ),
              title: Text(callerId.company),
              subtitle: Text('${callerId.detail} · ${callerId.number}'),
              onTap: () {
                ref.read(selectedCallerIdProvider.notifier).select(callerId.id);
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
    );
  }
}
