import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/home_data.dart';
import '../../core/providers/job_search_provider.dart';
import '../../core/providers/jobs_provider.dart';
import '../../core/theme/app_colors.dart';
import 'widgets/icon_tile.dart';
import 'widgets/location_search_card.dart';
import 'widgets/section_heading.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.onFindJobs});

  final VoidCallback? onFindJobs;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _didPrefetchJobs = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefetchJobs());
  }

  void _prefetchJobs() {
    if (_didPrefetchJobs || !mounted) return;
    _didPrefetchJobs = true;
    prefetchJobsPage1(ref);
  }

  VoidCallback _findJobs(BuildContext context) {
    return widget.onFindJobs ?? () => context.go('/jobs');
  }

  void _openCategoriesPage() => context.push('/categories');

  void _openLocationsPage() => context.push('/locations');

  void _searchCategory(HomeCategory category) {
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

  void _searchCity(HomeCity city) {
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
  Widget build(BuildContext context) {
    final onFindJobs = _findJobs(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _HeroCopy(onFindJobs: onFindJobs)),
          const SliverToBoxAdapter(child: _TrustStrip()),
          SliverToBoxAdapter(
            child: _CategoriesSection(
              onExploreAll: _openCategoriesPage,
              onCategoryTap: _searchCategory,
            ),
          ),
          const SliverToBoxAdapter(child: _HowItWorksSection()),
          SliverToBoxAdapter(
            child: _LocationsSection(
              onBrowseAll: _openLocationsPage,
              onLocationTap: _searchCity,
            ),
          ),
          const SliverToBoxAdapter(child: _BenefitsSection()),
          SliverToBoxAdapter(child: _FinalCta(onFindJobs: onFindJobs)),
          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }
}

class _HeroCopy extends StatefulWidget {
  const _HeroCopy({this.onFindJobs});

  final VoidCallback? onFindJobs;

  @override
  State<_HeroCopy> createState() => _HeroCopyState();
}

class _HeroCopyState extends State<_HeroCopy> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final heroSize = width < 360 ? 36.0 : (width < 400 ? 42.0 : 46.0);

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-0.6, -1),
          end: Alignment(1, 1),
          colors: [Color(0xFFFFFFFF), Color(0xFFF5F8FD)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 26, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Find gig jobs\n',
                  style: textTheme.displaySmall?.copyWith(
                    fontSize: heroSize,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    letterSpacing: -2.2,
                    color: AppColors.foreground,
                  ),
                ),
                TextSpan(
                  text: 'Close to home',
                  style: textTheme.displaySmall?.copyWith(
                    fontSize: heroSize,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    letterSpacing: -2.2,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Less travel. More earning. Discover delivery, warehouse and other gig jobs in your neighbourhood.',
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 15,
              height: 1.65,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 22),
          LocationSearchCard(onFindJobs: widget.onFindJobs),
        ],
      ),
    );
  }
}

class _TrustStrip extends StatefulWidget {
  const _TrustStrip();

  @override
  State<_TrustStrip> createState() => _TrustStripState();
}

class _TrustStripState extends State<_TrustStrip> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.hairlineSoft),
          bottom: BorderSide(color: AppColors.hairlineSoft),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Wrap(
        spacing: 10,
        runSpacing: 16,
        children: HomeData.trustItems.map((item) {
          final (icon, label) = item;
          return SizedBox(
            width: (MediaQuery.sizeOf(context).width - 46) / 2,
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.primarySubtle,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: AppColors.trustIcon),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _CategoriesSection extends StatelessWidget {
  const _CategoriesSection({
    this.onExploreAll,
    required this.onCategoryTap,
  });

  final VoidCallback? onExploreAll;
  final ValueChanged<HomeCategory> onCategoryTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 44, 18, 44),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            eyebrow: 'JOB TYPES',
            title: 'What work do you want?',
          ),
          const SizedBox(height: 23),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: HomeData.categories.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, index) {
              final c = HomeData.categories[index];
              return _CategoryCard(
                category: c,
                onTap: () => onCategoryTap(c),
              );
            },
          ),
          if (onExploreAll != null) ...[
            const SizedBox(height: 16),
            SectionSeeAll(label: 'See all', onTap: onExploreAll!),
          ],
        ],
      ),
    );
  }
}

class _CategoryCard extends StatefulWidget {
  const _CategoryCard({required this.category, this.onTap});

  final HomeCategory category;
  final VoidCallback? onTap;

  @override
  State<_CategoryCard> createState() => _CategoryCardState();
}

class _CategoryCardState extends State<_CategoryCard> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconTile(
                    icon: widget.category.icon,
                    size: 42,
                    iconSize: 20,
                    bg: widget.category.bg,
                    fg: widget.category.fg,
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.north_east_rounded,
                    size: 15,
                    color: AppColors.chevron,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                widget.category.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: AppColors.foreground,
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Text(
                  widget.category.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    height: 1.5,
                    color: AppColors.bodyMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HowItWorksSection extends StatefulWidget {
  const _HowItWorksSection();

  @override
  State<_HowItWorksSection> createState() => _HowItWorksSectionState();
}

class _HowItWorksSectionState extends State<_HowItWorksSection> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 44),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            eyebrow: 'LESS FUSS. MORE POSSIBILITIES.',
            title: 'Your next chapter starts in 3 steps.',
          ),
          const SizedBox(height: 23),
          ...HomeData.steps.map((step) {
            return Container(
              margin: const EdgeInsets.only(bottom: 22),
              padding: const EdgeInsets.only(top: 20),
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.cardBorder),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 58,
                    child: IconTile(
                      icon: step.icon,
                      size: 48,
                      iconSize: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 40),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.title,
                                style: textTheme.titleMedium?.copyWith(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                  color: AppColors.foreground,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                step.description,
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 14,
                                  height: 1.65,
                                  color: AppColors.bodyMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Text(
                            step.number,
                            style: textTheme.headlineMedium?.copyWith(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -2,
                              color: AppColors.stepNumber,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _LocationsSection extends StatefulWidget {
  const _LocationsSection({
    this.onBrowseAll,
    required this.onLocationTap,
  });

  final VoidCallback? onBrowseAll;
  final ValueChanged<HomeCity> onLocationTap;

  @override
  State<_LocationsSection> createState() => _LocationsSectionState();
}

class _LocationsSectionState extends State<_LocationsSection> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.locationsBg,
        border: Border(
          top: BorderSide(color: AppColors.locationsBorder),
          bottom: BorderSide(color: AppColors.locationsBorder),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(18, 44, 18, 44),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            eyebrow: 'LOCAL WORK. ACROSS INDIA.',
            title: 'Where do you want to work?',
          ),
          const SizedBox(height: 23),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: HomeData.cities.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 11,
              mainAxisSpacing: 11,
              childAspectRatio: 2.35,
            ),
            itemBuilder: (context, index) {
              final city = HomeData.cities[index];
              return Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                child: InkWell(
                  onTap: () => widget.onLocationTap(city),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: AppColors.primarySubtle,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(
                            Icons.location_city_outlined,
                            size: 16,
                            color: AppColors.iconMuted,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                city.city,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleSmall?.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                  letterSpacing: -0.2,
                                  color: AppColors.foreground,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                city.state,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.labelSmall?.copyWith(
                                  fontSize: 11,
                                  height: 1.2,
                                  color: AppColors.hint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          if (widget.onBrowseAll != null) ...[
            const SizedBox(height: 16),
            SectionSeeAll(
              label: 'See all cities',
              onTap: widget.onBrowseAll!,
            ),
          ],
        ],
      ),
    );
  }
}

class _BenefitsSection extends StatefulWidget {
  const _BenefitsSection();

  @override
  State<_BenefitsSection> createState() => _BenefitsSectionState();
}

class _BenefitsSectionState extends State<_BenefitsSection> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 44, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            eyebrow: 'BUILT AROUND YOUR WORKDAY',
            title: 'A little local makes a big difference.',
          ),
          const SizedBox(height: 23),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: HomeData.benefits.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 20,
              mainAxisSpacing: 27,
              childAspectRatio: 1.35,
            ),
            itemBuilder: (context, index) {
              final b = HomeData.benefits[index];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(b.icon, size: 22, color: AppColors.benefitIcon),
                  const SizedBox(height: 12),
                  Text(
                    b.title,
                    style: textTheme.titleSmall?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.foreground,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    b.copy,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      height: 1.65,
                      color: AppColors.bodyMuted,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _FinalCta extends StatefulWidget {
  const _FinalCta({this.onFindJobs});

  final VoidCallback? onFindJobs;

  @override
  State<_FinalCta> createState() => _FinalCtaState();
}

class _FinalCtaState extends State<_FinalCta> {
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 44, 18, 44),
      child: Column(
        children: [
          const IconTile(
            icon: Icons.location_on_outlined,
            size: 48,
            iconSize: 24,
          ),
          const SizedBox(height: 20),
          Text(
            "There's good work near you.\nLet's find it.",
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              height: 1.25,
              letterSpacing: -0.8,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 24),
          LocationSearchCard(compact: true, onFindJobs: widget.onFindJobs),
          const SizedBox(height: 14),
          Text(
            'No registration required to browse jobs.',
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              fontSize: 12,
              color: AppColors.hint,
            ),
          ),
        ],
      ),
    );
  }
}