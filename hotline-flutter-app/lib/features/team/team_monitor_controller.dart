import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'team_monitor.dart';

final teamMonitorProvider =
    NotifierProvider<TeamMonitorController, TeamMonitorState>(
      TeamMonitorController.new,
    );

class TeamMonitorController extends Notifier<TeamMonitorState> {
  @override
  TeamMonitorState build() => seedTeamMonitor(DateTime.now());

  void tick(DateTime now) {
    state = state.tick(now);
  }

  void setDemo(bool running) {
    state = state.setDemo(running);
  }
}
