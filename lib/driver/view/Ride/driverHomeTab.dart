import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/customer/controller/ride/controller/profile_controller.dart';
import 'package:onpick/customer/controller/ride/controller/profile_update.dart';
import 'package:onpick/driver/controller/ride/driver_dashboard_controller.dart';
import 'package:onpick/driver/view/Ride/NotificationsScreen.dart';
import 'package:onpick/driver/view/Ride/WalletScreen.dart';
import 'package:onpick/driver/view/Ride/incoming_list.dart';
import 'package:onpick/driver/view/widgets/commonWidget.dart';
import '../widgets/skeleton_widgets.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Driver Home Tab Screen
// ─────────────────────────────────────────────────────────────────────────────

class DriverHomeTab extends StatefulWidget {
  const DriverHomeTab({super.key});

  @override
  State<DriverHomeTab> createState() => _DriverHomeTabState();
}

class _DriverHomeTabState extends State<DriverHomeTab>
    with SingleTickerProviderStateMixin {
  final DriverDashboardController c = Get.find<DriverDashboardController>();
  final ProfileController profileC = Get.find<ProfileController>();
  final UpdateProfileController updateProfileController =
  Get.find<UpdateProfileController>();

  // ── Online toggle glow animation ──────────────────────────────────────────
  late AnimationController _onlineToggleController;
  late Animation<double> _onlineGlowAnim;

  // ── Refresh state ─────────────────────────────────────────────────────────
  final RxBool _isRefreshing = false.obs;
  final RxBool _isStatsRefreshing = false.obs;

  // @override
  // void initState() {
  //   super.initState();
  //   _onlineToggleController = AnimationController(
  //     vsync: this,
  //     duration: const Duration(milliseconds: 1200),
  //   )..repeat(reverse: true);
  //   _onlineGlowAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
  //     CurvedAnimation(
  //         parent: _onlineToggleController, curve: Curves.easeInOut),
  //   );
  // }
  @override
  void initState() {
    super.initState();

    _onlineToggleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _onlineGlowAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _onlineToggleController, curve: Curves.easeInOut),
    );

    // ── Auto-fetch on screen open ──────────────────────────────────────────
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshDashboard();
    });

    // ── Auto-refresh stats when filter changes ─────────────────────────────
    ever(c.activeFilter, (String filter) {
      if (!_isStatsRefreshing.value) _refreshStats();
    });

    // ── Auto-refresh stats when driver goes online/offline ─────────────────
    ever(c.isOnline, (_) {
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) _refreshStats();
      });
    });
  }

  @override
  void dispose() {
    _onlineToggleController.dispose();
    super.dispose();
  }

  // ── Full dashboard refresh ─────────────────────────────────────────────────
  Future<void> _refreshDashboard() async {
    if (_isRefreshing.value) return;
    _isRefreshing.value = true;
    try {
      await Future.wait([
        profileC.fetchProfile(),
        c.fetchStats(c.activeFilter.value),
      ]);
    } catch (_) {
    } finally {
      _isRefreshing.value = false;
    }
  }

  // ── Stats-only refresh ─────────────────────────────────────────────────────
  Future<void> _refreshStats() async {
    if (_isStatsRefreshing.value) return;
    _isStatsRefreshing.value = true;
    try {
      await c.fetchStats(c.activeFilter.value);
    } catch (_) {
    } finally {
      _isStatsRefreshing.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: _refreshDashboard,
      color: kPrimaryColor,
      backgroundColor: theme.cardColor,
      strokeWidth: 2.5,
      displacement: 60,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(theme),
            const SizedBox(height: 28),
            _buildOnlineCard(theme),
            const SizedBox(height: 28),
            Obx(() {
              final isOnline = c.isOnline.value;
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.2),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: isOnline
                    ? Padding(
                  key: const ValueKey("search_btn"),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildSearchButton(
                    onTap: () => Get.to(() => IncomingRideList()),
                    text: "Search Nearby Requests",
                  ),
                )
                    : const SizedBox(key: ValueKey("empty")),
              );
            }),
            const SizedBox(height: 18),
            Text(
              "Your Services",
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            _buildServiceGrid(theme),
            const SizedBox(height: 28),
            _buildStatsCard(theme),
            const SizedBox(height: 28),
            _buildMotivationalBanner(theme),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Header
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildHeader(ThemeData theme) {
    final t1 = theme.colorScheme.onSurface;
    final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
    final card = theme.cardColor;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              Builder(
                builder: (ctx) => GestureDetector(
                  onTap: () => Scaffold.of(ctx).openDrawer(),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          kPrimaryColor.withOpacity(0.6),
                          kPrimaryColor
                        ],
                      ),
                    ),
                    child: Obx(() {
                      final imageUrl =
                          updateProfileController.profilePhotoUrl.value;
                      if (imageUrl.isEmpty) {
                        return CircleAvatar(
                          radius: 22,
                          backgroundColor: card,
                          child: Icon(Icons.person, color: t2, size: 26),
                        );
                      }
                      return CachedNetworkImage(
                        imageUrl: imageUrl,
                        imageBuilder: (context, imageProvider) => CircleAvatar(
                            radius: 22, backgroundImage: imageProvider),
                        placeholder: (context, url) => CircleAvatar(
                          radius: 22,
                          backgroundColor: card,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: kPrimaryColor),
                        ),
                        errorWidget: (context, url, error) => CircleAvatar(
                          radius: 22,
                          backgroundColor: card,
                          child: Icon(Icons.person, color: t2, size: 24),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _greeting(),
                      style:
                      theme.textTheme.bodySmall?.copyWith(color: t2),
                    ),
                    Obx(() {
                      final profile = profileC.profile.value;
                      if (profile == null) return const SizedBox.shrink();
                      return Text(
                        profile.name,
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: t1),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            GlassIconButton(
              icon: Icons.account_balance_wallet_rounded,
              onTap: () => Get.to(() => WalletScreen()),
            ),
            const SizedBox(width: 10),
            GlassIconButton(
              icon: Icons.notifications_none_rounded,
              onTap: () => Get.to(() => NotificationsScreen()),
              showDot: true,
            ),
          ],
        ),
      ],
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return "Good Morning ☀️";
    if (h < 17) return "Good Afternoon 🌤️";
    return "Good Evening 🌙";
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Online Card
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildOnlineCard(ThemeData theme) {
    return Obx(() {
      final isOnline = c.isOnline.value;
      return AnimatedBuilder(
        animation: _onlineGlowAnim,
        builder: (_, child) => Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            color: theme.cardColor,
            boxShadow: [
              BoxShadow(
                color: isOnline
                    ? Colors.green
                    .withOpacity(0.18 * _onlineGlowAnim.value)
                    : theme.shadowColor.withOpacity(0.1),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
            border: Border.all(
              color: isOnline
                  ? Colors.green
                  .withOpacity(0.3 * _onlineGlowAnim.value)
                  : theme.dividerColor.withOpacity(0.5),
              width: 1.5,
            ),
          ),
          child: child,
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:
                isOnline ? Colors.greenAccent : Colors.red.shade400,
                boxShadow: [
                  BoxShadow(
                    color: (isOnline ? Colors.green : Colors.red)
                        .withOpacity(0.5),
                    blurRadius: 8,
                  )
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Status",
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: Colors.grey.shade500),
                  ),
                  const SizedBox(height: 3),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, anim) => SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.5),
                        end: Offset.zero,
                      ).animate(CurvedAnimation(
                          parent: anim, curve: Curves.easeOut)),
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Obx(() {
                      if (c.isLoading.value) {
                        return Text(
                          "Connecting...",
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: Colors.orange,
                          ),
                        );
                      }
                      return Text(
                        c.isOnline.value
                            ? "You're Online "
                            : "You're Offline ",
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: Colors.grey,
                        ),
                      );
                    }),
                  ),
                  Text(
                    isOnline
                        ? "You can receive ride & parcel requests"
                        : "Toggle to start accepting requests",
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            AnimatedToggle(
              value: isOnline,
              onChanged: (val) {
                if (!c.isLoading.value) c.toggleOnline(val);
              },
            ),
          ],
        ),
      );
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Service Grid
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildServiceGrid(ThemeData theme) {
    final services = [
      ServiceDef(Icons.local_taxi, "Ride", kPrimaryColor, c.rideSelected,
          c.rideEnabled),
      ServiceDef(Icons.fastfood_rounded, "Food", Colors.green,
          c.foodSelected, c.foodEnabled),
      ServiceDef(Icons.inventory_2_rounded, "Parcel", Colors.orange,
          c.parcelSelected, c.parcelEnabled),
      ServiceDef(Icons.directions_car_filled, "Rental", Colors.blue,
          c.rentalSelected, c.rentalEnabled),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.35,
      ),
      itemCount: services.length,
      itemBuilder: (_, i) {
        final s = services[i];
        return RichServiceCard(
          icon: s.icon,
          title: s.title,
          color: s.color,
          selected: s.selected,
          onTap: () => c.toggleService(s.selected, enabled: s.enabled),
          theme: theme,
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Stats Card
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildStatsCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        color: theme.cardColor,
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.12),
            blurRadius: 28,
            offset: const Offset(0, 10),
          )
        ],
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "Performance",
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 6),
              Obx(() => GestureDetector(
                onTap: _refreshStats,
                child: AnimatedRotation(
                  turns: (_isStatsRefreshing.value || _isRefreshing.value) ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 600),
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: (_isStatsRefreshing.value || _isRefreshing.value)
                        ? kPrimaryColor
                        : Colors.grey.shade400,
                  ),
                ),
              )),
              const SizedBox(width: 4),
              Expanded(
                child: Obx(() => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: ['today', 'week', 'month'].map((f) {
                      final active = c.activeFilter.value == f;
                      final label = f == 'today'
                          ? 'Today'
                          : f == 'week'
                          ? 'Week'
                          : 'Month';
                      return GestureDetector(
                        onTap: () => c.fetchStats(f),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: active
                                ? kPrimaryColor.withOpacity(0.15)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: active
                                  ? kPrimaryColor.withOpacity(0.5)
                                  : theme.dividerColor,
                            ),
                          ),
                          child: Text(
                            label,
                            style: TextStyle(
                              color: active
                                  ? kPrimaryColor
                                  : Colors.grey.shade500,
                              fontSize: 11,
                              fontWeight: active
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                )),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Obx(() {
            if (c.statsLoading.value || _isStatsRefreshing.value) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _inlineStatSkeleton(),
                    Container(
                        width: 1,
                        height: 50,
                        color: theme.dividerColor.withOpacity(0.3)),
                    _inlineStatSkeleton(),
                    Container(
                        width: 1,
                        height: 50,
                        color: theme.dividerColor.withOpacity(0.3)),
                    _inlineStatSkeleton(),
                  ],
                ),
              );
            }
            return Row(
              children: [
                Expanded(
                  child: StatItem(
                    icon: CupertinoIcons.money_dollar,
                    value:
                    "\$${c.statEarnings.value.toStringAsFixed(0)}",
                    label: "Earned",
                    color: kPrimaryColor,
                    theme: theme,
                  ),
                ),
                const StatDivider(),
                Expanded(
                  child: StatItem(
                    icon: Icons.route_rounded,
                    value: "${c.statTrips.value}",
                    label: "Trips",
                    color: Colors.blue,
                    theme: theme,
                  ),
                ),
                const StatDivider(),
                Expanded(
                  child: StatItem(
                    icon: Icons.star_rounded,
                    value: c.statRating.value.toStringAsFixed(1),
                    label: "Rating",
                    color: Colors.amber,
                    theme: theme,
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _inlineStatSkeleton() => const Column(
    children: [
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

  // ─────────────────────────────────────────────────────────────────────────
  // Motivational Banner
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildMotivationalBanner(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [
            kPrimaryColor.withOpacity(0.15),
            kPrimaryColor.withOpacity(0.05)
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: kPrimaryColor.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: kPrimaryColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.emoji_events_rounded,
                color: kPrimaryColor, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Keep it up! 🚀",
                  style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800, color: kPrimaryColor),
                ),
                const SizedBox(height: 3),
                Text(
                  "Complete 5 more trips to unlock bonus earnings today.",
                  style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade500, height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Search Button
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildSearchButton({
    VoidCallback? onTap,
    Color color = kPrimaryColor,
    String text = "Search Ride",
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onTap ?? () {},
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: color,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search, color: Colors.black),
            Text(
              text,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black),
            ),
          ],
        ),
      ),
    );
  }
}