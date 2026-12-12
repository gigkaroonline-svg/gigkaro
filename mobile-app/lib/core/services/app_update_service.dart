import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants.dart';
import '../theme/app_colors.dart';

/// Soft Play Store update prompt — once per app session.
///
/// Uses Google Play In-App Updates when the install came from Play;
/// falls back to opening the store listing. Never blocks the app.
abstract final class AppUpdateService {
  AppUpdateService._();

  static bool _promptedThisSession = false;

  /// Call after the first real screen is visible (e.g. MainShell).
  static Future<void> checkAndPrompt(BuildContext context) async {
    if (_promptedThisSession) return;
    if (kIsWeb) return;
    if (!Platform.isAndroid) return;

    _promptedThisSession = true;

    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability != UpdateAvailability.updateAvailable) {
        return;
      }
      if (!context.mounted) return;

      final shouldUpdate = await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => const _UpdateAvailableDialog(),
      );

      if (shouldUpdate != true || !context.mounted) return;
      await _startUpdate();
    } catch (_) {
      // In-app update API is unavailable for debug / sideloaded installs.
      // Stay silent — do not interrupt cold start.
    }
  }

  static Future<void> _startUpdate() async {
    try {
      final result = await InAppUpdate.performImmediateUpdate();
      if (result == AppUpdateResult.success) return;
    } catch (_) {
      // Fall through to Play Store listing.
    }
    await openPlayStoreListing();
  }

  static Future<void> openPlayStoreListing() async {
    final uri = Uri.parse(AppConstants.playStoreListingUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _UpdateAvailableDialog extends StatelessWidget {
  const _UpdateAvailableDialog();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Update available',
        style: textTheme.titleLarge?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.foreground,
        ),
      ),
      content: Text(
        'A newer version of ${AppConstants.appName} is on the Play Store. '
        'Update now for the latest fixes and improvements, or continue and do it later.',
        style: textTheme.bodyMedium?.copyWith(
          fontSize: 14,
          height: 1.45,
          color: AppColors.mutedForeground,
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            'Later',
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.mutedForeground,
            ),
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          child: const Text('Update'),
        ),
      ],
    );
  }
}
