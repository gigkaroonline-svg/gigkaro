import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class ActivityRow extends StatelessWidget {
  const ActivityRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String timeLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleSmall),
                    const SizedBox(height: 2),
                    Text(subtitle, style: text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(timeLabel, style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class ActivityDivider extends StatelessWidget {
  const ActivityDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, indent: 52);
  }
}

Color activityColorFor(IconData icon) {
  if (icon == Icons.phone_outlined) return AppColors.primary;
  if (icon == Icons.sticky_note_2_outlined) return AppColors.warning;
  return AppColors.textSecondary;
}
