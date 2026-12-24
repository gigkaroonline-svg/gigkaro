import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/call_disposition.dart';

class DispositionDraft {
  const DispositionDraft({
    this.callId,
    this.disposition,
    this.note = '',
    this.scheduledAt,
    this.interviewMode = '',
    this.interviewPlace = '',
    this.reason = '',
    this.expectedSalary = '',
    this.preferredLocation = '',
    this.candidateName = '',
    this.company = '',
    this.source = '',
  });

  final String? callId;
  final CallDisposition? disposition;
  final String note;
  final DateTime? scheduledAt;
  final String interviewMode;
  final String interviewPlace;
  final String reason;
  final String expectedSalary;
  final String preferredLocation;
  final String candidateName;
  final String company;
  final String source;

  DispositionDraft copyWith({
    String? callId,
    CallDisposition? disposition,
    bool clearDisposition = false,
    String? note,
    DateTime? scheduledAt,
    bool clearSchedule = false,
    String? interviewMode,
    String? interviewPlace,
    String? reason,
    String? expectedSalary,
    String? preferredLocation,
    String? candidateName,
    String? company,
    String? source,
  }) {
    return DispositionDraft(
      callId: callId ?? this.callId,
      disposition: clearDisposition ? null : (disposition ?? this.disposition),
      note: note ?? this.note,
      scheduledAt: clearSchedule ? null : (scheduledAt ?? this.scheduledAt),
      interviewMode: interviewMode ?? this.interviewMode,
      interviewPlace: interviewPlace ?? this.interviewPlace,
      reason: reason ?? this.reason,
      expectedSalary: expectedSalary ?? this.expectedSalary,
      preferredLocation: preferredLocation ?? this.preferredLocation,
      candidateName: candidateName ?? this.candidateName,
      company: company ?? this.company,
      source: source ?? this.source,
    );
  }
}

final dispositionDraftProvider =
    NotifierProvider<DispositionDraftController, DispositionDraft>(
      DispositionDraftController.new,
    );

class DispositionDraftController extends Notifier<DispositionDraft> {
  @override
  DispositionDraft build() => const DispositionDraft();

  /// Keeps an in-progress form when the screen is left and opened again.
  void bind(String callId, {String seedNote = ''}) {
    if (state.callId == callId) return;
    final note = seedNote.trim();
    state = DispositionDraft(callId: callId, note: note);
  }

  void setDisposition(CallDisposition value) {
    state = state.copyWith(disposition: value);
  }

  void setScheduled(DateTime value) {
    state = state.copyWith(scheduledAt: value);
  }

  void setInterviewMode(String value) {
    state = state.copyWith(interviewMode: value);
  }

  void setFields({
    String? note,
    String? interviewPlace,
    String? reason,
    String? expectedSalary,
    String? preferredLocation,
    String? candidateName,
    String? company,
    String? source,
  }) {
    state = state.copyWith(
      note: note,
      interviewPlace: interviewPlace,
      reason: reason,
      expectedSalary: expectedSalary,
      preferredLocation: preferredLocation,
      candidateName: candidateName,
      company: company,
      source: source,
    );
  }

  void setSource(String value) {
    state = state.copyWith(source: value);
  }

  void setCompany(String value) {
    state = state.copyWith(company: value);
  }

  void clear() => state = const DispositionDraft();
}

/// Returns a message when the draft cannot be saved yet.
String? dispositionError(
  DispositionDraft draft, {
  required bool dispositionRequired,
  required DateTime now,
  bool nameRequired = false,
}) {
  if (dispositionRequired && draft.disposition == null) {
    return 'Choose a disposition.';
  }
  if (nameRequired && draft.candidateName.trim().isEmpty) {
    return 'Add the candidate name.';
  }
  if (nameRequired && draft.source.trim().isEmpty) {
    return 'Choose a source.';
  }
  final disposition = draft.disposition;
  if (disposition == null) return null;
  final when = draft.scheduledAt;
  return switch (disposition) {
    CallDisposition.callbackRequested => _scheduleError(
      when,
      now,
      missing: 'Choose a callback date and time.',
      past: 'Choose a callback time that is still ahead.',
    ),
    CallDisposition.schedule => _scheduleError(
      when,
      now,
      missing: 'Choose a schedule date and time.',
      past: 'Choose a schedule time that is still ahead.',
    ),
    CallDisposition.interviewScheduled => _interviewError(draft, now),
    CallDisposition.notInterested || CallDisposition.notJoined =>
      draft.reason.trim().isEmpty ? 'Add the reason.' : null,
    CallDisposition.salaryIssue =>
      draft.expectedSalary.trim().isEmpty ? 'Add the expected salary.' : null,
    CallDisposition.locationIssue =>
      draft.preferredLocation.trim().isEmpty
          ? 'Add the preferred location.'
          : null,
    _ => null,
  };
}

String? _scheduleError(
  DateTime? when,
  DateTime now, {
  required String missing,
  required String past,
}) {
  if (when == null) return missing;
  if (!when.isAfter(now)) return past;
  return null;
}

String? _interviewError(DispositionDraft draft, DateTime now) {
  final schedule = _scheduleError(
    draft.scheduledAt,
    now,
    missing: 'Choose the interview date and time.',
    past: 'Choose an interview time that is still ahead.',
  );
  if (schedule != null) return schedule;
  if (draft.interviewMode.trim().isEmpty) {
    return 'Choose how the interview will happen.';
  }
  if (draft.interviewPlace.trim().isEmpty) {
    return 'Add a location or meeting link.';
  }
  return null;
}
