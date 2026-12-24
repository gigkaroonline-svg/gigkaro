import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const hotlineOverlay = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
);

/// Keeps the status bar dark-on-light, matching the light splash.
class HotlineStatusBar extends StatelessWidget {
  const HotlineStatusBar({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: hotlineOverlay,
      child: child,
    );
  }
}
