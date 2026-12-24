import '../theme/app_spacing.dart';

abstract final class AppBreakpoints {
  static const tablet = 720.0;
  static const desktop = 1100.0;

  static bool isMobile(double width) => width < tablet;

  static bool isDesktop(double width) => width >= desktop;

  static double pagePadding(double width) => width >= tablet ? 24 : 16;
}

double contentWidth(double maxWidth) {
  if (maxWidth > AppSpacing.contentMaxWidth) return AppSpacing.contentMaxWidth;
  return maxWidth;
}
