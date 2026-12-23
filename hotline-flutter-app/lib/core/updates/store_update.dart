import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';

const _androidPackage = 'com.earlyjobs.ejrecruit';
const _iosBundle = 'com.earlyjobs.ejrecruit';

var _dialogVisible = false;

/// Shows the same update prompt on Android and iPhone when the store has a newer build.
///
/// Android installs through Play when Play allows it, and otherwise opens the Play listing.
/// iPhone opens the App Store page. Apple does not let the app install the update itself.
Future<void> offerStoreUpdate(BuildContext context) async {
  if (_dialogVisible) return;
  final update = await _findStoreUpdate();
  if (update == null || !context.mounted) return;
  _dialogVisible = true;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Update GigKaro Recruit'),
        content: const Text(
          'A new version is on the store. Update to keep calling and work time in step.',
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: update.open,
            child: const Text('Update'),
          ),
        ],
      );
    },
  );
  _dialogVisible = false;
}

class _StoreUpdate {
  const _StoreUpdate(this.open);

  final Future<void> Function() open;
}

Future<_StoreUpdate?> _findStoreUpdate() async {
  if (!Platform.isAndroid && !Platform.isIOS) return null;
  if (Platform.environment.containsKey('FLUTTER_TEST')) return null;
  try {
    if (Platform.isAndroid) return await _playUpdate();
    return await _appStoreUpdate();
  } catch (_) {
    return null;
  }
}

Future<_StoreUpdate?> _playUpdate() async {
  final info = await InAppUpdate.checkForUpdate();
  if (info.installStatus == InstallStatus.downloaded) {
    await InAppUpdate.completeFlexibleUpdate();
    return null;
  }
  if (info.updateAvailability != UpdateAvailability.updateAvailable) return null;
  return _StoreUpdate(() async {
    if (info.immediateUpdateAllowed) {
      final result = await InAppUpdate.performImmediateUpdate();
      if (result == AppUpdateResult.success) return;
    } else if (info.flexibleUpdateAllowed) {
      final result = await InAppUpdate.startFlexibleUpdate();
      if (result == AppUpdateResult.success) {
        await InAppUpdate.completeFlexibleUpdate();
        return;
      }
    }
    await _open(
      Uri.parse('https://play.google.com/store/apps/details?id=$_androidPackage'),
    );
  });
}

Future<_StoreUpdate?> _appStoreUpdate() async {
  final response = await http
      .get(Uri.parse('https://itunes.apple.com/lookup?bundleId=$_iosBundle'))
      .timeout(const Duration(seconds: 8));
  if (response.statusCode < 200 || response.statusCode >= 300) return null;
  final decoded = jsonDecode(response.body);
  if (decoded is! Map) return null;
  final results = decoded['results'];
  if (results is! List || results.isEmpty || results.first is! Map) return null;
  final listing = Map<String, Object?>.from(results.first as Map);
  final storeVersion = listing['version']?.toString();
  final page = listing['trackViewUrl']?.toString();
  if (storeVersion == null || page == null) return null;
  final installed = await PackageInfo.fromPlatform();
  if (!_isNewer(storeVersion, installed.version)) return null;
  final uri = Uri.tryParse(page);
  if (uri == null) return null;
  return _StoreUpdate(() => _open(uri));
}

bool _isNewer(String store, String installed) {
  final left = _parts(store);
  final right = _parts(installed);
  final length = left.length > right.length ? left.length : right.length;
  for (var index = 0; index < length; index++) {
    final storePart = index < left.length ? left[index] : 0;
    final installedPart = index < right.length ? right[index] : 0;
    if (storePart != installedPart) return storePart > installedPart;
  }
  return false;
}

List<int> _parts(String version) {
  return [
    for (final part in version.split('.')) int.tryParse(part) ?? 0,
  ];
}

Future<void> _open(Uri uri) {
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
