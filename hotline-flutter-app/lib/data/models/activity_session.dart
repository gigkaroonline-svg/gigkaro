enum Presence {
  online('Online'),
  onCall('On call'),
  away('Away'),
  offline('Offline');

  const Presence(this.label);

  final String label;
}

class ActivitySession {
  const ActivitySession({
    required this.id,
    required this.recruiterId,
    required this.signedInAt,
    required this.lastActiveAt,
    required this.presence,
  });

  final String id;
  final String recruiterId;
  final DateTime signedInAt;
  final DateTime lastActiveAt;
  final Presence presence;

  ActivitySession copyWith({DateTime? lastActiveAt, Presence? presence}) {
    return ActivitySession(
      id: id,
      recruiterId: recruiterId,
      signedInAt: signedInAt,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      presence: presence ?? this.presence,
    );
  }
}
