import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/gigkaro_logo.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late final Future<PackageInfo> _packageInfoFuture =
      PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 0,
        title: Text(
          'About ${AppConstants.appName}',
          style: textTheme.titleLarge?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: AppColors.foreground,
          ),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
        children: [
          const _HeroBlock(),
          const SizedBox(height: 22),
          const _MissionCard(),
          const SizedBox(height: 26),
          _SectionTitle(
            icon: Icons.lightbulb_outline_rounded,
            title: 'What is ${AppConstants.appName}?',
          ),
          const SizedBox(height: 10),
          Text(
            '${AppConstants.appName} is a job discovery platform that helps people find local, part-time, and flexible work opportunities near them. '
            'Whether you are looking for short-term gigs or regular part-time jobs, ${AppConstants.appName} makes it easier to discover opportunities that fit your schedule and location.',
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 14.5,
              height: 1.55,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 26),
          const _SectionTitle(
            icon: Icons.star_outline_rounded,
            title: 'Why GigKaro?',
          ),
          const SizedBox(height: 12),
          const _WhyList(
            items: [
              'Local and part-time job opportunities',
              'Easy job discovery',
              'Simple application experience',
              'Relevant job recommendations',
              'Convenient access to opportunities',
            ],
          ),
          const SizedBox(height: 28),
          const _QuoteBanner(),
          const SizedBox(height: 28),
          const _SectionTitle(
            icon: Icons.grid_view_rounded,
            title: 'Key Features',
          ),
          const SizedBox(height: 14),
          const _FeaturesGrid(
            items: [
              _FeatureItem(
                icon: Icons.location_on_outlined,
                label: 'Local Job\nDiscovery',
              ),
              _FeatureItem(
                icon: Icons.access_time_rounded,
                label: 'Part-Time\nOpportunities',
              ),
              _FeatureItem(
                icon: Icons.smartphone_rounded,
                label: 'Easy Job\nApplications',
              ),
              _FeatureItem(
                icon: Icons.star_border_rounded,
                label: 'Job\nRecommendations',
              ),
              _FeatureItem(
                icon: Icons.notifications_none_rounded,
                label: 'Application\nUpdates',
              ),
              _FeatureItem(
                icon: Icons.groups_outlined,
                label: 'Job Seeker-Friendly\nExperience',
              ),
            ],
          ),
          const SizedBox(height: 28),
          const _SectionTitle(
            icon: Icons.handshake_outlined,
            title: 'Our Values',
          ),
          const SizedBox(height: 14),
          const _ValuesRow(
            items: [
              _ValueItem(
                icon: Icons.balance_rounded,
                label: 'Equal\nOpportunity',
              ),
              _ValueItem(
                icon: Icons.verified_user_outlined,
                label: 'Transparency',
              ),
              _ValueItem(
                icon: Icons.favorite_border_rounded,
                label: 'Trust',
              ),
              _ValueItem(
                icon: Icons.lightbulb_outline_rounded,
                label: 'Innovation',
              ),
              _ValueItem(
                icon: Icons.accessibility_new_rounded,
                label: 'Accessibility',
              ),
            ],
          ),
          const SizedBox(height: 28),
          const _SectionTitle(
            icon: Icons.mail_outline_rounded,
            title: 'Contact & Support',
          ),
          const SizedBox(height: 12),
          _SupportList(
            items: [
              _SupportItem(
                icon: Icons.phone_outlined,
                label: 'Contact Us',
                onTap: () => _showInfoSheet(
                  context,
                  title: 'Contact Us',
                  body:
                      'Reach the GigKaro team at support@gigkaro.com or visit www.gigkaro.in/contact.',
                ),
              ),
              _SupportItem(
                icon: Icons.headset_mic_outlined,
                label: 'Help & Support',
                onTap: () => _showInfoSheet(
                  context,
                  title: 'Help & Support',
                  body:
                      'Need help with applications, profile or alerts? Email support@gigkaro.com and we’ll get back to you.',
                ),
              ),
              _SupportItem(
                icon: Icons.description_outlined,
                label: 'Terms & Conditions',
                onTap: () => _showInfoSheet(
                  context,
                  title: 'Terms & Conditions',
                  body:
                      'By using GigKaro you agree to use the app to find and apply for gig jobs honestly, keep your profile details accurate, and never pay anyone for a job listing on GigKaro.\n\n'
                      'Full terms are available at www.gigkaro.in/terms.',
                ),
              ),
              _SupportItem(
                icon: Icons.shield_outlined,
                label: 'Privacy Policy',
                onTap: () => _showInfoSheet(
                  context,
                  title: 'Privacy Policy',
                  body:
                      'We use your mobile number and location preferences to show nearby openings and send job alerts you opt into. '
                      'We never sell your personal data.\n\n'
                      'Read the full policy at www.gigkaro.in/privacy.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          FutureBuilder<PackageInfo>(
            future: _packageInfoFuture,
            builder: (context, snapshot) {
              final info = snapshot.data;
              final version = info == null
                  ? '…'
                  : 'v${info.version} (${info.buildNumber})';
              return _VersionBanner(version: version);
            },
          ),
          const SizedBox(height: 18),
          Text(
            'Made with ❤️ by the ${AppConstants.appName} Team',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 13,
              height: 1.4,
              color: AppColors.hint,
            ),
          ),
        ],
      ),
    );
  }

  static void _showInfoSheet(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        final textTheme = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.foreground,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  body,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Got it'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroBlock extends StatelessWidget {
  const _HeroBlock();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        const GigKaroLogo(fontSize: 36),
        const SizedBox(height: 8),
        Text(
          'Find Local Gigs. Earn More.',
          textAlign: TextAlign.center,
          style: textTheme.titleMedium?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 18),
        const _HeroIllustration(),
      ],
    );
  }
}

class _HeroIllustration extends StatelessWidget {
  const _HeroIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFF3F8FF),
                        Color(0xFFE4EFFF),
                        Color(0xFFD7E8FF),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(painter: _CityscapePainter()),
              ),
              const Positioned(
                top: 22,
                left: 28,
                child: _FloatingBadge(
                  icon: Icons.work_outline_rounded,
                  color: AppColors.primary,
                ),
              ),
              const Positioned(
                top: 36,
                right: 30,
                child: _FloatingBadge(
                  icon: Icons.location_on_rounded,
                  color: Color(0xFF3D8BFF),
                ),
              ),
              Positioned(
                bottom: 18,
                child: Container(
                  width: 118,
                  height: 118,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.55),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.8),
                      width: 3,
                    ),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    size: 72,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Positioned(
                bottom: 34,
                right: constraints.maxWidth * 0.18,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.thumb_up_alt_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FloatingBadge extends StatelessWidget {
  const _FloatingBadge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }
}

class _CityscapePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9EC0EF).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(0, size.height * 0.62)
      ..lineTo(size.width * 0.08, size.height * 0.62)
      ..lineTo(size.width * 0.08, size.height * 0.42)
      ..lineTo(size.width * 0.16, size.height * 0.42)
      ..lineTo(size.width * 0.16, size.height * 0.55)
      ..lineTo(size.width * 0.24, size.height * 0.55)
      ..lineTo(size.width * 0.24, size.height * 0.34)
      ..lineTo(size.width * 0.34, size.height * 0.34)
      ..lineTo(size.width * 0.34, size.height * 0.48)
      ..lineTo(size.width * 0.42, size.height * 0.48)
      ..lineTo(size.width * 0.42, size.height * 0.28)
      ..lineTo(size.width * 0.52, size.height * 0.28)
      ..lineTo(size.width * 0.52, size.height * 0.46)
      ..lineTo(size.width * 0.62, size.height * 0.46)
      ..lineTo(size.width * 0.62, size.height * 0.36)
      ..lineTo(size.width * 0.72, size.height * 0.36)
      ..lineTo(size.width * 0.72, size.height * 0.52)
      ..lineTo(size.width * 0.82, size.height * 0.52)
      ..lineTo(size.width * 0.82, size.height * 0.40)
      ..lineTo(size.width * 0.92, size.height * 0.40)
      ..lineTo(size.width * 0.92, size.height * 0.58)
      ..lineTo(size.width, size.height * 0.58)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, paint);

    final soft = Paint()
      ..color = const Color(0xFF7AA8E8).withValues(alpha: 0.18)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.18,
          size.height * 0.18,
          size.width * 0.64,
          size.height * 0.22,
        ),
        const Radius.circular(40),
      ),
      soft,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MissionCard extends StatelessWidget {
  const _MissionCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD6E6FF)),
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.track_changes_rounded,
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Our Mission',
            style: textTheme.titleMedium?.copyWith(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'To make job opportunities accessible to everyone by connecting local talent with meaningful work through technology.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              height: 1.55,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: textTheme.titleMedium?.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: AppColors.foreground,
            ),
          ),
        ),
      ],
    );
  }
}

class _WhyList extends StatelessWidget {
  const _WhyList({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item,
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 14.5,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _QuoteBanner extends StatelessWidget {
  const _QuoteBanner();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      height: 108,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFEAF3FF),
            Color(0xFFD8E8FF),
          ],
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _CityscapePainter()),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              '“Together, let’s build a better working future.”',
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                height: 1.4,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureItem {
  const _FeatureItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class _FeaturesGrid extends StatelessWidget {
  const _FeaturesGrid({required this.items});

  final List<_FeatureItem> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GridView.builder(
      itemCount: items.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.92,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return Container(
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceSecondary,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.locationsBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.icon, size: 26, color: AppColors.primary),
              const SizedBox(height: 10),
              Text(
                item.label,
                textAlign: TextAlign.center,
                style: textTheme.labelMedium?.copyWith(
                  fontSize: 12,
                  height: 1.25,
                  fontWeight: FontWeight.w600,
                  color: AppColors.foreground,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ValueItem {
  const _ValueItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class _ValuesRow extends StatelessWidget {
  const _ValuesRow({required this.items});

  final List<_ValueItem> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        for (final item in items)
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(item.icon, size: 22, color: AppColors.primary),
                ),
                const SizedBox(height: 8),
                Text(
                  item.label,
                  textAlign: TextAlign.center,
                  style: textTheme.labelSmall?.copyWith(
                    fontSize: 10.5,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SupportItem {
  const _SupportItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _SupportList extends StatelessWidget {
  const _SupportList({required this.items});

  final List<_SupportItem> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            InkWell(
              onTap: items[i].onTap,
              borderRadius: BorderRadius.vertical(
                top: i == 0 ? const Radius.circular(14) : Radius.zero,
                bottom: i == items.length - 1
                    ? const Radius.circular(14)
                    : Radius.zero,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Row(
                  children: [
                    Icon(items[i].icon, size: 22, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        items[i].label,
                        style: textTheme.titleSmall?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.foreground,
                        ),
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
            if (i < items.length - 1)
              const Divider(height: 1, color: AppColors.divider),
          ],
        ],
      ),
    );
  }
}

class _VersionBanner extends StatelessWidget {
  const _VersionBanner({required this.version});

  final String version;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.primary,
          ),
          const SizedBox(width: 8),
          Text(
            '${AppConstants.appName} App Version $version',
            style: textTheme.labelLarge?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
