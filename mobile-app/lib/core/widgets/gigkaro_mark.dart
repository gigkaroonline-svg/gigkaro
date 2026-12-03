import 'package:material_ui/material_ui.dart';

import '../constants.dart';

/// Official GigKaro app mark — white G on primary blue.
class GigKaroMark extends StatelessWidget {
  const GigKaroMark({
    super.key,
    this.size = 40,
    this.radius,
  });

  final double size;
  final double? radius;

  static const String _asset = 'assets/brand/gigkaro_mark.png';

  @override
  Widget build(BuildContext context) {
    final r = radius ?? size * 0.22;
    return ClipRRect(
      borderRadius: BorderRadius.circular(r),
      child: Image.asset(
        _asset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
        semanticLabel: AppConstants.appName,
      ),
    );
  }
}
