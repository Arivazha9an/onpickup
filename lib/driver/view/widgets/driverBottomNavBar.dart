import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

// ── Bottom Nav Items Definition ──────────────────────────────────────────────

class DriverNavItem {
  final IconData icon;
  final String label;
  const DriverNavItem(this.icon, this.label);
}

const driverNavItems = [
  DriverNavItem(Icons.home_rounded, 'Home'),
  DriverNavItem(Icons.route_rounded, 'Rides'),
  DriverNavItem(Icons.account_balance_wallet_rounded, 'Wallet'),
  DriverNavItem(Icons.person_outline_rounded, 'Profile'),
];

// ─────────────────────────────────────────────────────────────────────────────
// Driver Bottom Navigation Bar
// ─────────────────────────────────────────────────────────────────────────────

class DriverBottomNavBar extends StatelessWidget {
  final RxInt selectedIndex;
  final Function(int) onTabChanged;

  const DriverBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bot = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bot + 14),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: isDark
                ? Colors.white.withOpacity(0.06)
                : Colors.black.withOpacity(0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: isDark
                  ? Colors.black.withOpacity(0.5)
                  : Colors.black.withOpacity(0.08),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Obx(() => Row(
              children: List.generate(
                driverNavItems.length,
                    (i) => _buildNavItem(i, isDark, theme),
              ),
            )),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, bool isDark, ThemeData theme) {
    final active = selectedIndex.value == index;
    final item = driverNavItems[index];

    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTabChanged(index);
        },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 380),
          curve: Curves.fastOutSlowIn,
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: active
                ? (isDark
                ? Colors.white.withOpacity(0.08)
                : Colors.black.withOpacity(0.05))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 1.0, end: active ? 1.18 : 1.0),
                duration: const Duration(milliseconds: 400),
                curve: Curves.elasticOut,
                builder: (context, scale, child) =>
                    Transform.scale(scale: scale, child: child),
                child: Icon(
                  item.icon,
                  size: 22,
                  color: active
                      ? (isDark ? Colors.white : Colors.black)
                      : (isDark
                      ? Colors.white.withOpacity(0.4)
                      : Colors.black.withOpacity(0.35)),
                ),
              ),
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOut,
                style: theme.textTheme.labelSmall!.copyWith(
                  fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                  letterSpacing: active ? 0.1 : 0,
                  color: active
                      ? (isDark ? Colors.white : Colors.black)
                      : (isDark
                      ? Colors.white.withOpacity(0.4)
                      : Colors.black.withOpacity(0.35)),
                ),
                child: Text(item.label, textAlign: TextAlign.center),
              ),
              const SizedBox(height: 3),
            ],
          ),
        ),
      ),
    );
  }
}