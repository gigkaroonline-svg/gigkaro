import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/notifications/notification_permission.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/app_colors.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  bool _emailNotifications = true;
  bool _smsNotifications = false;
  bool _inAppNotifications = false;
  bool _savingEmail = false;
  bool _savingSms = false;
  bool _savingInApp = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final auth = ref.read(authProvider);
    _emailNotifications = auth.emailNotifications;
    _smsNotifications = auth.smsNotifications;
    _inAppNotifications = auth.nearbyAlerts;
    _syncInAppWithPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncInAppWithPermission();
    }
  }

  Future<void> _syncInAppWithPermission() async {
    final granted = await isNotificationPermissionGranted();
    if (!mounted) return;
    final preferred = ref.read(authProvider).nearbyAlerts;
    setState(() {
      _inAppNotifications = preferred && granted;
    });
  }

  Future<void> _onEmailChanged(bool value) async {
    if (_savingEmail) return;
    setState(() {
      _savingEmail = true;
      _emailNotifications = value;
    });
    try {
      await ref.read(authProvider.notifier).saveSettings(
            emailNotifications: value,
          );
      if (!mounted) return;
      setState(() => _savingEmail = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _savingEmail = false;
        _emailNotifications = !value;
      });
      _showMessage('Couldn’t update email notifications. Try again.');
    }
  }

  Future<void> _onSmsChanged(bool value) async {
    if (_savingSms) return;
    setState(() {
      _savingSms = true;
      _smsNotifications = value;
    });
    try {
      await ref.read(authProvider.notifier).saveSettings(
            smsNotifications: value,
          );
      if (!mounted) return;
      setState(() => _savingSms = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _savingSms = false;
        _smsNotifications = !value;
      });
      _showMessage('Couldn’t update SMS notifications. Try again.');
    }
  }

  Future<void> _onInAppChanged(bool value) async {
    if (_savingInApp) return;

    if (value) {
      final allowed = await requestNotificationPermission();
      if (!mounted) return;
      if (!allowed) {
        _showMessage(
          'Allow notifications in system settings to enable in-app alerts.',
        );
        setState(() => _inAppNotifications = false);
        return;
      }
    }

    setState(() {
      _savingInApp = true;
      _inAppNotifications = value;
    });

    try {
      await ref.read(authProvider.notifier).saveSettings(
            nearbyAlerts: value,
          );
      if (!mounted) return;
      setState(() => _savingInApp = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _savingInApp = false;
        _inAppNotifications = !value;
      });
      _showMessage('Couldn’t update in-app notifications. Try again.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        content: Text(message),
      ),
    );
  }

  Future<void> _signIn() async {
    final result = await context.push<bool>('/login');
    if (!mounted) return;
    if (result == true || ref.read(authProvider).signedIn) {
      final auth = ref.read(authProvider);
      setState(() {
        _emailNotifications = auth.emailNotifications;
        _smsNotifications = auth.smsNotifications;
        _inAppNotifications = auth.nearbyAlerts;
      });
      await _syncInAppWithPermission();
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(
            'Sign out?',
            style: textTheme.titleLarge?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: AppColors.foreground,
            ),
          ),
          content: Text(
            'You’ll need to sign in again to sync applications and preferences on this device.',
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.mutedForeground,
                ),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                backgroundColor: AppColors.roseFg,
                foregroundColor: Colors.white,
              ),
              child: const Text('Sign out'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    await ref.read(authProvider.notifier).signOut();
    if (!mounted) return;
    final auth = ref.read(authProvider);
    setState(() {
      _emailNotifications = auth.emailNotifications;
      _smsNotifications = auth.smsNotifications;
      _inAppNotifications = auth.nearbyAlerts;
    });
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        duration: Duration(seconds: 2),
        content: Text('Signed out — personal data is hidden'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final auth = ref.watch(authProvider);
    final signedIn = auth.signedIn;

    return Scaffold(
      backgroundColor: AppColors.surfaceSecondary,
      appBar: AppBar(
        title: Text(
          'Settings',
          style: textTheme.titleLarge?.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: AppColors.foreground,
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
        children: [
          Text(
            'Make GigKaro work for you — alerts for your job search.',
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              height: 1.5,
              color: AppColors.mutedForeground,
            ),
          ),
          const SizedBox(height: 20),
          _SettingsCard(
            title: 'Notification Preferences',
            child: Column(
              children: [
                _NotificationToggleRow(
                  title: 'Email Notifications',
                  description:
                      'Receive updates, reports, and important account notifications via email.',
                  value: _emailNotifications,
                  saving: _savingEmail,
                  showDivider: true,
                  onChanged: _onEmailChanged,
                ),
                _NotificationToggleRow(
                  title: 'SMS Notifications',
                  description:
                      'Receive critical alerts and security-related notifications via SMS.',
                  value: _smsNotifications,
                  saving: _savingSms,
                  showDivider: true,
                  onChanged: _onSmsChanged,
                ),
                _NotificationToggleRow(
                  title: 'In-App Notifications',
                  description:
                      'See notifications directly inside the application.',
                  value: _inAppNotifications,
                  saving: _savingInApp,
                  showDivider: false,
                  onChanged: _onInAppChanged,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Changes are saved automatically.',
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      height: 1.4,
                      color: AppColors.hint,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SettingsCard(
            title: 'Your account',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  signedIn
                      ? (auth.mobile != null
                            ? 'Signed in as +91 ${auth.mobile}'
                            : 'You’re signed in on this device.')
                      : 'You’re browsing as a guest. Sign in to sync applications and preferences.',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 14,
                    height: 1.45,
                    color: AppColors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 14),
                if (signedIn)
                  OutlinedButton.icon(
                    onPressed: _signOut,
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Sign out'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      foregroundColor: AppColors.roseFg,
                      backgroundColor: AppColors.roseBg,
                      side: BorderSide(
                        color: AppColors.roseFg.withValues(alpha: 0.28),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  )
                else
                  FilledButton(
                    onPressed: _signIn,
                    child: const Text('Sign in'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationToggleRow extends StatelessWidget {
  const _NotificationToggleRow({
    required this.title,
    required this.description,
    required this.value,
    required this.saving,
    required this.showDivider,
    required this.onChanged,
  });

  final String title;
  final String description;
  final bool value;
  final bool saving;
  final bool showDivider;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.foreground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: textTheme.bodySmall?.copyWith(
                        fontSize: 13,
                        height: 1.45,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (saving)
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: Padding(
                    padding: EdgeInsets.all(4),
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  ),
                )
              else
                Switch(
                  value: value,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.primary,
                  inactiveThumbColor: Colors.white,
                  inactiveTrackColor: const Color(0xFFE4E7EC),
                  trackOutlineColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return Colors.transparent;
                    }
                    return const Color(0xFFD0D5DD);
                  }),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onChanged: onChanged,
                ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(
            height: 1,
            thickness: 1,
            color: Color(0xFFEEF2F7),
          ),
      ],
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE1E7F1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
