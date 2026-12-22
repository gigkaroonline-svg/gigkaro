class Candidate {
  const Candidate({
    required this.id,
    required this.name,
    required this.phone,
    required this.city,
    required this.email,
    required this.experienceMonths,
    required this.currentTitle,
    required this.noticePeriod,
    required this.skills,
    required this.source,
  });

  final String id;
  final String name;
  final String phone;
  final String city;
  final String email;
  final int experienceMonths;
  final String currentTitle;
  final String noticePeriod;
  final List<String> skills;
  final String source;

  String get experienceLabel {
    if (experienceMonths < 12) return '$experienceMonths months';
    final years = experienceMonths ~/ 12;
    final months = experienceMonths % 12;
    if (months == 0) return years == 1 ? '1 year' : '$years years';
    return '$years y $months m';
  }
}
