import 'package:flutter/material.dart';

/// GigKaro Recruit palette. Status text uses darker companions so small
/// labels stay readable on tinted backgrounds.
abstract final class AppColors {
  static const _brandPrimary = Color(0xFF005BD7);
  static const _brandPrimaryDark = Color(0xFF004DB8);
  static const _brandPrimarySoft = Color(0xFFEAF2FF);

  static const _alternatePrimary = Color(0xFF005BD7);
  static const _alternatePrimaryDark = Color(0xFF004DB8);
  static const _alternatePrimarySoft = Color(0xFFEAF2FF);

  /// Kept so existing session restore can still toggle the palette flag.
  static bool alternate = false;

  static Color get primary => alternate ? _alternatePrimary : _brandPrimary;
  static Color get primaryDark =>
      alternate ? _alternatePrimaryDark : _brandPrimaryDark;
  static Color get primarySoft =>
      alternate ? _alternatePrimarySoft : _brandPrimarySoft;

  static const background = Color(0xFFF6F8FC);
  static const surface = Color(0xFFFFFFFF);

  static const text = Color(0xFF172B4D);
  static const textSecondary = Color(0xFF5C6B82);
  static const textMuted = Color(0xFF7A8799);

  static const border = Color(0xFFE3E8F0);
  static const shadow = Color(0x14172B4D);

  static const success = Color(0xFF16A34A);
  static const successSoft = Color(0xFFECFDF3);
  static const successText = Color(0xFF166534);

  static const warning = Color(0xFFD97706);
  static const warningSoft = Color(0xFFFFF7ED);
  static const warningText = Color(0xFF9A3412);

  static const danger = Color(0xFFDC2626);
  static const dangerSoft = Color(0xFFFEF2F2);
  static const dangerText = Color(0xFF991B1B);

  static const neutralSoft = Color(0xFFF1F4F9);
  static const neutralText = Color(0xFF44546F);
}
