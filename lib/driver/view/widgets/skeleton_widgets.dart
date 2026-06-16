import 'package:flutter/material.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Shimmer / Skeleton primitives
// ─────────────────────────────────────────────────────────────────────────────

class SkeletonBox extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadiusGeometry borderRadius;
  final bool isCircle;

  const SkeletonBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.isCircle = false,
  });

  const SkeletonBox.circle({super.key, required double size})
      : width = size,
        height = size,
        borderRadius = const BorderRadius.all(Radius.circular(999)),
        isCircle = true;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _anim = Tween<double>(begin: -1.5, end: 2.5).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor =
    isDark ? const Color(0xFF2A2A2A) : const Color(0xFFE0E0E0);
    final shineColor =
    isDark ? const Color(0xFF3D3D3D) : const Color(0xFFF5F5F5);

    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: widget.isCircle ? null : widget.borderRadius,
          shape: widget.isCircle ? BoxShape.circle : BoxShape.rectangle,
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            stops: const [0.0, 0.5, 1.0],
            colors: [baseColor, shineColor, baseColor],
            transform: _SlideGradientTransform(_anim.value),
          ),
        ),
      ),
    );
  }
}

class _SlideGradientTransform extends GradientTransform {
  final double slidePercent;
  const _SlideGradientTransform(this.slidePercent);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * slidePercent, 0, 0);
}

// ── Skeleton sections ────────────────────────────────────────────────────────

class SkeletonHeader extends StatelessWidget {
  const SkeletonHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SkeletonBox.circle(size: 58),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              SkeletonBox(
                  width: 80,
                  height: 11,
                  borderRadius: BorderRadius.all(Radius.circular(6))),
              SizedBox(height: 8),
              SkeletonBox(
                  width: 140,
                  height: 18,
                  borderRadius: BorderRadius.all(Radius.circular(6))),
            ],
          ),
        ),
        const SizedBox(width: 10),
        const SkeletonBox.circle(size: 46),
        const SizedBox(width: 10),
        const SkeletonBox.circle(size: 46),
      ],
    );
  }
}

class SkeletonOnlineCard extends StatelessWidget {
  const SkeletonOnlineCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: Theme.of(context).cardColor,
        border: Border.all(
            color: Theme.of(context).dividerColor.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          const SkeletonBox.circle(size: 12),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                SkeletonBox(
                    width: 50,
                    height: 11,
                    borderRadius: BorderRadius.all(Radius.circular(6))),
                SizedBox(height: 8),
                SkeletonBox(
                    width: 130,
                    height: 18,
                    borderRadius: BorderRadius.all(Radius.circular(6))),
                SizedBox(height: 6),
                SkeletonBox(
                    width: 180,
                    height: 11,
                    borderRadius: BorderRadius.all(Radius.circular(6))),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SkeletonBox(
              width: 62,
              height: 34,
              borderRadius: const BorderRadius.all(Radius.circular(17))),
        ],
      ),
    );
  }
}

class SkeletonServiceGrid extends StatelessWidget {
  const SkeletonServiceGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.35,
      ),
      itemCount: 4,
      itemBuilder: (_, __) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: Theme.of(context).cardColor,
          border: Border.all(
              color: Theme.of(context).dividerColor.withOpacity(0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            SkeletonBox(
                width: 40,
                height: 40,
                borderRadius: BorderRadius.all(Radius.circular(12))),
            Spacer(),
            SkeletonBox(
                width: 60,
                height: 14,
                borderRadius: BorderRadius.all(Radius.circular(6))),
            SizedBox(height: 6),
            SkeletonBox(
                width: 24,
                height: 3,
                borderRadius: BorderRadius.all(Radius.circular(4))),
          ],
        ),
      ),
    );
  }
}

class SkeletonStatsCard extends StatelessWidget {
  const SkeletonStatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: Theme.of(context).cardColor,
        border: Border.all(
            color: Theme.of(context).dividerColor.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SkeletonBox(
                  width: 110,
                  height: 16,
                  borderRadius: BorderRadius.all(Radius.circular(6))),
              Row(
                children: List.generate(
                  3,
                      (i) => Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: SkeletonBox(
                        width: 46,
                        height: 24,
                        borderRadius:
                        const BorderRadius.all(Radius.circular(20))),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _skeletonStatItem(),
              Container(
                  width: 1,
                  height: 50,
                  color:
                  Theme.of(context).dividerColor.withOpacity(0.3)),
              _skeletonStatItem(),
              Container(
                  width: 1,
                  height: 50,
                  color:
                  Theme.of(context).dividerColor.withOpacity(0.3)),
              _skeletonStatItem(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _skeletonStatItem() => Column(
    children: const [
      SkeletonBox.circle(size: 52),
      SizedBox(height: 10),
      SkeletonBox(
          width: 50,
          height: 18,
          borderRadius: BorderRadius.all(Radius.circular(6))),
      SizedBox(height: 4),
      SkeletonBox(
          width: 36,
          height: 11,
          borderRadius: BorderRadius.all(Radius.circular(6))),
    ],
  );
}

class SkeletonMotivationalBanner extends StatelessWidget {
  const SkeletonMotivationalBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: Theme.of(context).cardColor,
        border: Border.all(
            color: Theme.of(context).dividerColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const SkeletonBox(
              width: 50,
              height: 50,
              borderRadius: BorderRadius.all(Radius.circular(14))),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                SkeletonBox(
                    width: 90,
                    height: 14,
                    borderRadius: BorderRadius.all(Radius.circular(6))),
                SizedBox(height: 8),
                SkeletonBox(
                    width: double.infinity,
                    height: 11,
                    borderRadius: BorderRadius.all(Radius.circular(6))),
                SizedBox(height: 5),
                SkeletonBox(
                    width: 160,
                    height: 11,
                    borderRadius: BorderRadius.all(Radius.circular(6))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          SkeletonHeader(),
          SizedBox(height: 28),
          SkeletonOnlineCard(),
          SizedBox(height: 28),
          SkeletonBox(
              width: 130,
              height: 20,
              borderRadius: BorderRadius.all(Radius.circular(6))),
          SizedBox(height: 16),
          SkeletonServiceGrid(),
          SizedBox(height: 28),
          SkeletonStatsCard(),
          SizedBox(height: 28),
          SkeletonMotivationalBanner(),
          SizedBox(height: 100),
        ],
      ),
    );
  }
}