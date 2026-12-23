import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/core/theme/app_theme.dart';
import 'package:gigkaro_hotline/features/call/call_session.dart';
import 'package:gigkaro_hotline/features/call/call_session_controller.dart';
import 'package:gigkaro_hotline/features/dialer/dialer_screen.dart';
import 'package:gigkaro_hotline/features/dialer/handoff_controller.dart';
import 'package:gigkaro_hotline/features/dialer/pending_call_store.dart';
import 'package:gigkaro_hotline/features/dialer/phone_dialer.dart';
import 'package:gigkaro_hotline/features/dialer/phone_format.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Indian numbers format as +91 and become a tel URI', () {
    expect(formatIndianMobile('9845022118'), '+91 98450 22118');
    expect(formatIndianMobile('+91 98450 22118'), '+91 98450 22118');
    expect(isCompleteMobile('98450'), isFalse);
    expect(telUriFor('9845022118'), 'tel:+919845022118');
    expect(telUriFor('123'), isNull);
  });

  testWidgets('keypad matches a candidate and ignores a second Call tap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final dialer = _FakeDialer();
    final scope = ProviderContainer(
      overrides: [
        phoneDialerProvider.overrideWithValue(dialer),
        pendingCallStoreProvider.overrideWithValue(MemoryPendingCallStore()),
      ],
    );
    addTearDown(scope.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: scope,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: DialerScreen()),
        ),
      ),
    );

    expect(find.textContaining('does not choose the SIM'), findsNothing);
    expect(find.text('Mute'), findsNothing);
    expect(find.text('Recording'), findsNothing);

    for (final digit in '9845022118'.split('')) {
      await tester.tap(find.text(digit).first);
      await tester.pump();
    }
    expect(find.text('+91 98450 22118'), findsOneWidget);
    expect(find.textContaining('Aditi Krishnan'), findsOneWidget);

    final call = find.widgetWithText(FilledButton, 'Call');
    expect(call, findsOneWidget);
    await tester.tap(call);
    await tester.pump();
    await tester.pump();
    expect(dialer.opened, ['tel:+919845022118']);
    expect(scope.read(callSessionProvider).phase, CallPhase.idle);
    expect(scope.read(handoffProvider).pending?.candidateId, 'cand_aditi');
    expect(scope.read(handoffProvider).launchCount, 1);

    await tester.tap(find.widgetWithText(FilledButton, 'Call'));
    await tester.pump();
    await tester.pump();
    expect(dialer.opened, ['tel:+919845022118']);
    expect(
      find.text('Finish the call update before opening the dialer again.'),
      findsOneWidget,
    );
  });
}

class _FakeDialer implements PhoneDialer {
  final opened = <String>[];

  @override
  Future<DialerLaunch> open(String telUri) async {
    opened.add(telUri);
    return DialerLaunch.opened;
  }
}
