import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum MetricAccent { primary, success, warning, danger }

class MetricCard extends StatelessWidget {
  const MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    this.footnote,
    this.accent = MetricAccent.primary,
    this.onTap,
    this.selected = false,
    super.key,
  });

  final String label;
  final String value;
  final String? footnote;
  final IconData icon;
  final MetricAccent accent;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = switch (accent) {
      MetricAccent.primary => AppColors.primary,
      MetricAccent.success => AppColors.success,
      MetricAccent.warning => AppColors.warning,
      MetricAccent.danger => AppColors.danger,
    };
    final soft = switch (accent) {
      MetricAccent.primary => AppColors.primarySoft,
      MetricAccent.success => AppColors.successSoft,
      MetricAccent.warning => AppColors.warningSoft,
      MetricAccent.danger => AppColors.dangerSoft,
    };

    return Semantics(
      container: true,
      button: onTap != null,
      label: [label, value, ?footnote].join(', '),
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : AppColors.border,
              width: selected ? 2 : 1,
            ),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: soft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, size: 18, color: color),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.headlineMedium?.copyWith(fontSize: 26),
                    ),
                    if (footnote != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        footnote!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
