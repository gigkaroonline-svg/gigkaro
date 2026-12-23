import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gigkaro_hotline/app.dart';
import 'package:gigkaro_hotline/core/navigation/app_destination.dart';
import 'package:gigkaro_hotline/core/router/app_router.dart';
import 'package:gigkaro_hotline/data/models/recruiter.dart';
import 'package:gigkaro_hotline/features/auth/demo_sign_in.dart';
import 'package:gigkaro_hotline/features/auth/portal_auth.dart';
import 'package:gigkaro_hotline/features/session/demo_role_controller.dart';
import 'package:gigkaro_hotline/features/settings/settings_screen.dart';
import 'package:gigkaro_hotline/features/splash/demo_session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('work email and sign-in messages stay specific', () {
    expect(workEmailError(''), 'Enter your work email.');
    expect(workEmailError('priya'), 'Enter a valid work email.');
    expect(workEmailError('priya.nair@earlyjobs.demo'), isNull);
    expect(passwordError(''), 'Enter your password.');
    expect(passwordError('secret'), isNull);
    expect(
      demoSignInMessage(DemoSignInResult.invalidCredentials),
      contains('not recognized'),
    );
    expect(
      demoSignInMessage(DemoSignInResult.accountDisabled),
      contains('disabled'),
    );
    expect(
      demoSignInMessage(DemoSignInResult.temporaryFailure),
      contains('could not be completed'),
    );
    expect(
      roleForWorkEmail('Ananya.Sharma@earlyjobs.demo'),
      RecruiterRole.manager,
    );
    expect(
      roleForWorkEmail('vikram.desai@earlyjobs.demo'),
      RecruiterRole.recruiter,
    );
    expect(
      roleForWorkEmail('priya.nair@earlyjobs.demo'),
      RecruiterRole.recruiter,
    );
  });

  test('remember me keeps only the email', () async {
    final scope = ProviderContainer();
    try {
      final gate = scope.read(demoSessionProvider.notifier);
      await gate.initialize();
      gate.completeSignIn(email: 'priya.nair@earlyjobs.demo', remember: true);
      gate.signOut();
      expect(scope.read(demoSessionProvider).signedIn, isFalse);
      expect(
        scope.read(demoSessionProvider).rememberedEmail,
        'priya.nair@earlyjobs.demo',
      );
      gate.completeSignIn(email: 'other@earlyjobs.demo', remember: false);
      gate.signOut();
      expect(scope.read(demoSessionProvider).rememberedEmail, isNull);
      expect(scope.read(demoSessionProvider).rememberMe, isFalse);
    } finally {
      scope.dispose();
    }
  });

  testWidgets('empty and invalid fields show inline messages', (tester) async {
    await _openLogin(tester);
    await tester.tap(find.byKey(const ValueKey('login-sign-in')));
    await tester.pump();
    expect(find.text('Enter your work email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('login-email')), 'priya');
    await tester.tap(find.byKey(const ValueKey('login-sign-in')));
    await tester.pump();
    expect(find.text('Enter a valid work email.'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.bySemanticsLabel('GigKaro'), findsOneWidget);
    expect(find.text('Demo workspace'), findsNothing);
    expect(find.text('Explore Demo'), findsNothing);
    expect(find.text('Preview states'), findsNothing);
    expect(find.text('Every call moves hiring forward.'), findsNothing);
  });

  testWidgets('password can be shown and submitted from the keyboard', (
    tester,
  ) async {
    final scope = await _openLogin(tester);
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'priya.nair@earlyjobs.demo',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'local-secret',
    );
    expect(_passwordObscured(tester), isTrue);
    await tester.tap(find.byKey(const ValueKey('login-password-visibility')));
    await tester.pump();
    expect(_passwordObscured(tester), isFalse);
    await tester.showKeyboard(find.byKey(const ValueKey('login-password')));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(scope.read(routerProvider).state.uri.path, AppRoutes.home);
    expect(scope.read(routerProvider).canPop(), isFalse);
    expect(find.text('Welcome back'), findsNothing);
    expect(find.text('local-secret'), findsNothing);
  });

  testWidgets('a rejected login stays on the form and a retry can sign in', (
    tester,
  ) async {
    final scope = await _openLogin(tester);
    _portal.failure = PortalAuthException('Incorrect email or password.');
    await _fillLogin(tester, password: 'wrong-pass');
    await tester.tap(find.byKey(const ValueKey('login-sign-in')));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect email or password.'), findsOneWidget);
    expect(_fieldText(tester, 'login-email'), 'priya.nair@earlyjobs.demo');
    expect(_fieldText(tester, 'login-password'), 'wrong-pass');
    expect(_portal.lastPassword, 'wrong-pass');
    expect(scope.read(routerProvider).state.uri.path, AppRoutes.login);

    _portal.failure = null;
    await tester.tap(find.byKey(const ValueKey('login-sign-in')));
    await tester.pumpAndSettle();
    expect(scope.read(routerProvider).state.uri.path, AppRoutes.home);
    expect(
      scope.read(portalAccountProvider)?.email,
      'priya.nair@earlyjobs.demo',
    );
    expect(find.text('wrong-pass'), findsNothing);
  });

  testWidgets('otp sign-in sends a code then opens home', (tester) async {
    final scope = await _openLogin(tester);
    await tester.tap(find.byKey(const ValueKey('login-use-otp')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('login-password')), findsNothing);
    expect(find.text('Send OTP'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('login-otp-phone')),
      '12345',
    );
    await tester.tap(find.byKey(const ValueKey('login-send-otp')));
    await tester.pump();
    expect(find.text('Enter a valid 10-digit mobile number.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('login-otp-phone')),
      '9876543210',
    );
    await tester.tap(find.byKey(const ValueKey('login-send-otp')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('login-otp-code')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('login-otp-sign-in')));
    await tester.pump();
    expect(find.text('Enter the OTP sent to this number.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('login-otp-code')),
      '123456',
    );
    await tester.tap(find.byKey(const ValueKey('login-otp-sign-in')));
    await tester.pumpAndSettle();
    expect(scope.read(routerProvider).state.uri.path, AppRoutes.home);
    expect(_portal.lastPhone, '9876543210');
    expect(_portal.lastOtp, '123456');
    expect(
      scope.read(portalAccountProvider)?.email,
      'priya.nair@earlyjobs.demo',
    );
  });

  testWidgets('a second tap does nothing while sign-in is loading', (
    tester,
  ) async {
    final scope = await _openLogin(
      tester,
      delay: const Duration(milliseconds: 800),
    );
    await _fillLogin(tester, password: 'once');
    await tester.tap(find.byKey(const ValueKey('login-sign-in')));
    await tester.pump();
    expect(find.byKey(const ValueKey('login-busy')), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('login-sign-in')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const ValueKey('login-sign-in')));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();
    expect(scope.read(routerProvider).state.uri.path, AppRoutes.home);
    expect(scope.read(demoRoleProvider), RecruiterRole.recruiter);
  });

  testWidgets('offline blocks sign-in and a saved session can continue', (
    tester,
  ) async {
    await _openLogin(
      tester,
      loader: () async => const DemoSessionRecord(
        signedIn: false,
        offline: true,
        rememberedEmail: 'priya.nair@earlyjobs.demo',
        rememberMe: true,
      ),
    );
    expect(
      find.byKey(const ValueKey('login-continue-offline')),
      findsOneWidget,
    );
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
    expect(_fieldText(tester, 'login-email'), 'priya.nair@earlyjobs.demo');
    await tester.tap(find.byKey(const ValueKey('login-continue-offline')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('offline-status')), findsOneWidget);
    expect(find.byKey(const ValueKey('appbar-offline-toggle')), findsNothing);
  });

  testWidgets('password reset walks through the code and a new password', (
    tester,
  ) async {
    await _openLogin(tester);
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'priya.nair@earlyjobs.demo',
    );
    await tester.tap(find.byKey(const ValueKey('login-forgot')));
    await tester.pumpAndSettle();
    expect(find.text('Reset your password'), findsOneWidget);
    expect(find.bySemanticsLabel('GigKaro'), findsOneWidget);
    expect(find.text('No email was sent'), findsNothing);
    expect(_fieldText(tester, 'reset-email'), 'priya.nair@earlyjobs.demo');

    await tester.tap(find.byKey(const ValueKey('reset-send')));
    await tester.pumpAndSettle();
    expect(find.text('Enter the code'), findsOneWidget);
    expect(find.textContaining('earlyjobs.demo'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('reset-otp')), '12');
    await tester.tap(find.byKey(const ValueKey('reset-verify')));
    await tester.pump();
    expect(find.text('Enter the OTP sent to this account.'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('reset-otp')), '123456');
    await tester.tap(find.byKey(const ValueKey('reset-verify')));
    await tester.pumpAndSettle();
    expect(find.text('Choose a new password'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('reset-password')),
      'short',
    );
    await tester.enterText(
      find.byKey(const ValueKey('reset-confirm')),
      'short',
    );
    await tester.tap(find.byKey(const ValueKey('reset-save')));
    await tester.pump();
    expect(find.textContaining('(@'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('reset-password')),
      'Newpass1!',
    );
    await tester.enterText(
      find.byKey(const ValueKey('reset-confirm')),
      'Other1!',
    );
    await tester.tap(find.byKey(const ValueKey('reset-save')));
    await tester.pump();
    expect(find.text('Passwords do not match.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('reset-confirm')),
      'Newpass1!',
    );
    await tester.tap(find.byKey(const ValueKey('reset-save')));
    await tester.pumpAndSettle();
    expect(find.text('Password updated'), findsOneWidget);
    expect(find.byKey(const ValueKey('reset-confirmation')), findsOneWidget);
    expect(_portal.lastResetIdentity, 'priya.nair@earlyjobs.demo');
    expect(_portal.lastResetOtp, '123456');
    expect(_portal.lastResetPassword, 'Newpass1!');

    await tester.tap(find.byKey(const ValueKey('reset-back')));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('password reset stays closed while offline', (tester) async {
    final scope = await _openLogin(
      tester,
      loader: () async =>
          const DemoSessionRecord(signedIn: false, offline: true),
    );
    scope.read(routerProvider).go(AppRoutes.passwordReset);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('reset-offline-note')), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('reset-send')))
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.byKey(const ValueKey('reset-email')),
      'not-an-email',
    );
    await tester.tap(find.byKey(const ValueKey('reset-send')));
    await tester.pump();
    expect(find.byKey(const ValueKey('reset-confirmation')), findsNothing);
  });

  testWidgets('wide screens show the branded panel', (tester) async {
    await _openLogin(tester, size: const Size(1280, 800));
    expect(find.text('Every call moves hiring forward.'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('sign out clears the session and returns to login', (
    tester,
  ) async {
    final scope = await _openLogin(tester);
    await tester.tap(find.byKey(const ValueKey('login-remember')));
    await tester.pump();
    await _fillLogin(tester, password: 'kept-out');
    await tester.tap(find.byKey(const ValueKey('login-sign-in')));
    await tester.pumpAndSettle();
    expect(scope.read(demoSessionProvider).rememberMe, isTrue);

    scope.read(routerProvider).go(AppRoutes.settings);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('sign-out')),
      300,
      scrollable: find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('sign-out')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();

    expect(scope.read(routerProvider).state.uri.path, AppRoutes.login);
    expect(scope.read(routerProvider).canPop(), isFalse);
    expect(scope.read(demoSessionProvider).signedIn, isFalse);
    expect(
      scope.read(demoSessionProvider).rememberedEmail,
      'priya.nair@earlyjobs.demo',
    );
    expect(find.text('Welcome back'), findsOneWidget);
    expect(_fieldText(tester, 'login-email'), 'priya.nair@earlyjobs.demo');
    expect(_fieldText(tester, 'login-password'), isEmpty);
    expect(find.text('kept-out'), findsNothing);
  });
}

String _fieldText(WidgetTester tester, String key) {
  return tester
          .widget<TextFormField>(find.byKey(ValueKey(key)))
          .controller
          ?.text ??
      '';
}

bool _passwordObscured(WidgetTester tester) {
  return tester
      .widget<EditableText>(
        find.descendant(
          of: find.byKey(const ValueKey('login-password')),
          matching: find.byType(EditableText),
        ),
      )
      .obscureText;
}

Future<void> _fillLogin(WidgetTester tester, {required String password}) async {
  await tester.enterText(
    find.byKey(const ValueKey('login-email')),
    'priya.nair@earlyjobs.demo',
  );
  await tester.enterText(
    find.byKey(const ValueKey('login-password')),
    password,
  );
}

final _portal = _ScriptedPortalAuth();

class _ScriptedPortalAuth implements PortalAuth {
  PortalAuthException? failure;
  String? lastPassword;
  String? lastPhone;
  String? lastOtp;

  @override
  Future<PortalAccount> login({
    required String email,
    required String password,
  }) async {
    lastPassword = password;
    final failure = this.failure;
    if (failure != null) throw failure;
    return PortalAccount(
      accessToken: 'token',
      id: 'user_1',
      username: 'Priya Nair',
      email: email,
      role: 'HR',
    );
  }

  @override
  Future<void> sendLoginOtp({required String phone}) async {
    lastPhone = phone;
    final failure = this.failure;
    if (failure != null) throw failure;
  }

  @override
  Future<PortalAccount> loginWithOtp({
    required String phone,
    required String otp,
  }) async {
    lastPhone = phone;
    lastOtp = otp;
    final failure = this.failure;
    if (failure != null) throw failure;
    return const PortalAccount(
      accessToken: 'token',
      id: 'user_1',
      username: 'Priya Nair',
      email: 'priya.nair@earlyjobs.demo',
      role: 'HR',
    );
  }

  String? lastResetIdentity;
  String? lastResetOtp;
  String? lastResetPassword;

  @override
  Future<void> sendPasswordResetOtp({required String emailOrPhone}) async {
    lastResetIdentity = emailOrPhone;
    final failure = this.failure;
    if (failure != null) throw failure;
  }

  @override
  Future<void> verifyPasswordResetOtp({
    required String emailOrPhone,
    required String otp,
  }) async {
    lastResetIdentity = emailOrPhone;
    lastResetOtp = otp;
    final failure = this.failure;
    if (failure != null) throw failure;
  }

  @override
  Future<void> resetPassword({
    required String emailOrPhone,
    required String password,
    required String passwordConfirm,
  }) async {
    lastResetIdentity = emailOrPhone;
    lastResetPassword = password;
    final failure = this.failure;
    if (failure != null) throw failure;
  }
}

Future<ProviderContainer> _openLogin(
  WidgetTester tester, {
  DemoSessionLoader? loader,
  Duration delay = Duration.zero,
  Size size = const Size(420, 1100),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  _portal.failure = null;
  _portal.lastPassword = null;
  final scope = ProviderContainer(
    overrides: [
      demoSessionLoaderProvider.overrideWithValue(
        loader ??
            () async =>
                const DemoSessionRecord(signedIn: false, offline: false),
      ),
      demoSignInDelayProvider.overrideWithValue(delay),
      portalAuthProvider.overrideWithValue(_portal),
      portalSessionStoreProvider.overrideWithValue(MemoryPortalSessionStore()),
    ],
  );
  addTearDown(scope.dispose);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
  });
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: scope,
      child: const EarlyJobsHotlineApp(),
    ),
  );
  await tester.pumpAndSettle();
  expect(scope.read(routerProvider).state.uri.path, AppRoutes.login);
  return scope;
}
