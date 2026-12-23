class Job {
  const Job({
    required this.id,
    required this.title,
    required this.company,
    required this.city,
    required this.employmentType,
    required this.openings,
    required this.shift,
    required this.experienceLabel,
    required this.salaryBand,
  });

  final String id;
  final String title;
  final String company;
  final String city;
  final String employmentType;
  final int openings;
  final String shift;
  final String experienceLabel;
  final String salaryBand;

  String get headline => '$title · $company';
}
