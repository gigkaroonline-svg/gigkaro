import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_exception.dart';
import '../../core/models/job_notification.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/core_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_error.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _loading = true;
  String? _error;
  List<JobNotification> _items = const [];
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!ref.read(authProvider).signedIn) {
      setState(() {
        _loading = false;
        _items = const [];
        _unread = 0;
        _error = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result =
          await ref.read(gigkaroApiProvider).fetchNotifications();
      if (!mounted) return;
      setState(() {
        _items = result.notifications;
        _unread = result.unread;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is ApiException
            ? e.message
            : 'Couldn’t load notifications. Pull to refresh.';
      });
      showAppError(context, e, message: _error);
    }
  }

  Future<void> _openNotification(JobNotification note) async {
    try {
      if (!note.read) {
        await ref.read(gigkaroApiProvider).markNotificationRead(note.id);
        if (mounted) {
          setState(() {
            _items = [
              for (final row in _items)
                if (row.id == note.id)
                  JobNotification(
                    id: row.id,
                    jobId: row.jobId,
                    jobSlug: row.jobSlug,
                    title: row.title,
                    company: row.company,
                    locality: row.locality,
                    city: row.city,
                    pincode: row.pincode,
                    distanceKm: row.distanceKm,
                    type: row.type,
                    read: true,
                    createdAt: row.createdAt,
                  )
                else
                  row,
            ];
            _unread = (_unread - 1).clamp(0, 9999);
          });
        }
      }
    } catch (_) {
      // Still open the job even if mark-read fails.
    }
    if (!mounted) return;
    if (note.jobSlug.trim().isEmpty) return;
    await context.push('/job/${Uri.encodeComponent(note.jobSlug)}');
  }

  Future<void> _markAllRead() async {
    try {
      await ref.read(gigkaroApiProvider).markAllNotificationsRead();
      if (!mounted) return;
      setState(() {
        _items = [
          for (final row in _items)
            JobNotification(
              id: row.id,
              jobId: row.jobId,
              jobSlug: row.jobSlug,
              title: row.title,
              company: row.company,
              locality: row.locality,
              city: row.city,
              pincode: row.pincode,
              distanceKm: row.distanceKm,
              type: row.type,
              read: true,
              createdAt: row.createdAt,
            ),
        ];
        _unread = 0;
      });
    } catch (e) {
      if (!mounted) return;
      showAppError(context, e, message: 'Couldn’t mark notifications as read.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final signedIn = ref.watch(authProvider).signedIn;

    return Scaffold(
      backgroundColor: AppColors.surfaceSecondary,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Job alerts',
          style: textTheme.titleLarge?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: AppColors.foreground,
          ),
        ),
        actions: [
          if (signedIn && _unread > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: !signedIn
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Sign in to see nearby job alerts.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.mutedForeground,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () async {
                        await context.push('/login');
                        if (mounted) _load();
                      },
                      child: const Text('Sign in'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _load,
              child: _loading
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        Center(child: CircularProgressIndicator()),
                      ],
                    )
                  : _error != null && _items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(24),
                          children: [
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.roseFg,
                              ),
                            ),
                          ],
                        )
                      : _items.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
                              children: [
                                Icon(
                                  Icons.notifications_none_rounded,
                                  size: 42,
                                  color: AppColors.chevron,
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'No job alerts',
                                  textAlign: TextAlign.center,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.foreground,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'When admin posts jobs near your pincode, they’ll show up here. Turn on Nearby job alerts in Settings to get notified.',
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontSize: 14,
                                    height: 1.5,
                                    color: AppColors.mutedForeground,
                                  ),
                                ),
                              ],
                            )
                          : ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: ClampingScrollPhysics(),
                              ),
                              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                              itemCount: _items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final note = _items[index];
                                return Material(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => _openNotification(note),
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(
                                        14,
                                        14,
                                        14,
                                        14,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: note.read
                                              ? AppColors.fieldBorder
                                              : AppColors.primary
                                                  .withValues(alpha: 0.35),
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: note.read
                                                  ? const Color(0xFFF1F5F9)
                                                  : AppColors.primarySubtle,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Icon(
                                              Icons.work_outline_rounded,
                                              size: 20,
                                              color: note.read
                                                  ? AppColors.mutedForeground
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
                                                  note.title,
                                                  style: textTheme.titleSmall
                                                      ?.copyWith(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.foreground,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  [
                                                    note.company,
                                                    if (note.placeLabel
                                                        .isNotEmpty)
                                                      note.placeLabel,
                                                    if (note.distanceKm > 0)
                                                      '${note.distanceKm.toStringAsFixed(note.distanceKm < 10 ? 1 : 0)} km away',
                                                  ].where((s) => s.isNotEmpty).join(
                                                        ' · ',
                                                      ),
                                                  style: textTheme.bodySmall
                                                      ?.copyWith(
                                                    fontSize: 12,
                                                    height: 1.4,
                                                    color: AppColors
                                                        .mutedForeground,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (!note.read)
                                            Container(
                                              width: 8,
                                              height: 8,
                                              margin: const EdgeInsets.only(
                                                left: 8,
                                                top: 6,
                                              ),
                                              decoration: const BoxDecoration(
                                                color: AppColors.primary,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
    );
  }
}
