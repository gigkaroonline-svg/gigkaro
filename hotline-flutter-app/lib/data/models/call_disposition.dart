/// Recruiter-selected result of a conversation.
///
/// Line results such as connected, busy, and no answer stay on the call
/// outcome. They are not dispositions.
enum CallDisposition {
  interested('Interested'),
  notInterested('Not Interested'),
  notReachable('Not Reachable'),
  ringingNotReachable('Ringing Not Reachable'),
  callbackRequested('Call Back'),
  schedule('Schedule'),
  inProgression('In Progression'),
  notRelevant('Not Relevant'),
  wrongNumber('Incorrect Number'),
  dnd('DND'),
  switchedOff('Switched Off'),
  salaryIssue('Salary Issue'),
  locationIssue('Location Issue'),
  alreadyEmployed('Already Employed'),
  interviewScheduled('Interview scheduled'),
  interviewCompleted('Interview completed'),
  joined('Joined'),
  notJoined('Not joined');

  const CallDisposition(this.label);

  final String label;

  bool get closesQueue {
    return switch (this) {
      CallDisposition.interested ||
      CallDisposition.notInterested ||
      CallDisposition.wrongNumber ||
      CallDisposition.inProgression ||
      CallDisposition.notRelevant ||
      CallDisposition.dnd ||
      CallDisposition.interviewCompleted ||
      CallDisposition.joined ||
      CallDisposition.notJoined ||
      CallDisposition.salaryIssue ||
      CallDisposition.locationIssue ||
      CallDisposition.alreadyEmployed => true,
      CallDisposition.notReachable ||
      CallDisposition.ringingNotReachable ||
      CallDisposition.callbackRequested ||
      CallDisposition.schedule ||
      CallDisposition.switchedOff ||
      CallDisposition.interviewScheduled => false,
    };
  }

  bool get suggestsFollowUp {
    return switch (this) {
      CallDisposition.callbackRequested ||
      CallDisposition.schedule ||
      CallDisposition.notReachable ||
      CallDisposition.ringingNotReachable ||
      CallDisposition.switchedOff ||
      CallDisposition.inProgression ||
      CallDisposition.interviewScheduled ||
      CallDisposition.interested => true,
      _ => false,
    };
  }

  bool get needsSchedule =>
      this == callbackRequested ||
      this == schedule ||
      this == interviewScheduled;

  bool get needsReason => this == notInterested || this == notJoined;
}
