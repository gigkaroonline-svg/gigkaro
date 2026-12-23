import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/portal_auth.dart';
import '../dialer/hotline_call_controller.dart';
import '../queue/hotline_queue_api.dart';
import 'call_history.dart';

class HotlineHistoryState {
  const HotlineHistoryState({
    this.loading = false,
    this.loadingMore = false,
    this.error,
    this.calls = const [],
    this.page = 1,
    this.hasMore = false,
    this.tab = CallHistoryTab.all,
    this.query = '',
    this.counts = const {},
  });

  final bool loading;
  final bool loadingMore;
  final String? error;
  final List<PortalRecentCall> calls;
  final int page;
  final bool hasMore;
  final CallHistoryTab tab;
  final String query;
  final Map<CallHistoryTab, int> counts;

  List<CallHistoryRow> get rows => [
    for (final call in calls) historyRowFromPortal(call),
  ];

  CallHistoryRow? rowFor(String id) {
    for (final call in calls) {
      if (call.id == id) return historyRowFromPortal(call);
    }
    return null;
  }

  HotlineHistoryState copyWith({
    bool? loading,
    bool? loadingMore,
    String? error,
    bool clearError = false,
    List<PortalRecentCall>? calls,
    int? page,
    bool? hasMore,
    CallHistoryTab? tab,
    String? query,
    Map<CallHistoryTab, int>? counts,
  }) {
    return HotlineHistoryState(
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      error: clearError ? null : (error ?? this.error),
      calls: calls ?? this.calls,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      tab: tab ?? this.tab,
      query: query ?? this.query,
      counts: counts ?? this.counts,
    );
  }
}

final hotlineHistoryProvider =
    NotifierProvider<HotlineHistoryController, HotlineHistoryState>(
      HotlineHistoryController.new,
    );

class HotlineHistoryController extends Notifier<HotlineHistoryState> {
  static const pageSize = 20;
  var _request = 0;

  @override
  HotlineHistoryState build() {
    ref.keepAlive();
    final account = ref.watch(portalAccountProvider);
    ref.watch(hotlineCallsProvider);
    if (account == null) return const HotlineHistoryState();
    final token = account.accessToken;
    Future<void>.microtask(() => refresh(token: token));
    return const HotlineHistoryState(loading: true);
  }

  Future<void> apply({CallHistoryTab? tab, String? query}) {
    final account = ref.read(portalAccountProvider);
    if (account == null) return Future.value();
    state = state.copyWith(tab: tab, query: query, calls: const [], page: 1);
    return refresh(token: account.accessToken);
  }

  Future<void> refresh({required String token}) async {
    final request = ++_request;
    final tab = state.tab;
    final query = state.query;
    state = state.copyWith(loading: true, loadingMore: false, clearError: true);
    try {
      final page = await _fetch(token: token, page: 1, tab: tab, query: query);
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(
        loading: false,
        calls: page.items,
        page: page.page == 0 ? 1 : page.page,
        hasMore: page.hasMore,
        counts: _counts(page),
      );
    } on HotlineQueueException catch (error) {
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(loading: false, error: error.message);
    } catch (_) {
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(
        loading: false,
        error: 'Call history could not be loaded.',
      );
    }
  }

  Future<void> loadMore() async {
    final account = ref.read(portalAccountProvider);
    if (account == null ||
        state.loading ||
        state.loadingMore ||
        !state.hasMore) {
      return;
    }
    final request = _request;
    state = state.copyWith(loadingMore: true, clearError: true);
    try {
      final page = await _fetch(
        token: account.accessToken,
        page: state.page + 1,
        tab: state.tab,
        query: state.query,
      );
      if (!ref.mounted || request != _request) return;
      final seen = {for (final call in state.calls) call.id};
      state = state.copyWith(
        loadingMore: false,
        calls: [
          ...state.calls,
          for (final call in page.items)
            if (seen.add(call.id)) call,
        ],
        page: page.page == 0 ? state.page + 1 : page.page,
        hasMore: page.hasMore,
        counts: _counts(page),
      );
    } on HotlineQueueException catch (error) {
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(loadingMore: false, error: error.message);
    } catch (_) {
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(
        loadingMore: false,
        error: 'Call history could not be loaded.',
      );
    }
  }

  Future<HotlineCallPage> _fetch({
    required String token,
    required int page,
    required CallHistoryTab tab,
    required String query,
  }) {
    return ref.read(hotlineQueueApiProvider).calls(
      token: token,
      page: page,
      limit: pageSize,
      query: query,
      tab: tab.name,
    );
  }

  Map<CallHistoryTab, int> _counts(HotlineCallPage page) {
    return {
      CallHistoryTab.all: page.allCount,
      CallHistoryTab.incoming: page.incomingCount,
      CallHistoryTab.outgoing: page.outgoingCount,
      CallHistoryTab.missed: page.missedCount,
    };
  }
}
