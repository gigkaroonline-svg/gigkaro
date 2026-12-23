import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'phone_format.dart';

enum DialerLaunch { opened, unavailable, failed }

/// Opens the device phone app. A successful result only means the dialer
/// screen opened. It does not mean a call was placed, connected, or ended.
abstract class PhoneDialer {
  Future<DialerLaunch> open(String telUri);
}

final phoneDialerProvider = Provider<PhoneDialer>((ref) {
  return const PlatformPhoneDialer();
});

const dialerChannel = MethodChannel('com.earlyjobs.ejrecruit/dialer');

class PlatformPhoneDialer implements PhoneDialer {
  const PlatformPhoneDialer();

  @override
  Future<DialerLaunch> open(String telUri) async {
    if (!telUri.startsWith('tel:')) return DialerLaunch.failed;
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _openAndroid(telUri);
    }
    return _openWithUrlLauncher(telUri);
  }

  Future<DialerLaunch> _openAndroid(String telUri) async {
    try {
      final result = await dialerChannel.invokeMethod<String>('dial', {
        'tel': telUri,
      });
      return switch (result) {
        'opened' => DialerLaunch.opened,
        'unavailable' => DialerLaunch.unavailable,
        _ => DialerLaunch.failed,
      };
    } on MissingPluginException {
      return DialerLaunch.unavailable;
    } on PlatformException {
      return DialerLaunch.failed;
    }
  }

  Future<DialerLaunch> _openWithUrlLauncher(String telUri) async {
    final uri = Uri.parse(telUri);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      return opened ? DialerLaunch.opened : DialerLaunch.unavailable;
    } on PlatformException {
      return DialerLaunch.failed;
    }
  }
}

/// `tel:+91XXXXXXXXXX` for a valid Indian mobile, or null.
String? telUriFor(String raw) {
  final local = localMobileDigits(raw);
  if (local.length != 10 || !RegExp(r'^[6-9]').hasMatch(local)) return null;
  return 'tel:+91$local';
}
