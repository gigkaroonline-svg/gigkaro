import '../auth/portal_auth.dart';

class HotlineTeamMember {
  const HotlineTeamMember({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.level,
    this.phone,
    this.managerId,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final int level;
  final String? phone;
  final String? managerId;

  String get roleLabel => orgLevelForPortal(role).label;
}

List<HotlineTeamMember> hotlineTeamFromJson(Map<String, Object?> json) {
  final data = json['data'];
  if (data is! Map) {
    throw FormatException('The team could not be read.');
  }
  final people = data['people'];
  if (people is! List) return const [];
  return [
    for (final row in people)
      if (row is Map) _member(Map<String, Object?>.from(row)),
  ].whereType<HotlineTeamMember>().toList();
}

HotlineTeamMember? _member(Map<String, Object?> row) {
  final id = row['id']?.toString().trim() ?? '';
  final name = row['username']?.toString().trim() ?? '';
  if (id.isEmpty || name.isEmpty) return null;
  final phone = row['phone']?.toString().trim();
  final managerId = row['managerId']?.toString().trim();
  return HotlineTeamMember(
    id: id,
    name: name,
    email: row['email']?.toString().trim() ?? '',
    role: row['role']?.toString() ?? '',
    level: row['level'] is num ? (row['level'] as num).round() : 1,
    phone: phone == null || phone.isEmpty ? null : phone,
    managerId: managerId == null || managerId.isEmpty ? null : managerId,
  );
}
