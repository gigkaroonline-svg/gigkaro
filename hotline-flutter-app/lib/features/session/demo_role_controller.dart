import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mock/mock_repository.dart';
import '../../data/models/recruiter.dart';
import '../auth/portal_auth.dart';

final demoRoleProvider = NotifierProvider<DemoRoleController, RecruiterRole>(
  DemoRoleController.new,
);

class DemoRoleController extends Notifier<RecruiterRole> {
  @override
  RecruiterRole build() {
    final account = ref.watch(portalAccountProvider);
    if (account != null) return account.hotlineRole;
    return RecruiterRole.recruiter;
  }

  void setRole(RecruiterRole role) {
    if (ref.read(portalAccountProvider) != null) return;
    state = role;
  }
}

final currentRecruiterProvider = Provider<Recruiter>((ref) {
  final account = ref.watch(portalAccountProvider);
  if (account != null) return account.toRecruiter();
  final role = ref.watch(demoRoleProvider);
  final snapshot = ref.watch(mockRepositoryProvider);
  return snapshot.personaFor(role);
});

final sidebarCollapsedProvider = NotifierProvider<SidebarController, bool>(
  SidebarController.new,
);

class SidebarController extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}
