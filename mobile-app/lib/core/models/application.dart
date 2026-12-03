import 'job.dart';

/// Candidate-facing application pipeline — mirrors backend Application.status.
enum ApplicationStatus {
  applied,
  contacted,
  interview,
  selected,
  joined,
}

extension ApplicationStatusX on ApplicationStatus {
  String get label => switch (this) {
        ApplicationStatus.applied => 'Applied',
        ApplicationStatus.contacted => 'Contacted',
        ApplicationStatus.interview => 'Interview',
        ApplicationStatus.selected => 'Selected',
        ApplicationStatus.joined => 'Joined',
      };

  int get stepIndex => index;

  bool get isInterviewStage => this == ApplicationStatus.interview;

  bool get isSelectedStage =>
      this == ApplicationStatus.selected || this == ApplicationStatus.joined;
}

/// Which slice of applications a screen should show.
enum ApplicationsView {
  all,
  interview,
  selected,
}

extension ApplicationsViewX on ApplicationsView {
  String get title => switch (this) {
        ApplicationsView.all => 'Applied jobs',
        ApplicationsView.interview => 'Interviews',
        ApplicationsView.selected => 'Offer',
      };

  String get emptyTitle => switch (this) {
        ApplicationsView.all => 'Your next chapter is waiting',
        ApplicationsView.interview => 'No interviews yet',
        ApplicationsView.selected => 'No Offers',
      };

  String get emptyMessage => switch (this) {
        ApplicationsView.all =>
          'Apply to a nearby job and track Applied → Contacted → Interview → Selected right here.',
        ApplicationsView.interview =>
          'When a recruiter moves your application to Interview, it will show up here.',
        ApplicationsView.selected =>
          'When you receive an offer, it will show up here.',
      };

  static ApplicationsView fromQuery(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'interview':
      case 'interviews':
        return ApplicationsView.interview;
      case 'selected':
      case 'selection':
        return ApplicationsView.selected;
      default:
        return ApplicationsView.all;
    }
  }
}

/// Application from `GET /applications` / `POST /applications`.
class Application {
  const Application({
    required this.id,
    required this.jobId,
    required this.job,
    required this.status,
    required this.appliedAt,
    this.name = '',
    this.mobile = '',
    this.pincode = '',
  });

  final String id;
  final String jobId;
  final Job job;
  final ApplicationStatus status;
  final DateTime appliedAt;
  final String name;
  final String mobile;
  final String pincode;

  static const pipeline = ApplicationStatus.values;

  bool matchesView(ApplicationsView view) => switch (view) {
        ApplicationsView.all => true,
        ApplicationsView.interview => status.isInterviewStage,
        ApplicationsView.selected => status.isSelectedStage,
      };

  factory Application.fromJson(Map<String, dynamic> json) {
    final jobJson = json['job'];
    final job = jobJson is Map
        ? Job.fromJson(Map<String, dynamic>.from(jobJson))
        : Job.fromJson({
            'id': json['jobId']?.toString() ?? '',
            'title': 'Job',
            'company': '',
            'category': '',
            'city': '',
            'locality': '',
            'pincode': json['pincode']?.toString() ?? '',
            'salaryMin': 0,
            'salaryMax': 0,
            'openings': 0,
            'immediateJoining': false,
            'vehicle': 'No vehicle required',
            'verified': false,
            'employmentType': 'Full-time',
            'shift': 'Flexible',
            'postedAt': DateTime.now().toIso8601String(),
            'description': '',
            'requirements': const <String>[],
            'initials': 'GK',
            'slug': '',
          });

    final createdRaw = json['createdAt'];
    final appliedAt = createdRaw is String
        ? DateTime.tryParse(createdRaw) ?? DateTime.now()
        : DateTime.now();

    return Application(
      id: (json['id'] ?? '').toString(),
      jobId: (json['jobId'] ?? job.id).toString(),
      job: job,
      status: _mapStatus((json['status'] as String?) ?? 'Applied'),
      appliedAt: appliedAt,
      name: (json['name'] as String?)?.trim() ?? '',
      mobile: (json['mobile'] as String?)?.trim() ?? '',
      pincode: (json['pincode'] as String?)?.trim() ?? '',
    );
  }

  static ApplicationStatus _mapStatus(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'contacted':
        return ApplicationStatus.contacted;
      case 'interview':
      case 'under review':
        return ApplicationStatus.interview;
      case 'selected':
      case 'shortlisted':
        return ApplicationStatus.selected;
      case 'joined':
        return ApplicationStatus.joined;
      case 'applied':
      default:
        return ApplicationStatus.applied;
    }
  }
}
