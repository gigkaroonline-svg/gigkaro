/// Row from `/locations/search`, `/locations/:pincode`, `/locations/nearest`.
class LocationHit {
  const LocationHit({
    required this.pincode,
    required this.locality,
    required this.city,
    required this.state,
    required this.lat,
    required this.lng,
    required this.label,
  });

  final String pincode;
  final String locality;
  final String city;
  final String state;
  final double lat;
  final double lng;
  final String label;

  factory LocationHit.fromJson(Map<String, dynamic> json) {
    final locality = (json['locality'] as String?)?.trim() ?? '';
    final city = (json['city'] as String?)?.trim() ?? '';
    final pincode = (json['pincode'] as String?)?.trim() ?? '';
    final label = (json['label'] as String?)?.trim();
    return LocationHit(
      pincode: pincode,
      locality: locality,
      city: city,
      state: (json['state'] as String?)?.trim() ?? '',
      lat: _asDouble(json['lat']),
      lng: _asDouble(json['lng']),
      label: (label != null && label.isNotEmpty)
          ? label
          : '$locality, $city ($pincode)',
    );
  }

  static double _asDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }
}
