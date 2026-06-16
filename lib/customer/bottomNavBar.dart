import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'bottombarController.dart';


// ─────────────────────────────────────────────────────────────────────────────
// BOTTOM NAVIGATION BAR
// ─────────────────────────────────────────────────────────────────────────────

class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({super.key});

  @override
  Widget build(BuildContext context) {
    final bot = MediaQuery.of(context).padding.bottom;
    final screenH = MediaQuery.of(context).size.height;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = _AppColors.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: bot + screenH * 0.018),
      child: Container(
        margin: EdgeInsets.symmetric(
          horizontal: MediaQuery.of(context).size.width * 0.05,
        ),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.black.withValues(alpha: 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.5)
                  : Colors.black.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Row(
              children: [
                _NavItem(icon: Icons.home_rounded, label: 'Home', index: 0),
                _NavItem(icon: Icons.grid_view_rounded, label: 'Services', index: 1),
                _NavItem(icon: Icons.receipt_long_rounded, label: 'Activity', index: 2),
                _NavItem(icon: Icons.person_outline_rounded, label: 'Account', index: 3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// NAV ITEM
// ─────────────────────────────────────────────────────────────────────────────

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<BottomNavController>();
    final isDark = Theme.of(context).colorScheme.brightness == Brightness.dark;

    return Obx(() {
      final active = controller.selectedIndex.value == index;
      return Expanded(
        child: GestureDetector(
          onTap: () => controller.changeTab(index),
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 380),
            curve: Curves.fastOutSlowIn,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: active
                  ? (isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.05))
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 1.0, end: active ? 1.18 : 1.0),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.elasticOut,
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Icon(
                    icon,
                    size: 22,
                    color: active
                        ? (isDark ? Colors.white : Colors.black)
                        : (isDark
                        ? Colors.white.withValues(alpha: 0.4)
                        : Colors.black.withValues(alpha: 0.35)),
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 280),
                  style: Theme.of(context).textTheme.labelSmall!.copyWith(
                    fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                    letterSpacing: active ? 0.1 : 0,
                    color: active
                        ? (isDark ? Colors.white : Colors.black)
                        : (isDark
                        ? Colors.white.withValues(alpha: 0.4)
                        : Colors.black.withValues(alpha: 0.35)),
                  ),
                  child: Text(label, textAlign: TextAlign.center),
                ),
                const SizedBox(height: 3),
              ],
            ),
          ),
        ),
      );
    });
  }
}

// ── Internal AppColors reference (same pattern as main) ──────────────────────
// Import your actual app_colors.dart instead of this when integrating.

class _AppColors {
  final Color bg, sheet, card, surface, surface2, divider, stroke;
  final Color t1, t2, t3;
  const _AppColors({
    required this.bg, required this.sheet, required this.card,
    required this.surface, required this.surface2, required this.divider,
    required this.stroke, required this.t1, required this.t2, required this.t3,
  });
  factory _AppColors.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark) {
      return const _AppColors(
        bg: Color(0xFF0F1012), sheet: Color(0xFF161719), card: Color(0xFF1C1E21),
        surface: Color(0xFF222428), surface2: Color(0xFF292C31),
        divider: Color(0xFF2A2D32), stroke: Color(0xFF32363D),
        t1: Color(0xFFE8EAED), t2: Color(0xFF8E9199), t3: Color(0xFF555961),
      );
    }
    return const _AppColors(
      bg: Color(0xFFF5F5F7), sheet: Color(0xFFFFFFFF), card: Color(0xFFFFFFFF),
      surface: Color(0xFFF0F0F2), surface2: Color(0xFFE8E8EC),
      divider: Color(0xFFE0E0E0), stroke: Color(0xFFD0D0D5),
      t1: Color(0xFF111111), t2: Color(0xFF555555), t3: Color(0xFF999999),
    );
  }
}