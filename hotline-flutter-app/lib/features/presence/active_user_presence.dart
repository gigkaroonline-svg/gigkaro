import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router/app_router.dart';
import '../auth/portal_auth.dart';
import '../call/call_session.dart';
import '../call/call_session_controller.dart';
import '../dialer/handoff_controller.dart';
import '../splash/demo_session.dart';
import 'active_user_api.dart';

const _heartbeatInterval = Duration(seconds: 75);

final activeUserApiProvider = Provider<ActiveUserApi>((ref) {
  final api = ActiveUserApi(
    baseUrl: ref.watch(apiBaseUrlProvider),
    onSessionRejected: () => signOutRejectedPortalSession(ref),
  );
  ref.onDispose(api.close);
  return api;
});

final activeUserPresenceProvider =
    NotifierProvider<ActiveUserPresenceController, bool>(
      ActiveUserPresenceController.new,
    );

class ActiveUserPresenceController extends Notifier<bool> {
  Timer? _timer;
  var _foreground = true;
  var _generation = 0;
  Future<void> _writeChain = Future<void>.value();
  String _lastPage = '';

  @override
  bool build() {
    ref.listen(portalAccountProvider, (previous, next) {
      if (next == null) {
        // Capture token before account is cleared so offline can still fire.
        _stop(
          markOffline: previous != null,
          token: previous?.accessToken,
        );
      } else {
        _start();
      }
    });
    ref.onDispose(() {
      _timer?.cancel();
      _timer = null;
    });
    final account = ref.read(portalAccountProvider);
    if (account != null && !Platform.environment.containsKey('FLUTTER_TEST')) {
      Future.microtask(_start);
    }
    return account != null;
  }

  void leaveForeground() {
    _foreground = false;
    // Dialer handoff / live call backgrounds the app — keep presence alive.
    if (_onLiveCall()) return;
    final gen = ++_generation;
    unawaited(_enqueue(() async {
      if (gen != _generation || _foreground || _onLiveCall()) return;
      await _offline();
    }));
  }

  void returnedToForeground() {
    _foreground = true;
    final gen = ++_generation;
    unawaited(_enqueue(() async {
      if (gen != _generation || !_foreground) return;
      await _beat(force: true);
    }));
  }

  void onRouteChanged(String path) {
    if (path == _lastPage) return;
    _lastPage = path;
    unawaited(_enqueue(() => _beat(force: true)));
  }

  void _start() {
    if (Platform.environment.containsKey('FLUTTER_TEST')) return;
    state = true;
    _timer?.cancel();
    _timer = Timer.periodic(_heartbeatInterval, (_) {
      unawaited(_enqueue(() => _beat()));
    });
    unawaited(_enqueue(() => _beat(force: true)));
  }

  void _stop({required bool markOffline, String? token}) {
    state = false;
    _timer?.cancel();
    _timer = null;
    if (!markOffline) return;
    final gen = ++_generation;
    unawaited(_enqueue(() async {
      if (gen != _generation) return;
      await _offline(token: token);
    }));
  }

  /// True while a call or dialer handoff is active (mirrors work-time).
  bool _onLiveCall() {
    final phase = ref.read(callSessionProvider).phase;
    if (phase == CallPhase.dialing ||
        phase == CallPhase.ringing ||
        phase == CallPhase.connected) {
      return true;
    }
    final handoff = ref.read(handoffProvider);
    return handoff.pending != null && handoff.launchedThisProcess;
  }

  String _currentPage() {
    if (_lastPage.isNotEmpty) return 'app:$_lastPage';
    try {
      final path = ref.read(routerProvider).state.uri.path;
      if (path.isNotEmpty) {
        _lastPage = path;
        return 'app:$path';
      }
    } catch (_) {}
    return 'app:/home';
  }

  Future<void> _enqueue(Future<void> Function() op) {
    final next = _writeChain.then((_) => op());
    // Keep the chain alive even if one write fails.
    _writeChain = next.catchError((_) {});
    return next;
  }

  Future<void> _beat({bool force = false}) async {
    final keepAliveInBackground = !_foreground && _onLiveCall();
    if (!_foreground && !force && !keepAliveInBackground) return;
    final account = ref.read(portalAccountProvider);
    if (account == null) return;
    await ref.read(activeUserApiProvider).update(
      token: account.accessToken,
      currentPage: _currentPage(),
    );
  }

  Future<void> _offline({String? token}) async {
    final accessToken =
        token ?? ref.read(portalAccountProvider)?.accessToken;
    if (accessToken == null || accessToken.isEmpty) return;
    await ref.read(activeUserApiProvider).offline(token: accessToken);
  }
}
