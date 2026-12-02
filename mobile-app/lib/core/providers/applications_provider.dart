import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/application.dart';
import 'auth_provider.dart';
import 'core_providers.dart';

final applicationsProvider =
    FutureProvider.autoDispose<List<Application>>((ref) async {
  final auth = ref.watch(authProvider);
  if (!auth.signedIn) return const [];
  final api = ref.watch(gigkaroApiProvider);
  return api.fetchApplications();
});
