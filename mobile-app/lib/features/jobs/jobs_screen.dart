import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/gigkaro_api.dart';
import '../../core/home_data.dart';
import '../../core/models/job.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/job_search_provider.dart';
import '../../core/providers/jobs_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_error.dart';
import '../../core/widgets/company_logo.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/network_error_view.dart';
import '../../core/widgets/skeleton.dart';

class JobsScreen extends ConsumerStatefulWidget {
  const JobsScreen({super.key, this.onBrowseJobs, this.onBack});

  final VoidCallback? onBrowseJobs;
  final VoidCallback? onBack;

  @override
  ConsumerState<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends ConsumerState<JobsScreen> {
  static const _scrollPhysics = AlwaysScrollableScrollPhysics(
    parent: ClampingScrollPhysics(),
  );
  /// Brief list skeleton on retry — do not wait on long reachability sweeps.
  static const _retrySkeletonHold = Duration(milliseconds: 900);
  static const _locationDebounce = Duration(milliseconds: 400);

  late final TextEditingController _locationController;
  final ScrollController _scrollController = ScrollController();
  Timer? _locationDebounceTimer;
  bool _jobsListRetrying = false;
  /// After Try again, don't keep full card skeletons for a long Dio hang.
  bool _shortRetrySkeletonOnly = false;
  /// Filter sheet Apply — show list skeleton until the catalog settles.
  bool _filterApplying = false;

  @override
  void initState() {
    super.initState();
    // Prefer home search location; otherwise show preference-based Jobs filter.
    final searchLoc = ref.read(jobSearchProvider).location.trim();
    final filterLoc = ref.read(jobsFilterProvider).locationText.trim();
    final initialLoc = searchLoc.isNotEmpty ? searchLoc : filterLoc;
    _locationController = TextEditingController(text: initialLoc);
    if (searchLoc.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final current = ref.read(jobsFilterProvider).locationText.trim();
        if (current == searchLoc) return;
        ref.read(jobsFilterProvider.notifier).update(
              (f) => f.copyWith(locationText: searchLoc),
            );
      });
    }
  }

  void _scrollJobsToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.jumpTo(0);
  }

  void _goToPage(int zeroBasedPage, int totalPages) {
    final auth = ref.read(authProvider);
    if (auth.ready && !auth.apiReachable) {
      showAppSnackBar(
        context,
        'You’re offline. Check your internet connection and try again.',
      );
      return;
    }
    final jobsAsync = ref.read(jobsProvider);
    if (jobsAsync.isLoading || jobsAsync.isRefreshing) return;

    final last = totalPages <= 1 ? 0 : totalPages - 1;
    final next = zeroBasedPage.clamp(0, last) + 1; // API is 1-based
    final current = ref.read(jobsListPageProvider);
    if (current == next) return;

    _scrollJobsToTop();
    ref.read(jobsListPageProvider.notifier).setPage(next);
  }

  @override
  void dispose() {
    _locationDebounceTimer?.cancel();
    _locationController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onLocationTextChanged(String value) {
    setState(() {});
    _locationDebounceTimer?.cancel();
    // Only auto-apply a complete 6-digit pincode; free-text waits for submit.
    final trimmed = value.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(trimmed)) return;
    _locationDebounceTimer = Timer(_locationDebounce, () {
      if (!mounted) return;
      _applyLocationToFilter(trimmed);
    });
  }

  String _jobRouteKey(Job job) => job.slug.isNotEmpty ? job.slug : job.id;

  String _jobsErrorMessage(Object error) {
    if (error is ApiException) {
      if (error.isNetwork &&
          error.message.toLowerCase().contains('no internet')) {
        return 'You’re offline. Check your connection and try again.';
      }
      return error.message;
    }
    return 'Couldn’t load jobs. Pull to refresh or try again.';
  }

  bool _isNetworkFailure(Object? error) =>
      error is ApiException && error.isNetwork;

  bool _hasActiveFilters(JobsFilter filter) =>
      filter.hasCategoryFilter ||
      filter.employmentFilter != null ||
      filter.shiftFilter != null ||
      filter.todayOnly;

  Future<void> _onRefresh() async {
    if (_jobsListRetrying) return;
    setState(() {
      _jobsListRetrying = true;
      _shortRetrySkeletonOnly = true;
    });

    // One real jobs request — skip multi-URL "checking connection" sweeps.
    ref.read(authProvider.notifier).markApiReachable();
    forceJobsNetworkAttemptOnce();
    bypassJobsCacheOnce();
    ref.read(jobsListPageProvider.notifier).reset();
    ref.invalidate(jobsCatalogProvider);

    // Skeleton only briefly; provider settles in the background.
    await Future<void>.delayed(_retrySkeletonHold);
    if (mounted) setState(() => _jobsListRetrying = false);
  }

  Widget _offlineJobsView() {
    return NetworkErrorView(
      embedded: true,
      showLogo: false,
      showLocalRetryProgress: false,
      title: 'You’re offline',
      message:
          'Check your internet connection, then tap Try again.',
      onRetry: _onRefresh,
    );
  }

  void _applyLocationToFilter(String value) {
    _locationDebounceTimer?.cancel();
    final raw = value.trim();
    final pin = RegExp(r'\b(\d{6})\b').firstMatch(raw)?.group(1);
    final trimmed = pin ?? raw;
    _locationController.text = trimmed;
    ref.read(jobsListPageProvider.notifier).reset();

    final search = ref.read(jobSearchProvider);
    final filter = ref.read(jobsFilterProvider);
    if (search.location.trim() == trimmed &&
        filter.locationText.trim() == trimmed) {
      setState(() {});
      return;
    }

    // Location search replaces the place filter; keep active category chips
    // unless the user clears them in Filters.
    ref.read(jobSearchProvider.notifier).set(location: trimmed);
    ref.read(jobsFilterProvider.notifier).update(
          (f) => f.copyWith(locationText: trimmed),
        );
  }

  void _openSortSheet(JobsFilter filter) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final textTheme = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.sheetHandle,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    'Sort by',
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: AppColors.foreground,
                    ),
                  ),
                ),
                _SortTile(
                  label: 'Relevance',
                  selected: filter.sort == JobSort.relevance,
                  onTap: () {
                    Navigator.pop(ctx);
                    ref.read(jobsFilterProvider.notifier).update(
                          (f) => f.copyWith(sort: JobSort.relevance),
                        );
                  },
                ),
                _SortTile(
                  label: 'Pay: high → low',
                  selected: filter.sort == JobSort.payHighLow,
                  onTap: () {
                    Navigator.pop(ctx);
                    ref.read(jobsFilterProvider.notifier).update(
                          (f) => f.copyWith(sort: JobSort.payHighLow),
                        );
                  },
                ),
                _SortTile(
                  label: 'Distance',
                  selected: filter.sort == JobSort.distance,
                  onTap: () {
                    Navigator.pop(ctx);
                    ref.read(jobsFilterProvider.notifier).update(
                          (f) => f.copyWith(sort: JobSort.distance),
                        );
                  },
                ),
                _SortTile(
                  label: 'Newest',
                  selected: filter.sort == JobSort.newest,
                  onTap: () {
                    Navigator.pop(ctx);
                    ref.read(jobsFilterProvider.notifier).update(
                          (f) => f.copyWith(sort: JobSort.newest),
                        );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openFilterSheet(JobsFilter filter) {
    final draftCategories = <String>{
      for (final id in filter.categoryFilters)
        if (id.trim().isNotEmpty && id != 'All') id,
    };
    var draftEmployment = filter.employmentFilter;
    var draftShift = filter.shiftFilter;
    var draftToday = filter.todayOnly;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final textTheme = Theme.of(ctx).textTheme;
        final bottomInset = MediaQuery.viewInsetsOf(ctx).bottom;
        return SafeArea(
          child: StatefulBuilder(
            builder: (context, setModalState) {
              Widget chip({
                required String label,
                required bool selected,
                required VoidCallback onTap,
              }) {
                return Material(
                  color: selected ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : AppColors.cardBorder,
                        ),
                      ),
                      child: Text(
                        label,
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }

              return Padding(
                padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + bottomInset),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(ctx).height * 0.86,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.sheetHandle,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Filters',
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: AppColors.foreground,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Categories',
                                style: textTheme.labelMedium?.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.mutedForeground,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  chip(
                                    label: 'All',
                                    selected: draftCategories.isEmpty,
                                    onTap: () => setModalState(
                                      () => draftCategories.clear(),
                                    ),
                                  ),
                                  for (final c in HomeData.categories)
                                    chip(
                                      label: categoryFilterChipLabel(c.id),
                                      selected: draftCategories.contains(c.id),
                                      onTap: () => setModalState(() {
                                        if (draftCategories.contains(c.id)) {
                                          draftCategories.remove(c.id);
                                        } else {
                                          draftCategories.add(c.id);
                                        }
                                      }),
                                    ),
                                ],
                              ),
                              if (draftCategories.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  '${draftCategories.length} selected',
                                  style: textTheme.labelSmall?.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 18),
                              Text(
                                'Job type',
                                style: textTheme.labelMedium?.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.mutedForeground,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final e in const [
                                    'Full-time',
                                    'Part-time',
                                  ])
                                    chip(
                                      label: e,
                                      selected: draftEmployment == e,
                                      onTap: () => setModalState(() {
                                        draftEmployment =
                                            draftEmployment == e ? null : e;
                                      }),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Text(
                                'Shift',
                                style: textTheme.labelMedium?.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.mutedForeground,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final s in const [
                                    'Day',
                                    'Morning',
                                    'Evening',
                                    'Night',
                                  ])
                                    chip(
                                      label: s,
                                      selected: draftShift == s,
                                      onTap: () => setModalState(() {
                                        draftShift =
                                            draftShift == s ? null : s;
                                      }),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Text(
                                'Freshness',
                                style: textTheme.labelMedium?.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.mutedForeground,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                child: InkWell(
                                  onTap: () => setModalState(
                                    () => draftToday = !draftToday,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      12,
                                      10,
                                      12,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      color: draftToday
                                          ? const Color(0xFFE8F1FF)
                                          : Colors.white,
                                      border: Border.all(
                                        color: draftToday
                                            ? AppColors.primary
                                            : AppColors.primary
                                                .withValues(alpha: 0.35),
                                        width: draftToday ? 1.5 : 1.2,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: draftToday
                                                ? AppColors.primary
                                                : AppColors.primaryLight,
                                            borderRadius:
                                                BorderRadius.circular(11),
                                          ),
                                          child: Icon(
                                            Icons.today_outlined,
                                            size: 20,
                                            color: draftToday
                                                ? Colors.white
                                                : AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Posted today',
                                                style: textTheme.titleSmall
                                                    ?.copyWith(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppColors.foreground,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Only jobs that went live today',
                                                style: textTheme.bodySmall
                                                    ?.copyWith(
                                                  fontSize: 12,
                                                  height: 1.35,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Switch.adaptive(
                                          value: draftToday,
                                          onChanged: (v) => setModalState(
                                            () => draftToday = v,
                                          ),
                                          activeThumbColor: AppColors.primary,
                                          activeTrackColor: AppColors.primary
                                              .withValues(alpha: 0.4),
                                          inactiveThumbColor: Colors.white,
                                          inactiveTrackColor:
                                              const Color(0xFFB7D0F5),
                                          trackOutlineColor:
                                              WidgetStatePropertyAll(
                                            draftToday
                                                ? Colors.transparent
                                                : AppColors.primary
                                                    .withValues(alpha: 0.25),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                ref
                                    .read(jobsListPageProvider.notifier)
                                    .reset();
                                ref.read(jobSearchProvider.notifier).set(
                                      category: '',
                                    );
                                ref
                                    .read(jobsFilterProvider.notifier)
                                    .update(
                                      (f) => f.copyWith(
                                        categoryFilters: const [],
                                        todayOnly: false,
                                        immediateOnly: false,
                                        clearEmployment: true,
                                        clearShift: true,
                                      ),
                                    );
                              },
                              child: const Text('Show all'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                setState(() => _filterApplying = true);
                                _scrollJobsToTop();
                                ref
                                    .read(jobsListPageProvider.notifier)
                                    .reset();
                                final selected = draftCategories.toList()
                                  ..sort();
                                // Keep location; sync search category for a
                                // single pick, otherwise clear stale search.
                                ref.read(jobSearchProvider.notifier).set(
                                      category: selected.length == 1
                                          ? selected.first
                                          : '',
                                    );
                                ref
                                    .read(jobsFilterProvider.notifier)
                                    .update(
                                      (f) => f.copyWith(
                                        categoryFilters: selected,
                                        employmentFilter: draftEmployment,
                                        shiftFilter: draftShift,
                                        todayOnly: draftToday,
                                        immediateOnly: false,
                                        clearEmployment:
                                            draftEmployment == null,
                                        clearShift: draftShift == null,
                                      ),
                                    );
                                // Instant cache hits never re-emit loading —
                                // clear the flag on the next frame if settled.
                                WidgetsBinding.instance
                                    .addPostFrameCallback((_) {
                                  if (!mounted || !_filterApplying) return;
                                  final catalog =
                                      ref.read(jobsCatalogProvider);
                                  if (!catalog.isLoading) {
                                    setState(() => _filterApplying = false);
                                  }
                                });
                              },
                              child: const Text('Apply filters'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  String _sortLabel(JobSort sort) => switch (sort) {
        JobSort.relevance => 'Relevance',
        JobSort.payHighLow => 'Pay: high → low',
        JobSort.distance => 'Distance',
        JobSort.newest => 'Newest',
      };

  Widget _header(
    BuildContext context,
    JobsFilter filter, {
    required int jobsCount,
    String? inlineError,
    VoidCallback? onRetry,
    String? pageLabel,
    String? statusLabel,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 18, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Back',
                onPressed: widget.onBack ?? () => context.go('/home'),
                icon: const Icon(Icons.arrow_back_rounded, size: 22),
                color: AppColors.foreground,
              ),
              Expanded(
                child: Text(
                  'Jobs near you',
                  style: textTheme.headlineSmall?.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.7,
                    color: AppColors.foreground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.fieldBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _locationController,
                      style: textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.foreground,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Pincode or area',
                        hintStyle: textTheme.bodyMedium?.copyWith(
                          fontSize: 15,
                          color: AppColors.fieldHint,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                      ),
                      textInputAction: TextInputAction.search,
                      onChanged: _onLocationTextChanged,
                      onSubmitted: _applyLocationToFilter,
                    ),
                  ),
                  if (_locationController.text.isNotEmpty)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _applyLocationToFilter(''),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (inlineError != null) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: InlineErrorBanner(
                message: inlineError,
                onRetry: onRetry,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Row(
              children: [
                Expanded(
                  child: _ActionPill(
                    icon: Icons.tune_rounded,
                    label: _hasActiveFilters(filter) ? 'Filters on' : 'Filter',
                    highlighted: _hasActiveFilters(filter),
                    onTap: () {
                      try {
                        _openFilterSheet(filter);
                      } catch (e) {
                        showAppError(
                          context,
                          e,
                          message: 'Couldn’t open filters.',
                        );
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionPill(
                    icon: Icons.keyboard_arrow_down_rounded,
                    label: 'Sort by: ${_sortLabel(filter.sort)}',
                    trailing: true,
                    onTap: () {
                      try {
                        _openSortSheet(filter);
                      } catch (e) {
                        showAppError(
                          context,
                          e,
                          message: 'Couldn’t open sort options.',
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(
              statusLabel ??
                  (jobsCount == 0
                      ? 'No openings for this filter'
                      : (pageLabel != null && pageLabel.isNotEmpty)
                          ? pageLabel
                          : '$jobsCount openings in your neighbourhood'),
              style: textTheme.bodySmall?.copyWith(
                fontSize: 14,
                color: AppColors.mutedForeground,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(jobsFilterProvider);
    final jobsAsync = ref.watch(jobsProvider);
    final auth = ref.watch(authProvider);
    final knownOffline = auth.ready && !auth.apiReachable;

    ref.listen(jobSearchProvider, (prev, next) {
      final loc = next.location.trim();
      if (_locationController.text.trim() != loc) {
        _locationController.text = loc;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final filter = ref.read(jobsFilterProvider);
        final category = preferredCategoryLabel(next.category);
        final needsLocation = filter.locationText.trim() != loc;
        // Sync category from home/search only when search carries one.
        // Empty search category means "leave filter as-is" unless we just
        // cleared it via Filters → All (filter already updated).
        final searchCategories = categoryFiltersFromRaw(category);
        final needsCategory = searchCategories.isNotEmpty &&
            !(filter.categoryFilters.length == 1 &&
                filter.categoryFilters.first == searchCategories.first);
        if (!needsLocation && !needsCategory) return;
        ref.read(jobsFilterProvider.notifier).update(
              (f) => f.copyWith(
                locationText: loc,
                categoryFilters:
                    needsCategory ? searchCategories : f.categoryFilters,
              ),
            );
      });
    });

    // Preferred Location pincode changes should replace the Jobs search bar.
    ref.listen<String>(
      authProvider.select((s) => s.preferences.pincode.trim()),
      (prev, next) {
        if (next.isEmpty || prev == next) return;
        if (_locationController.text.trim() != next) {
          _locationController.text = next;
        }
        final search = ref.read(jobSearchProvider).location.trim();
        if (search != next) {
          ref.read(jobSearchProvider.notifier).set(location: next);
        }
        final filter = ref.read(jobsFilterProvider).locationText.trim();
        if (filter != next) {
          ref.read(jobsFilterProvider.notifier).update(
                (f) => f.copyWith(locationText: next),
              );
        }
      },
    );

    ref.listen(jobsQueryProvider, (prev, next) {
      if (prev == next) return;
      ref.read(jobsListPageProvider.notifier).reset();
    });

    // Shell banner / other tabs may restore connectivity — refetch jobs then.
    ref.listen<bool>(
      authProvider.select((s) => s.apiReachable),
      (prev, next) {
        if (prev == false && next == true) {
          bypassJobsCacheOnce();
          ref.invalidate(jobsCatalogProvider);
        }
      },
    );

    ref.listen(jobsProvider, (prev, next) {
      if (!_shortRetrySkeletonOnly) return;
      if (next.hasValue || next.hasError) {
        setState(() => _shortRetrySkeletonOnly = false);
      }
    });

    ref.listen(jobsCatalogProvider, (prev, next) {
      if (!_filterApplying) return;
      if (!next.isLoading && (next.hasValue || next.hasError)) {
        setState(() => _filterApplying = false);
      }
    });

    final inlineError =
        jobsAsync.hasError && !_isNetworkFailure(jobsAsync.error)
            ? _jobsErrorMessage(jobsAsync.error!)
            : null;

    final pagingBusy = jobsAsync.isLoading || jobsAsync.isRefreshing;
    // Retry: brief card skeletons only. Normal first loads still use provider loading.
    // Filter Apply forces skeleton even while jobsProvider keeps prior AsyncData.
    final showListSkeleton = _jobsListRetrying ||
        _filterApplying ||
        (pagingBusy && !_shortRetrySkeletonOnly && !knownOffline);
    final showOffline = !showListSkeleton &&
        !jobsAsync.hasValue &&
        !pagingBusy &&
        knownOffline;
    final showGenericError = !showListSkeleton &&
        !jobsAsync.hasValue &&
        !pagingBusy &&
        jobsAsync.hasError &&
        !knownOffline;
    final showQuietLoading = !showListSkeleton &&
        !showOffline &&
        !showGenericError &&
        !jobsAsync.hasValue &&
        pagingBusy;

    List<Widget> jobBodySlivers(JobsPageResult pageResult) {
      final jobs = pageResult.jobs;
      if (jobs.isEmpty) {
        return [
          ContainedSliverFillRemaining(
            child: EmptyStateView(
              icon: Icons.work_outline_rounded,
              title: 'No jobs match',
              message:
                  'Try Show all in filters, another pincode, or pull to refresh.',
              actionLabel: 'Show all jobs',
              onAction: () {
                ref.read(jobsListPageProvider.notifier).reset();
                _locationController.clear();
                ref.read(jobSearchProvider.notifier).set(
                      location: '',
                      category: '',
                    );
                ref.read(jobsFilterProvider.notifier).update(
                      (f) => f.copyWith(
                        categoryFilters: const [],
                        locationText: '',
                        clearEmployment: true,
                        clearShift: true,
                        todayOnly: false,
                        immediateOnly: false,
                      ),
                    );
              },
            ),
          ),
        ];
      }

      final totalPages = pageResult.pages.clamp(1, 9999);
      final page = (pageResult.page - 1).clamp(0, totalPages - 1);

      return [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
          sliver: ContainedSliverList(
            itemCount: jobs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final job = jobs[index];
              return _JobCard(
                job: job,
                onTap: () {
                  try {
                    context.push('/job/${_jobRouteKey(job)}');
                  } catch (e) {
                    showAppError(
                      context,
                      e,
                      message: 'Couldn’t open this job. Please try again.',
                    );
                  }
                },
              );
            },
          ),
        ),
        ContainedSliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            child: totalPages > 1
                ? _JobsPageIndex(
                    pageIndex: page,
                    totalPages: totalPages,
                    enabled: !pagingBusy,
                    onChanged: (i) => _goToPage(i, totalPages),
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ];
    }

    String? headerStatus;
    var headerCount = 0;
    String? headerPageLabel;
    if (showListSkeleton || showQuietLoading) {
      headerStatus = 'Finding openings…';
    } else if (showOffline) {
      headerStatus = 'Waiting for connection';
    } else if (showGenericError) {
      headerStatus = 'Couldn’t load openings';
    } else if (jobsAsync.hasValue) {
      final pageResult = jobsAsync.value!;
      headerCount = pageResult.total;
      if (pageResult.jobs.isNotEmpty) {
        final totalPages = pageResult.pages.clamp(1, 9999);
        final start = (pageResult.page - 1) * pageResult.limit + 1;
        final end = start + pageResult.jobs.length - 1;
        headerPageLabel =
            'Showing $start–$end of ${pageResult.total} · Page ${pageResult.page} of $totalPages';
      }
    }

    return Scaffold(
      backgroundColor: AppColors.surfaceSecondary,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _onRefresh,
        child: CustomScrollView(
          controller: _scrollController,
          physics: _scrollPhysics,
          slivers: [
            ContainedSliverToBoxAdapter(
              child: _header(
                context,
                filter,
                jobsCount: headerCount,
                inlineError: inlineError,
                onRetry: _onRefresh,
                pageLabel: headerPageLabel,
                statusLabel: headerStatus,
              ),
            ),
            if (showOffline)
              ContainedSliverFillRemaining(child: _offlineJobsView())
            else if (showListSkeleton)
              const ContainedSliverToBoxAdapter(
                child: JobsSkeletonCards(),
              )
            else if (showQuietLoading)
              const ContainedSliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(18, 28, 18, 24),
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    ),
                  ),
                ),
              )
            else if (showGenericError)
              ContainedSliverFillRemaining(
                child: EmptyStateView(
                  icon: Icons.error_outline_rounded,
                  title: 'Couldn’t load jobs',
                  message: jobsAsync.hasError
                      ? _jobsErrorMessage(jobsAsync.error!)
                      : (inlineError ??
                          'Something went wrong. Pull to refresh or try again.'),
                  actionLabel: 'Try again',
                  onAction: _onRefresh,
                ),
              )
            else if (jobsAsync.hasValue)
              ...jobBodySlivers(jobsAsync.value!)
            else
              const ContainedSliverToBoxAdapter(
                child: JobsSkeletonCards(),
              ),
          ],
        ),
      ),
    );
  }
}

class ContainedSliverToBoxAdapter extends StatelessWidget {
  const ContainedSliverToBoxAdapter({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(child: child);
}

class _JobsPageIndex extends StatelessWidget {
  const _JobsPageIndex({
    required this.pageIndex,
    required this.totalPages,
    required this.onChanged,
    this.enabled = true,
  });

  final int pageIndex;
  final int totalPages;
  final ValueChanged<int> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 1) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    const maxButtons = 5;
    var start = pageIndex - (maxButtons ~/ 2);
    if (start < 0) start = 0;
    var end = start + maxButtons;
    if (end > totalPages) {
      end = totalPages;
      start = (end - maxButtons).clamp(0, totalPages);
    }

    Widget pageBtn({
      required String label,
      required VoidCallback? onTap,
      bool selected = false,
      IconData? icon,
    }) {
      final active = onTap != null;
      // Selected page has onTap=null but must stay fully visible (solid blue + white numeral).
      return Opacity(
        opacity: (active || selected) ? 1 : 0.45,
        child: Material(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          elevation: selected ? 1 : 0,
          shadowColor: AppColors.primary.withValues(alpha: 0.35),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: selected
                      ? AppColors.primary
                      : AppColors.hairlineSoft,
                ),
              ),
              child: icon != null
                  ? Icon(
                      icon,
                      size: 18,
                      color: !active
                          ? AppColors.chevron
                          : (selected ? Colors.white : AppColors.foreground),
                    )
                  : Text(
                      label,
                      style: textTheme.labelMedium?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1,
                        color: selected
                            ? Colors.white
                            : (!active
                                ? AppColors.chevron
                                : AppColors.foreground),
                      ),
                    ),
            ),
          ),
        ),
      );
    }

    // Centered single row: prev + up to 5 page numbers + next.
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        pageBtn(
          label: '',
          icon: Icons.chevron_left_rounded,
          onTap: enabled && pageIndex > 0
              ? () => onChanged(pageIndex - 1)
              : null,
        ),
        const SizedBox(width: 6),
        for (var i = start; i < end; i++) ...[
          if (i > start) const SizedBox(width: 6),
          pageBtn(
            label: '${i + 1}',
            selected: i == pageIndex,
            onTap: enabled && i != pageIndex ? () => onChanged(i) : null,
          ),
        ],
        const SizedBox(width: 6),
        pageBtn(
          label: '',
          icon: Icons.chevron_right_rounded,
          onTap: enabled && pageIndex < totalPages - 1
              ? () => onChanged(pageIndex + 1)
              : null,
        ),
      ],
    );
  }
}

class ContainedSliverFillRemaining extends StatelessWidget {
  const ContainedSliverFillRemaining({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      SliverFillRemaining(hasScrollBody: false, child: child);
}

class ContainedSliverList extends StatelessWidget {
  const ContainedSliverList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.separatorBuilder,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final IndexedWidgetBuilder separatorBuilder;

  @override
  Widget build(BuildContext context) {
    return SliverList.separated(
      itemCount: itemCount,
      separatorBuilder: separatorBuilder,
      itemBuilder: itemBuilder,
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
    this.trailing = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;
  final bool trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: highlighted ? AppColors.primarySubtle : Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: highlighted ? AppColors.primary : AppColors.cardBorder,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!trailing)
                Icon(
                  icon,
                  size: 16,
                  color: highlighted ? AppColors.primary : AppColors.foreground,
                ),
              if (!trailing) const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color:
                        highlighted ? AppColors.primary : AppColors.foreground,
                  ),
                ),
              ),
              if (trailing) ...[
                const SizedBox(width: 2),
                Icon(
                  icon,
                  size: 18,
                  color: AppColors.mutedForeground,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SortTile extends StatelessWidget {
  const _SortTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      title: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontSize: 16,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.primary : AppColors.foreground,
            ),
      ),
      trailing: selected
          ? const Icon(Icons.check_rounded, color: AppColors.primary, size: 20)
          : null,
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({
    required this.job,
    required this.onTap,
  });

  final Job job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      shadowColor: const Color(0x08254C7B),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CompanyLogoPlate.wrap(
                size: 72,
                radius: 16,
                child: CompanyLogo(job: job, size: 72, radius: 16),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (job.verified) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.greenBg,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.verified_rounded,
                              size: 12,
                              color: AppColors.greenFg,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Verified',
                              style: textTheme.labelSmall?.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.greenFg,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                    Text(
                      job.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        height: 1.25,
                        color: AppColors.foreground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      job.salaryRangeLabel,
                      style: textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.foreground,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 14,
                          color: AppColors.iconMuted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            job.locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final tag in job.listTags)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              tag,
                              style: textTheme.labelSmall?.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 28),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: AppColors.chevron,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
