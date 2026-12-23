import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/mock/mock_repository.dart';
import '../../data/models/recruiter.dart';
import '../../features/call/call_session.dart';
import '../../features/call/call_session_controller.dart';
import '../../features/dialer/handoff_controller.dart';
import '../../features/dialer/pending_update_card.dart';
import '../../features/auth/portal_auth.dart';
import '../../features/presence/active_user_presence.dart';
import '../../features/session/demo_role_controller.dart';
import '../../data/models/activity_session.dart';
import '../../features/offline/connection_banner.dart';
import '../../features/splash/hotline_mark.dart';
import '../../features/working_time/work_time.dart';
import '../../features/working_time/work_time_controller.dart';
import '../format/formatters.dart';
import '../layout/breakpoints.dart';
import '../navigation/app_destination.dart';
import '../theme/app_colors.dart';
import '../widgets/app_confirm_dialog.dart';
import '../widgets/status_chip.dart';

const idleOfflineTimeout = Duration(minutes: 5);

const idleBreakReason = 'No activity';

final idleOfflineTimeoutProvider = Provider<Duration>(
  (ref) => idleOfflineTimeout,
);

class AppShell extends ConsumerWidget {
  const AppShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouter.of(context).state.uri.path;
    ref.read(activeUserPresenceProvider.notifier).onRouteChanged(location);
    final width = MediaQuery.sizeOf(context).width;
    final mobile = AppBreakpoints.isMobile(width);
    final collapsed = ref.watch(sidebarCollapsedProvider);
    final role = ref.watch(demoRoleProvider);
    final recruiter = ref.watch(currentRecruiterProvider);
    final session = ref.watch(callSessionProvider);
    ref.listen(handoffProvider, (previous, next) {
      if (!next.openReview || previous?.openReview == true) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final path = GoRouter.of(context).state.uri.path;
        if (path != AppRoutes.callReview) {
          context.go(AppRoutes.callReview);
        }
        ref.read(handoffProvider.notifier).markReviewOpened();
      });
    });
    ref.listen(callSessionProvider, (previous, next) {
      final wasLogging =
          previous?.phase == CallPhase.dispositionRequired ||
          previous?.phase == CallPhase.ended;
      if (!wasLogging || next.phase != CallPhase.completed) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final path = GoRouter.of(context).state.uri.path;
        if (path != AppRoutes.callReview) return;
        final handoff = ref.read(handoffProvider);
        if (handoff.pending != null || handoff.nextCandidate != null) return;
        context.go(AppRoutes.dialer);
      });
    });
    ref.watch(workTimeProvider);
    final snapshot = ref.watch(mockRepositoryProvider);
    final candidateName = location.contains('/candidates/')
        ? snapshot.candidateById(location.split('/').last)?.name
        : null;
    final recruiterName = location.startsWith('${AppRoutes.team}/')
        ? snapshot.recruiterById(location.split('/').last)?.name
        : null;
    final jobName = location.startsWith('${AppRoutes.jobs}/')
        ? snapshot.jobById(location.split('/').last)?.title
        : null;
    final onDialer = location == AppRoutes.dialer;
    final callOpen = session.phase.isVisible;
    final immersive = mobile && onDialer && callOpen;
    final showingNext =
        location == AppRoutes.callReview &&
        ref.watch(handoffProvider).nextCandidate != null;
    final title = immersive
        ? 'Call'
        : showingNext
        ? 'Next call'
        : shellTitle(location, candidateName, recruiterName, jobName);
    final showBack = !isPrimaryPath(location) || immersive;

    final body = Column(
      children: [
        _TopBar(
          title: isPrimaryPath(location) ? null : title,
          showBack: showBack,
          backTooltip: immersive ? 'Minimize call' : 'Back',
          recruiter: recruiter,
          compact: mobile,
          onBack: () {
            if (immersive) {
              context.go(AppRoutes.home);
              return;
            }
            _goBack(context, ref, location);
          },
        ),
        const PendingUpdateCard(),
        const _OfflineBanner(),
        const ConnectionBanner(),
        // The nested navigator's modal barrier blocks semantics of everything
        // painted before it. A boundary here keeps the sidebar, top bar, and
        // call bar in the accessibility tree.
        Expanded(
          child: PrimaryScrollController.none(
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              child: navigationShell,
            ),
          ),
        ),
      ],
    );

    if (mobile) {
      return HotlineStatusBar(
        child: _BreakLock(
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Expanded(child: body),
                  if (!immersive) _BottomNav(navigationShell: navigationShell),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return HotlineStatusBar(
      child: _BreakLock(
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: Row(
            children: [
              _Sidebar(
                location: location,
                role: role,
                collapsed: collapsed,
                navigationShell: navigationShell,
                onToggle: () =>
                    ref.read(sidebarCollapsedProvider.notifier).toggle(),
              ),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }

  void _goBack(BuildContext context, WidgetRef ref, String location) {
    if (location == AppRoutes.callReview &&
        ref.read(handoffProvider).nextCandidate != null) {
      ref.read(handoffProvider.notifier).clearNext();
      context.go(AppRoutes.dialer);
      return;
    }
    if (context.canPop()) {
      context.pop();
      return;
    }
    if (location == AppRoutes.pendingChanges ||
        location == AppRoutes.callReview) {
      context.go(AppRoutes.home);
      return;
    }
    if (location.startsWith('/queue/')) {
      context.go(AppRoutes.queue);
      return;
    }
    if (location.startsWith('${AppRoutes.candidates}/')) {
      context.go(AppRoutes.candidates);
      return;
    }
    if (location.startsWith('${AppRoutes.followUps}/')) {
      context.go(AppRoutes.followUps);
      return;
    }
    if (location.startsWith('${AppRoutes.team}/')) {
      context.go(AppRoutes.team);
      return;
    }
    if (location.startsWith('${AppRoutes.jobs}/')) {
      context.go(AppRoutes.jobs);
      return;
    }
    if (location.startsWith('${AppRoutes.history}/')) {
      context.go(AppRoutes.history);
      return;
    }
    context.go(AppRoutes.more);
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({
    required this.title,
    required this.showBack,
    required this.backTooltip,
    required this.recruiter,
    required this.compact,
    required this.onBack,
  });

  final String? title;
  final bool showBack;
  final String backTooltip;
  final Recruiter recruiter;
  final bool compact;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      child: Container(
        height: compact ? 60 : 68,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            if (showBack)
              IconButton(
                tooltip: backTooltip,
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back),
              )
            else ...[
              const SizedBox(width: 8),
              const _EarlyJobsLogo(),
            ],
            const SizedBox(width: 8),
            if (title == null)
              const Spacer()
            else
              Expanded(
                child: Text(
                  title!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: compact ? text.titleMedium : text.titleLarge,
                ),
              ),
            if (!compact) ...[
              const SizedBox(width: 8),
              StatusChip(label: recruiter.role.label, tone: StatusTone.info),
            ],
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

class _EarlyJobsLogo extends StatelessWidget {
  const _EarlyJobsLogo();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/gigkaro_logo.png',
      height: 28,
      fit: BoxFit.contain,
      semanticLabel: 'GigKaro',
    );
  }
}

class _BreakLock extends ConsumerStatefulWidget {
  const _BreakLock({required this.child});

  final Widget child;

  @override
  ConsumerState<_BreakLock> createState() => _BreakLockState();
}

class _BreakLockState extends ConsumerState<_BreakLock> {
  Timer? _clock;
  Timer? _idle;
  var _goingOffline = false;

  @override
  void dispose() {
    _clock?.cancel();
    _idle?.cancel();
    super.dispose();
  }

  void _noteActivity() {
    _idle?.cancel();
    _idle = null;
    _armIdle();
  }

  void _armIdle() {
    if (_idle != null || _goingOffline) return;
    final recruiter = ref.read(currentRecruiterProvider);
    final segment = ref
        .read(workTimeProvider)
        .openShiftFor(recruiter.id)
        ?.openSegment;
    if (segment?.activity == WorkActivity.breakTime) return;
    if (ref.read(callSessionProvider).blocksNewCall) return;
    final timeout = ref.read(idleOfflineTimeoutProvider);
    _idle = Timer(timeout, () {
      unawaited(_goOfflineForIdle());
    });
  }

  Future<void> _goOfflineForIdle() async {
    _idle = null;
    if (!mounted || _goingOffline) return;
    if (ref.read(callSessionProvider).blocksNewCall) return;
    final recruiterId = ref.read(currentRecruiterProvider).id;
    final work = ref.read(workTimeProvider.notifier);
    _goingOffline = true;
    await work.startWork();
    final started = await work.startBreak(idleBreakReason);
    _goingOffline = false;
    if (!mounted) return;
    if (!started) {
      _armIdle();
      return;
    }
    ref
        .read(mockRepositoryProvider.notifier)
        .setPresence(recruiterId: recruiterId, presence: Presence.away);
  }

  void _syncClock(bool onBreak) {
    if (!onBreak) {
      _clock?.cancel();
      _clock = null;
      return;
    }
    _clock ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final recruiter = ref.watch(currentRecruiterProvider);
    final segment = ref
        .watch(workTimeProvider)
        .openShiftFor(recruiter.id)
        ?.openSegment;
    final onBreak = segment?.activity == WorkActivity.breakTime;
    final onCall = ref.watch(callSessionProvider).blocksNewCall;
    ref.listen(callSessionProvider, (previous, next) {
      if (previous?.phase == next.phase) return;
      _noteActivity();
    });
    _syncClock(onBreak);
    if (onBreak || onCall) {
      _idle?.cancel();
      _idle = null;
    } else {
      _armIdle();
    }
    final timedOut = isIdleBreakReason(segment?.breakReason);
    final text = Theme.of(context).textTheme;
    final elapsed = segment?.durationUntil(DateTime.now()) ?? Duration.zero;
    final reason = segment?.breakReason;

    return PopScope(
      canPop: !onBreak,
      child: Stack(
        children: [
          Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => _noteActivity(),
            onPointerMove: (_) => _noteActivity(),
            onPointerSignal: (_) => _noteActivity(),
            child: widget.child,
          ),
          if (onBreak)
            Positioned.fill(
              child: ColoredBox(
                color: const Color(0x99000000),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Material(
                      key: const ValueKey('offline-break-popup'),
                      color: AppColors.surface,
                      elevation: 8,
                      borderRadius: BorderRadius.circular(16),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.pause_circle_outline,
                                size: 36,
                                color: AppColors.warningText,
                              ),
                              const SizedBox(height: 12),
                              Text('Offline', style: text.headlineSmall),
                              const SizedBox(height: 8),
                              Text(
                                timedOut
                                    ? 'No activity. You have been switched offline.'
                                    : 'You are on a break. Calling stays paused until you go back online.',
                                textAlign: TextAlign.center,
                                style: text.bodyMedium?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              if (!timedOut &&
                                  reason != null &&
                                  reason.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(reason, style: text.titleSmall),
                              ],
                              const SizedBox(height: 20),
                              Text(
                                'Break time',
                                style: text.labelLarge?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                formatTimer(elapsed),
                                key: const ValueKey('offline-break-timer'),
                                style: text.headlineMedium,
                              ),
                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: FilledButton(
                                  key: const ValueKey('offline-go-online'),
                                  onPressed: () => _goOnline(recruiter.id),
                                  child: const Text('Go online'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _goOnline(String recruiterId) async {
    final work = ref.read(workTimeProvider.notifier);
    final resumed = await work.resumeWork();
    if (!mounted) return;
    if (!resumed) {
      final message =
          ref.read(workTimeProvider).error ?? 'You are not on a break.';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    ref
        .read(mockRepositoryProvider.notifier)
        .setPresence(recruiterId: recruiterId, presence: Presence.online);
  }
}

class _OfflineBanner extends ConsumerWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recruiter = ref.watch(currentRecruiterProvider);
    final onBreak =
        ref
            .watch(workTimeProvider)
            .openShiftFor(recruiter.id)
            ?.openSegment
            ?.activity ==
        WorkActivity.breakTime;
    if (!onBreak) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return Material(
      key: const ValueKey('main-offline-banner'),
      color: AppColors.warningSoft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.pause_circle_outline,
                size: 18,
                color: AppColors.warningText,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Offline',
                    style: text.labelLarge?.copyWith(
                      color: AppColors.warningText,
                    ),
                  ),
                  Text(
                    'You are on a break. Calling stays paused until you switch back to Online.',
                    style: text.bodySmall?.copyWith(color: AppColors.text),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final location = GoRouter.of(context).state.uri.path;
    return Material(
      color: AppColors.surface,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                for (var index = 0; index < AppRoutes.primary.length; index++)
                  Expanded(
                    child: _NavButton(
                      destination: AppRoutes.primary[index],
                      selected: _selected(
                        location,
                        AppRoutes.primary[index].path,
                      ),
                      onTap: () {
                        navigationShell.goBranch(
                          index,
                          initialLocation:
                              index == navigationShell.currentIndex,
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.location,
    required this.role,
    required this.collapsed,
    required this.navigationShell,
    required this.onToggle,
  });

  final String location;
  final RecruiterRole role;
  final bool collapsed;
  final StatefulNavigationShell navigationShell;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: collapsed ? 80 : 256,
      child: Material(
        color: AppColors.surface,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(right: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
            child: Column(
              children: [
                SizedBox(
                  height: 72,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: collapsed ? 0 : 16,
                    ),
                    child: Row(
                      mainAxisAlignment: collapsed
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.headset_mic_outlined,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        if (!collapsed) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('GigKaro Recruit', style: text.titleSmall),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 12,
                    ),
                    children: [
                      for (final destination in AppRoutes.workspace)
                        _SideItem(
                          destination: destination,
                          collapsed: collapsed,
                          selected: _selected(location, destination.path),
                          locked: !roleAllows(role, destination.access),
                          navigationShell: navigationShell,
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Align(
                  alignment: collapsed
                      ? Alignment.center
                      : Alignment.centerLeft,
                  child: IconButton(
                    tooltip: collapsed ? 'Expand sidebar' : 'Collapse sidebar',
                    onPressed: onToggle,
                    icon: Icon(
                      collapsed
                          ? Icons.keyboard_arrow_right
                          : Icons.keyboard_arrow_left,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SideItem extends ConsumerWidget {
  const _SideItem({
    required this.destination,
    required this.collapsed,
    required this.selected,
    required this.locked,
    required this.navigationShell,
  });

  final AppDestination destination;
  final bool collapsed;
  final bool selected;
  final bool locked;
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final color = selected ? AppColors.primaryDark : AppColors.textSecondary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Tooltip(
        message: collapsed
            ? (locked ? '${destination.label} · locked' : destination.label)
            : '',
        child: Material(
          color: selected ? AppColors.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => _open(context, ref, navigationShell),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: collapsed ? 0 : 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: collapsed
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.start,
                  children: [
                    Icon(
                      locked ? Icons.lock_outline : destination.icon,
                      size: 22,
                      color: color,
                    ),
                    if (!collapsed) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          destination.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelLarge?.copyWith(color: color),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    StatefulNavigationShell shell,
  ) async {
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
    final primaryIndex = AppRoutes.primary.indexWhere(
      (item) => item.path == destination.path,
    );
    if (primaryIndex >= 0) {
      shell.goBranch(
        primaryIndex,
        initialLocation: primaryIndex == shell.currentIndex,
      );
      return;
    }
    context.go(destination.path);
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final AppDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryDark : AppColors.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primarySoft
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Icon(destination.icon, size: 22, color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

bool _selected(String location, String path) {
  if (path == AppRoutes.home) return location == AppRoutes.home;
  return location == path || location.startsWith('$path/');
}
