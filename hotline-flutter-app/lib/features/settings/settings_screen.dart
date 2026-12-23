import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_version.dart';
import '../../core/format/formatters.dart';
import '../../core/navigation/app_destination.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_confirm_dialog.dart';
import '../../core/widgets/candidate_card.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/mock/mock_repository.dart';
import '../../data/models/recruiter.dart';
import '../auth/portal_auth.dart';
import '../call/call_session_controller.dart';
import '../power_dialer/power_dialer.dart';
import '../session/demo_role_controller.dart';
import '../splash/demo_session.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(demoRoleProvider);
    final recruiter = ref.watch(currentRecruiterProvider);
    final snapshot = ref.watch(mockRepositoryProvider);
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;

    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text('Profile', style: text.titleLarge),
          const SizedBox(height: 8),
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AvatarInitials(initials: initialsFor(recruiter.name), size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(recruiter.name, style: text.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        '${recruiter.title} · ${recruiter.city}',
                        style: text.bodyMedium,
                      ),
                      Text(recruiter.teamName, style: text.bodySmall),
                      Text(recruiter.email, style: text.bodySmall),
                      const SizedBox(height: 8),
                      StatusChip(label: role.label, tone: StatusTone.info),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Session', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Sign out clears the mock session on this device. Passwords are not stored.',
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const ValueKey('sign-out'),
            onPressed: () => _signOut(context, ref),
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
          if (ref.watch(portalAccountProvider) == null) ...[
            const SizedBox(height: 20),
            Text('Demo role', style: text.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Switch the preview persona. This does not sign anyone in.',
              style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            for (final option in RecruiterRole.values) ...[
              _RoleCard(
                role: option,
                selected: option == role,
                persona: snapshot.personaFor(option),
                onTap: () =>
                    ref.read(demoRoleProvider.notifier).setRole(option),
              ),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 12),
          Text('Phone dialer', style: text.titleLarge),
          const SizedBox(height: 4),
          const AppCard(
            key: ValueKey('phone-dialer-note'),
            child: Text(
              'Calls open in the phone’s calling app. Hotline does not choose the SIM, caller ID, or whether the call connects.',
            ),
          ),
          const SizedBox(height: 24),
          Text('About GigKaro Recruit', style: text.titleLarge),
          const SizedBox(height: 8),
          const AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GigKaro Recruit is a local preview of the recruiter calling workspace. Calls, messages, reminders, and activity are simulated on this device. The app does not use the microphone, contacts, a phone line, or push notifications.',
                ),
                SizedBox(height: 12),
                AppVersionLine(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Sign out?',
      message:
          'This signs you out of the portal on this device and returns to sign-in. A remembered email stays only if Remember Me was on. Passwords are not stored.',
      confirmLabel: 'Sign out',
      cancelLabel: 'Stay signed in',
    );
    if (!confirmed || !context.mounted) return;
    final router = GoRouter.of(context);
    ref.read(callSessionProvider.notifier).reset();
    ref.read(powerDialerProvider.notifier).reset();
    ref.read(demoSessionProvider.notifier).signOut();
    router.go(AppRoutes.login);
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.role,
    required this.selected,
    required this.persona,
    required this.onTap,
  });

  final RecruiterRole role;
  final bool selected;
  final Recruiter persona;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      key: ValueKey('role-${role.name}'),
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(role.label, style: text.titleSmall),
                Text(
                  '${persona.name} · ${persona.title}',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
