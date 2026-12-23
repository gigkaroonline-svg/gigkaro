import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/app.dart';
import 'package:gigkaro_hotline/core/navigation/app_destination.dart';
import 'package:gigkaro_hotline/core/router/app_router.dart';
import 'package:gigkaro_hotline/core/theme/app_theme.dart';
import 'package:gigkaro_hotline/features/auth/portal_auth.dart';
import 'package:gigkaro_hotline/features/splash/demo_session.dart';
import 'package:gigkaro_hotline/features/splash/splash_destination.dart';
import 'package:gigkaro_hotline/features/splash/splash_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('splash routes follow the local demo session', () {
    const ready = DemoSessionPhase.ready;
    expect(
      splashDestinationFor(
        const DemoSession(phase: ready, signedIn: true),
      )?.location,
      AppRoutes.home,
    );
    final offlineHome = splashDestinationFor(
      const DemoSession(phase: ready, signedIn: true, offline: true),
    );
    expect(offlineHome?.location, AppRoutes.home);
    expect(offlineHome?.offline, isTrue);

    final login = splashDestinationFor(
      const DemoSession(phase: ready, signedIn: false),
    );
    expect(login?.location, AppRoutes.login);
    expect(login?.explainsOffline, isFalse);

    final offlineLogin = splashDestinationFor(
      const DemoSession(phase: ready, signedIn: false, offline: true),
    );
    expect(offlineLogin?.explainsOffline, isTrue);
    expect(splashDestinationFor(const DemoSession()), isNull);
    expect(
      splashDestinationFor(const DemoSession(phase: DemoSessionPhase.failed)),
      isNull,
    );
  });

  test('overlapping startup shares one load', () async {
    var calls = 0;
    final scope = ProviderContainer(
      overrides: [
        demoSessionLoaderProvider.overrideWithValue(() async {
          calls += 1;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return const DemoSessionRecord(signedIn: true, offline: false);
        }),
      ],
    );
    try {
      final gate = scope.read(demoSessionProvider.notifier);
      await Future.wait([gate.initialize(), gate.initialize()]);
      expect(calls, 1);
      expect(scope.read(demoSessionProvider).phase, DemoSessionPhase.ready);
      expect(scope.read(demoSessionProvider).signedIn, isTrue);
    } finally {
      scope.dispose();
    }
  });

  testWidgets('a saved portal session opens home once', (tester) async {
    final store = MemoryPortalSessionStore();
    await store.write(
      const PortalAccount(
        accessToken: 'token',
        id: 'user_1',
        username: 'Priya Nair',
        email: 'priya@earlyjobs.ai',
        role: 'HR',
        rememberMe: true,
      ),
    );
    final scope = ProviderContainer(
      overrides: [portalSessionStoreProvider.overrideWithValue(store)],
    );
    try {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: scope,
          child: const EarlyJobsHotlineApp(),
        ),
      );
      await tester.pumpAndSettle();
      final router = scope.read(routerProvider);
      expect(router.state.uri.path, AppRoutes.home);
      expect(
        find.byKey(const ValueKey('appbar-offline-toggle')),
        findsNothing,
      );
      expect(find.text('GigKaro Recruit'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      expect(router.state.uri.path, AppRoutes.home);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      scope.dispose();
    }
  });

  testWidgets('offline with a saved session opens home', (tester) async {
    await _pumpApp(
      tester,
      () async => const DemoSessionRecord(signedIn: true, offline: true),
    );
    expect(find.byKey(const ValueKey('offline-status')), findsOneWidget);
    expect(find.byKey(const ValueKey('appbar-offline-toggle')), findsNothing);
  });

  testWidgets('no session opens login, and offline explains why', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      () async => const DemoSessionRecord(signedIn: false, offline: false),
    );
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.byKey(const ValueKey('login-offline-note')), findsNothing);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('login-sign-in')))
          .onPressed,
      isNotNull,
    );

    await _pumpApp(
      tester,
      () async => const DemoSessionRecord(signedIn: false, offline: true),
    );
    expect(find.byKey(const ValueKey('login-offline-note')), findsOneWidget);
    expect(find.textContaining('no saved demo session'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('login-sign-in')))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextButton>(find.byKey(const ValueKey('login-forgot')))
          .onPressed,
      isNull,
    );
    expect(find.byKey(const ValueKey('login-continue-offline')), findsNothing);
  });

  testWidgets('a failed start can be retried', (tester) async {
    var calls = 0;
    await _pumpApp(tester, () async {
      calls += 1;
      if (calls == 1) throw StateError('fail');
      return const DemoSessionRecord(signedIn: true, offline: false);
    }, settle: false);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('splash-retry')), findsOneWidget);
    expect(find.text('By GigKaro'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('splash-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('appbar-offline-toggle')), findsNothing);
    expect(calls, 2);
  });

  testWidgets('reduced motion and large text keep the splash readable', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
    });
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            );
          },
          home: const SplashScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('GigKaro Recruit'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/images/gigkaro_logo.png')),
      findsOneWidget,
    );
    expect(find.text('Recruiter Calling & Productivity'), findsOneWidget);
    expect(find.text('By GigKaro'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpApp(
  WidgetTester tester,
  DemoSessionLoader loader, {
  bool settle = true,
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    ProviderScope(
      overrides: [demoSessionLoaderProvider.overrideWithValue(loader)],
      child: const EarlyJobsHotlineApp(),
    ),
  );
  if (settle) await tester.pumpAndSettle();
}
