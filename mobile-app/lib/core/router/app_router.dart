import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/about/about_screen.dart';
import '../../features/applications/applications_screen.dart';
import '../../features/auth/complete_profile_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';
import '../../features/categories/categories_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/jobs/apply_screen.dart';
import '../../features/jobs/job_detail_screen.dart';
import '../../features/jobs/jobs_screen.dart';
import '../../features/locations/locations_screen.dart';
import '../../features/preferences/preferences_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/saved/saved_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/splash/bootstrap_screen.dart';
import '../../shell/main_shell.dart';
import '../models/application.dart';
import '../providers/auth_provider.dart';
import '../providers/jobs_provider.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefresh(ref);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.matchedLocation;

      // Stay on splash until bootstrap finishes (online or cached).
      if (!auth.ready) {
        return loc == '/' ? null : '/';
      }

      // Always allow home/jobs/profile — API outage must not brick the app.
      if (loc == '/') return '/home';

      // After OTP, never stay on Login while a session exists.
      // (Signup is excluded so post-OTP preference/name saves can finish.)
      if (auth.signedIn && loc == '/login') {
        return auth.hasBasicProfile
            ? '/home'
            : '/complete-profile?from=auth';
      }

      final needsAuth = loc == '/saved' ||
          loc == '/applications' ||
          loc == '/notifications' ||
          loc == '/job-alerts' ||
          loc == '/complete-profile' ||
          loc.startsWith('/apply');
      if (needsAuth && !auth.signedIn) {
        return '/login';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const BootstrapScreen(),
      ),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: HomeScreen(),
            ),
          ),
          GoRoute(
            path: '/jobs',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: JobsScreen(),
            ),
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ProfileScreen(),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/login',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/signup',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SignupScreen(),
      ),
      GoRoute(
        path: '/complete-profile',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CompleteProfileScreen(),
      ),
      GoRoute(
        path: '/job/:slug',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final slug = state.pathParameters['slug'] ?? '';
          return JobDetailScreen(slug: slug);
        },
      ),
      GoRoute(
        path: '/apply/:slug',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final slug = state.pathParameters['slug'] ?? '';
          return _ApplyRoute(slug: slug);
        },
      ),
      GoRoute(
        path: '/categories',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final pick = state.uri.queryParameters['pick'] == '1';
          final selected = state.uri.queryParameters['selected'];
          return CategoriesScreen(
            pickMode: pick,
            selectedId: selected,
          );
        },
      ),
      GoRoute(
        path: '/locations',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LocationsScreen(),
      ),
      GoRoute(
        path: '/saved',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SavedScreen(),
      ),
      GoRoute(
        path: '/applications',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final view = ApplicationsViewX.fromQuery(
            state.uri.queryParameters['view'],
          );
          return ApplicationsScreen(view: view);
        },
      ),
      GoRoute(
        path: '/preferences',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final sectionParam =
              state.uri.queryParameters['section']?.toLowerCase();
          final section = switch (sectionParam) {
            'categories' => PreferencesSection.categories,
            'location' => PreferencesSection.location,
            'work' => PreferencesSection.work,
            _ => PreferencesSection.all,
          };
          return PreferencesScreen(section: section);
        },
      ),
      GoRoute(
        path: '/settings',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/about',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: '/notifications',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/job-alerts',
        parentNavigatorKey: _rootNavigatorKey,
        redirect: (context, state) => '/notifications',
      ),
    ],
  );
});

class _AuthRefresh extends ChangeNotifier {
  _AuthRefresh(this._ref) {
    _ref.listen<AuthState>(authProvider, (_, _) => notifyListeners());
  }

  final Ref _ref;
}

class _ApplyRoute extends ConsumerWidget {
  const _ApplyRoute({required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncJob = ref.watch(jobDetailProvider(slug));
    return asyncJob.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Apply')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(e.toString()),
          ),
        ),
      ),
      data: (job) => ApplyScreen(job: job),
    );
  }
}
