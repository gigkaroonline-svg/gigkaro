import '../profile/candidate_profile.dart';

/// Apply / complete-profile extras (also synced to server `profile`).
class ApplicantDetails {
  const ApplicantDetails({
    this.name = '',
    this.pincode = '',
    this.hasBike = '',
    this.hasLicence = '',
    this.hasPan = '',
    this.joining = '',
  });

  final String name;
  final String pincode;
  final String hasBike;
  final String hasLicence;
  final String hasPan;
  final String joining;

  bool get isComplete {
    final nameOk = name.trim().length >= 2;
    final pinOk = RegExp(r'^[1-9]\d{5}$').hasMatch(pincode.trim());
    final bikeOk = hasBike == 'Yes' || hasBike == 'No';
    final licenceOk = hasLicence == 'Yes' || hasLicence == 'No';
    final panOk = hasPan == 'Yes' || hasPan == 'No';
    final joiningOk = joining.trim().isNotEmpty;
    return nameOk && pinOk && bikeOk && licenceOk && panOk && joiningOk;
  }

  ApplicantDetails copyWith({
    String? name,
    String? pincode,
    String? hasBike,
    String? hasLicence,
    String? hasPan,
    String? joining,
  }) {
    return ApplicantDetails(
      name: name ?? this.name,
      pincode: pincode ?? this.pincode,
      hasBike: hasBike ?? this.hasBike,
      hasLicence: hasLicence ?? this.hasLicence,
      hasPan: hasPan ?? this.hasPan,
      joining: joining ?? this.joining,
    );
  }

  ApplicantDetails copy() => copyWith();

  Map<String, dynamic> toJson() => {
        'name': name,
        'pincode': pincode,
        'hasBike': hasBike,
        'hasLicence': hasLicence,
        'hasPan': hasPan,
        'joining': joining,
      };

  factory ApplicantDetails.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ApplicantDetails();
    return ApplicantDetails(
      name: (json['name'] as String?) ?? '',
      pincode: (json['pincode'] as String?) ?? '',
      hasBike: (json['hasBike'] as String?) ?? '',
      hasLicence: (json['hasLicence'] as String?) ?? '',
      hasPan: (json['hasPan'] as String?) ?? '',
      joining: (json['joining'] as String?) ?? '',
    );
  }
}

/// Serialized candidate from `/auth/me` and OTP verify.
class AuthUser {
  AuthUser({
    required this.id,
    required this.role,
    required this.name,
    required this.mobile,
    required this.email,
    required this.preferences,
    this.applicant = const ApplicantDetails(),
  });

  final String id;
  final String role;
  final String name;
  final String mobile;
  final String email;
  final CandidateProfileDraft preferences;
  final ApplicantDetails applicant;

  bool get hasCompleteApplyProfile =>
      applicant.isComplete && name.trim().length >= 2;

  /// Fields collected on Complete Profile (not the full Apply checklist).
  /// Used after OTP so returning users skip that screen and go home.
  bool get hasBasicProfile {
    final nameOk = name.trim().length >= 2 || applicant.name.trim().length >= 2;
    final genderOk = preferences.gender.trim().isNotEmpty;
    final dobOk = preferences.dob.trim().isNotEmpty;
    final bike = applicant.hasBike.trim();
    final pan = applicant.hasPan.trim();
    final bikeOk = bike == 'Yes' || bike == 'No';
    final panOk = pan == 'Yes' || pan == 'No';
    final joiningOk = applicant.joining.trim().isNotEmpty;
    return nameOk && genderOk && dobOk && bikeOk && panOk && joiningOk;
  }

  int get profileCompletion {
    final licence = applicant.hasLicence.trim().isNotEmpty
        ? applicant.hasLicence
        : preferences.licence;
    final pincode = preferences.pincode.trim().isNotEmpty
        ? preferences.pincode
        : applicant.pincode;
    final fields = [
      name,
      mobile,
      pincode,
      preferences.city,
      preferences.category,
      preferences.radius,
      preferences.employmentType,
      preferences.shift,
      preferences.vehicle,
      licence,
      applicant.hasBike,
      applicant.hasPan,
      applicant.joining,
    ];
    final filled = fields.where((v) => v.trim().isNotEmpty).length;
    return ((filled / fields.length) * 100).round();
  }

  AuthUser copyWith({
    String? id,
    String? role,
    String? name,
    String? mobile,
    String? email,
    CandidateProfileDraft? preferences,
    ApplicantDetails? applicant,
  }) {
    return AuthUser(
      id: id ?? this.id,
      role: role ?? this.role,
      name: name ?? this.name,
      mobile: mobile ?? this.mobile,
      email: email ?? this.email,
      preferences: preferences ?? this.preferences,
      applicant: applicant ?? this.applicant,
    );
  }

  factory AuthUser.fromJson(
    Map<String, dynamic> json, {
    ApplicantDetails? applicant,
  }) {
    final profile = json['profile'];
    final profileMap =
        profile is Map ? Map<String, dynamic>.from(profile) : <String, dynamic>{};
    final name = ((json['name'] as String?)?.trim().isNotEmpty == true
            ? json['name'] as String
            : (profileMap['name'] as String?) ?? '')
        .trim();
    final mobile = ((json['mobile'] as String?)?.trim().isNotEmpty == true
            ? json['mobile'] as String
            : (profileMap['mobile'] as String?) ?? '')
        .trim();

    final profileBike = (profileMap['bike'] as String?)?.trim() ?? '';
    final profilePan = (profileMap['pan'] as String?)?.trim() ?? '';
    final profileJoining = (profileMap['joining'] as String?)?.trim() ?? '';

    final prefs = CandidateProfileDraft(
      pincode: (profileMap['pincode'] as String?)?.trim() ?? '',
      city: (profileMap['city'] as String?)?.trim() ?? '',
      category: (profileMap['category'] as String?)?.trim() ?? '',
      radius: (profileMap['radius'] as String?)?.trim() ?? '',
      employmentType:
          (profileMap['employmentType'] as String?)?.trim() ?? '',
      shift: (profileMap['shift'] as String?)?.trim() ?? '',
      vehicle: (profileMap['vehicle'] as String?)?.trim() ?? '',
      licence: (profileMap['licence'] as String?)?.trim() ?? '',
      dob: (profileMap['dob'] as String?)?.trim() ?? '',
      gender: (profileMap['gender'] as String?)?.trim() ?? '',
      nearbyAlerts: profileMap['nearbyAlerts'] == true,
    );

    final cachedApplicant = json['applicant'] is Map
        ? ApplicantDetails.fromJson(
            Map<String, dynamic>.from(json['applicant'] as Map),
          )
        : const ApplicantDetails();
    final base = applicant ?? cachedApplicant;
    final mergedApplicant = base.copyWith(
      name: base.name.trim().isEmpty ? name : base.name,
      pincode: base.pincode.trim().isEmpty ? prefs.pincode : base.pincode,
      hasLicence:
          base.hasLicence.trim().isEmpty ? prefs.licence : base.hasLicence,
      hasBike: base.hasBike.trim().isEmpty
          ? (profileBike.isNotEmpty ? profileBike : cachedApplicant.hasBike)
          : base.hasBike,
      hasPan: base.hasPan.trim().isEmpty
          ? (profilePan.isNotEmpty ? profilePan : cachedApplicant.hasPan)
          : base.hasPan,
      joining: base.joining.trim().isEmpty
          ? (profileJoining.isNotEmpty
              ? profileJoining
              : cachedApplicant.joining)
          : base.joining,
    );

    return AuthUser(
      id: (json['id'] ?? '').toString(),
      role: (json['role'] as String?)?.trim() ?? 'candidate',
      name: name,
      mobile: mobile,
      email: (json['email'] as String?)?.trim() ?? '',
      preferences: prefs,
      applicant: mergedApplicant,
    );
  }
}
