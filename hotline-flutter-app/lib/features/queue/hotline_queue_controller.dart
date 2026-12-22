import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/calling_queue.dart';
import '../auth/portal_auth.dart';
import 'hotline_queue_api.dart';
import 'queue_board.dart';

class HotlineQueueState {
  const HotlineQueueState({
    this.live = false,
    this.loading = false,
    this.error,
    this.rows = const [],
    this.pending = 0,
    this.completedToday = 0,
    this.callbacksDue = 0,
    this.priorityLeads = 0,
    this.categoryCounts = const {},
    this.page = 1,
    this.total = 0,
    this.hasMore = false,
    this.loadingMore = false,
  });

  final bool live;
  final bool loading;
  final String? error;
  final List<QueueRow> rows;
  final int pending;
  final int completedToday;
  final int callbacksDue;
  final int priorityLeads;
  final Map<QueueCategory, int> categoryCounts;
  final int page;
  final int total;
  final bool hasMore;
  final bool loadingMore;

  QueueBoard boardFor(QueueQuery query) {
    return presentHotlineBoard(
      rows: rows,
      query: query,
      pending: pending,
      completedToday: completedToday,
      callbacksDue: callbacksDue,
      priorityLeads: priorityLeads,
      categoryCounts: categoryCounts,
    );
  }

  QueueRow? rowById(String id) {
    for (final row in rows) {
      if (row.candidate.id == id || row.entry.id == id) return row;
    }
    return null;
  }

  HotlineQueueState copyWith({
    bool? live,
    bool? loading,
    String? error,
    bool clearError = false,
    List<QueueRow>? rows,
    int? pending,
    int? completedToday,
    int? callbacksDue,
    int? priorityLeads,
    Map<QueueCategory, int>? categoryCounts,
    int? page,
    int? total,
    bool? hasMore,
    bool? loadingMore,
  }) {
    return HotlineQueueState(
      live: live ?? this.live,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      rows: rows ?? this.rows,
      pending: pending ?? this.pending,
      completedToday: completedToday ?? this.completedToday,
      callbacksDue: callbacksDue ?? this.callbacksDue,
      priorityLeads: priorityLeads ?? this.priorityLeads,
      categoryCounts: categoryCounts ?? this.categoryCounts,
      page: page ?? this.page,
      total: total ?? this.total,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
    );
  }
}

final hotlineQueueProvider =
    NotifierProvider<HotlineQueueController, HotlineQueueState>(
      HotlineQueueController.new,
    );

final queueRowLookupProvider =
    NotifierProvider<QueueRowLookup, Map<String, QueueRow>>(QueueRowLookup.new);

class QueueRowLookup extends Notifier<Map<String, QueueRow>> {
  @override
  Map<String, QueueRow> build() => {};

  void remember(Iterable<QueueRow> rows) {
    if (rows.isEmpty) return;
    final next = Map<String, QueueRow>.from(state);
    for (final row in rows) {
      next[row.candidate.id] = row;
      next[row.entry.id] = row;
    }
    state = next;
  }
}

class HotlineQueueController extends Notifier<HotlineQueueState> {
  static const pageSize = 20;

  var _request = 0;
  String? _category;
  String _search = '';
  String _metric = QueueMetric.pending.apiValue;

  @override
  HotlineQueueState build() {
    final account = ref.watch(portalAccountProvider);
    if (account == null) return const HotlineQueueState();
    final token = account.accessToken;
    Future<void>.microtask(() => refresh(token: token));
    return const HotlineQueueState(live: true, loading: true);
  }

  bool tracks(String id) => state.rowById(id) != null;

  void clearError() {
    if (state.error == null) return;
    state = state.copyWith(clearError: true);
  }

  /// A signed-in queue document can be updated even when this device's list
  /// has not loaded that row yet.
  bool canWrite(String id) {
    if (ref.read(portalAccountProvider) == null) return false;
    if (tracks(id)) return true;
    return RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(id);
  }

  Future<void> reload() {
    final account = ref.read(portalAccountProvider);
    if (account == null) return Future.value();
    return refresh(token: account.accessToken, keepVisible: state.rows.isNotEmpty);
  }

  Future<void> applyList({
    String? category,
    bool clearCategory = false,
    String? search,
    String? metric,
  }) {
    if (clearCategory) _category = null;
    if (category != null) _category = category;
    if (search != null) _search = search;
    if (metric != null) _metric = metric;
    return reload();
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    final account = ref.read(portalAccountProvider);
    if (account == null) return;
    final request = _request;
    state = state.copyWith(loadingMore: true, clearError: true);
    try {
      final payload = await ref.read(hotlineQueueApiProvider).list(
        token: account.accessToken,
        page: state.page + 1,
        limit: pageSize,
        category: _category,
        search: _search,
        metric: _metric,
      );
      if (!ref.mounted || request != _request) return;
      final seen = state.rows.map((row) => row.entry.id).toSet();
      state = state.copyWith(
        loadingMore: false,
        rows: [
          ...state.rows,
          for (final row in payload.rows)
            if (seen.add(row.entry.id)) row,
        ],
        page: payload.page == 0 ? state.page + 1 : payload.page,
        total: payload.total,
        hasMore: payload.hasMore,
        pending: payload.pending,
        completedToday: payload.completedToday,
        callbacksDue: payload.callbacksDue,
        priorityLeads: payload.priorityLeads,
        categoryCounts: payload.categoryCounts,
      );
    } on HotlineQueueException catch (error) {
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(loadingMore: false, error: error.message);
    } catch (_) {
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(
        loadingMore: false,
        error: 'The next candidates could not be loaded.',
      );
    }
  }

  Future<void> refresh({required String token, bool keepVisible = false}) async {
    final request = ++_request;
    if (!keepVisible) {
      state = state.copyWith(
        live: true,
        loading: true,
        loadingMore: false,
        clearError: true,
      );
    }
    try {
      final payload = await ref.read(hotlineQueueApiProvider).list(
        token: token,
        page: 1,
        limit: pageSize,
        category: _category,
        search: _search,
        metric: _metric,
      );
      if (!ref.mounted || request != _request) return;
      state = HotlineQueueState(
        live: true,
        rows: payload.rows,
        pending: payload.pending,
        completedToday: payload.completedToday,
        callbacksDue: payload.callbacksDue,
        priorityLeads: payload.priorityLeads,
        categoryCounts: payload.categoryCounts,
        page: payload.page == 0 ? 1 : payload.page,
        total: payload.total,
        hasMore: payload.hasMore,
      );
    } on HotlineQueueException catch (error) {
      if (!ref.mounted || request != _request) return;
      _fail(error.message, keepVisible: keepVisible);
    } catch (_) {
      if (!ref.mounted || request != _request) return;
      _fail('The queue could not be loaded.', keepVisible: keepVisible);
    }
  }

  Future<void> start(String id) => _mutate(
    id,
    (api, token) => api.start(token: token, id: id),
    ignoreConflict: true,
  );

  Future<void> release(String id) => _mutate(
    id,
    (api, token) => api.release(token: token, id: id),
  );

  Future<String?> saveOutcome({
    required String id,
    required String disposition,
    String? note,
    DateTime? nextAttemptAt,
    String? clientCallId,
    DateTime? startedAt,
    DateTime? endedAt,
    DateTime? connectedAt,
    String? lineOutcome,
    String? dialedNumber,
    bool incoming = false,
    bool revise = false,
    String? callId,
  }) async {
    final account = ref.read(portalAccountProvider);
    if (account == null || !canWrite(id)) return null;
    try {
      await ref.read(hotlineQueueApiProvider).saveOutcome(
        token: account.accessToken,
        id: id,
        disposition: disposition,
        note: note,
        nextAttemptAt: nextAttemptAt,
        clientCallId: clientCallId,
        startedAt: startedAt,
        endedAt: endedAt,
        connectedAt: connectedAt,
        lineOutcome: lineOutcome,
        dialedNumber: dialedNumber,
        incoming: incoming,
        revise: revise,
        callId: callId,
      );
      if (!ref.mounted) return null;
      await refresh(token: account.accessToken, keepVisible: true);
      return null;
    } on HotlineQueueException catch (error) {
      if (ref.mounted) state = state.copyWith(error: error.message);
      return error.message;
    } catch (_) {
      const message = 'The call status could not be saved on the server.';
      if (ref.mounted) state = state.copyWith(error: message);
      return message;
    }
  }

  Future<void> _mutate(
    String id,
    Future<void> Function(HotlineQueueApi api, String token) action, {
    bool ignoreConflict = false,
  }) async {
    final account = ref.read(portalAccountProvider);
    if (account == null || !canWrite(id)) return;
    try {
      await action(ref.read(hotlineQueueApiProvider), account.accessToken);
      await refresh(token: account.accessToken, keepVisible: true);
    } on HotlineQueueException catch (error) {
      if (ignoreConflict && error.statusCode == 409) return;
      if (!ref.mounted) return;
      state = state.copyWith(error: error.message);
    }
  }

  void _fail(String message, {required bool keepVisible}) {
    if (keepVisible && state.rows.isNotEmpty) {
      state = state.copyWith(loading: false, loadingMore: false, error: message);
      return;
    }
    state = HotlineQueueState(live: true, error: message);
  }
}
