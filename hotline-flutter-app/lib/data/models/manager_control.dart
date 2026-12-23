class DailyTarget {
  const DailyTarget({
    required this.recruiterId,
    required this.calls,
    required this.talkMinutes,
    required this.interviews,
  });

  final String recruiterId;
  final int calls;
  final int talkMinutes;
  final int interviews;

  bool sameAs(DailyTarget other) {
    return recruiterId == other.recruiterId &&
        calls == other.calls &&
        talkMinutes == other.talkMinutes &&
        interviews == other.interviews;
  }
}

class ManagerLogEntry {
  const ManagerLogEntry({
    required this.id,
    required this.actorId,
    required this.summary,
    required this.at,
  });

  final String id;
  final String actorId;
  final String summary;
  final DateTime at;
}
