import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../home/productivity.dart';
import 'leaderboard.dart';

final leaderboardSelectionProvider =
    NotifierProvider<LeaderboardController, LeaderboardSelection>(
      LeaderboardController.new,
    );

class LeaderboardController extends Notifier<LeaderboardSelection> {
  @override
  LeaderboardSelection build() => const LeaderboardSelection();

  void setPeriod(DashboardPreset period) {
    if (!leaderboardPeriods.contains(period)) return;
    state = LeaderboardSelection(
      period: period,
      metric: state.metric,
      teamName: state.teamName,
      minimumAttempts: state.minimumAttempts,
    );
  }

  void setMetric(LeaderboardMetric metric) {
    state = LeaderboardSelection(
      period: state.period,
      metric: metric,
      teamName: state.teamName,
      minimumAttempts: state.minimumAttempts,
    );
  }

  void setTeam(String? teamName) {
    state = LeaderboardSelection(
      period: state.period,
      metric: state.metric,
      teamName: teamName,
      minimumAttempts: state.minimumAttempts,
    );
  }

  void setMinimum(int minimumAttempts) {
    state = LeaderboardSelection(
      period: state.period,
      metric: state.metric,
      teamName: state.teamName,
      minimumAttempts: minimumAttempts,
    );
  }
}
