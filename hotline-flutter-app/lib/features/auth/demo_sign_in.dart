import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/recruiter.dart';

/// How the next simulated sign-in should finish. This never calls a service.
enum DemoSignInResult {
  success,
  invalidCredentials,
  accountDisabled,
  temporaryFailure,
}

final demoSignInPreviewProvider =
    NotifierProvider<DemoSignInPreviewController, DemoSignInResult>(
      DemoSignInPreviewController.new,
    );

class DemoSignInPreviewController extends Notifier<DemoSignInResult> {
  @override
  DemoSignInResult build() => DemoSignInResult.success;

  void select(DemoSignInResult result) => state = result;
}

/// Brief simulated wait so the button can show loading. Tests can replace it.
final demoSignInDelayProvider = Provider<Duration>((ref) {
  return const Duration(milliseconds: 420);
});

/// Email typed on the sign-in form, used to prefill password recovery.
/// The password is never written here.
final loginEmailDraftProvider =
    NotifierProvider<LoginEmailDraftController, String>(
      LoginEmailDraftController.new,
    );

class LoginEmailDraftController extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value.trim();
}

final _workEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? workEmailError(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Enter your work email.';
  if (!_workEmail.hasMatch(email)) return 'Enter a valid work email.';
  return null;
}

String? passwordError(String? value) {
  if (value == null || value.isEmpty) return 'Enter your password.';
  return null;
}

String demoSignInMessage(DemoSignInResult result) {
  return switch (result) {
    DemoSignInResult.success => '',
    DemoSignInResult.invalidCredentials =>
      'That work email or password is not recognized. Check both and try again.',
    DemoSignInResult.accountDisabled =>
      'This account is disabled. Contact your administrator to restore access.',
    DemoSignInResult.temporaryFailure =>
      'Sign-in could not be completed just now. Try again in a moment.',
  };
}

/// Maps a known sample address to its demo role. Any other valid work email
/// opens the recruiter workspace.
RecruiterRole roleForWorkEmail(String email) {
  return switch (email.trim().toLowerCase()) {
    'ananya.sharma@earlyjobs.demo' => RecruiterRole.manager,
    _ => RecruiterRole.recruiter,
  };
}
