import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../auth/portal_auth.dart';
import '../dialer/hotline_call_controller.dart';
import '../dialer/phone_format.dart';
import '../queue/hotline_queue_api.dart';
import 'home_view.dart';

class HomeActivityState {
  const HomeActivityState({
    this.loading = false,
    this.loadingMore = false,
    this.error,
    this.calls = const [],
    this.page = 1,
    this.hasMore = false,
  });

  final bool loading;
  final bool loadingMore;
  final String? error;
  final List<PortalRecentCall> calls;
  final int page;
  final bool hasMore;

  HomeActivityState copyWith({
    bool? loading,
    bool? loadingMore,
    String? error,
    bool clearError = false,
    List<PortalRecentCall>? calls,
    int? page,
    bool? hasMore,
  }) {
    return HomeActivityState(
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      error: clearError ? null : (error ?? this.error),
      calls: calls ?? this.calls,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

final homeActivityProvider =
    NotifierProvider<HomeActivityController, HomeActivityState>(
      HomeActivityController.new,
    );

class HomeActivityController extends Notifier<HomeActivityState> {
  static const pageSize = 20;
  var _request = 0;
  String? _token;
  DateTime? _from;
  DateTime? _to;

  @override
  HomeActivityState build() {
    final account = ref.watch(portalAccountProvider);
    ref.watch(hotlineCallsProvider);
    final period = ref.watch(dashboardSelectionProvider).resolve(DateTime.now());
    _token = account?.accessToken;
    _from = period.start;
    _to = period.end;
    if (account == null) return const HomeActivityState();
    final token = account.accessToken;
    Future<void>.microtask(() => refresh(token: token));
    return const HomeActivityState(loading: true);
  }

  Future<void> refresh({required String token}) async {
    final request = ++_request;
    state = state.copyWith(
      loading: state.calls.isEmpty,
      loadingMore: false,
      clearError: true,
    );
    try {
      final page = await ref.read(hotlineQueueApiProvider).calls(
        token: token,
        from: _from,
        to: _to,
        page: 1,
        limit: pageSize,
      );
      if (!ref.mounted || request != _request) return;
      state = HomeActivityState(
        calls: page.items,
        page: page.page == 0 ? 1 : page.page,
        hasMore: page.hasMore,
      );
    } on HotlineQueueException catch (error) {
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(loading: false, error: error.message);
    } catch (_) {
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(
        loading: false,
        error: 'Recent activity could not be loaded.',
      );
    }
  }

  Future<void> loadMore() async {
    final token = _token;
    if (token == null ||
        state.loading ||
        state.loadingMore ||
        !state.hasMore) {
      return;
    }
    final request = _request;
    state = state.copyWith(loadingMore: true, clearError: true);
    try {
      final page = await ref.read(hotlineQueueApiProvider).calls(
        token: token,
        from: _from,
        to: _to,
        page: state.page + 1,
        limit: pageSize,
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
      );
    } on HotlineQueueException catch (error) {
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(loadingMore: false, error: error.message);
    } catch (_) {
      if (!ref.mounted || request != _request) return;
      state = state.copyWith(
        loadingMore: false,
        error: 'Recent activity could not be loaded.',
      );
    }
  }
}

List<ActivityPreview> activityFromCalls(
  List<PortalRecentCall> calls,
  DateTime now,
) {
  final items = <ActivityPreview>[];
  for (final call in calls) {
    final phone = call.phone.trim().isEmpty
        ? ''
        : formatIndianMobile(call.phone);
    final subtitle = [
      call.outcomeLabel,
      if (call.jobTitle.trim().isNotEmpty) call.jobTitle.trim(),
      if (phone.isNotEmpty) phone,
    ].join(' · ');
    items.add(
      ActivityPreview(
        candidateId: call.queueItemId ?? '',
        queueItemId: call.queueItemId,
        title: call.candidateName,
        subtitle: subtitle,
        timeLabel: formatAgo(call.startedAt, now),
        kind: ActivityKind.call,
        occurredAt: call.startedAt,
        portal: true,
      ),
    );
    final note = call.note.trim();
    if (note.isEmpty) continue;
    items.add(
      ActivityPreview(
        candidateId: call.queueItemId ?? '',
        queueItemId: call.queueItemId,
        title: note,
        subtitle: [
          call.candidateName,
          if (phone.isNotEmpty) phone,
        ].join(' · '),
        timeLabel: formatAgo(call.startedAt, now),
        kind: ActivityKind.note,
        occurredAt: call.startedAt,
        portal: true,
      ),
    );
  }
  return items;
}
