import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/app.dart';
import 'package:gigkaro_hotline/core/layout/app_shell.dart';
import 'package:gigkaro_hotline/features/splash/demo_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpApp(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          demoSessionLoaderProvider.overrideWithValue(
            () async => const DemoSessionRecord(signedIn: true, offline: false),
          ),
        ],
        child: const EarlyJobsHotlineApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mobile home shows the demo workspace and Priya’s queue', (
    tester,
  ) async {
    await pumpApp(tester, const Size(390, 844));

    expect(find.byKey(const ValueKey('appbar-offline-toggle')), findsNothing);
    expect(find.bySemanticsLabel('GigKaro'), findsOneWidget);
    expect(find.text('Demo workspace'), findsNothing);
    expect(find.text('Priya Nair'), findsWidgets);
    expect(find.text('Queue'), findsWidgets);
    final aditi = find.text('Aditi Krishnan');
    if (aditi.evaluate().isEmpty) {
      await tester.scrollUntilVisible(aditi, 300);
    }
    expect(aditi, findsWidgets);

    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    expect(find.text('Call history'), findsOneWidget);
    expect(find.text('Working time'), findsOneWidget);
  });

  testWidgets('desktop home uses the sidebar', (tester) async {
    await pumpApp(tester, const Size(1280, 800));

    expect(find.text('GigKaro Recruit'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Aditi Krishnan'), findsOneWidget);
  });

  testWidgets('offline shows a note on the main screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          demoSessionLoaderProvider.overrideWithValue(
            () async => const DemoSessionRecord(signedIn: true, offline: false),
          ),
          idleOfflineTimeoutProvider.overrideWithValue(
            const Duration(seconds: 30),
          ),
        ],
        child: const EarlyJobsHotlineApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('main-offline-banner')), findsNothing);
    expect(find.byKey(const ValueKey('appbar-offline-toggle')), findsNothing);

    await tester.pump(const Duration(seconds: 30));
    await tester.pump();

    expect(find.byKey(const ValueKey('main-offline-banner')), findsOneWidget);
    expect(find.byKey(const ValueKey('offline-break-popup')), findsOneWidget);
    expect(find.text('Break time'), findsOneWidget);
    expect(find.byKey(const ValueKey('offline-go-online')), findsOneWidget);
    expect(find.text('Offline'), findsWidgets);

    await tester.tap(find.byKey(const ValueKey('offline-go-online')));
    await tester.pump();

    expect(find.byKey(const ValueKey('offline-break-popup')), findsNothing);
  });

  testWidgets('five minutes without activity switches the recruiter offline', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          demoSessionLoaderProvider.overrideWithValue(
            () async => const DemoSessionRecord(signedIn: true, offline: false),
          ),
          idleOfflineTimeoutProvider.overrideWithValue(
            const Duration(seconds: 30),
          ),
        ],
        child: const EarlyJobsHotlineApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('offline-break-popup')), findsNothing);

    await tester.pump(const Duration(seconds: 30));
    await tester.pump();

    expect(find.byKey(const ValueKey('offline-break-popup')), findsOneWidget);
    expect(
      find.text('No activity. You have been switched offline.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('offline-go-online')), findsOneWidget);
  });
}
