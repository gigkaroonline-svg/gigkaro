import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/portal_auth.dart';
import '../queue/hotline_queue_api.dart';

class HotlineCallState {
  const HotlineCallState({
    this.live = false,
    this.loading = false,
    this.error,
    this.items = const [],
  });

  final bool live;
  final bool loading;
  final String? error;
  final List<PortalRecentCall> items;

  HotlineCallState copyWith({
    bool? live,
    bool? loading,
    String? error,
    bool clearError = false,
    List<PortalRecentCall>? items,
  }) {
    return HotlineCallState(
      live: live ?? this.live,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      items: items ?? this.items,
    );
  }
}

final hotlineCallsProvider =
    NotifierProvider<HotlineCallController, HotlineCallState>(
      HotlineCallController.new,
    );

class HotlineCallController extends Notifier<HotlineCallState> {
  var _request = 0;

  @override
  HotlineCallState build() {
    final account = ref.watch(portalAccountProvider);
    if (account == null) return const HotlineCallState();
    final token = account.accessToken;
    Future<void>.microtask(() => refresh(token: token));
    return const HotlineCallState(live: true, loading: true);
  }

  Future<void> reload() {
    final account = ref.read(portalAccountProvider);
    if (account == null) return Future.value();
    return refresh(
      token: account.accessToken,
      keepVisible: state.items.isNotEmpty,
    );
  }

  Future<void> refresh({
    required String token,
    bool keepVisible = false,
  }) async {
    final request = ++_request;
    if (!keepVisible) {
      state = state.copyWith(live: true, loading: true, clearError: true);
    }
    try {
      final page = await ref.read(hotlineQueueApiProvider).calls(token: token);
      if (!ref.mounted || request != _request) return;
      state = HotlineCallState(live: true, items: page.items);
    } on HotlineQueueException catch (error) {
      if (!ref.mounted || request != _request) return;
      _fail(error.message, keepVisible: keepVisible);
    } catch (_) {
      if (!ref.mounted || request != _request) return;
      _fail('Recent calls could not be loaded.', keepVisible: keepVisible);
    }
  }

  void _fail(String message, {required bool keepVisible}) {
    if (keepVisible && state.items.isNotEmpty) {
      state = state.copyWith(loading: false, error: message);
      return;
    }
    state = HotlineCallState(live: true, error: message);
  }
}
