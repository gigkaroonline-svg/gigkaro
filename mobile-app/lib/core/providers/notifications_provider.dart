import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/job_notification.dart';
import 'auth_provider.dart';
import 'core_providers.dart';

final jobAlertsProvider =
    FutureProvider.autoDispose<({List<JobNotification> notifications, int unread})>(
  (ref) async {
    final auth = ref.watch(authProvider);
    if (!auth.signedIn) {
      return (notifications: const <JobNotification>[], unread: 0);
    }
    return ref.watch(gigkaroApiProvider).fetchNotifications();
  },
);

final jobAlertsUnreadProvider = Provider.autoDispose<int>((ref) {
  return ref.watch(jobAlertsProvider).maybeWhen(
        data: (value) => value.unread,
        orElse: () => 0,
      );
});
