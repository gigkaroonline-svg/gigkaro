import 'package:material_ui/material_ui.dart';

import '../constants.dart';
import '../theme/app_colors.dart';

/// Brand logo — wordmark + tagline asset (replaces the old text wordmark).
class GigKaroLogo extends StatelessWidget {
  const GigKaroLogo({
    super.key,
    this.fontSize = 31,
    this.fontWeight = FontWeight.w700,
    this.showMark = false,
    this.color = AppColors.primary,
  });

  /// Call-site sizing hook; maps to image height (text-era API kept).
  final double fontSize;
  final FontWeight fontWeight;

  /// Kept for call-site compatibility; mark is baked into the logo asset.
  final bool showMark;
  final Color color;

  static const String _asset = 'assets/brand/gigkaro_logo.png';

  /// Cropped transparent wordmark is ~447×127 (~3.5∶1).
  double get _height => fontSize * 1.2;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      _asset,
      height: _height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      gaplessPlayback: true,
      semanticLabel: AppConstants.appName,
    );

    // Primary blue asset is already brand-colored; only recolor when asked.
    if (color == AppColors.primary) {
      return image;
    }

    return ColorFiltered(
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      child: image,
    );
  }
}
