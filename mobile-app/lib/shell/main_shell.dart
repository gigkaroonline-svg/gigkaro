import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers/auth_provider.dart';
import '../core/providers/notifications_provider.dart';
import '../core/services/app_update_service.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/app_header.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppUpdateService.checkAndPrompt(context);
    });
  }

  int _indexForLocation(String location) {
    if (location.startsWith('/jobs')) return 1;
    if (location.startsWith('/profile')) return 2;
    return 0;
  }

  void _goToTab(BuildContext context, int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    // About (and any other shell-stack push) sits above the tab body.
    // Clear it first so Home / Jobs / Profile actually become visible.
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
    }
    switch (index) {
      case 1:
        context.go('/jobs');
      case 2:
        context.go('/profile');
      default:
        context.go('/home');
    }
  }

  Future<void> _openJobAlerts(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!ref.read(authProvider).signedIn) {
      await context.push<bool>('/login');
      if (!context.mounted) return;
      if (!ref.read(authProvider).signedIn) return;
    }
    if (!context.mounted) return;
    await context.push('/notifications');
    ref.invalidate(jobAlertsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final index = _indexForLocation(location);
    final auth = ref.watch(authProvider);
    final showOffline = auth.ready && !auth.apiReachable;
    final unread = ref.watch(jobAlertsUnreadProvider);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (navigator.canPop()) {
          navigator.pop();
          return;
        }
        if (index != 0) {
          context.go('/home');
          return;
        }
        SystemNavigator.pop();
      },
      child: Scaffold(
        appBar: AppHeader(
          onFindJobs: () => _goToTab(context, 1),
          onProfile: () => _goToTab(context, 2),
          onJobAlerts: () => _openJobAlerts(context),
          jobAlertsUnread: unread,
        ),
        body: Column(
          children: [
            if (showOffline) const _OfflineRetryBanner(),
            Expanded(child: widget.child),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(color: AppColors.hairline),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x0A254C7B),
                blurRadius: 12,
                offset: Offset(0, -2),
              ),
            ],
          ),
          child: NavigationBar(
            selectedIndex: index,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shadowColor: Colors.transparent,
            elevation: 0,
            height: 72,
            indicatorColor: AppColors.primaryLight,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            onDestinationSelected: (i) => _goToTab(context, i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.work_outline_rounded),
                selectedIcon: Icon(Icons.work_rounded),
                label: 'Jobs',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineRetryBanner extends ConsumerStatefulWidget {
  const _OfflineRetryBanner();

  @override
  ConsumerState<_OfflineRetryBanner> createState() =>
      _OfflineRetryBannerState();
}

class _OfflineRetryBannerState extends ConsumerState<_OfflineRetryBanner> {
  static const _retryHold = Duration(seconds: 2);

  bool _retrying = false;

  Future<void> _onRetry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    final started = DateTime.now();
    try {
      await ref.read(authProvider.notifier).recheckApiReachability();
    } catch (_) {
      // Banner stays until connectivity returns.
    }
    final remaining = _retryHold - DateTime.now().difference(started);
    if (remaining > Duration.zero) {
      await Future<void>.delayed(remaining);
    }
    if (mounted) setState(() => _retrying = false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: const Color(0xFFFFF4E5),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        child: Row(
          children: [
            if (_retrying)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFFB54708),
                ),
              )
            else
              const Icon(
                Icons.wifi_off_rounded,
                size: 16,
                color: Color(0xFFB54708),
              ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _retrying
                    ? 'Retrying… Checking your connection.'
                    : 'You’re offline. Check your internet connection.',
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFB54708),
                  height: 1.3,
                ),
              ),
            ),
            TextButton(
              onPressed: _retrying ? null : _onRetry,
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFB54708),
                disabledForegroundColor:
                    const Color(0xFFB54708).withValues(alpha: 0.55),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(_retrying ? 'Retrying…' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
