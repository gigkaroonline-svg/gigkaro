import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/portal_auth.dart';
import 'core/updates/store_update.dart';
import 'features/dialer/handoff_controller.dart';
import 'features/presence/active_user_presence.dart';
import 'features/working_time/work_time_controller.dart';

class EarlyJobsHotlineApp extends ConsumerStatefulWidget {
  const EarlyJobsHotlineApp({super.key});

  @override
  ConsumerState<EarlyJobsHotlineApp> createState() =>
      _EarlyJobsHotlineAppState();
}

class _EarlyJobsHotlineAppState extends ConsumerState<EarlyJobsHotlineApp> {
  late final AppLifecycleListener _lifecycle;
  var _restoreScheduled = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onPause: () {
        ref.read(workTimeProvider.notifier).leaveForeground();
        ref.read(activeUserPresenceProvider.notifier).leaveForeground();
      },
      onHide: () {
        ref.read(workTimeProvider.notifier).leaveForeground();
        ref.read(activeUserPresenceProvider.notifier).leaveForeground();
      },
      onDetach: () {
        ref.read(workTimeProvider.notifier).leaveForeground();
        ref.read(activeUserPresenceProvider.notifier).leaveForeground();
      },
      onResume: () {
        ref.read(handoffProvider.notifier).onAppResumed();
        ref.read(workTimeProvider.notifier).returnedToForeground();
        ref.read(activeUserPresenceProvider.notifier).returnedToForeground();
        _offerStoreUpdate();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _offerStoreUpdate() {
    final navigator = ref.read(routerProvider).routerDelegate.navigatorKey.currentContext;
    if (navigator == null || !navigator.mounted) return;
    offerStoreUpdate(navigator);
  }

  @override
  Widget build(BuildContext context) {
    if (!_restoreScheduled) {
      _restoreScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(handoffProvider.notifier).restore();
        _offerStoreUpdate();
      });
    }
    // Keep Live Active Users presence running while signed in.
    ref.watch(activeUserPresenceProvider);
    final router = ref.watch(routerProvider);
    AppColors.alternate = ref.watch(portalAccountProvider)?.alternateUi ?? false;
    return MaterialApp.router(
      title: 'GigKaro Recruit',
      theme: AppTheme.light,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
