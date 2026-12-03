import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/home_data.dart';
import '../../core/providers/job_search_provider.dart';
import '../../core/providers/jobs_provider.dart';
import '../../core/theme/app_colors.dart';
import '../home/widgets/icon_tile.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({
    super.key,
    this.pickMode = false,
    this.selectedId,
  });

  /// When true, tapping a category pops with its id (or '' for All).
  final bool pickMode;
  final String? selectedId;

  void _openCategory(
    BuildContext context,
    WidgetRef ref,
    HomeCategory category,
  ) {
    if (pickMode) {
      context.pop(category.id);
      return;
    }

    ref.read(jobSearchProvider.notifier).set(
          location: '',
          category: category.id,
          radius: '10',
        );
    ref.read(jobsFilterProvider.notifier).update(
          (f) => f.copyWith(
            categoryFilters: [category.id],
            locationText: '',
            clearEmployment: true,
            clearShift: true,
            todayOnly: false,
            immediateOnly: false,
          ),
        );
    ref.read(jobsListPageProvider.notifier).reset();
    context.go('/jobs');
  }

  void _pickAll(BuildContext context) {
    context.pop('');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final current = selectedId?.trim() ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(pickMode ? 'Job categories' : 'Job types'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
        actions: pickMode
            ? [
                TextButton(
                  onPressed: () => _pickAll(context),
                  child: Text(
                    'All',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ]
            : null,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Text(
            pickMode ? 'Select a category' : 'Pick a job type',
            style: textTheme.headlineSmall?.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            pickMode
                ? 'Choose the kind of work you want to search for.'
                : 'We will show matching jobs and clear your old filters.',
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              height: 1.5,
              color: AppColors.bodyMuted,
            ),
          ),
          if (pickMode) ...[
            const SizedBox(height: 16),
            Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: current.isEmpty
                      ? AppColors.primary
                      : AppColors.cardBorder,
                  width: current.isEmpty ? 1.5 : 1,
                ),
              ),
              child: InkWell(
                onTap: () => _pickAll(context),
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'All job categories',
                          style: textTheme.titleSmall?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.foreground,
                          ),
                        ),
                      ),
                      if (current.isEmpty)
                        const Icon(
                          Icons.check_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          ...HomeData.categories.map((category) {
            final selected = pickMode && current == category.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: selected ? AppColors.primary : AppColors.cardBorder,
                    width: selected ? 1.5 : 1,
                  ),
                ),
                child: InkWell(
                  onTap: () => _openCategory(context, ref, category),
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
                    child: Row(
                      children: [
                        IconTile(
                          icon: category.icon,
                          size: 44,
                          iconSize: 20,
                          bg: category.bg,
                          fg: category.fg,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                category.title,
                                style: textTheme.titleSmall?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.foreground,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                category.subtitle,
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: AppColors.bodyMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          selected
                              ? Icons.check_rounded
                              : Icons.chevron_right_rounded,
                          color: selected
                              ? AppColors.primary
                              : AppColors.chevron,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
