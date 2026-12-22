import 'package:flutter/material.dart';

import '../../data/models/recruiter.dart';

enum DestinationAccess { everyone, manager, locked }

class AppDestination {
  const AppDestination({
    required this.path,
    required this.label,
    required this.icon,
    required this.access,
    this.primary = false,
  });

  final String path;
  final String label;
  final IconData icon;
  final DestinationAccess access;
  final bool primary;
}

abstract final class AppRoutes {
  static const home = '/';
  static const splash = '/splash';
  static const login = '/login';
  static const passwordReset = '/login/reset';
  static const pendingChanges = '/pending-changes';
  static const callReview = '/call-review';
  static const queue = '/queue';
  static const dialer = '/dialer';
  static const callbacks = '/callbacks';
  static const more = '/more';
  static const candidates = '/candidates';
  static const team = '/team';
  static const assignments = '/assignments';
  static const analytics = '/analytics';
  static const leaderboard = '/leaderboard';
  static const jobs = '/jobs';
  static const settings = '/settings';
  static const followUps = '/follow-ups';
  static const followUpActivity = '/follow-ups/activity';
  static const followUpNew = '/follow-ups/new';
  static const workingTime = '/working-time';
  static const history = '/history';

  static String call(String id) => '$history/$id';

  static String followUpRule(String id) => '/follow-ups/$id';

  static String candidate(String id) => '$candidates/$id';

  static String job(String id) => '$jobs/$id';

  static const primary = [
    AppDestination(
      path: home,
      label: 'Home',
      icon: Icons.home_outlined,
      access: DestinationAccess.everyone,
      primary: true,
    ),
    AppDestination(
      path: queue,
      label: 'Queue',
      icon: Icons.list_alt_outlined,
      access: DestinationAccess.everyone,
      primary: true,
    ),
    AppDestination(
      path: dialer,
      label: 'Dialer',
      icon: Icons.dialpad,
      access: DestinationAccess.everyone,
      primary: true,
    ),
    AppDestination(
      path: callbacks,
      label: 'Callbacks',
      icon: Icons.phone_callback_outlined,
      access: DestinationAccess.everyone,
      primary: true,
    ),
    AppDestination(
      path: more,
      label: 'More',
      icon: Icons.grid_view_outlined,
      access: DestinationAccess.everyone,
      primary: true,
    ),
  ];

  static const workspace = [
    ...primary,
    AppDestination(
      path: history,
      label: 'Call history',
      icon: Icons.history,
      access: DestinationAccess.everyone,
    ),
    AppDestination(
      path: workingTime,
      label: 'Working time',
      icon: Icons.timer_outlined,
      access: DestinationAccess.everyone,
    ),
    AppDestination(
      path: team,
      label: 'Team',
      icon: Icons.groups_outlined,
      access: DestinationAccess.manager,
    ),
    AppDestination(
      path: assignments,
      label: 'Controls',
      icon: Icons.admin_panel_settings_outlined,
      access: DestinationAccess.locked,
    ),
    AppDestination(
      path: analytics,
      label: 'Analytics',
      icon: Icons.insights_outlined,
      access: DestinationAccess.locked,
    ),
    AppDestination(
      path: jobs,
      label: 'Jobs',
      icon: Icons.work_outline,
      access: DestinationAccess.everyone,
    ),
    AppDestination(
      path: settings,
      label: 'Settings',
      icon: Icons.settings_outlined,
      access: DestinationAccess.everyone,
    ),
  ];

  static const moreGroups = <MoreGroup>[
    MoreGroup('Calling', [history, workingTime]),
    MoreGroup('People', [jobs]),
    MoreGroup('Management', [team, assignments, analytics]),
    MoreGroup('Account', [settings]),
  ];

  static AppDestination destinationFor(String path) {
    return workspace.firstWhere((item) => item.path == path);
  }
}

class MoreGroup {
  const MoreGroup(this.title, this.paths);

  final String title;
  final List<String> paths;
}

bool roleAllows(RecruiterRole role, DestinationAccess access) {
  return switch (access) {
    DestinationAccess.everyone => true,
    DestinationAccess.manager => role == RecruiterRole.manager,
    DestinationAccess.locked => false,
  };
}

bool isPrimaryPath(String location) {
  return AppRoutes.primary.any((item) => item.path == location);
}

String shellTitle(
  String location,
  String? candidateName, [
  String? recruiterName,
  String? jobName,
]) {
  if (location.startsWith('${AppRoutes.queue}/lists/')) {
    return switch (location.split('/').last) {
      'completedToday' => 'Completed today',
      'callbacksDue' => 'Callbacks due',
      _ => 'Pending',
    };
  }
  if (location.contains('/candidates/')) {
    return candidateName ?? 'Candidate';
  }
  if (location == AppRoutes.candidates) return 'Candidates';
  if (location.startsWith('${AppRoutes.history}/')) return 'Call detail';
  if (location.startsWith('${AppRoutes.jobs}/')) {
    return jobName ?? 'Job';
  }
  if (location.startsWith('${AppRoutes.team}/')) {
    return recruiterName ?? 'Recruiter';
  }
  if (location == AppRoutes.pendingChanges) return 'Pending changes';
  if (location == AppRoutes.callReview) return 'Update call outcome';
  if (location == AppRoutes.followUpActivity) return 'Scheduled follow-ups';
  if (location.startsWith('${AppRoutes.followUps}/')) return 'Follow-up rule';
  for (final destination in AppRoutes.workspace) {
    if (destination.path == location) return destination.label;
  }
  return 'GigKaro Recruit';
}
