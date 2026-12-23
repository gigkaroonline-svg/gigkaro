import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/portal_auth.dart';
import '../queue/hotline_queue_api.dart';
import '../queue/hotline_queue_controller.dart';
import 'callback_board.dart';

class HotlineCallbackState {
  const HotlineCallbackState({
    this.live = false,
    this.loading = false,
    this.error,
    this.items = const [],
  });

  final bool live;
  final bool loading;
  final String? error;
  final List<PortalCallback> items;

  HotlineCallbackState copyWith({
    bool? live,
    bool? loading,
    String? error,
    bool clearError = false,
    List<PortalCallback>? items,
  }) {
    return HotlineCallbackState(
      live: live ?? this.live,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      items: items ?? this.items,
    );
  }
}

final hotlineCallbacksProvider =
    NotifierProvider<HotlineCallbackController, HotlineCallbackState>(
      HotlineCallbackController.new,
    );

class HotlineCallbackController extends Notifier<HotlineCallbackState> {
  var _request = 0;

  @override
  HotlineCallbackState build() {
    final account = ref.watch(portalAccountProvider);
    if (account == null) return const HotlineCallbackState();
    final token = account.accessToken;
    Future<void>.microtask(() => refresh(token: token));
    return const HotlineCallbackState(live: true, loading: true);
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
      final items = await ref
          .read(hotlineQueueApiProvider)
          .callbacks(token: token);
      if (!ref.mounted || request != _request) return;
      state = HotlineCallbackState(live: true, items: items);
    } on HotlineQueueException catch (error) {
      if (!ref.mounted || request != _request) return;
      _fail(error.message, keepVisible: keepVisible);
    } catch (_) {
      if (!ref.mounted || request != _request) return;
      _fail('Callbacks could not be loaded.', keepVisible: keepVisible);
    }
  }

  Future<String?> scheduleByPhone({
    required String phone,
    required DateTime dueAt,
    String name = '',
  }) {
    return _mutate(
      (api, token) => api.createCallbackByPhone(
        token: token,
        phone: phone,
        dueAt: dueAt,
        name: name,
      ),
    );
  }

  Future<String?> schedule({
    required String id,
    required DateTime dueAt,
    required String reason,
  }) {
    return _mutate(
      (api, token) => api.scheduleCallback(
        token: token,
        id: id,
        dueAt: dueAt,
        reason: reason,
      ),
    );
  }

  Future<String?> reschedule({
    required String id,
    required DateTime dueAt,
    required String reason,
  }) {
    return _mutate(
      (api, token) => api.rescheduleCallback(
        token: token,
        id: id,
        dueAt: dueAt,
        reason: reason,
      ),
    );
  }

  Future<String?> cancel(String id) {
    return _mutate((api, token) => api.cancelCallback(token: token, id: id));
  }

  Future<String?> clear(Iterable<String> ids) {
    return _mutate(
      (api, token) =>
          api.clearCallbackIndicators(token: token, ids: ids.toList()),
    );
  }

  Future<String?> _mutate(
    Future<void> Function(HotlineQueueApi api, String token) action,
  ) async {
    final account = ref.read(portalAccountProvider);
    if (account == null) return 'Sign in to update callbacks.';
    try {
      await action(ref.read(hotlineQueueApiProvider), account.accessToken);
      if (!ref.mounted) return null;
      await refresh(token: account.accessToken, keepVisible: true);
      if (!ref.mounted) return null;
      await ref.read(hotlineQueueProvider.notifier).reload();
      return null;
    } on HotlineQueueException catch (error) {
      if (ref.mounted) state = state.copyWith(error: error.message);
      return error.message;
    } catch (_) {
      const message = 'The callback could not be saved.';
      if (ref.mounted) state = state.copyWith(error: message);
      return message;
    }
  }

  void _fail(String message, {required bool keepVisible}) {
    if (keepVisible && state.items.isNotEmpty) {
      state = state.copyWith(loading: false, error: message);
      return;
    }
    state = HotlineCallbackState(live: true, error: message);
  }
}
