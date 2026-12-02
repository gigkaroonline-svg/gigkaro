import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/models/job.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/saved_provider.dart';
import '../../core/widgets/app_error.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/company_logo.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/network_error_view.dart';
import '../../core/widgets/skeleton.dart';

class SavedScreen extends ConsumerStatefulWidget {
  const SavedScreen({super.key, this.onBrowseJobs});

  /// Called when the user taps “Browse jobs” from empty / offline states.
  final VoidCallback? onBrowseJobs;

  @override
  ConsumerState<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends ConsumerState<SavedScreen> {
  String _jobRouteKey(Job job) =>
      job.slug.isNotEmpty ? job.slug : job.id;

  Future<void> _onRefresh() async {
    await ref.read(savedJobsProvider.notifier).refresh();
  }

  Future<void> _unsave(Job job, {bool showUndo = true}) async {
    try {
      await ref.read(savedJobsProvider.notifier).unsave(job.id);
    } catch (e) {
      if (!mounted) return;
      showAppError(context, e, message: 'Couldn’t remove saved job.');
      return;
    }

    if (!showUndo || !mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Removed from saved'),
        duration: const Duration(seconds: 2),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            try {
              await ref.read(savedJobsProvider.notifier).save(job.id);
            } catch (e) {
              if (!mounted) return;
              showAppError(context, e);
            }
          },
        ),
      ),
    );
  }

  void _browseJobs() {
    if (widget.onBrowseJobs != null) {
      widget.onBrowseJobs!();
      return;
    }
    context.go('/jobs');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final signedIn = ref.watch(authProvider).signedIn;
    final savedAsync = ref.watch(savedJobsProvider);

    Widget emptyView() {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: ClampingScrollPhysics(),
          ),
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.6,
              child: EmptyStateView(
                icon: Icons.bookmark_border_rounded,
                title: signedIn
                    ? 'No saved jobs yet'
                    : 'Sign in to see saved jobs',
                message: signedIn
                    ? 'Jobs you bookmark will show up here. Pull to refresh or browse openings nearby.'
                    : 'Saved jobs are private to your account. Sign in to keep bookmarks across this session.',
                actionLabel: signedIn ? 'Browse jobs' : 'Sign in',
                onAction: signedIn
                    ? _browseJobs
                    : () async {
                        final result = await context.push<bool>('/login');
                        if (!mounted) return;
                        if (result == true || ref.read(authProvider).signedIn) {
                          await ref.read(savedJobsProvider.notifier).refresh();
                        }
                      },
              ),
            ),
          ],
        ),
      );
    }

    Widget readyList(List<Job> saved) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _onRefresh,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(
            parent: ClampingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
          itemCount: saved.length,
          itemBuilder: (context, index) {
            final job = saved[index];
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == saved.length - 1 ? 0 : 12,
              ),
              child: _SwipeToUnsave(
                key: ValueKey('saved-${job.id}'),
                onRemove: () => _unsave(job),
                child: _SavedJobTile(
                  job: job,
                  onTap: () {
                    context.push('/job/${_jobRouteKey(job)}');
                  },
                ),
              ),
            );
          },
        ),
      );
    }

    final body = savedAsync.when(
      loading: () => const JobsSkeletonList(itemCount: 4),
      error: (e, _) {
        final isNetwork = e is ApiException && e.isNetwork;
        if (isNetwork) {
          return NetworkErrorView(
            embedded: true,
            showLogo: false,
            onRetry: _onRefresh,
            secondaryActionLabel: 'Browse jobs',
            onSecondaryAction: _browseJobs,
          );
        }
        return emptyView();
      },
      data: (state) {
        final saved = state.jobs;
        if (!signedIn || saved.isEmpty) return emptyView();
        return readyList(saved);
      },
    );

    return Scaffold(
      backgroundColor: AppColors.surfaceSecondary,
      appBar: AppBar(
        title: Text(
          'Saved jobs',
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

/// Horizontal swipe-left to remove — avoids Dismissible + ListView conflicts.
class _SwipeToUnsave extends StatefulWidget {
  const _SwipeToUnsave({
    super.key,
    required this.child,
    required this.onRemove,
  });

  final Widget child;
  final VoidCallback onRemove;

  @override
  State<_SwipeToUnsave> createState() => _SwipeToUnsaveState();
}

class _SwipeToUnsaveState extends State<_SwipeToUnsave>
    with SingleTickerProviderStateMixin {
  static const double _threshold = 64;
  static const double _maxDrag = 132;

  late final AnimationController _settle;
  double _dragX = 0;
  bool _removing = false;

  @override
  void initState() {
    super.initState();
    _settle = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        setState(() => _dragX = _settle.value);
      });
  }

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_removing) return;
    _settle.stop();
    final next = (_dragX + details.delta.dx).clamp(-_maxDrag, 0.0);
    if (next == _dragX) return;
    setState(() => _dragX = next);
  }

  Future<void> _onDragEnd(DragEndDetails details) async {
    if (_removing) return;
    final velocity = details.primaryVelocity ?? 0;
    final shouldRemove = _dragX <= -_threshold || velocity < -650;
    _settle.value = _dragX;

    if (!shouldRemove) {
      await _settle.animateTo(
        0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    _removing = true;
    final width = MediaQuery.sizeOf(context).width;
    await _settle.animateTo(
      -width,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeInCubic,
    );
    if (!mounted) return;
    widget.onRemove();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(
              color: AppColors.roseBg,
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: Icon(
                    Icons.bookmark_remove_outlined,
                    color: AppColors.roseFg.withValues(
                      alpha: (-_dragX / _threshold).clamp(0.35, 1.0),
                    ),
                  ),
                ),
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: _onDragEnd,
            onHorizontalDragCancel: () {
              if (_removing) return;
              _settle.value = _dragX;
              _settle.animateTo(
                0,
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutCubic,
              );
            },
            child: Transform.translate(
              offset: Offset(_dragX, 0),
              child: widget.child,
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedJobTile extends StatelessWidget {
  const _SavedJobTile({required this.job, required this.onTap});

  final Job job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final title = job.title.trim().isEmpty ? 'Untitled job' : job.title.trim();
    final company = job.company.trim();

    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CompanyLogo(job: job, size: 52, radius: 13),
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
                    if (company.isNotEmpty) ...[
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
                    ],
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
                              color: AppColors.mutedForeground,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (job.payLabel.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        job.payLabel,
                        style: textTheme.labelMedium?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.bookmark_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
