import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/analytics/analytics_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/password_reset_screen.dart';
import '../../features/assignments/assignments_screen.dart';
import '../../features/callbacks/callbacks_screen.dart';
import '../../features/candidates/candidate_detail_screen.dart';
import '../../features/candidates/candidates_screen.dart';
import '../../features/dialer/call_review_screen.dart';
import '../../features/dialer/dialer_screen.dart';
import '../../features/followups/follow_up_activity_screen.dart';
import '../../features/followups/follow_up_editor_screen.dart';
import '../../features/followups/follow_up_rules_screen.dart';
import '../../features/history/call_detail_screen.dart';
import '../../features/history/call_history_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/jobs/job_calling_screen.dart';
import '../../features/jobs/jobs_screen.dart';
import '../../features/more/more_screen.dart';
import '../../features/offline/pending_changes_screen.dart';
import '../../features/queue/queue_detail_screen.dart';
import '../../features/queue/queue_metric_screen.dart';
import '../../features/queue/queue_screen.dart';
import '../../features/session/demo_role_controller.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/splash/demo_session.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/team/team_member_screen.dart';
import '../../features/team/team_screen.dart';
import '../../features/working_time/working_time_screen.dart';
import '../layout/app_shell.dart';
import '../navigation/app_destination.dart';
import '../../data/models/recruiter.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = _RouterRefresh();
  ref.listen(demoRoleProvider, (_, _) => refresh.ping());
  ref.listen(demoSessionProvider, (_, _) => refresh.ping());
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final path = state.uri.path;
      final session = ref.read(demoSessionProvider);
      final authRoute =
          path == AppRoutes.splash ||
          path == AppRoutes.login ||
          path.startsWith('${AppRoutes.login}/');
      if (session.phase == DemoSessionPhase.ready &&
          !session.signedIn &&
          !authRoute) {
        return AppRoutes.login;
      }
      if (session.phase == DemoSessionPhase.ready &&
          session.signedIn &&
          path != AppRoutes.splash &&
          authRoute) {
        return AppRoutes.home;
      }
      final role = ref.read(demoRoleProvider);
      final teamRoute =
          path == AppRoutes.team || path.startsWith('${AppRoutes.team}/');
      if (teamRoute && role == RecruiterRole.recruiter) {
        return AppRoutes.more;
      }
      const lockedRoutes = {AppRoutes.assignments, AppRoutes.analytics};
      if (lockedRoutes.contains(path)) return AppRoutes.more;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
        routes: [
          GoRoute(
            path: 'reset',
            builder: (context, state) => const PasswordResetScreen(),
          ),
        ],
      ),
      StatefulShellRoute(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        navigatorContainerBuilder: (context, navigationShell, children) {
          return _ShellBranches(
            index: navigationShell.currentIndex,
            children: children,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.queue,
                builder: (context, state) => const QueueScreen(),
                routes: [
                  GoRoute(
                    path: 'lists/:metric',
                    builder: (context, state) {
                      return QueueMetricScreen(
                        metricName: state.pathParameters['metric']!,
                      );
                    },
                  ),
                  GoRoute(
                    path: 'candidates/:id',
                    builder: (context, state) {
                      return QueueDetailScreen(
                        candidateId: state.pathParameters['id']!,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.dialer,
                builder: (context, state) => const DialerScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.callbacks,
                builder: (context, state) => const CallbacksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                path: AppRoutes.more,
                builder: (context, state) => const MoreScreen(),
              ),
              GoRoute(
                path: AppRoutes.team,
                builder: (context, state) => const TeamScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      return TeamMemberScreen(
                        recruiterId: state.pathParameters['id']!,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: AppRoutes.assignments,
                builder: (context, state) => const AssignmentsScreen(),
              ),
              GoRoute(
                path: AppRoutes.analytics,
                builder: (context, state) => const AnalyticsScreen(),
              ),
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) => const CallHistoryScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      return CallDetailScreen(
                        callId: state.pathParameters['id']!,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
              GoRoute(
                path: AppRoutes.pendingChanges,
                builder: (context, state) => const PendingChangesScreen(),
              ),
              GoRoute(
                path: AppRoutes.callReview,
                builder: (context, state) => const CallReviewScreen(),
              ),
              GoRoute(
                path: AppRoutes.workingTime,
                builder: (context, state) => const WorkingTimeScreen(),
              ),
              GoRoute(
                path: AppRoutes.candidates,
                builder: (context, state) => const CandidatesScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      return CandidateDetailScreen(
                        candidateId: state.pathParameters['id']!,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: AppRoutes.jobs,
                builder: (context, state) => const JobsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      return JobCallingScreen(
                        jobId: state.pathParameters['id']!,
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                path: AppRoutes.followUps,
                builder: (context, state) => const FollowUpRulesScreen(),
                routes: [
                  GoRoute(
                    path: 'activity',
                    builder: (context, state) => const FollowUpActivityScreen(),
                  ),
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const FollowUpEditorScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      return FollowUpEditorScreen(
                        ruleId: state.pathParameters['id'],
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => const _MissingRoute(),
  );
  ref.onDispose(router.dispose);
  return router;
});

class _RouterRefresh extends ChangeNotifier {
  void ping() => notifyListeners();
}

/// Keeps each tab's page animating after it is first created.
///
/// The default shell hides inactive tabs in a way that freezes the first
/// page, so More stays blank until it is opened a second time.
class _ShellBranches extends StatelessWidget {
  const _ShellBranches({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: index,
      sizing: StackFit.expand,
      children: children,
    );
  }
}

class _MissingRoute extends StatelessWidget {
  const _MissingRoute();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'This page is not in the demo.',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => context.go(AppRoutes.home),
                child: const Text('Back to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
