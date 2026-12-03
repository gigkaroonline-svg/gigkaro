import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

class IconTile extends StatefulWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.size = 48,
    this.iconSize = 22,
    this.bg = AppColors.blueBg,
    this.fg = AppColors.blueFg,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final Color bg;
  final Color fg;

  @override
  State<IconTile> createState() => _IconTileState();
}

class _IconTileState extends State<IconTile> {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: widget.bg,
        borderRadius: BorderRadius.circular(11),
      ),
      alignment: Alignment.center,
      child: Icon(widget.icon, size: widget.iconSize, color: widget.fg),
    );
  }
}