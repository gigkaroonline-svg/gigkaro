import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants.dart';
import '../../core/profile/candidate_profile.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_error.dart';
import '../../core/widgets/skeleton.dart';
import '../about/about_screen.dart';

enum _ProfileViewState { loading, ready }

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.onBrowseJobs});

  final VoidCallback? onBrowseJobs;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const _scrollPhysics = AlwaysScrollableScrollPhysics(
    parent: ClampingScrollPhysics(),
  );

  _ProfileViewState _state = _ProfileViewState.loading;
  String? _inlineError;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() {
      _state = _ProfileViewState.loading;
      _inlineError = null;
    });
    try {
      if (ref.read(authProvider).signedIn) {
        await ref.read(authProvider.notifier).refreshProfile();
      }
      if (!mounted) return;
      setState(() => _state = _ProfileViewState.ready);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _ProfileViewState.ready;
        _inlineError = 'Couldn’t load your profile. Pull to refresh.';
      });
      showAppError(context, e, message: _inlineError);
    }
  }

  Future<void> _onRefresh() async {
    try {
      if (ref.read(authProvider).signedIn) {
        await ref.read(authProvider.notifier).refreshProfile();
      }
      if (!mounted) return;
      setState(() {
        _state = _ProfileViewState.ready;
        _inlineError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _inlineError = 'Refresh failed. Check your connection and try again.';
      });
      showAppError(context, e, message: _inlineError);
    }
  }

  Future<void> _retryInline() async {
    setState(() => _inlineError = null);
    await _onRefresh();
  }

  void _dismissKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusManager.instance.primaryFocus?.unfocus();
    });
  }

  Future<void> _openApplications({String? view}) async {
    _dismissKeyboard();
    try {
      final path = view == null || view.isEmpty
          ? '/applications'
          : '/applications?view=$view';
      await context.push(path);
      if (!mounted) return;
      _dismissKeyboard();
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      showAppError(
        context,
        e,
        message: 'Couldn’t open applications. Please try again.',
      );
    }
  }

  Future<void> _openSaved() async {
    _dismissKeyboard();
    try {
      await context.push('/saved');
      if (!mounted) return;
      _dismissKeyboard();
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      showAppError(
        context,
        e,
        message: 'Couldn’t open saved jobs. Please try again.',
      );
    }
  }

  Future<void> _openPreferences({String? section}) async {
    _dismissKeyboard();
    try {
      final path = section == null || section.isEmpty
          ? '/preferences'
          : '/preferences?section=$section';
      await context.push(path);
      if (!mounted) return;
      _dismissKeyboard();
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      showAppError(
        context,
        e,
        message: 'Couldn’t open preferences. Please try again.',
      );
    }
  }

  Future<void> _openPersonalDetails() async {
    _dismissKeyboard();
    try {
      await context.push('/complete-profile?edit=1');
      if (!mounted) return;
      _dismissKeyboard();
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      showAppError(
        context,
        e,
        message: 'Couldn’t open personal information. Please try again.',
      );
    }
  }

  Future<void> _openSettings() async {
    _dismissKeyboard();
    try {
      await context.push('/settings');
      if (!mounted) return;
      _dismissKeyboard();
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      showAppError(
        context,
        e,
        message: 'Couldn’t open settings. Please try again.',
      );
    }
  }

  Future<void> _signOut() async {
    _dismissKeyboard();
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
              ),
              child: const Text('Sign out'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(authProvider.notifier).signOut();
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          duration: Duration(seconds: 2),
          content: Text('Signed out'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      showAppError(context, e, message: 'Couldn’t sign out. Please try again.');
    }
  }

  Future<void> _openLogin() async {
    _dismissKeyboard();
    try {
      final result = await context.push<bool>('/login');
      if (!mounted) return;
      _dismissKeyboard();
      if (result == true || ref.read(authProvider).signedIn) {
        setState(() {});
      }
    } catch (e) {
      if (!mounted) return;
      showAppError(
        context,
        e,
        message: 'Couldn’t open sign in. Please try again.',
      );
    }
  }

  void _openHelp() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        final textTheme = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.sheetHandle,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Help & support',
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.foreground,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Need help with applications, profile or payments? Reach us at support@${AppConstants.appName.toLowerCase()}.com',
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Got it'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openAbout() async {
    _dismissKeyboard();
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const AboutScreen(),
        ),
      );
      if (!mounted) return;
      _dismissKeyboard();
    } catch (e) {
      if (!mounted) return;
      showAppError(
        context,
        e,
        message: 'Couldn’t open About. Please try again.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final user = auth.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: switch (_state) {
        _ProfileViewState.loading => const ProfileSkeleton(),
        _ProfileViewState.ready => RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _onRefresh,
          child: _ProfileBody(
            signedIn: auth.signedIn,
            accountName: auth.effectiveApplicant.name.trim().isNotEmpty
                ? auth.effectiveApplicant.name
                : user?.name,
            mobile: auth.mobile,
            preferences: auth.preferences,
            profileCompletion:
                auth.signedIn ? (user?.profileCompletion ?? 0) : null,
            onOpenApplications: () => _openApplications(),
            onOpenInterviews: () => _openApplications(view: 'interview'),
            onOpenSelected: () => _openApplications(view: 'selected'),
            onOpenSaved: _openSaved,
            onOpenPersonalDetails: _openPersonalDetails,
            onOpenCategories: () => _openPreferences(section: 'categories'),
            onOpenLocation: () => _openPreferences(section: 'location'),
            onOpenWorkPreferences: () => _openPreferences(section: 'work'),
            onOpenSettings: _openSettings,
            onSignOut: auth.signedIn ? _signOut : null,
            onOpenHelp: _openHelp,
            onOpenAbout: _openAbout,
            onSignIn: _openLogin,
            inlineError: _inlineError,
            onRetryError: _retryInline,
            scrollPhysics: _scrollPhysics,
          ),
        ),
      },
    );
  }
}

class _ProfileBody extends StatefulWidget {
  const _ProfileBody({
    required this.signedIn,
    required this.preferences,
    required this.profileCompletion,
    required this.onOpenApplications,
    required this.onOpenInterviews,
    required this.onOpenSelected,
    required this.onOpenSaved,
    required this.onOpenPersonalDetails,
    required this.onOpenCategories,
    required this.onOpenLocation,
    required this.onOpenWorkPreferences,
    required this.onOpenSettings,
    required this.onOpenHelp,
    required this.onOpenAbout,
    required this.onSignIn,
    required this.scrollPhysics,
    this.onSignOut,
    this.accountName,
    this.mobile,
    this.inlineError,
    this.onRetryError,
  });

  final bool signedIn;
  final String? accountName;
  final String? mobile;
  final CandidateProfileDraft preferences;
  /// Null for guests — completion UI is hidden.
  final int? profileCompletion;
  final VoidCallback onOpenApplications;
  final VoidCallback onOpenInterviews;
  final VoidCallback onOpenSelected;
  final VoidCallback onOpenSaved;
  final VoidCallback onOpenPersonalDetails;
  final VoidCallback onOpenCategories;
  final VoidCallback onOpenLocation;
  final VoidCallback onOpenWorkPreferences;
  final VoidCallback onOpenSettings;
  final VoidCallback? onSignOut;
  final VoidCallback onOpenHelp;
  final VoidCallback onOpenAbout;
  final VoidCallback onSignIn;
  final String? inlineError;
  final VoidCallback? onRetryError;
  final ScrollPhysics scrollPhysics;

  @override
  State<_ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends State<_ProfileBody> {
  String get _displayName {
    final name = widget.accountName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    return widget.signedIn ? 'Your name' : 'Guest';
  }

  String get _phoneLabel {
    final raw = widget.mobile?.trim() ?? '';
    if (raw.length == 10) {
      return '+91 ${raw.substring(0, 5)} ${raw.substring(5)}';
    }
    if (raw.isNotEmpty) return '+91 $raw';
    return widget.signedIn ? 'Add mobile number' : 'Sign in to add details';
  }

  String get _locationLabel {
    final city = widget.preferences.city.trim();
    if (city.isNotEmpty) return city;
    final pin = widget.preferences.pincode.trim();
    if (pin.isNotEmpty) return pin;
    return widget.signedIn ? 'Add location' : 'Add location';
  }

  VoidCallback get _authGate =>
      widget.signedIn ? widget.onOpenPersonalDetails : widget.onSignIn;

  VoidCallback get _categoriesGate =>
      widget.signedIn ? widget.onOpenCategories : widget.onSignIn;

  VoidCallback get _locationGate =>
      widget.signedIn ? widget.onOpenLocation : widget.onSignIn;

  VoidCallback get _workGate =>
      widget.signedIn ? widget.onOpenWorkPreferences : widget.onSignIn;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final completion = widget.profileCompletion?.clamp(0, 100);

    return ListView(
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
      children: [
        Text(
          'My Profile',
          style: textTheme.headlineSmall?.copyWith(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: AppColors.foreground,
          ),
        ),
        if (widget.inlineError != null) ...[
          const SizedBox(height: 10),
          InlineErrorBanner(
            message: widget.inlineError!,
            onRetry: widget.onRetryError,
          ),
        ],
        const SizedBox(height: 16),
        _ProfileHeaderCard(
          displayName: _displayName,
          phoneLabel: _phoneLabel,
          locationLabel: _locationLabel,
          completion: completion,
          onEdit: _authGate,
        ),
        if (!widget.signedIn) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: AppColors.calloutBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.calloutBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sign in to unlock your profile',
                  style: textTheme.titleSmall?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.foreground,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Save jobs, track applications and keep preferences in one place.',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    height: 1.45,
                    color: AppColors.calloutFg,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: widget.onSignIn,
                  child: const Text('Sign in with OTP'),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 28),
        Text(
          'My Job Activity',
          style: textTheme.titleMedium?.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: AppColors.foreground,
          ),
        ),
        const SizedBox(height: 12),
        _JobActivityGrid(
          onApplied: widget.signedIn
              ? widget.onOpenApplications
              : widget.onSignIn,
          onSaved: widget.signedIn ? widget.onOpenSaved : widget.onSignIn,
          onInterviews: widget.signedIn
              ? widget.onOpenInterviews
              : widget.onSignIn,
          onSelected: widget.signedIn
              ? widget.onOpenSelected
              : widget.onSignIn,
        ),
        const SizedBox(height: 28),
        Text(
          'My Profile',
          style: textTheme.titleMedium?.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: AppColors.foreground,
          ),
        ),
        const SizedBox(height: 6),
        _ProfileLinkTile(
          icon: Icons.person_outline_rounded,
          label: 'Personal Information',
          onTap: _authGate,
        ),
        _ProfileLinkTile(
          icon: Icons.work_outline_rounded,
          label: 'Preferred Job Categories',
          onTap: _categoriesGate,
        ),
        _ProfileLinkTile(
          icon: Icons.location_on_outlined,
          label: 'Preferred Location',
          onTap: _locationGate,
        ),
        _ProfileLinkTile(
          icon: Icons.schedule_outlined,
          label: 'Work Preferences',
          onTap: _workGate,
        ),
        const SizedBox(height: 22),
        Text(
          'More',
          style: textTheme.titleMedium?.copyWith(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: AppColors.foreground,
          ),
        ),
        const SizedBox(height: 6),
        _ProfileLinkTile(
          icon: Icons.settings_outlined,
          label: 'Settings',
          onTap: widget.signedIn ? widget.onOpenSettings : widget.onSignIn,
        ),
        _ProfileLinkTile(
          icon: Icons.headset_mic_outlined,
          label: 'Help & Support',
          onTap: widget.onOpenHelp,
        ),
        _ProfileLinkTile(
          icon: Icons.info_outline_rounded,
          label: 'About ${AppConstants.appName}',
          onTap: widget.onOpenAbout,
        ),
        if (widget.onSignOut != null) ...[
          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton.icon(
              onPressed: widget.onSignOut,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text(
                'Log Out',
                style: textTheme.titleSmall?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.roseFg,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.roseFg,
                backgroundColor: AppColors.roseBg,
                side: BorderSide(
                  color: AppColors.roseFg.withValues(alpha: 0.28),
                  width: 1.2,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 22),
        Text(
          '${AppConstants.appName} · ${AppConstants.tagline}',
          textAlign: TextAlign.center,
          style: textTheme.labelSmall?.copyWith(
            fontSize: 12,
            color: AppColors.hint,
          ),
        ),
      ],
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({
    required this.displayName,
    required this.phoneLabel,
    required this.locationLabel,
    required this.completion,
    required this.onEdit,
  });

  final String displayName;
  final String phoneLabel;
  final String locationLabel;
  /// Null hides the completion bar (guests).
  final int? completion;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final showCompletion = completion != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.avatarBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  size: 28,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: AppColors.foreground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      phoneLabel,
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.hint,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            locationLabel,
                            style: textTheme.bodySmall?.copyWith(
                              fontSize: 13,
                              color: AppColors.hint,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: AppColors.greenBg,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    child: Text(
                      'Edit',
                      style: textTheme.labelLarge?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.greenFg,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (showCompletion) ...[
            const SizedBox(height: 16),
            const Divider(height: 1, thickness: 1, color: AppColors.hairline),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Profile completion',
                    style: textTheme.titleSmall?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.foreground,
                    ),
                  ),
                ),
                Text(
                  '$completion%',
                  style: textTheme.titleSmall?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.greenFg,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: completion! / 100,
                minHeight: 8,
                backgroundColor: AppColors.border,
                color: AppColors.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _JobActivityGrid extends StatelessWidget {
  const _JobActivityGrid({
    required this.onApplied,
    required this.onSaved,
    required this.onInterviews,
    required this.onSelected,
  });

  final VoidCallback onApplied;
  final VoidCallback onSaved;
  final VoidCallback onInterviews;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _JobActivityChip(
                icon: Icons.work_outline_rounded,
                label: 'Applied Jobs',
                onTap: onApplied,
                iconBg: AppColors.primaryLight,
                iconFg: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _JobActivityChip(
                icon: Icons.bookmark_border_rounded,
                label: 'Saved Jobs',
                onTap: onSaved,
                iconBg: AppColors.roseBg,
                iconFg: AppColors.roseFg,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _JobActivityChip(
                icon: Icons.event_available_outlined,
                label: 'Interviews',
                onTap: onInterviews,
                iconBg: AppColors.violetBg,
                iconFg: AppColors.violetFg,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _JobActivityChip(
                icon: Icons.check_circle_outline_rounded,
                label: 'Offer',
                onTap: onSelected,
                iconBg: AppColors.greenBg,
                iconFg: AppColors.greenFg,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _JobActivityChip extends StatelessWidget {
  const _JobActivityChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconBg = AppColors.primaryLight,
    this.iconFg = AppColors.primary,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color iconBg;
  final Color iconFg;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: iconFg),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.chevron,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileLinkTile extends StatelessWidget {
  const _ProfileLinkTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: textTheme.titleSmall?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.foreground,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: AppColors.chevron,
            ),
          ],
        ),
      ),
    );
  }
}
