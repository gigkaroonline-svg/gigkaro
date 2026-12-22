import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/navigation/app_destination.dart';

/// Opens the screen that logs the current call.
void showDispositionSheet(BuildContext context) {
  context.go(AppRoutes.dialer);
}
