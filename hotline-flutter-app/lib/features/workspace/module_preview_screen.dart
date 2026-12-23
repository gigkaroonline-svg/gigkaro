import 'package:flutter/material.dart';

import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_frame.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/metric_card.dart';
import '../home/home_view.dart';

class ModulePreviewScreen extends StatelessWidget {
  const ModulePreviewScreen({
    required this.description,
    required this.icon,
    required this.stats,
    this.child,
    super.key,
  });

  final String description;
  final IconData icon;
  final List<MetricView> stats;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final padding = AppBreakpoints.pagePadding(width);
    final text = Theme.of(context).textTheme;
    return ContentFrame(
      child: ListView(
        primary: true,
        padding: EdgeInsets.fromLTRB(padding, 16, padding, 32),
        children: [
          Text(
            description,
            style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
          if (stats.isNotEmpty) ...[
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 800
                    ? stats.length.clamp(1, 3)
                    : (constraints.maxWidth >= 280 ? 2 : 1);
                const gap = 12.0;
                final cardWidth =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final stat in stats)
                      SizedBox(
                        width: cardWidth,
                        child: MetricCard(
                          label: stat.label,
                          value: stat.value,
                          footnote: stat.footnote,
                          icon: stat.icon,
                          accent: stat.accent,
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
          const SizedBox(height: 20),
          child ??
              EmptyState(
                icon: icon,
                title: 'Ready for the next module',
                message:
                    'This screen is part of the Hotline shell. The working view arrives in a later step. Counts above come from the shared demo workspace.',
              ),
        ],
      ),
    );
  }
}
