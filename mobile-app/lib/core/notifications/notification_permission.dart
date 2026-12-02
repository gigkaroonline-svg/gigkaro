import 'package:permission_handler/permission_handler.dart';

/// Whether the OS currently allows this app to show notifications.
Future<bool> isNotificationPermissionGranted() async {
  final status = await Permission.notification.status;
  return status.isGranted || status.isLimited;
}

/// Requests OS notification permission (in-app / device alerts).
Future<bool> requestNotificationPermission() async {
  final status = await Permission.notification.status;
  if (status.isGranted || status.isLimited) return true;

  final result = await Permission.notification.request();
  if (result.isGranted || result.isLimited) return true;

  if (result.isPermanentlyDenied) {
    await openAppSettings();
  }
  return false;
}

/// Legacy alias used by nearby job alerts.
Future<bool> requestJobAlertPermission() => requestNotificationPermission();
