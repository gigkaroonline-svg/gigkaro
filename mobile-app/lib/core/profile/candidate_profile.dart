/// Candidate job-search preferences (mirrors web profile fields).
class CandidateProfileDraft {
  const CandidateProfileDraft({
    this.pincode = '',
    this.city = '',
    this.category = '',
    this.radius = '',
    this.employmentType = '',
    this.shift = '',
    this.vehicle = '',
    this.licence = '',
    this.dob = '',
    this.gender = '',
    this.nearbyAlerts = false,
    this.language = 'en',
  });

  final String pincode;
  final String city;
  final String category;
  final String radius;
  final String employmentType;
  final String shift;
  final String vehicle;
  final String licence;
  final String dob;
  final String gender;
  final bool nearbyAlerts;
  final String language;

  CandidateProfileDraft copyWith({
    String? pincode,
    String? city,
    String? category,
    String? radius,
    String? employmentType,
    String? shift,
    String? vehicle,
    String? licence,
    String? dob,
    String? gender,
    bool? nearbyAlerts,
    String? language,
  }) {
    return CandidateProfileDraft(
      pincode: pincode ?? this.pincode,
      city: city ?? this.city,
      category: category ?? this.category,
      radius: radius ?? this.radius,
      employmentType: employmentType ?? this.employmentType,
      shift: shift ?? this.shift,
      vehicle: vehicle ?? this.vehicle,
      licence: licence ?? this.licence,
      dob: dob ?? this.dob,
      gender: gender ?? this.gender,
      nearbyAlerts: nearbyAlerts ?? this.nearbyAlerts,
      language: language ?? this.language,
    );
  }

  CandidateProfileDraft copy() => copyWith();

  Map<String, dynamic> toProfilePatch() => {
        if (pincode.trim().isNotEmpty) 'pincode': pincode.trim(),
        if (city.trim().isNotEmpty) 'city': city.trim(),
        if (category.trim().isNotEmpty) 'category': category.trim(),
        if (radius.trim().isNotEmpty) 'radius': radius.trim(),
        if (employmentType.trim().isNotEmpty)
          'employmentType': employmentType.trim(),
        if (shift.trim().isNotEmpty) 'shift': shift.trim(),
        if (vehicle.trim().isNotEmpty) 'vehicle': vehicle.trim(),
        if (licence.trim().isNotEmpty) 'licence': licence.trim(),
        if (dob.trim().isNotEmpty) 'dob': dob.trim(),
        if (gender.trim().isNotEmpty) 'gender': gender.trim(),
        'nearbyAlerts': nearbyAlerts,
      };
}

/// Preference / settings option lists (no session state).
abstract final class ProfileOptions {
  ProfileOptions._();

  static const radiusOptions = [
    ('5', 'Within 5 km'),
    ('10', 'Within 10 km'),
    ('25', 'Within 25 km'),
  ];

  static const employmentTypes = ['Full-time', 'Part-time'];

  static const shifts = ['Day', 'Morning', 'Evening', 'Night'];

  static const vehicles = [
    'Bike required',
    'EV accepted',
    'No vehicle required',
  ];

  static const licenceOptions = ['Yes', 'No'];

  static const genders = ['Male', 'Female'];

  static const languages =
      <({String id, String label, String native, bool available})>[
    (id: 'en', label: 'English', native: 'English', available: true),
    (id: 'hi', label: 'Hindi', native: 'हिन्दी', available: false),
    (id: 'kn', label: 'Kannada', native: 'ಕನ್ನಡ', available: false),
    (id: 'ml', label: 'Malayalam', native: 'മലയാളം', available: false),
    (id: 'ta', label: 'Tamil', native: 'தமிழ்', available: false),
    (id: 'te', label: 'Telugu', native: 'తెలుగు', available: false),
    (id: 'mr', label: 'Marathi', native: 'मराठी', available: false),
    (id: 'bn', label: 'Bengali', native: 'বাংলা', available: false),
  ];
}
