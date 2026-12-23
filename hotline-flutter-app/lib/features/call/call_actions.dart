import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/app_confirm_dialog.dart';
import '../../data/models/models.dart';
import '../dialer/pending_call.dart';
import '../dialer/place_call.dart';
import 'call_session_controller.dart';
import 'disposition_sheet.dart';

void startSimulatedCall(
  BuildContext context,
  WidgetRef ref, {
  required String candidateId,
  required String jobId,
  CallSource source = CallSource.candidate,
  String? rawPhone,
  String? candidateName,
  String? jobTitle,
  String? company,
}) {
  placeCandidateCall(
    context,
    ref,
    candidateId: candidateId,
    jobId: jobId,
    source: source,
    rawPhone: rawPhone,
    candidateName: candidateName,
    jobTitle: jobTitle,
    company: company,
  );
}

Future<void> cancelSimulatedCall(BuildContext context, WidgetRef ref) async {
  final confirmed = await showAppConfirmDialog(
    context,
    title: 'Cancel this call?',
    message: 'The dial stops here. You can log it as cancelled.',
    confirmLabel: 'Cancel call',
    cancelLabel: 'Keep calling',
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;
  final cancelled = ref.read(callSessionProvider.notifier).cancel();
  if (cancelled && context.mounted) showDispositionSheet(context);
}

void endConnectedCall(BuildContext context, WidgetRef ref) {
  final ended = ref.read(callSessionProvider.notifier).endConnected();
  if (ended && context.mounted) showDispositionSheet(context);
}

void applyDemoLine(BuildContext context, WidgetRef ref, CallOutcome outcome) {
  final applied = ref.read(callSessionProvider.notifier).applyDemoLine(outcome);
  if (!applied || !context.mounted || outcome == CallOutcome.connected) return;
  showDispositionSheet(context);
}
