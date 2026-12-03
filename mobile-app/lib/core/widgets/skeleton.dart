import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Soft shimmer bone used across loading surfaces.
class SkeletonBone extends StatefulWidget {
  const SkeletonBone({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<SkeletonBone> createState() => _SkeletonBoneState();
}

class _SkeletonBoneState extends State<SkeletonBone>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: LinearGradient(
              begin: Alignment(-1.4 + 2.8 * _controller.value, 0),
              end: Alignment(-0.2 + 2.8 * _controller.value, 0),
              colors: const [
                Color(0xFFEEF2F7),
                Color(0xFFF7F9FC),
                Color(0xFFEEF2F7),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Full-screen SaaS-style home skeleton shown while bootstrap / network loads.
class HomeSkeletonScreen extends StatefulWidget {
  const HomeSkeletonScreen({super.key});

  @override
  State<HomeSkeletonScreen> createState() => _HomeSkeletonScreenState();
}

class _HomeSkeletonScreenState extends State<HomeSkeletonScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
          physics: const NeverScrollableScrollPhysics(),
          children: [
            Row(
              children: [
                const SkeletonBone(width: 120, height: 28, radius: 8),
                const Spacer(),
                const SkeletonBone(width: 64, height: 32, radius: 8),
                const SizedBox(width: 8),
                const SkeletonBone(width: 88, height: 32, radius: 8),
              ],
            ),
            const SizedBox(height: 36),
            const SkeletonBone(width: 180, height: 10, radius: 4),
            const SizedBox(height: 18),
            const SkeletonBone(width: 260, height: 36, radius: 8),
            const SizedBox(height: 10),
            const SkeletonBone(width: 220, height: 36, radius: 8),
            const SizedBox(height: 18),
            const SkeletonBone(height: 48, radius: 10),
            const SizedBox(height: 10),
            const SkeletonBone(height: 48, radius: 10),
            const SizedBox(height: 12),
            const SkeletonBone(width: 140, height: 14, radius: 6),
            const SizedBox(height: 28),
            const SkeletonBone(width: 160, height: 12, radius: 4),
            const SizedBox(height: 12),
            const SkeletonBone(width: 240, height: 22, radius: 6),
            const SizedBox(height: 18),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.95,
              children: List.generate(
                4,
                (_) => Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE6EBF2)),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBone(width: 40, height: 40, radius: 10),
                      Spacer(),
                      SkeletonBone(width: 90, height: 14, radius: 6),
                      SizedBox(height: 8),
                      SkeletonBone(height: 10, radius: 4),
                      SizedBox(height: 6),
                      SkeletonBone(width: 70, height: 10, radius: 4),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One job-card sized skeleton (for embedding under Jobs filters).
class JobCardSkeleton extends StatelessWidget {
  const JobCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonBone(width: 44, height: 44, radius: 12),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBone(width: 160, height: 14, radius: 6),
                    SizedBox(height: 8),
                    SkeletonBone(width: 100, height: 11, radius: 5),
                  ],
                ),
              ),
              SkeletonBone(width: 52, height: 22, radius: 6),
            ],
          ),
          SizedBox(height: 14),
          SkeletonBone(height: 1, radius: 1),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: SkeletonBone(height: 12, radius: 5)),
              SizedBox(width: 16),
              SkeletonBone(width: 64, height: 14, radius: 5),
            ],
          ),
        ],
      ),
    );
  }
}

/// Non-scrolling job card skeletons — sits under the Jobs filter header.
class JobsSkeletonCards extends StatelessWidget {
  const JobsSkeletonCards({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
      child: Column(
        children: [
          for (var i = 0; i < itemCount; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            const JobCardSkeleton(),
          ],
        ],
      ),
    );
  }
}

/// Compact list skeleton for Jobs / Saved screens.
class JobsSkeletonList extends StatefulWidget {
  const JobsSkeletonList({super.key, this.itemCount = 5});

  final int itemCount;

  @override
  State<JobsSkeletonList> createState() => _JobsSkeletonListState();
}

class _JobsSkeletonListState extends State<JobsSkeletonList> {
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      itemCount: widget.itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => const JobCardSkeleton(),
    );
  }
}

/// Profile hub skeleton — greeting, banner, stats, nav rows.
class ProfileSkeleton extends StatefulWidget {
  const ProfileSkeleton({super.key});

  @override
  State<ProfileSkeleton> createState() => _ProfileSkeletonState();
}

class _ProfileSkeletonState extends State<ProfileSkeleton> {
  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
      children: [
        const SkeletonBone(width: 120, height: 10, radius: 4),
        const SizedBox(height: 12),
        const SkeletonBone(width: 180, height: 28, radius: 8),
        const SizedBox(height: 10),
        const SkeletonBone(height: 14, radius: 6),
        const SizedBox(height: 8),
        const SkeletonBone(width: 220, height: 14, radius: 6),
        const SizedBox(height: 22),
        Container(
          height: 108,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.cardBorder),
          ),
          padding: const EdgeInsets.all(16),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBone(width: 140, height: 14, radius: 6),
              SizedBox(height: 12),
              SkeletonBone(height: 12, radius: 5),
              SizedBox(height: 8),
              SkeletonBone(width: 180, height: 12, radius: 5),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Row(
          children: [
            Expanded(child: _StatBone()),
            SizedBox(width: 10),
            Expanded(child: _StatBone()),
            SizedBox(width: 10),
            Expanded(child: _StatBone()),
          ],
        ),
        const SizedBox(height: 24),
        const SkeletonBone(width: 100, height: 10, radius: 4),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.cardBorder),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: const Column(
            children: [
              _NavBone(),
              SizedBox(height: 8),
              _NavBone(),
              SizedBox(height: 8),
              _NavBone(),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatBone extends StatefulWidget {
  const _StatBone();

  @override
  State<_StatBone> createState() => _StatBoneState();
}

class _StatBoneState extends State<_StatBone> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBone(width: 18, height: 18, radius: 5),
          SizedBox(height: 12),
          SkeletonBone(width: 36, height: 18, radius: 6),
          SizedBox(height: 8),
          SkeletonBone(width: 54, height: 10, radius: 4),
        ],
      ),
    );
  }
}

class _NavBone extends StatefulWidget {
  const _NavBone();

  @override
  State<_NavBone> createState() => _NavBoneState();
}

class _NavBoneState extends State<_NavBone> {
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SkeletonBone(width: 36, height: 36, radius: 8),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBone(width: 120, height: 12, radius: 5),
                SizedBox(height: 8),
                SkeletonBone(height: 10, radius: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
