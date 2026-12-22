import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/mock_repository.dart';
import '../auth/portal_auth.dart';
import '../offline/connectivity.dart';

enum DemoSessionPhase { initializing, ready, failed }

/// A saved demo sign-in on this device. This is not an account.
class DemoSessionRecord {
  const DemoSessionRecord({
    required this.signedIn,
    required this.offline,
    this.rememberedEmail,
    this.rememberMe = false,
  });

  final bool signedIn;
  final bool offline;

  /// Work email kept by Remember Me. Passwords are never stored.
  final String? rememberedEmail;
  final bool rememberMe;
}

/// Loads the local demo session. The default record is the signed-in sample
/// workspace. Tests can replace this loader.
typedef DemoSessionLoader = Future<DemoSessionRecord> Function();

/// Opens the sample workspace for App Store screenshots. Store builds leave this off.
const screenshotDemo = bool.fromEnvironment('SCREENSHOT_DEMO');

final demoSessionLoaderProvider = Provider<DemoSessionLoader>((ref) {
  return () async {
    if (screenshotDemo) {
      return const DemoSessionRecord(signedIn: true, offline: false);
    }
    final store = ref.read(portalSessionStoreProvider);
    final saved = await store.read();
    if (saved != null) {
      ref.read(portalAccountProvider.notifier).restore(saved);
      return DemoSessionRecord(
        signedIn: true,
        offline: false,
        rememberedEmail: saved.rememberMe ? saved.email : null,
        rememberMe: saved.rememberMe,
      );
    }
    final remembered = await store.readRememberedEmail();
    return DemoSessionRecord(
      signedIn: false,
      offline: false,
      rememberedEmail: remembered,
      rememberMe: remembered != null,
    );
  };
});

class DemoSession {
  const DemoSession({
    this.phase = DemoSessionPhase.initializing,
    this.signedIn = false,
    this.offline = false,
    this.errorMessage,
    this.rememberedEmail,
    this.rememberMe = false,
  });

  final DemoSessionPhase phase;
  final bool signedIn;
  final bool offline;
  final String? errorMessage;

  /// Work email kept by Remember Me. Passwords are never stored.
  final String? rememberedEmail;
  final bool rememberMe;

  bool get showOfflineStatus =>
      phase == DemoSessionPhase.ready && signedIn && offline;

  bool get hasRememberedSession =>
      rememberedEmail != null && rememberedEmail!.trim().isNotEmpty;

  DemoSession copyWith({
    DemoSessionPhase? phase,
    bool? signedIn,
    bool? offline,
    String? errorMessage,
    bool clearError = false,
    String? rememberedEmail,
    bool clearRemembered = false,
    bool? rememberMe,
  }) {
    return DemoSession(
      phase: phase ?? this.phase,
      signedIn: signedIn ?? this.signedIn,
      offline: offline ?? this.offline,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      rememberedEmail: clearRemembered
          ? null
          : (rememberedEmail ?? this.rememberedEmail),
      rememberMe: rememberMe ?? this.rememberMe,
    );
  }
}

final demoSessionProvider =
    NotifierProvider<DemoSessionController, DemoSession>(
      DemoSessionController.new,
    );

class DemoSessionController extends Notifier<DemoSession> {
  Future<void>? _inFlight;

  @override
  DemoSession build() => const DemoSession();

  /// Starts the in-memory workspace once. Overlapping calls share that run.
  Future<void> initialize() {
    final current = _inFlight;
    if (current != null) return current;
    final run = _load();
    _inFlight = run;
    return run.whenComplete(() {
      if (identical(_inFlight, run)) _inFlight = null;
    });
  }

  Future<void> _load() async {
    state = state.copyWith(
      phase: DemoSessionPhase.initializing,
      clearError: true,
    );
    try {
      final record = await ref.read(demoSessionLoaderProvider)();
      ref.read(mockRepositoryProvider);
      state = DemoSession(
        phase: DemoSessionPhase.ready,
        signedIn: record.signedIn,
        offline: record.offline,
        rememberedEmail: record.rememberedEmail,
        rememberMe: record.rememberMe,
      );
      ref.read(connectivityProvider.notifier).applySession(record.offline);
    } catch (_) {
      state = DemoSession(
        phase: DemoSessionPhase.failed,
        errorMessage: 'The sample workspace did not finish loading.',
      );
    }
  }

  /// Records a local demo session. No request leaves the device.
  /// [email] is stored only when Remember Me is on. Passwords are never accepted.
  void continueDemo({String? email}) {
    if (state.phase != DemoSessionPhase.ready) return;
    final keepEmail = state.rememberMe
        ? (email ?? state.rememberedEmail)
        : state.rememberedEmail;
    state = state.copyWith(
      signedIn: true,
      rememberedEmail: keepEmail,
      clearRemembered: keepEmail == null,
    );
  }

  /// Finishes a simulated sign-in. Only the work email can be remembered.
  void completeSignIn({required String email, required bool remember}) {
    if (state.phase != DemoSessionPhase.ready) return;
    final kept = remember ? email.trim() : null;
    state = state.copyWith(
      signedIn: true,
      rememberMe: remember,
      rememberedEmail: kept,
      clearRemembered: kept == null,
    );
  }

  void setRememberMe(bool value) {
    if (state.phase != DemoSessionPhase.ready) return;
    state = state.copyWith(rememberMe: value, clearRemembered: !value);
  }

  void setOffline(bool value) {
    if (state.phase != DemoSessionPhase.ready) return;
    state = state.copyWith(offline: value);
    ref.read(connectivityProvider.notifier).applySession(value);
  }

  /// Clears the portal session. A remembered email stays only when Remember Me is on.
  void signOut() {
    if (state.phase != DemoSessionPhase.ready) return;
    final keepEmail = state.rememberMe ? state.rememberedEmail : null;
    ref.read(portalAccountProvider.notifier).clear(rememberedEmail: keepEmail);
    state = state.copyWith(
      signedIn: false,
      rememberedEmail: keepEmail,
      clearRemembered: keepEmail == null,
      rememberMe: keepEmail != null,
    );
  }
}

/// Signs the recruiter out when the server rejects the saved login token.
bool portalSessionWasRejected(int statusCode) => statusCode == 401;

void signOutRejectedPortalSession(Ref ref) {
  ref.read(demoSessionProvider.notifier).signOut();
}
