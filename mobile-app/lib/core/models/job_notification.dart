class JobNotification {
  const JobNotification({
    required this.id,
    required this.jobId,
    required this.jobSlug,
    required this.title,
    required this.company,
    required this.locality,
    required this.city,
    required this.pincode,
    required this.distanceKm,
    required this.type,
    required this.read,
    required this.createdAt,
  });

  final String id;
  final String jobId;
  final String jobSlug;
  final String title;
  final String company;
  final String locality;
  final String city;
  final String pincode;
  final double distanceKm;
  final String type;
  final bool read;
  final DateTime createdAt;

  String get placeLabel {
    final parts = <String>[
      if (locality.trim().isNotEmpty) locality.trim(),
      if (city.trim().isNotEmpty) city.trim(),
    ];
    if (parts.isEmpty && pincode.trim().isNotEmpty) return pincode.trim();
    return parts.join(', ');
  }

  factory JobNotification.fromJson(Map<String, dynamic> json) {
    final created = json['createdAt'];
    return JobNotification(
      id: (json['id'] ?? '').toString(),
      jobId: (json['jobId'] ?? '').toString(),
      jobSlug: (json['jobSlug'] ?? '').toString(),
      title: (json['title'] as String?)?.trim() ?? '',
      company: (json['company'] as String?)?.trim() ?? '',
      locality: (json['locality'] as String?)?.trim() ?? '',
      city: (json['city'] as String?)?.trim() ?? '',
      pincode: (json['pincode'] as String?)?.trim() ?? '',
      distanceKm: (json['distanceKm'] is num)
          ? (json['distanceKm'] as num).toDouble()
          : double.tryParse('${json['distanceKm']}') ?? 0,
      type: (json['type'] as String?)?.trim() ?? 'nearby_job',
      read: json['read'] == true,
      createdAt: created is String
          ? DateTime.tryParse(created)?.toLocal() ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
