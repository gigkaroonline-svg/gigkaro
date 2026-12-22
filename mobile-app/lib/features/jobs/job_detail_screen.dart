import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/models/application.dart';
import '../../core/models/job.dart';
import '../../core/providers/applications_provider.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/jobs_provider.dart';
import '../../core/providers/saved_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_error.dart';
import '../../core/widgets/company_logo.dart';
import '../../core/widgets/network_error_view.dart';
import '../home/widgets/icon_tile.dart';

class JobDetailScreen extends ConsumerStatefulWidget {
  const JobDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  ConsumerState<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends ConsumerState<JobDetailScreen> {
  bool? _savedOverride;

  @override
  void initState() {
    super.initState();
    // Refresh applications so an already-applied job shows the tracker CTA.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(authProvider).signedIn) {
        ref.invalidate(applicationsProvider);
      }
    });
  }

  bool _isNetworkFailure(Object? error) =>
      error is ApiException && error.isNetwork;

  Future<void> _retryLoad() async {
    final slug = widget.slug.trim();
    if (!ref.read(authProvider).apiReachable) {
      await ref.read(authProvider.notifier).recheckApiReachability();
    }
    ref.invalidate(jobDetailProvider(slug));
    if (ref.read(authProvider).signedIn) {
      ref.invalidate(applicationsProvider);
    }
  }

  Future<void> _toggleSaved(Job job) async {
    if (!ref.read(authProvider).signedIn) {
      await context.push<bool>('/login');
      if (!mounted) return;
      if (!ref.read(authProvider).signedIn) return;
    }

    final savedState = ref.read(savedJobsProvider).asData?.value;
    final wasSaved = _savedOverride ?? savedState?.contains(job.id) ?? false;
    final next = !wasSaved;
    setState(() => _savedOverride = next);
    try {
      if (next) {
        await ref.read(savedJobsProvider.notifier).save(job.id);
      } else {
        await ref.read(savedJobsProvider.notifier).unsave(job.id);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(next ? 'Saved job' : 'Removed from saved'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _savedOverride = wasSaved);
      showAppError(
        context,
        e,
        message: 'Couldn’t update saved jobs. Please try again.',
      );
    }
  }

  String _postedLabel(Job job) {
    final hours = DateTime.now().difference(job.postedAt).inHours;
    if (hours < 1) return 'Just now';
    if (hours < 24) return '${hours}h ago';
    final days = (hours / 24).floor();
    return days == 1 ? '1 day ago' : '$days days ago';
  }

  String _shiftLabel(Job job) {
    final shift = job.shift.trim();
    if (shift.isEmpty) return job.employmentType;
    final short = shift
        .replaceAll(RegExp(r'\s*shifts?\b', caseSensitive: false), '')
        .trim();
    return short.isEmpty ? shift : short;
  }

  Future<void> _openApply(Job job) async {
    try {
      if (!ref.read(authProvider).signedIn) {
        await context.push<bool>('/login');
        if (!mounted) return;
        if (!ref.read(authProvider).signedIn) return;
      }

      // If this job is already applied, send them to track applications.
      if (_applicationFor(job) != null) {
        if (!mounted) return;
        await context.push('/applications');
        return;
      }

      // Only Personal Information is required before apply.
      // Preferred location / categories / work prefs are never required here.
      final key = job.slug.isNotEmpty ? job.slug : job.id;
      if (!ref.read(authProvider).hasBasicProfile) {
        // Pass job key so Save & continue can open Apply directly
        // (avoids fragile pop → re-push through job detail).
        final completed = await context.push<bool>(
          '/complete-profile?from=apply&job=${Uri.encodeComponent(key)}',
        );
        if (!mounted) return;
        // completed == null means Personal Info already navigated to Apply.
        if (completed == false) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Complete your personal information to apply.'),
              duration: Duration(seconds: 2),
            ),
          );
        }
        ref.invalidate(applicationsProvider);
        return;
      }

      if (!mounted) return;
      await context.push('/apply/$key');
      if (!mounted) return;
      ref.invalidate(applicationsProvider);
    } catch (e) {
      if (!mounted) return;
      showAppError(
        context,
        e,
        message: 'Couldn’t open apply. Please try again.',
      );
    }
  }

  bool _isSaved(Job job) {
    final savedState = ref.watch(savedJobsProvider).asData?.value;
    return _savedOverride ?? savedState?.contains(job.id) ?? false;
  }

  Application? _applicationFor(Job job, [List<Application>? apps]) {
    final list = apps ?? ref.read(applicationsProvider).asData?.value;
    if (list == null || list.isEmpty) return null;
    for (final app in list) {
      if (app.jobId == job.id) return app;
      if (app.job.id.isNotEmpty && app.job.id == job.id) return app;
      if (job.slug.isNotEmpty &&
          (app.job.slug == job.slug || app.jobId == job.slug)) {
        return app;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final slug = widget.slug.trim();
    final jobAsync = ref.watch(jobDetailProvider(slug));
    final auth = ref.watch(authProvider);
    final knownOffline = auth.ready && !auth.apiReachable;
    final showOffline = !jobAsync.hasValue &&
        (knownOffline ||
            (jobAsync.hasError && _isNetworkFailure(jobAsync.error)));

    return Scaffold(
      backgroundColor: AppColors.surfaceSecondary,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Job details',
          style: textTheme.titleLarge?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: AppColors.foreground,
          ),
        ),
        actions: [
          if (jobAsync case AsyncData(:final value))
            Builder(
              builder: (context) {
                final saved = _isSaved(value);
                return IconButton(
                  tooltip: saved ? 'Saved' : 'Save job',
                  onPressed: () => _toggleSaved(value),
                  icon: Icon(
                    saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: saved ? AppColors.primary : AppColors.foreground,
                  ),
                );
              },
            ),
        ],
      ),
      body: showOffline
          ? NetworkErrorView(
              embedded: true,
              showLogo: false,
              title: 'You’re offline',
              message:
                  'Check your internet connection, then tap Try again.',
              onRetry: _retryLoad,
            )
          : jobAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Couldn’t load this job. Pull to refresh or try again.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _retryLoad,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
        data: (job) {
          final apps = ref.watch(applicationsProvider).asData?.value;
          final application = _applicationFor(job, apps);
          final alreadyApplied = application != null;
          final distanceLabel = job.distanceKm > 0
              ? '${job.distanceKm.toStringAsFixed(1)} km away'
              : null;

          return Column(
            children: [
              Expanded(
                child: ListView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  children: [
                    if (alreadyApplied) ...[
                      _AppliedBanner(status: application.status),
                      const SizedBox(height: 12),
                    ],
                    _HeroCard(
                      job: job,
                      postedLabel: _postedLabel(job),
                      alreadyApplied: alreadyApplied,
                      applicationStatus: application?.status,
                    ),
                    const SizedBox(height: 12),
                    _EarningsCard(
                      salaryLabel: job.salaryRangeLabel,
                      openings: job.openings,
                      employmentType: job.employmentType,
                    ),
                    const SizedBox(height: 12),
                      _OverviewGrid(
                      items: [
                        _OverviewItem(
                          icon: Icons.groups_outlined,
                          label: 'Open',
                          value: '${job.openings}',
                        ),
                        _OverviewItem(
                          icon: Icons.schedule_outlined,
                          label: 'Shift',
                          value: _shiftLabel(job),
                        ),
                        _OverviewItem(
                          icon: Icons.two_wheeler_outlined,
                          label: 'Vehicle',
                          value: job.vehicle == 'No vehicle required'
                              ? 'Not needed'
                              : job.vehicle,
                        ),
                        _OverviewItem(
                          icon: Icons.work_outline_rounded,
                          label: 'Type',
                          value: job.employmentType,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _LocationCard(
                      place: job.locationLabel,
                      pincode: job.pincode,
                      distance: distanceLabel,
                      company: job.company,
                      title: job.title,
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: 'About role',
                      child: Text(
                        job.description.isNotEmpty
                            ? job.description
                            : 'More details after you apply.',
                        style: textTheme.bodyMedium?.copyWith(
                          fontSize: 15,
                          height: 1.65,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    if (job.requirements.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _SectionCard(
                        title: 'Requirements',
                        child: Column(
                          children: [
                            for (var i = 0; i < job.requirements.length; i++) ...[
                              if (i > 0) const SizedBox(height: 12),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    margin: const EdgeInsets.only(top: 1),
                                    decoration: const BoxDecoration(
                                      color: AppColors.greenBg,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.check_rounded,
                                      size: 14,
                                      color: AppColors.greenFg,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      job.requirements[i],
                                      style: textTheme.bodyMedium?.copyWith(
                                        fontSize: 15,
                                        height: 1.5,
                                        color: AppColors.foreground,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: 'Documents',
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          const _DocumentChip(label: 'ID proof'),
                          const _DocumentChip(label: 'PAN'),
                          if (job.vehicle != 'No vehicle required')
                            const _DocumentChip(label: 'Licence'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const _TrustNote(),
                  ],
                ),
              ),
              _StickyApplyBar(
                salaryLabel: job.salaryRangeLabel,
                alreadyApplied: alreadyApplied,
                application: application,
                onApply: () => _openApply(job),
                onViewApplications: () => context.push('/applications'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.job,
    required this.postedLabel,
    required this.alreadyApplied,
    this.applicationStatus,
  });

  final Job job;
  final String postedLabel;
  final bool alreadyApplied;
  final ApplicationStatus? applicationStatus;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A254C7B),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
            decoration: const BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
              gradient: LinearGradient(
                begin: Alignment(-0.8, -1),
                end: Alignment(1, 1),
                colors: [Color(0xFFFFFFFF), Color(0xFFF4F8FF)],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CompanyLogoPlate.wrap(
                  size: 72,
                  radius: 16,
                  child: CompanyLogo(job: job, size: 72, radius: 16),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (job.verified) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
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
                                size: 13,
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
                        const SizedBox(height: 8),
                      ],
                      Text(
                        job.title,
                        style: textTheme.headlineSmall?.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          height: 1.2,
                          color: AppColors.foreground,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        job.company,
                        style: textTheme.bodyMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 15,
                            color: AppColors.iconMuted,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              job.locationLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (alreadyApplied && applicationStatus != null)
                  _StatusBadge(label: applicationStatus!.label),
                if (job.immediateJoining)
                  const _SoftBadge(
                    label: 'Immediate',
                    bg: AppColors.amberBg,
                    fg: AppColors.amberFg,
                  ),
                _SoftBadge(
                  label: job.tag,
                  bg: AppColors.primaryLight,
                  fg: AppColors.primary,
                ),
                _SoftBadge(
                  label: postedLabel,
                  bg: AppColors.slateBg,
                  fg: AppColors.slateFg,
                ),
                _SoftBadge(
                  label: job.category,
                  bg: AppColors.violetBg,
                  fg: AppColors.violetFg,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EarningsCard extends StatelessWidget {
  const _EarningsCard({
    required this.salaryLabel,
    required this.openings,
    required this.employmentType,
  });

  final String salaryLabel;
  final int openings;
  final String employmentType;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.primarySubtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE0EAFA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Earnings',
            style: textTheme.labelMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            salaryLabel,
            style: textTheme.headlineSmall?.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
              height: 1.15,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$openings open · $employmentType',
            style: textTheme.bodySmall?.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewItem {
  const _OverviewItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;
}

class _OverviewGrid extends StatelessWidget {
  const _OverviewGrid({required this.items});

  final List<_OverviewItem> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          for (var row = 0; row < items.length; row += 2) ...[
            if (row > 0) const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _metricTile(textTheme, items[row])),
                const SizedBox(width: 10),
                Expanded(
                  child: row + 1 < items.length
                      ? _metricTile(textTheme, items[row + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _metricTile(TextTheme textTheme, _OverviewItem item) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(item.icon, size: 18, color: AppColors.iconMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: AppColors.foreground,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.place,
    required this.pincode,
    required this.company,
    required this.title,
    this.distance,
  });

  final String place;
  final String pincode;
  final String company;
  final String title;
  final String? distance;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final detail = [
      if (pincode.isNotEmpty) 'Pincode $pincode',
      ?distance,
    ].join(' · ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconTile(
            icon: Icons.location_on_outlined,
            size: 44,
            iconSize: 20,
            bg: AppColors.blueBg,
            fg: AppColors.blueFg,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Location',
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  place.isNotEmpty ? place : 'Shared after apply',
                  style: textTheme.titleSmall?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: AppColors.foreground,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail.isNotEmpty
                      ? '$title near $place · $company. $detail.'
                      : 'Local work with $company.',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.titleSmall?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _DocumentChip extends StatelessWidget {
  const _DocumentChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.hairlineSoft),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.description_outlined,
            size: 15,
            color: AppColors.iconMuted,
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
          ),
        ],
      ),
    );
  }
}

class _TrustNote extends StatelessWidget {
  const _TrustNote();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.calloutBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.calloutBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.verified_user_outlined,
            size: 20,
            color: AppColors.calloutIcon,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Free to apply on GigKaro. Never pay for a job.',
              style: textTheme.bodySmall?.copyWith(
                fontSize: 14,
                height: 1.5,
                color: AppColors.calloutFg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StickyApplyBar extends StatelessWidget {
  const _StickyApplyBar({
    required this.salaryLabel,
    required this.alreadyApplied,
    required this.onApply,
    required this.onViewApplications,
    this.application,
  });

  final String salaryLabel;
  final bool alreadyApplied;
  final Application? application;
  final VoidCallback onApply;
  final VoidCallback onViewApplications;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.hairline)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A254C7B),
            blurRadius: 14,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: alreadyApplied
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    application?.status == ApplicationStatus.applied
                        ? 'You’ve already applied'
                        : 'Status: ${application?.status.label ?? 'Applied'}',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: AppColors.greenFg,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: onViewApplications,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(Icons.assignment_outlined, size: 20),
                    label: const Text('All Applications'),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Track status for this job and every other application.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      height: 1.4,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          salaryLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: AppColors.foreground,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Free · No CV',
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            color: AppColors.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 148,
                    child: FilledButton(
                      onPressed: onApply,
                      child: const Text('Apply now'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _AppliedBanner extends StatelessWidget {
  const _AppliedBanner({required this.status});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.greenBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFB7DFC2)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              color: AppColors.greenFg,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status == ApplicationStatus.applied
                      ? 'Applied'
                      : status.label,
                  style: textTheme.titleSmall?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.greenFg,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'We’ll update you when the recruiter responds.',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    height: 1.4,
                    color: AppColors.greenFg,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.greenBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFB7DFC2)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.greenFg,
            ),
      ),
    );
  }
}

class _SoftBadge extends StatelessWidget {
  const _SoftBadge({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
      ),
    );
  }
}
