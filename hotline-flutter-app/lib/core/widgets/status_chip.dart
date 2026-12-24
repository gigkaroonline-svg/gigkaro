import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum StatusTone { neutral, info, success, warning, danger }

class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.label,
    this.tone = StatusTone.neutral,
    this.icon,
    super.key,
  });

  final String label;
  final StatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = _toneColors(tone);
    final textStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: colors.foreground,
      fontWeight: FontWeight.w600,
      height: 1.2,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: colors.accent),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle,
            ),
          ),
        ],
      ),
    );
  }
}

class _ToneColors {
  const _ToneColors(this.background, this.foreground, this.accent);

  final Color background;
  final Color foreground;
  final Color accent;
}

_ToneColors _toneColors(StatusTone tone) {
  return switch (tone) {
    StatusTone.neutral => const _ToneColors(
      AppColors.neutralSoft,
      AppColors.neutralText,
      AppColors.neutralText,
    ),
    StatusTone.info => _ToneColors(
      AppColors.primarySoft,
      AppColors.primaryDark,
      AppColors.primary,
    ),
    StatusTone.success => const _ToneColors(
      AppColors.successSoft,
      AppColors.successText,
      AppColors.success,
    ),
    StatusTone.warning => const _ToneColors(
      AppColors.warningSoft,
      AppColors.warningText,
      AppColors.warning,
    ),
    StatusTone.danger => const _ToneColors(
      AppColors.dangerSoft,
      AppColors.dangerText,
      AppColors.danger,
    ),
  };
}

StatusTone toneForPresenceLabel(String label) {
  return switch (label) {
    'On call' => StatusTone.success,
    'Online' => StatusTone.info,
    'Away' => StatusTone.warning,
    _ => StatusTone.neutral,
  };
}
