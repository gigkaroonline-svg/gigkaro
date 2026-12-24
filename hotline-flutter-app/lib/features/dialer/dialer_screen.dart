import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout/content_frame.dart';
import '../../core/widgets/empty_state.dart';
import '../call/call_session.dart';
import '../call/call_session_controller.dart';
import '../call/disposition_form.dart';
import '../power_dialer/power_dialer.dart';
import 'dialer_workspace.dart';

class DialerScreen extends ConsumerWidget {
  const DialerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(callSessionProvider);
    final logging =
        session.phase == CallPhase.ended ||
        session.phase == CallPhase.dispositionRequired;
    if (logging) {
      return DispositionForm(key: ValueKey(session.callRecordId));
    }
    if (ref.watch(powerDialerProvider).isLive) {
      return const ContentFrame(
        child: EmptyState(
          icon: Icons.phone_in_talk_outlined,
          title: 'Calling session already open',
          message:
              'Finish this session in the phone’s calling app before using the keypad.',
        ),
      );
    }
    return const DialerWorkspace();
  }
}
