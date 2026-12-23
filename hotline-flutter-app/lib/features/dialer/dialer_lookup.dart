import '../../data/mock/demo_snapshot.dart';
import '../../data/models/models.dart';
import 'phone_format.dart';

Candidate? candidateForNumber(DemoSnapshot snapshot, String digits) {
  final local = localMobileDigits(digits);
  if (local.length != 10) return null;
  for (final candidate in snapshot.candidates) {
    if (localMobileDigits(candidate.phone) == local) return candidate;
  }
  return null;
}

List<Candidate> searchCandidates(DemoSnapshot snapshot, String query) {
  final text = query.trim().toLowerCase();
  if (text.isEmpty) return const [];
  final queryDigits = digitsOnly(text);
  return [
    for (final candidate in snapshot.candidates)
      if (candidate.name.toLowerCase().contains(text) ||
          (queryDigits.isNotEmpty &&
              digitsOnly(candidate.phone).contains(queryDigits)))
        candidate,
  ];
}

Job? jobForCandidate(DemoSnapshot snapshot, String? candidateId) {
  if (candidateId == null) return null;
  final queue = snapshot.queueForCandidate(candidateId);
  final fromQueue = snapshot.jobById(queue?.jobId);
  if (fromQueue != null) return fromQueue;
  for (var index = snapshot.calls.length - 1; index >= 0; index--) {
    final call = snapshot.calls[index];
    if (call.candidateId == candidateId) {
      return snapshot.jobById(call.jobId);
    }
  }
  return null;
}

({String candidateId, String jobId})? incomingTarget(
  DemoSnapshot snapshot,
  String recruiterId,
) {
  for (final entry in snapshot.entriesForRecruiter(recruiterId)) {
    if (entry.status != QueueEntryStatus.waiting &&
        entry.status != QueueEntryStatus.callbackScheduled) {
      continue;
    }
    final jobId = snapshot.queueForCandidate(entry.candidateId)?.jobId;
    if (jobId != null) {
      return (candidateId: entry.candidateId, jobId: jobId);
    }
  }
  if (snapshot.candidates.isEmpty || snapshot.jobs.isEmpty) return null;
  final candidate = snapshot.candidates.first;
  final job = jobForCandidate(snapshot, candidate.id) ?? snapshot.jobs.first;
  return (candidateId: candidate.id, jobId: job.id);
}
