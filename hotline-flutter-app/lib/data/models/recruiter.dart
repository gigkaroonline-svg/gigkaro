enum RecruiterRole {
  recruiter('Recruiter'),
  manager('Manager');

  const RecruiterRole(this.label);

  final String label;

  String get summary {
    return switch (this) {
      RecruiterRole.recruiter =>
        'Personal queue, calls, callbacks, and your own performance.',
      RecruiterRole.manager =>
        'Team monitor, manager controls, analytics, and team performance.',
    };
  }
}

/// Calling hierarchy, lowest rank first.
///
/// HR reports to HM, HM reports to SHM, and SHM reports to SHM_ADMIN or
/// FBDE_ADMIN. The two branch admins share the top rank.
enum OrgLevel {
  hr(1, 'Intern Recruiter'),
  hm(2, 'Freelance Recruiter'),
  shm(3, 'Senior Hiring Manager'),
  branch(4, 'Branch Admin');

  const OrgLevel(this.rank, this.label);

  final int rank;
  final String label;

  /// How many ranks below this person stay in their team.
  int get oversightDepth => rank - 1;

  bool get seesTeam => oversightDepth > 0;
}

/// People who report to [managerId], walking down [depth] ranks.
Set<String> subordinateIds({
  required Iterable<Recruiter> people,
  required String managerId,
  required int depth,
}) {
  if (depth <= 0) return {};
  final direct = [
    for (final person in people)
      if (person.managerId == managerId) person.id,
  ];
  final ids = direct.toSet();
  if (depth == 1) return ids;
  for (final id in direct) {
    ids.addAll(
      subordinateIds(people: people, managerId: id, depth: depth - 1),
    );
  }
  return ids;
}

enum HiringDesk {
  hm('HM'),
  shm('SHM');

  const HiringDesk(this.label);

  final String label;
}

class Recruiter {
  const Recruiter({
    required this.id,
    required this.name,
    required this.email,
    required this.city,
    required this.title,
    required this.role,
    required this.orgLevel,
    required this.teamName,
    required this.isSignedInPersona,
    this.managerId,
    this.desk,
  });

  final String id;
  final String name;
  final String email;
  final String city;
  final String title;
  final RecruiterRole role;
  final OrgLevel orgLevel;
  final String teamName;
  final String? managerId;
  final HiringDesk? desk;

  /// The person shown when this demo role is selected.
  final bool isSignedInPersona;
}
