import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/job.dart';
import 'auth_provider.dart';
import 'core_providers.dart';

class SavedJobsState {
  const SavedJobsState({
    this.jobIds = const [],
    this.jobs = const [],
  });

  final List<String> jobIds;
  final List<Job> jobs;

  bool contains(String jobId) => jobIds.contains(jobId);
}

class SavedJobsNotifier extends AsyncNotifier<SavedJobsState> {
  @override
  Future<SavedJobsState> build() async {
    final auth = ref.watch(authProvider);
    if (!auth.signedIn) return const SavedJobsState();
    final api = ref.read(gigkaroApiProvider);
    final result = await api.fetchSavedJobs();
    return SavedJobsState(jobIds: result.jobIds, jobs: result.jobs);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => build());
  }

  Future<void> save(String jobId) async {
    final auth = ref.read(authProvider);
    if (!auth.signedIn) return;
    final api = ref.read(gigkaroApiProvider);
    await api.saveJob(jobId);
    await refresh();
  }

  Future<void> unsave(String jobId) async {
    final auth = ref.read(authProvider);
    if (!auth.signedIn) return;
    final api = ref.read(gigkaroApiProvider);
    await api.unsaveJob(jobId);
    final current = state.asData?.value;
    if (current != null) {
      state = AsyncData(
        SavedJobsState(
          jobIds: current.jobIds.where((id) => id != jobId).toList(),
          jobs: current.jobs.where((j) => j.id != jobId).toList(),
        ),
      );
    } else {
      await refresh();
    }
  }
}

final savedJobsProvider =
    AsyncNotifierProvider<SavedJobsNotifier, SavedJobsState>(
  SavedJobsNotifier.new,
);
