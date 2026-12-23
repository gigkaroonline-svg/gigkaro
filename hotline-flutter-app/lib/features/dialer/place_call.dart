import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/mock_repository.dart';
import '../call/call_session.dart';
import 'dialer_lookup.dart';
import 'handoff_controller.dart';
import 'pending_call.dart';
import 'phone_format.dart';

const phoneServiceNote =
    'You can open the phone dialer without an internet connection. Placing the call depends on the phone’s calling service.';

Future<void> placeCandidateCall(
  BuildContext context,
  WidgetRef ref, {
  required String candidateId,
  required String jobId,
  CallSource source = CallSource.queue,
  int? queuePosition,
  String? rawPhone,
  String? candidateName,
  String? jobTitle,
  String? company,
}) async {
  final result = await ref
      .read(handoffProvider.notifier)
      .open(
        candidateId: candidateId,
        jobId: jobId,
        source: source,
        queuePosition: queuePosition,
        rawPhone: rawPhone,
        candidateName: candidateName,
        jobTitle: jobTitle,
        company: company,
      );
  if (!context.mounted) return;
  final message = _message(result);
  if (message == null) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

Future<void> placeManualCall(
  BuildContext context,
  WidgetRef ref,
  String digits,
) async {
  final snapshot = ref.read(mockRepositoryProvider);
  final match = candidateForNumber(snapshot, digits);
  if (match != null) {
    final job = jobForCandidate(snapshot, match.id);
    if (job == null) return;
    await placeCandidateCall(
      context,
      ref,
      candidateId: match.id,
      jobId: job.id,
      source: CallSource.dialer,
    );
    return;
  }
  if (!isCompleteMobile(digits)) return;
  final result = await ref
      .read(handoffProvider.notifier)
      .open(
        candidateId: UnlistedCall.candidateId,
        jobId: UnlistedCall.jobId,
        source: CallSource.dialer,
        rawPhone: digits,
        candidateName: 'Unknown number',
        jobTitle: 'No job on this number',
      );
  if (!context.mounted) return;
  final message = _message(result);
  if (message == null) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

String? _message(HandoffOpen result) {
  return switch (result) {
    HandoffOpen.opened => null,
    HandoffOpen.invalidNumber =>
      'This number cannot be opened in the phone dialer.',
    HandoffOpen.unavailable => 'This device has no phone app.',
    HandoffOpen.failed => 'The phone dialer could not be opened.',
    HandoffOpen.duplicate =>
      'Finish the call update before opening the dialer again.',
  };
}
