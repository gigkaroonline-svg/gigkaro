import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';

class SectionHeading extends StatefulWidget {
  const SectionHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    this.description,
  });

  final String eyebrow;
  final String title;
  final String? description;

  @override
  State<SectionHeading> createState() => _SectionHeadingState();
}

class _SectionHeadingState extends State<SectionHeading> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.eyebrow,
          style: textTheme.labelSmall?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          widget.title,
          style: textTheme.headlineSmall?.copyWith(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            height: 1.2,
            letterSpacing: -1,
            color: AppColors.foreground,
          ),
        ),
        if (widget.description != null) ...[
          const SizedBox(height: 10),
          Text(
            widget.description!,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              height: 1.65,
              color: AppColors.mutedForeground,
            ),
          ),
        ],
      ],
    );
  }
}

/// Right-aligned section footer link (e.g. "See all" under a grid).
class SectionSeeAll extends StatelessWidget {
  const SectionSeeAll({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          padding: EdgeInsets.zero,
          minimumSize: const Size(0, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: textTheme.labelMedium?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.arrow_forward_rounded, size: 15),
          ],
        ),
      ),
    );
  }
}