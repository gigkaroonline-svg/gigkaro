import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/portal_auth.dart';
import '../queue/hotline_queue_api.dart';
import 'hotline_team.dart';

class HotlineTeamState {
  const HotlineTeamState({
    this.loading = false,
    this.error,
    this.people = const [],
  });

  final bool loading;
  final String? error;
  final List<HotlineTeamMember> people;
}

final hotlineTeamProvider =
    NotifierProvider<HotlineTeamController, HotlineTeamState>(
      HotlineTeamController.new,
    );

class HotlineTeamController extends Notifier<HotlineTeamState> {
  var _ticket = 0;

  @override
  HotlineTeamState build() {
    final generation = ++_ticket;
    final account = ref.watch(portalAccountProvider);
    if (account == null) return const HotlineTeamState();
    final token = account.accessToken;
    Future<void>.microtask(() => _load(token, generation));
    return const HotlineTeamState(loading: true);
  }

  Future<void> reload() {
    final account = ref.read(portalAccountProvider);
    if (account == null) return Future.value();
    return _load(account.accessToken, ++_ticket);
  }

  Future<void> _load(String token, int ticket) async {
    state = HotlineTeamState(loading: true, people: state.people);
    try {
      final people = await ref.read(hotlineQueueApiProvider).team(token: token);
      if (ticket != _ticket) return;
      if (ref.read(portalAccountProvider)?.accessToken != token) return;
      state = HotlineTeamState(people: people);
    } catch (error) {
      if (ticket != _ticket) return;
      state = HotlineTeamState(
        people: state.people,
        error: error is HotlineQueueException
            ? error.message
            : 'The team could not be loaded.',
      );
    }
  }
}
