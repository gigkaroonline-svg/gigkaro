import 'dart:async';
import 'dart:collection';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_exception.dart';
import '../api/gigkaro_api.dart';
import '../home_data.dart';
import '../models/job.dart';
import '../storage/local_cache.dart';
import 'auth_provider.dart';
import 'core_providers.dart';
import 'job_search_provider.dart';

/// Serve memory/disk jobs without hitting the network when fresher than this.
const jobsCacheTtl = Duration(minutes: 3);

/// Client-side page size — UI never dumps the full cached catalog at once.
const jobsPageSize = 10;

/// Coalesce rapid location/filter edits before `/jobs` runs.
const _jobsQueryDebounce = Duration(milliseconds: 400);

/// 1-based jobs list page. Reset when filters/search change.
final jobsListPageProvider = NotifierProvider<JobsListPageNotifier, int>(
  JobsListPageNotifier.new,
);

class JobsListPageNotifier extends Notifier<int> {
  @override
  int build() => 1;

  void setPage(int page) {
    final next = page < 1 ? 1 : page;
    if (state == next) return;
    state = next;
  }

  void reset() {
    if (state == 1) return;
    state = 1;
  }
}

class JobsFilter {
  const JobsFilter({
    this.sort = JobSort.relevance,
    this.categoryFilters = const [],
    this.employmentFilter,
    this.shiftFilter,
    this.todayOnly = false,
    this.immediateOnly = false,
    this.locationText = '',
  });

  final JobSort sort;

  /// Selected category ids. Empty means “All”.
  final List<String> categoryFilters;
  final String? employmentFilter;
  final String? shiftFilter;
  final bool todayOnly;
  final bool immediateOnly;
  final String locationText;

  bool get hasCategoryFilter => categoryFilters.isNotEmpty;

  JobsFilter copyWith({
    JobSort? sort,
    List<String>? categoryFilters,
    String? employmentFilter,
    String? shiftFilter,
    bool? todayOnly,
    bool? immediateOnly,
    String? locationText,
    bool clearEmployment = false,
    bool clearShift = false,
  }) {
    return JobsFilter(
      sort: sort ?? this.sort,
      categoryFilters: categoryFilters ?? this.categoryFilters,
      employmentFilter:
          clearEmployment ? null : (employmentFilter ?? this.employmentFilter),
      shiftFilter: clearShift ? null : (shiftFilter ?? this.shiftFilter),
      todayOnly: todayOnly ?? this.todayOnly,
      immediateOnly: immediateOnly ?? this.immediateOnly,
      locationText: locationText ?? this.locationText,
    );
  }
}

/// Normalize preference / UI category values to catalog ids (`delivery`, …)
/// or `'All'`.
String preferredCategoryLabel(String raw) {
  final id = raw.trim().toLowerCase();
  if (id.isEmpty || id == 'all') return 'All';
  for (final c in HomeData.categories) {
    if (c.id == id) return c.id;
  }
  if (id.contains('warehouse') || id.contains('store') || id.contains('retail')) {
    return 'warehouse';
  }
  if (id.contains('driver') || id.contains('delivery') || id.contains('ev')) {
    return 'delivery';
  }
  if (id.contains('logistic')) return 'logistics';
  if (id.contains('technician')) return 'technician';
  if (id.contains('electric') || id.contains('plumber')) {
    return 'electrician-plumber';
  }
  if (id.contains('maintenance')) return 'maintenance';
  if (id.contains('machine')) return 'machine-operator';
  if (id.contains('factory') || id.contains('production')) return 'factory';
  if (id.contains('fitter') || id.contains('welder')) return 'fitter-welder';
  if (id.contains('field')) return 'field';
  if (id.contains('tele')) return 'telecaller';
  if (id.contains('construction')) return 'construction';
  return 'All';
}

/// Seed / single-select helpers → list form used by [JobsFilter].
List<String> categoryFiltersFromRaw(String raw) {
  final id = preferredCategoryLabel(raw);
  return id == 'All' ? const <String>[] : <String>[id];
}

String categoryFilterChipLabel(String idOrAll) {
  if (idOrAll == 'All') return 'All';
  for (final c in HomeData.categories) {
    if (c.id == idOrAll) {
      // Short chip labels (first segment before & / Partners / Workers).
      final title = c.title;
      if (title.contains(' & ')) return title.split(' & ').first;
      if (title.endsWith(' Partners')) {
        return title.replaceFirst(' Partners', '');
      }
      if (title.endsWith(' Workers')) {
        return title.replaceFirst(' Workers', '');
      }
      return title;
    }
  }
  return idOrAll;
}

class JobsFilterNotifier extends Notifier<JobsFilter> {
  @override
  JobsFilter build() {
    final prefs = ref.read(authProvider).preferences;
    // Keep Jobs search location in sync when Preferred Location pincode changes.
    ref.listen<String>(
      authProvider.select((s) => s.preferences.pincode.trim()),
      (previous, next) {
        if (next.isEmpty || previous == next) return;
        if (state.locationText.trim() == next) return;
        state = state.copyWith(locationText: next);
      },
    );
    // Seed location + category only. Employment/shift as hard defaults often
    // match zero Active jobs (many roles are Flexible).
    return JobsFilter(
      locationText: prefs.pincode.trim(),
      categoryFilters: categoryFiltersFromRaw(prefs.category),
    );
  }

  void update(JobsFilter Function(JobsFilter current) fn) {
    state = fn(state);
  }

  void resetToPreferences() {
    final prefs = ref.read(authProvider).preferences;
    state = JobsFilter(
      locationText: prefs.pincode.trim(),
      categoryFilters: categoryFiltersFromRaw(prefs.category),
    );
  }
}

final jobsFilterProvider =
    NotifierProvider<JobsFilterNotifier, JobsFilter>(JobsFilterNotifier.new);

/// Stable request key — clearing search to '' that falls back to the same
/// profile pincode does not recreate this object, so jobs are not refetched.
class JobsQuery {
  const JobsQuery({
    required this.location,
    required this.category,
    required this.radius,
    required this.employmentType,
    required this.shift,
    required this.todayOnly,
    required this.immediateOnly,
    required this.sort,
  });

  final String location;

  /// Comma-separated category ids for the API (empty = all).
  final String category;
  final String radius;
  final String? employmentType;
  final String? shift;
  final bool todayOnly;
  final bool immediateOnly;
  final JobSort sort;

  /// Filter/sort query for `/jobs`. Omit [page]/[limit] to fetch the full
  /// matching set for client-side cached pagination (same as the website).
  Map<String, String> toApiQuery({int? page, int? limit}) {
    final query = <String, String>{};
    if (location.isNotEmpty) query['location'] = location;
    if (category.isNotEmpty) query['category'] = category;
    if (radius.isNotEmpty) query['radius'] = radius;
    if (employmentType != null) query['type'] = employmentType!;
    if (shift != null) query['shift'] = shift!;
    if (todayOnly) query['postedToday'] = 'true';
    if (immediateOnly) query['immediate'] = 'true';
    query['sort'] = switch (sort) {
      JobSort.relevance => 'recommended',
      JobSort.payHighLow => 'salary',
      JobSort.distance => 'distance',
      JobSort.newest => 'newest',
    };
    if (page != null) query['page'] = '${page < 1 ? 1 : page}';
    if (limit != null) query['limit'] = '${limit < 1 ? jobsPageSize : limit}';
    return query;
  }

  @override
  bool operator ==(Object other) {
    return other is JobsQuery &&
        other.location == location &&
        other.category == category &&
        other.radius == radius &&
        other.employmentType == employmentType &&
        other.shift == shift &&
        other.todayOnly == todayOnly &&
        other.immediateOnly == immediateOnly &&
        other.sort == sort;
  }

  @override
  int get hashCode => Object.hash(
        location,
        category,
        radius,
        employmentType,
        shift,
        todayOnly,
        immediateOnly,
        sort,
      );
}

final jobsQueryProvider = Provider<JobsQuery>((ref) {
  final search = ref.watch(jobSearchProvider);
  final filter = ref.watch(jobsFilterProvider);
  final prefs = ref.watch(authProvider).preferences;

  // Prefer home/search override, else Jobs filters (seeded from preferences).
  // Clearing location / choosing Category "All" shows every job.
  final location = search.location.trim().isNotEmpty
      ? search.location.trim()
      : filter.locationText.trim();

  // Filter sheet / home category chips are the source of truth. Do not fall
  // back to a stale jobSearch.category after the user picks Category "All".
  final category = filter.categoryFilters
      .map((c) => c.trim().toLowerCase())
      .where((c) => c.isNotEmpty && c != 'all')
      .toSet()
      .join(',');

  var radius = search.radius.trim();
  if (radius.isEmpty) radius = prefs.radius.trim();
  if (radius.isEmpty) radius = '10';

  return JobsQuery(
    location: location,
    category: category,
    radius: radius,
    employmentType: filter.employmentFilter,
    shift: filter.shiftFilter,
    todayOnly: filter.todayOnly,
    immediateOnly: filter.immediateOnly,
    sort: filter.sort,
  );
});

/// Debounced [jobsQueryProvider] so rapid location edits don't spam `/jobs`.
/// Non-location filter/sort changes apply immediately.
class DebouncedJobsQueryNotifier extends Notifier<JobsQuery> {
  Timer? _timer;

  @override
  JobsQuery build() {
    ref.onDispose(() => _timer?.cancel());

    ref.listen<JobsQuery>(jobsQueryProvider, (previous, next) {
      if (previous == null || previous == next) {
        _timer?.cancel();
        state = next;
        return;
      }

      final locationOnlyChange = previous.location != next.location &&
          previous.category == next.category &&
          previous.radius == next.radius &&
          previous.employmentType == next.employmentType &&
          previous.shift == next.shift &&
          previous.todayOnly == next.todayOnly &&
          previous.immediateOnly == next.immediateOnly &&
          previous.sort == next.sort;

      if (!locationOnlyChange) {
        _timer?.cancel();
        state = next;
        return;
      }

      _timer?.cancel();
      _timer = Timer(_jobsQueryDebounce, () {
        state = next;
      });
    });

    return ref.read(jobsQueryProvider);
  }
}

final debouncedJobsQueryProvider =
    NotifierProvider<DebouncedJobsQueryNotifier, JobsQuery>(
  DebouncedJobsQueryNotifier.new,
);

/// Cache key for a full filtered catalog (no page — paging is client-side).
String _jobsCacheKey(JobsQuery query) {
  final q = query.toApiQuery();
  final entries = q.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  return entries.map((e) => '${e.key}=${e.value}').join('&');
}

typedef _JobsCacheEntry = ({String key, JobsPageResult result, DateTime cachedAt});

/// Keep at most this many full query catalogs in memory/disk.
const _jobsQueryCacheMax = 3;

/// LRU of recent successful catalogs. Oldest = first key; hit moves to end.
final LinkedHashMap<String, _JobsCacheEntry> _memoryJobsPages =
    LinkedHashMap<String, _JobsCacheEntry>();

bool _jobsDiskHydrated = false;

/// Set before [jobsCatalogProvider] invalidate so pull-to-refresh bypasses cache once.
bool _bypassJobsCacheOnce = false;

/// One-shot: try the network even when [AuthState.apiReachable] is false.
bool _forceJobsNetworkAttemptOnce = false;

/// Call before invalidating [jobsCatalogProvider] when a network refresh is required.
void bypassJobsCacheOnce() => _bypassJobsCacheOnce = true;

/// Call before invalidating [jobsCatalogProvider] from an offline "Try again" tap.
void forceJobsNetworkAttemptOnce() => _forceJobsNetworkAttemptOnce = true;

bool _isJobsCacheFresh(DateTime cachedAt) =>
    DateTime.now().difference(cachedAt) < jobsCacheTtl;

/// Slice a full catalog into one UI page (never expose the whole list at once).
JobsPageResult sliceJobsPage(
  List<Job> all, {
  required int page,
  int limit = jobsPageSize,
}) {
  final pageSize = limit < 1 ? jobsPageSize : limit;
  final total = all.length;
  if (total == 0) {
    return const JobsPageResult(
      jobs: [],
      total: 0,
      page: 1,
      pages: 1,
      limit: jobsPageSize,
    );
  }
  final pages = ((total + pageSize - 1) ~/ pageSize).clamp(1, 9999);
  final safePage = page.clamp(1, pages);
  final start = (safePage - 1) * pageSize;
  final end = (start + pageSize).clamp(0, total);
  return JobsPageResult(
    jobs: all.sublist(start, end),
    total: total,
    page: safePage,
    pages: pages,
    limit: pageSize,
  );
}

JobsPageResult _catalogAsPageResult(List<Job> jobs) {
  return JobsPageResult(
    jobs: jobs,
    total: jobs.length,
    page: 1,
    pages: 1,
    limit: jobs.isEmpty ? jobsPageSize : jobs.length,
  );
}

void _touchMemoryJobsPage(String cacheKey, _JobsCacheEntry entry) {
  _memoryJobsPages.remove(cacheKey);
  _memoryJobsPages[cacheKey] = entry;
  while (_memoryJobsPages.length > _jobsQueryCacheMax) {
    _memoryJobsPages.remove(_memoryJobsPages.keys.first);
  }
}

void _hydrateJobsPagesFromDisk(LocalCache cache) {
  if (_jobsDiskHydrated) return;
  _jobsDiskHydrated = true;
  for (final entry in cache.readCachedJobsPages()) {
    _touchMemoryJobsPage(entry.key, entry);
  }
}

_JobsCacheEntry? _lookupCachedJobs(Ref ref, String cacheKey) {
  if (_bypassJobsCacheOnce) {
    _bypassJobsCacheOnce = false;
    // Drop this catalog so the following store replaces it cleanly.
    _memoryJobsPages.remove(cacheKey);
    return null;
  }

  _hydrateJobsPagesFromDisk(ref.read(localCacheProvider));

  final memory = _memoryJobsPages[cacheKey];
  if (memory == null) return null;
  _touchMemoryJobsPage(cacheKey, memory);
  return memory;
}

Future<void> _storeCachedJobs(Ref ref, String cacheKey, JobsPageResult result) {
  final cachedAt = DateTime.now();
  final entry = (key: cacheKey, result: result, cachedAt: cachedAt);
  _touchMemoryJobsPage(cacheKey, entry);
  return ref.read(localCacheProvider).writeCachedJobsPages(
        _memoryJobsPages.values.toList(growable: false),
      );
}

/// Warm the full jobs catalog after bootstrap/home so Jobs opens instantly.
void prefetchJobsPage1(WidgetRef ref) {
  final auth = ref.read(authProvider);
  if (!auth.ready || !auth.apiReachable) return;

  final query = ref.read(debouncedJobsQueryProvider);
  final cacheKey = _jobsCacheKey(query);
  _hydrateJobsPagesFromDisk(ref.read(localCacheProvider));
  final memory = _memoryJobsPages[cacheKey];
  if (memory != null && _isJobsCacheFresh(memory.cachedAt)) {
    return;
  }

  // KeepAlive provider: a read starts the fetch or hydrates from disk cache.
  ref.read(jobsCatalogProvider);
}

/// Fetches + caches the full matching jobs list (filters/sort only).
/// Page flips do not re-hit the network — [jobsProvider] slices locally.
final jobsCatalogProvider = FutureProvider<List<Job>>((ref) async {
  final api = ref.watch(gigkaroApiProvider);
  final query = ref.watch(debouncedJobsQueryProvider);
  final cacheKey = _jobsCacheKey(query);
  final cached = _lookupCachedJobs(ref, cacheKey);

  final forceNetwork = _forceJobsNetworkAttemptOnce;
  if (forceNetwork) _forceJobsNetworkAttemptOnce = false;

  // Fail fast when bootstrap already knows the API is down — still serve
  // the last successful catalog so reopen stays instant offline. Explicit retry
  // bypasses this gate for a single real network attempt.
  final auth = ref.read(authProvider);
  if (auth.ready && !auth.apiReachable && !forceNetwork) {
    if (cached != null) return cached.result.jobs;
    throw ApiException(
      'No internet connection. Check your network and try again.',
      isNetwork: true,
    );
  }

  // Fresh cache: serve memory/disk and skip network (no reopen SWR).
  // KeepAlive means tab switches don't rebuild this provider.
  // Stale matching cache (cold start / TTL expired) falls through to one fetch.
  // Pull-to-refresh uses bypassJobsCacheOnce for an intentional revalidate.
  if (cached != null &&
      !forceNetwork &&
      _isJobsCacheFresh(cached.cachedAt)) {
    return cached.result.jobs;
  }

  try {
    // No page/limit → backend returns the full matching set for local paging.
    final result = await api.fetchJobs(
      query: query.toApiQuery(),
      cancelToken: null,
    );
    final catalog = _catalogAsPageResult(result.jobs);
    await _storeCachedJobs(ref, cacheKey, catalog);
    ref.read(authProvider.notifier).markApiReachable();
    return catalog.jobs;
  } on ApiException catch (e) {
    // Only flip the global offline banner for true "no internet" fail-fast
    // messages — host unreachable / timeouts must not lock the app offline.
    if (e.isNetwork && _isHardDisconnect(e)) {
      ref.read(authProvider.notifier).markApiUnreachable();
    }
    rethrow;
  } on DioException catch (e) {
    if (CancelToken.isCancel(e) || e.type == DioExceptionType.cancel) {
      throw ApiException('Request cancelled.');
    }
    rethrow;
  }
});

/// Current page of jobs from the cached catalog — page changes are local only.
final jobsProvider = Provider<AsyncValue<JobsPageResult>>((ref) {
  final page = ref.watch(jobsListPageProvider);
  final catalog = ref.watch(jobsCatalogProvider);

  // Prefer previous catalog while refreshing so the list doesn't blank;
  // always slice so the UI never dumps the full cached set at once.
  if (catalog.hasValue) {
    return AsyncData(
      sliceJobsPage(
        catalog.requireValue,
        page: page,
        limit: jobsPageSize,
      ),
    );
  }
  if (catalog.hasError) {
    return AsyncError(catalog.error!, catalog.stackTrace!);
  }
  return const AsyncLoading();
});

bool _isHardDisconnect(ApiException e) {
  final msg = e.message.toLowerCase();
  return e.isNetwork && msg.contains('no internet');
}

final jobDetailProvider =
    FutureProvider.autoDispose.family<Job, String>((ref, slug) async {
  final auth = ref.read(authProvider);
  if (auth.ready && !auth.apiReachable) {
    throw ApiException(
      'No internet connection. Check your network and try again.',
      isNetwork: true,
    );
  }

  final api = ref.watch(gigkaroApiProvider);
  try {
    final job = await api.fetchJobBySlug(slug);
    ref.read(authProvider.notifier).markApiReachable();
    return job;
  } on ApiException catch (e) {
    if (e.isNetwork && _isHardDisconnect(e)) {
      ref.read(authProvider.notifier).markApiUnreachable();
    }
    rethrow;
  }
});
