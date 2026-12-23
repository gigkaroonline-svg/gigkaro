import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'theme/app_colors.dart';

/// Set for a QA APK with `--dart-define=APP_BUILD_LABEL=QA`. Store builds leave this empty.
const appBuildLabel = String.fromEnvironment('APP_BUILD_LABEL');

class AppVersionLine extends StatefulWidget {
  const AppVersionLine({super.key});

  @override
  State<AppVersionLine> createState() => _AppVersionLineState();
}

class _AppVersionLineState extends State<AppVersionLine> {
  String? _label;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (!mounted) return;
      final name = info.version.trim();
      final build = info.buildNumber.trim();
      if (name.isEmpty) return;
      setState(() {
        final version = build.isEmpty ? 'Version $name' : 'Version $name ($build)';
        _label = appBuildLabel.isEmpty ? version : '$version · $appBuildLabel';
      });
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final label = _label;
    if (label == null) return const SizedBox.shrink();
    return Text(
      label,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: AppColors.textMuted,
      ),
    );
  }
}
