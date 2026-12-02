import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../constants.dart';
import '../theme/app_colors.dart';
import 'gigkaro_logo.dart';

/// Sticky product header — matches the web `.main-header` SaaS bar.
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppHeader({
    super.key,
    this.onFindJobs,
    this.onProfile,
    this.onJobAlerts,
    this.jobAlertsUnread = 0,
  });

  final VoidCallback? onFindJobs;
  final VoidCallback? onProfile;
  final VoidCallback? onJobAlerts;
  final int jobAlertsUnread;

  static const double _toolbarHeight = 64;
  static const double _borderHeight = 1;

  @override
  Size get preferredSize =>
      const Size.fromHeight(_toolbarHeight + _borderHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: AppHeader._toolbarHeight,
      centerTitle: false,
      titleSpacing: 18,
      backgroundColor: const Color(0xEFFFFFFF),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: const GigKaroLogo(fontSize: 31, fontWeight: FontWeight.w600),
      actions: [
        IconButton(
          tooltip: 'Job alerts',
          onPressed: onJobAlerts,
          icon: Badge(
            isLabelVisible: jobAlertsUnread > 0,
            label: Text(
              jobAlertsUnread > 99 ? '99+' : '$jobAlertsUnread',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            child: const Icon(Icons.notifications_none_rounded, size: 22),
          ),
          color: AppColors.foreground,
        ),
        IconButton(
          tooltip: 'Menu',
          onPressed: () => _openMenuSheet(context),
          icon: const Icon(Icons.menu_rounded, size: 22),
          color: AppColors.foreground,
        ),
        const SizedBox(width: 6),
      ],
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(AppHeader._borderHeight),
        child: Divider(
          height: AppHeader._borderHeight,
          thickness: AppHeader._borderHeight,
          color: AppColors.hairline,
        ),
      ),
    );
  }

  void _openMenuSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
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
                    AppConstants.appName,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),
                _MenuTile(
                  icon: Icons.work_outline,
                  label: 'Find Jobs',
                  onTap: () {
                    Navigator.pop(ctx);
                    onFindJobs?.call();
                  },
                ),
                _MenuTile(
                  icon: Icons.grid_view_outlined,
                  label: 'Categories',
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/categories');
                  },
                ),
                _MenuTile(
                  icon: Icons.location_on_outlined,
                  label: 'Locations',
                  onTap: () {
                    Navigator.pop(ctx);
                    context.push('/locations');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary, size: 22),
      title: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios_rounded,
        size: 14,
        color: AppColors.mutedForeground,
      ),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }
}
