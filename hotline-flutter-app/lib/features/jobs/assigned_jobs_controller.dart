import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/portal_auth.dart';
import '../queue/hotline_queue_api.dart';
import 'job_calling.dart';

class AssignedJobsState {
  const AssignedJobsState({
    this.loading = false,
    this.error,
    this.jobs = const [],
  });

  final bool loading;
  final String? error;
  final List<JobSummary> jobs;
}

final assignedJobsProvider =
    NotifierProvider<AssignedJobsController, AssignedJobsState>(
      AssignedJobsController.new,
    );

class AssignedJobsController extends Notifier<AssignedJobsState> {
  var _ticket = 0;

  @override
  AssignedJobsState build() {
    final generation = ++_ticket;
    final account = ref.watch(portalAccountProvider);
    if (account == null) return const AssignedJobsState();
    final token = account.accessToken;
    Future<void>.microtask(() => _load(token, generation));
    return const AssignedJobsState(loading: true);
  }

  Future<void> reload() {
    final account = ref.read(portalAccountProvider);
    if (account == null) return Future.value();
    return _load(account.accessToken, ++_ticket);
  }

  Future<void> _load(String token, int ticket) async {
    state = AssignedJobsState(loading: true, jobs: state.jobs);
    try {
      final jobs = await ref
          .read(hotlineQueueApiProvider)
          .assignedJobs(token: token);
      if (ticket != _ticket) return;
      if (ref.read(portalAccountProvider)?.accessToken != token) return;
      state = AssignedJobsState(jobs: jobs);
    } catch (error) {
      if (ticket != _ticket) return;
      state = AssignedJobsState(
        jobs: state.jobs,
        error: error is HotlineQueueException
            ? error.message
            : 'Assigned jobs could not be loaded.',
      );
    }
  }
}
