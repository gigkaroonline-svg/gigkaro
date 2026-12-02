import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/application.dart';
import '../../core/models/job.dart';
import '../../core/providers/applications_provider.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/widgets/app_error.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/company_logo.dart';
import '../../core/widgets/skeleton.dart';

class ApplicationsScreen extends ConsumerStatefulWidget {
  const ApplicationsScreen({
    super.key,
    this.view = ApplicationsView.all,
    this.onBrowseJobs,
  });

  final ApplicationsView view;
  final VoidCallback? onBrowseJobs;

  @override
  ConsumerState<ApplicationsScreen> createState() =>
      _ApplicationsScreenState();
}

class _ApplicationsScreenState extends ConsumerState<ApplicationsScreen> {
  static const _scrollPhysics = AlwaysScrollableScrollPhysics(
    parent: ClampingScrollPhysics(),
  );

  String _jobRouteKey(Job job) => job.slug.isNotEmpty ? job.slug : job.id;

  Future<void> _onRefresh() async {
    ref.invalidate(applicationsProvider);
  }

  void _browseJobs() {
    if (widget.onBrowseJobs != null) {
      widget.onBrowseJobs!();
      return;
    }
    context.go('/jobs');
  }

  String _formatAppliedDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '$day ${months[date.month - 1]} ${date.year}';
  }

  (Color, Color, Color) _statusPalette(ApplicationStatus status) =>
      switch (status) {
        ApplicationStatus.applied => (
            AppColors.blueBg,
            AppColors.blueFg,
            AppColors.primary,
          ),
        ApplicationStatus.contacted => (
            AppColors.amberBg,
            AppColors.amberFg,
            const Color(0xFFD4A017),
          ),
        ApplicationStatus.interview => (
            AppColors.violetBg,
            AppColors.violetFg,
            AppColors.violetFg,
          ),
        ApplicationStatus.selected => (
            AppColors.greenBg,
            AppColors.greenFg,
            AppColors.greenFg,
          ),
        ApplicationStatus.joined => (
            AppColors.tealBg,
            AppColors.tealFg,
            AppColors.tealFg,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final signedIn = ref.watch(authProvider).signedIn;
    final appsAsync = ref.watch(applicationsProvider);
    final view = widget.view;

    Widget emptyBody({required bool hasOtherApplications}) {
      return RefreshIndicator(
        color: AppColors.primary,
        displacement: 40,
        onRefresh: _onRefresh,
        child: ListView(
          physics: _scrollPhysics,
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.72,
              child: _ApplicationsEmptyIllustration(
                signedIn: signedIn,
                view: view,
                hasOtherApplications: hasOtherApplications,
                onBrowseJobs: _browseJobs,
                onViewAll: () => context.pushReplacement('/applications'),
                onSignIn: () async {
                  final result = await context.push<bool>('/login');
                  if (!mounted) return;
                  if (result == true || ref.read(authProvider).signedIn) {
                    ref.invalidate(applicationsProvider);
                  }
                },
              ),
            ),
          ],
        ),
      );
    }

    final body = appsAsync.when(
      loading: () => const JobsSkeletonList(itemCount: 3),
      error: (e, _) {
        showAppError(context, e, message: 'Couldn’t load applications.');
        return emptyBody(hasOtherApplications: false);
      },
      data: (applications) {
        final filtered =
            applications.where((a) => a.matchesView(view)).toList();
        if (!signedIn || filtered.isEmpty) {
          return emptyBody(
            hasOtherApplications: signedIn && applications.isNotEmpty,
          );
        }
        return RefreshIndicator(
          color: AppColors.primary,
          displacement: 40,
          onRefresh: _onRefresh,
          child: ListView.separated(
            physics: _scrollPhysics,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final app = filtered[index];
              final palette = _statusPalette(app.status);
              return _ApplicationJourneyCard(
                application: app,
                appliedLabel: _formatAppliedDate(app.appliedAt),
                badgeBg: palette.$1,
                badgeFg: palette.$2,
                accent: palette.$3,
                onTap: () {
                  context.push('/job/${_jobRouteKey(app.job)}');
                },
              );
            },
          ),
        );
      },
    );

    return Scaffold(
      backgroundColor: AppColors.surfaceSecondary,
      appBar: AppBar(
        title: Text(
          view.title,
          style: textTheme.titleLarge?.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: AppColors.foreground,
          ),
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: body,
    );
  }
}

class _ApplicationJourneyCard extends StatelessWidget {
  const _ApplicationJourneyCard({
    required this.application,
    required this.appliedLabel,
    required this.badgeBg,
    required this.badgeFg,
    required this.accent,
    required this.onTap,
  });

  final Application application;
  final String appliedLabel;
  final Color badgeBg;
  final Color badgeFg;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final job = application.job;
    final title = job.title.trim().isEmpty ? 'Untitled job' : job.title.trim();
    final company = job.company.trim().isEmpty ? 'Company' : job.company.trim();

    return Material(
      color: Colors.white,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: accent, width: 4),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CompanyLogo(job: job, size: 46, radius: 12),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.25,
                              height: 1.25,
                              color: AppColors.foreground,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            company,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelMedium?.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (job.locationLabel.trim().isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 13,
                                  color: AppColors.hint,
                                ),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    job.locationLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.labelSmall?.copyWith(
                                      fontSize: 12,
                                      color: AppColors.hint,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _StatusBadge(
                      label: application.status.label,
                      bg: badgeBg,
                      fg: badgeFg,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _CompactStatusTrack(status: application.status),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: AppColors.hint.withValues(alpha: 0.9),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Applied $appliedLabel',
                        style: textTheme.labelSmall?.copyWith(
                          fontSize: 12,
                          color: AppColors.hint,
                        ),
                      ),
                    ),
                    if (job.payLabel.trim().isNotEmpty)
                      Text(
                        job.payLabel,
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
      ),
    );
  }
}

/// Compact horizontal pipeline for Applied → … → Joined.
class _CompactStatusTrack extends StatelessWidget {
  const _CompactStatusTrack({required this.status});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) {
    final steps = Application.pipeline;
    final current = status.stepIndex;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              if (i > 0)
                Expanded(
                  child: Container(
                    height: 3,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: i <= current
                          ? AppColors.primaryLight
                          : AppColors.divider,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= current
                      ? AppColors.primary
                      : const Color(0xFFE7EDF5),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: i < current
                    ? const Icon(
                        Icons.check_rounded,
                        size: 11,
                        color: Colors.white,
                      )
                    : null,
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final step in steps)
              Expanded(
                child: Text(
                  step.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: step == status
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: step.index <= current
                        ? AppColors.primary
                        : const Color(0xFF91A0B4),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Keep public timeline for any callers that still import it.
class ApplicationStatusTimeline extends StatelessWidget {
  const ApplicationStatusTimeline({super.key, required this.status});

  final ApplicationStatus status;

  @override
  Widget build(BuildContext context) => _CompactStatusTrack(status: status);
}

class _ApplicationsEmptyIllustration extends StatelessWidget {
  const _ApplicationsEmptyIllustration({
    required this.signedIn,
    required this.view,
    required this.hasOtherApplications,
    required this.onBrowseJobs,
    required this.onViewAll,
    required this.onSignIn,
  });

  final bool signedIn;
  final ApplicationsView view;
  final bool hasOtherApplications;
  final VoidCallback onBrowseJobs;
  final VoidCallback onViewAll;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final title = !signedIn
        ? 'Sign in to see your applications'
        : view.emptyTitle;
    final message = !signedIn
        ? 'Applications are private to your account. Sign in to track status for jobs you’ve applied to.'
        : hasOtherApplications && view != ApplicationsView.all
            ? 'You have applications in other stages. Open Applied jobs to see the full list.'
            : view.emptyMessage;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _EmptyScene(),
            const SizedBox(height: 28),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                color: AppColors.foreground,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 15,
                height: 1.55,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            if (!signedIn)
              FilledButton(
                onPressed: onSignIn,
                child: const Text('Sign in'),
              )
            else if (hasOtherApplications && view != ApplicationsView.all)
              FilledButton(
                onPressed: onViewAll,
                child: const Text('View applied jobs'),
              )
            else
              FilledButton(
                onPressed: onBrowseJobs,
                child: const Text('Find my first gig'),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyScene extends StatelessWidget {
  const _EmptyScene();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      height: 168,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 18,
            left: 10,
            child: Container(
              width: 54,
              height: 54,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFEAF2FF),
              ),
            ),
          ),
          Positioned(
            bottom: 12,
            right: 8,
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFF0F5FB),
              ),
            ),
          ),
          Container(
            width: 148,
            height: 132,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFDCE6F3)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14101828),
                  blurRadius: 24,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              children: [
                const SizedBox(height: 14),
                Container(
                  width: 36,
                  height: 8,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE4F1FF),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Column(
                    children: [
                      _illusLine(width: double.infinity),
                      const SizedBox(height: 8),
                      _illusLine(width: 88),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          _illusDot(filled: true),
                          Expanded(
                            child: Container(
                              height: 2,
                              color: const Color(0xFFB5D4FD),
                            ),
                          ),
                          _illusDot(filled: true),
                          Expanded(
                            child: Container(
                              height: 2,
                              color: const Color(0xFFE6EDF5),
                            ),
                          ),
                          _illusDot(filled: false),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _illusCaption(),
                          _illusCaption(),
                          _illusCaption(),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 8,
            right: 28,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33005BD7),
                    blurRadius: 14,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.assignment_turned_in_outlined,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _illusLine({required double width}) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: width,
        height: 8,
        decoration: BoxDecoration(
          color: const Color(0xFFEEF3F9),
          borderRadius: BorderRadius.circular(99),
        ),
      ),
    );
  }

  static Widget _illusDot({required bool filled}) {
    return Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? const Color(0xFFE4F1FF) : const Color(0xFFE7EDF5),
        border: Border.all(
          color: filled ? AppColors.primary : const Color(0xFFC5D0DF),
          width: 1.5,
        ),
      ),
      child: filled
          ? const Icon(Icons.check_rounded, size: 10, color: AppColors.primary)
          : null,
    );
  }

  static Widget _illusCaption() {
    return Container(
      width: 22,
      height: 5,
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEF6),
        borderRadius: BorderRadius.circular(99),
      ),
    );
  }
}
