import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_version.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_confirm_dialog.dart';
import '../../data/models/recruiter.dart';
import '../auth/portal_auth.dart';
import '../session/demo_role_controller.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(demoRoleProvider);
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;
    final groups = AppRoutes.moreGroups;

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          for (var index = 0; index < groups.length; index++) ...[
            if (index > 0) const SizedBox(height: 12),
            Text(groups[index].title, style: text.titleLarge),
            const SizedBox(height: 8),
            for (final path in groups[index].paths)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _LinkRow(
                  destination: AppRoutes.destinationFor(path),
                  locked: !roleAllows(
                    role,
                    AppRoutes.destinationFor(path).access,
                  ),
                ),
              ),
          ],
          const SizedBox(height: 8),
          const AppVersionLine(),
        ],
      ),
    );
  }
}

class _LinkRow extends ConsumerWidget {
  const _LinkRow({required this.destination, required this.locked});

  final AppDestination destination;
  final bool locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      onTap: () => _open(context, ref),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(
            locked ? Icons.lock_outline : destination.icon,
            color: AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(destination.label, style: text.titleSmall),
                if (locked)
                  Text(
                    destination.access == DestinationAccess.locked
                        ? 'Locked'
                        : 'Available in the Manager demo',
                    style: text.bodySmall,
                  ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    if (destination.access == DestinationAccess.locked) return;
    if (locked && ref.read(portalAccountProvider) != null) return;
    if (locked) {
      const nextRole = RecruiterRole.manager;
      final confirmed = await showAppConfirmDialog(
        context,
        title: '${nextRole.label} demo',
        message:
            '${destination.label} is part of the ${nextRole.label.toLowerCase()} preview. Switch role to open it?',
        confirmLabel: 'Switch to ${nextRole.label}',
      );
      if (!confirmed || !context.mounted) return;
      ref.read(demoRoleProvider.notifier).setRole(nextRole);
    }
    if (!context.mounted) return;
    context.go(destination.path);
  }
}
