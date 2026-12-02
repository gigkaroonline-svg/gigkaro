import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/home_data.dart';
import '../../core/providers/job_search_provider.dart';
import '../../core/providers/jobs_provider.dart';
import '../../core/theme/app_colors.dart';

class LocationsScreen extends ConsumerWidget {
  const LocationsScreen({super.key});

  void _openCity(BuildContext context, WidgetRef ref, HomeCity city) {
    ref.read(jobSearchProvider.notifier).set(
          location: city.city,
          category: '',
          radius: '10',
        );
    ref.read(jobsFilterProvider.notifier).update(
          (f) => f.copyWith(
            categoryFilters: const [],
            locationText: city.city,
            clearEmployment: true,
            clearShift: true,
            todayOnly: false,
            immediateOnly: false,
          ),
        );
    ref.read(jobsListPageProvider.notifier).reset();
    context.go('/jobs');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Cities'),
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
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Text(
            'Where do you want to work?',
            style: textTheme.headlineSmall?.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose a city. Old filters will be cleared.',
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              height: 1.5,
              color: AppColors.bodyMuted,
            ),
          ),
          const SizedBox(height: 20),
          ...HomeData.cities.map((city) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                child: InkWell(
                  onTap: () => _openCity(context, ref, city),
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.primarySubtle,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.location_city_outlined,
                            size: 20,
                            color: AppColors.iconMuted,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                city.city,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleSmall?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.foreground,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                city.state,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: AppColors.bodyMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.chevron,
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