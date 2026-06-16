import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/Parcel/view/pickupMapScreen.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/customer/controller/ride/controller/profile_controller.dart';
import 'package:onpick/customer/controller/ride/controller/profile_update.dart';
import 'package:onpick/customer/controller/ride/controller/whare_to_controller.dart';
import 'package:onpick/customer/view/ProfileEditScreen.dart';
import 'package:onpick/customer/view/ProfileMainScreen.dart';
import 'package:onpick/customer/view/Ride_Booking/RideHistoryScreen.dart';
import 'package:onpick/customer/view/Ride_Booking/home.dart' hide kPrimaryColor;
import 'package:onpick/customer/view/servicesScreen.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/shared/auth/view/login.dart';
import 'package:onpick/utils/InternetChecker.dart';
import 'package:onpick/widgets/role_switcher.dart';
import '../../Parcel/controller/parcelController.dart';
import '../../unUsedCodes/model.dart';
import '../../const/appRoutes.dart';
import '../bottomNavBar.dart';
import '../bottombarController.dart';
import '../controller/ride/controller/homeController.dart';
import '../widgets.dart';
import 'Ride_Booking/NotificationScreen.dart';
import 'customDrawer.dart';


class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Ensure controllers are registered
    final homeC = Get.isRegistered<HomeController>()
        ? Get.find<HomeController>()
        : Get.put(HomeController());

    final scaffoldKey = GlobalKey<ScaffoldState>();
    final c = AppColors.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: ConnectivityChecker.checkInternetManagerWidget(
        Scaffold(
          key: scaffoldKey,
          backgroundColor: c.bg,
          drawer: CustomerDrawer(
            onCityTap: () => homeC.switchTab('rides'),
            onParcelTap: () => homeC.switchTab('parcel'),
          ),
          body: Obx(() => _getPage(context, homeC, scaffoldKey, c)),
          bottomNavigationBar: const AppBottomNavBar(),
        ),
            () {
          Navigator.pushReplacement(
              context, MaterialPageRoute(builder: (_) => const HomeScreen()));
        },
      ),
    );
  }

  Widget _getPage(
      BuildContext context,
      HomeController homeC,
      GlobalKey<ScaffoldState> scaffoldKey,
      AppColors c,
      ) {
    final navC = Get.find<BottomNavController>();
    switch (navC.selectedIndex.value) {
      case 0:
        return _HomeContent(homeC: homeC, scaffoldKey: scaffoldKey);
      case 1:
        return const ServicesScreen();
      case 2:
        return RideHistoryScreen();
      case 3:
        return ProfileMainScreen();
      default:
        return _HomeContent(homeC: homeC, scaffoldKey: scaffoldKey);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HOME CONTENT (tab host)
// ─────────────────────────────────────────────────────────────────────────────

class _HomeContent extends StatelessWidget {
  final HomeController homeC;
  final GlobalKey<ScaffoldState> scaffoldKey;

  const _HomeContent({required this.homeC, required this.scaffoldKey});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final top = MediaQuery.of(context).size.shortestSide < 600
        ? MediaQuery.of(context).padding.top
        : MediaQuery.of(context).padding.top;

    return Obx(() => Column(
      children: [
        // ── Status bar — collapses on scroll ────────────────────────────
        AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeInOutCubic,
          height: homeC.isHeaderCollapsed.value ? 0 : null,
          clipBehavior: Clip.hardEdge,
          decoration: const BoxDecoration(),
          child: AnimatedSlide(
            offset: homeC.isHeaderCollapsed.value
                ? const Offset(0, -0.3)
                : Offset.zero,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeInOutCubic,
            child: AnimatedOpacity(
              opacity: homeC.isHeaderCollapsed.value ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: _StatusBar(
                top: top,
                c: c,
                scaffoldKey: scaffoldKey,
              ),
            ),
          ),
        ),

        // ── Sticky compact search ────────────────────────────────────────
        AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeInOutCubic,
          height: homeC.isHeaderCollapsed.value ? (top + 70) : 0,
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: c.bg,
            boxShadow: homeC.isHeaderCollapsed.value
                ? [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              )
            ]
                : [],
          ),
          child: AnimatedSlide(
            offset: homeC.isHeaderCollapsed.value
                ? Offset.zero
                : const Offset(0, -0.5),
            duration: const Duration(milliseconds: 340),
            curve: Curves.easeOutCubic,
            child: AnimatedOpacity(
              opacity: homeC.isHeaderCollapsed.value ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 220),
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, top + 12, 16, 10),
                child: GlowSearchBar(
                  c: c,
                  isCompact: true,
                  onTap: () => Get.to(
                        () => const InDriveSingleScreen(),
                    transition: Transition.downToUp,
                    duration: const Duration(milliseconds: 300),
                  ),
                ),
              ),
            ),
          ),
        ),

        // ── Tab nav ──────────────────────────────────────────────────────
        AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          height: homeC.isHeaderCollapsed.value ? 0 : null,
          clipBehavior: Clip.hardEdge,
          decoration: const BoxDecoration(),
          child: AnimatedOpacity(
            opacity: homeC.isHeaderCollapsed.value ? 0 : 1,
            duration: const Duration(milliseconds: 200),
            child: _TabNavigation(homeC: homeC, c: c),
          ),
        ),

        // ── Tab content ──────────────────────────────────────────────────
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: homeC.activeTab.value == 'rides'
                ? RidesTab(homeC: homeC, c: c)
                : PickupMapScreen(),
          ),
        ),
      ],
    ));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// STATUS BAR
// ─────────────────────────────────────────────────────────────────────────────

class _StatusBar extends StatelessWidget {
  final double top;
  final AppColors c;
  final GlobalKey<ScaffoldState> scaffoldKey;

  const _StatusBar({
    required this.top,
    required this.c,
    required this.scaffoldKey,
  });

  @override
  Widget build(BuildContext context) {
    final updateC = Get.put(UpdateProfileController());
    final profileC = Get.put(ProfileController());
    final homeC = Get.find<HomeController>();

    return Container(
      padding: EdgeInsets.fromLTRB(16, top + 8, 16, 8),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [kPrimaryColor.withOpacity(0.6), kPrimaryColor],
            ),
          ),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              scaffoldKey.currentState?.openDrawer();
            },
            child: Obx(() {
              final url = updateC.profilePhotoUrl.value;
              return CachedNetworkImage(
                key: ValueKey(url),
                cacheKey: url,
                imageUrl: url,
                imageBuilder: (_, img) =>
                    CircleAvatar(radius: 25, backgroundImage: img),
                placeholder: (_, __) => CircleAvatar(
                  radius: 20,
                  backgroundColor: c.surface2,
                  child: Icon(Icons.person, color: c.t2, size: 18),
                ),
                errorWidget: (_, __, ___) => CircleAvatar(
                  radius: 20,
                  backgroundColor: c.surface2,
                  child: Icon(Icons.person, color: c.t2, size: 18),
                ),
              );
            }),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(homeC.greeting,
                style: TextStyle(fontSize: 13, color: c.t2)),
            Obx(() => Text(
              profileC.profile.value?.name ?? '',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: c.t1),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )),
          ],
        ),
        const Spacer(),
        InkWell(
          onTap: () => Get.to(() => NotificationScreen()),
          child: Container(
            width: 40,
            height: 40,
            decoration:
            BoxDecoration(color: c.surface2, shape: BoxShape.circle),
            child: Icon(Icons.notifications_none_rounded,
                color: c.t2, size: 22),
          ),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TAB NAVIGATION
// ─────────────────────────────────────────────────────────────────────────────

class _TabNavigation extends StatelessWidget {
  final HomeController homeC;
  final AppColors c;

  const _TabNavigation({required this.homeC, required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration:
      BoxDecoration(border: Border(bottom: BorderSide(color: c.divider))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _TabItem(id: 'rides', icon: Icons.directions_car_rounded, label: 'Rides', homeC: homeC, c: c),
          _TabItem(id: 'parcel', icon: Icons.local_shipping_rounded, label: 'Parcel', homeC: homeC, c: c),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  final String id;
  final IconData icon;
  final String label;
  final HomeController homeC;
  final AppColors c;

  const _TabItem({
    required this.id,
    required this.icon,
    required this.label,
    required this.homeC,
    required this.c,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final active = homeC.activeTab.value == id;
      return GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          homeC.switchTab(id);
        },
        child: Column(children: [
          Row(children: [
            Icon(icon, size: 24, color: active ? kAmber : c.t3),
            const SizedBox(width: 8),
            if (active)
              Text(label,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: c.t1)),
          ]),
          const SizedBox(height: 8),
          if (active)
            Container(
                height: 3,
                width: 50,
                decoration: BoxDecoration(
                    color: kAmber, borderRadius: BorderRadius.circular(2))),
        ]),
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// RIDES TAB
// ─────────────────────────────────────────────────────────────────────────────

class RidesTab extends StatelessWidget {
  final HomeController homeC;
  final AppColors c;

  const RidesTab({super.key, required this.homeC, required this.c});

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;

    return Obx(() {
      if (homeC.recentLoading.value && homeC.recentLocations.isEmpty) {
        return const SkeletonRidesTab();
      }

      return ListView(
        controller: homeC.scrollController,
        padding: EdgeInsets.all(sw * 0.04),
        children: [
          // Body search bar — slides + fades out on collapse
          AnimatedSlide(
            offset: homeC.isHeaderCollapsed.value
                ? const Offset(0, -0.4)
                : Offset.zero,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeInCubic,
            child: AnimatedOpacity(
              opacity: homeC.isHeaderCollapsed.value ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 180),
              child: GlowSearchBar(
                c: c,
                isCompact: false,
                onTap: () => Get.to(
                      () => const InDriveSingleScreen(),
                  transition: Transition.downToUp,
                  duration: const Duration(milliseconds: 300),
                ),
              ),
            ),
          ),

          if (homeC.recentLocations.isNotEmpty) ...[
            SizedBox(height: sw * 0.05),
            Row(children: [
              Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                      color: kAmber.withOpacity(.10),
                      borderRadius: BorderRadius.circular(8)),
                  child:
                  const Icon(Icons.history_rounded, color: kAmber, size: 14)),
              const SizedBox(width: 10),
              Text('Recent',
                  style: TextStyle(
                      color: c.t2,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .3)),
            ]),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                  color: c.sheet,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.divider)),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: homeC.recentLocations.reversed
                    .take(2)
                    .toList()
                    .asMap()
                    .entries
                    .map((entry) {
                  final i = entry.key;
                  final item = entry.value;
                  final isLast = i ==
                      (homeC.recentLocations.length > 2
                          ? 1
                          : homeC.recentLocations.length - 1);
                  return HomeRecentTile(
                    location: item,
                    timeAgo: homeC.timeAgo(item['usedAt'] as String? ?? ''),
                    showDivider: !isLast,
                    c: c,
                    onTap: () => homeC.onRecentTap(item),
                  );
                }).toList(),
              ),
            ),
          ],

          const SizedBox(height: 14),
          Text('Suggestions',
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: c.t1)),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            crossAxisSpacing: 10,
            childAspectRatio: 1.13,
            children: [
              InkWell(
                onTap: () => Get.to(() => const InDriveSingleScreen()),
                child: ServiceTile(
                    emoji: '🚙', label: 'Cab', sub: '20%', enabled: true, c: c),
              ),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();

                },
                child: ServiceTile(
                    emoji: '📦',
                    label: 'Parcel',
                    sub: '10%',
                    enabled: true,
                    c: c),
              ),
            ],
          ),
          const RideCategorySection(),
        ],
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PARCEL TAB
// ─────────────────────────────────────────────────────────────────────────────

// class ParcelTab extends StatelessWidget {
//   final AppColors c;
//
//   const ParcelTab({super.key, required this.c});
//
//   @override
//   Widget build(BuildContext context) {
//     final sw = MediaQuery.of(context).size.width;
//     final sh = MediaQuery.of(context).size.height;
//     final parcelCtrl = Get.isRegistered<ParcelController>()
//         ? Get.find<ParcelController>()
//         : null;
//
//     return SingleChildScrollView(
//       padding: EdgeInsets.fromLTRB(
//           sw * 0.05, sh * 0.025, sw * 0.05, sh * 0.025),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           ParcelLocationInput(
//             icon: const GreenDot(),
//             hint: 'Pickup location',
//             value: parcelCtrl?.pickupShortAddress ?? '',
//             onTap: () =>
//                 Navigator.pushNamed(context, AppRoutes.pickupLocation),
//             c: c,
//           ),
//           SizedBox(height: sh * 0.012),
//           ParcelLocationInput(
//             icon: const OrangeDot(),
//             hint: 'Drop-off location',
//             value: parcelCtrl?.dropoffShortAddress ?? '',
//             onTap: () =>
//                 Navigator.pushNamed(context, AppRoutes.dropoffLocation),
//             c: c,
//           ),
//           SizedBox(height: sh * 0.03),
//           ParcelQuickTile(
//             c: c,
//             onTap: () {
//               if (parcelCtrl != null && parcelCtrl.hasRoute) {
//                 parcelCtrl.setRideType('parcel');
//                 Navigator.pushNamed(context, AppRoutes.schedule);
//               } else {
//                 Navigator.pushNamed(context, ParcelRoutes.vehicleSelect);
//               }
//             },
//           ),
//           SizedBox(height: sh * 0.035),
//           Text('Vehicle Options',
//               style: TextStyle(
//                   color: c.t1, fontSize: 17, fontWeight: FontWeight.w700)),
//           SizedBox(height: sh * 0.018),
//           _ParcelVehicleRow(c: c),
//           SizedBox(height: sh * 0.035),
//           SizedBox(
//             width: double.infinity,
//             height: sh * 0.068,
//             child: ElevatedButton.icon(
//               onPressed: () =>
//                   Navigator.pushNamed(context, ParcelRoutes.vehicleSelect),
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: kParcelPrimary,
//                 shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(14)),
//                 elevation: 0,
//               ),
//               icon: const Icon(Icons.local_shipping_rounded,
//                   color: Colors.white),
//               label: const Text(
//                 'Start Delivery Booking',
//                 style: TextStyle(
//                     color: Colors.white,
//                     fontSize: 16,
//                     fontWeight: FontWeight.w700),
//               ),
//             ),
//           ),
//           SizedBox(height: sh * 0.025),
//         ],
//       ),
//     );
//   }
// }
//
// class _ParcelVehicleRow extends StatelessWidget {
//   final AppColors c;
//   const _ParcelVehicleRow({required this.c});
//
//   @override
//   Widget build(BuildContext context) {
//     final vehicles = [
//       ('🏍️', 'Bike', '≤10 kg', '₹40+'),
//       ('🚗', 'Car', '≤30 kg', '₹80+'),
//       ('🚐', 'Van', '≤100 kg', '₹150+'),
//       ('🚚', 'Truck', '≤500 kg', '₹300+'),
//     ];
//     return Row(
//       children: vehicles
//           .map((v) => Expanded(
//         child: GestureDetector(
//           onTap: () => Navigator.pushNamed(
//               context, ParcelRoutes.vehicleSelect),
//           child: Container(
//             margin: const EdgeInsets.only(right: 8),
//             padding: const EdgeInsets.symmetric(vertical: 12),
//             decoration: BoxDecoration(
//               color: c.card,
//               borderRadius: BorderRadius.circular(14),
//               border: Border.all(color: c.divider),
//             ),
//             child: Column(children: [
//               Text(v.$1, style: const TextStyle(fontSize: 22)),
//               const SizedBox(height: 4),
//               Text(v.$2,
//                   style: TextStyle(
//                       color: c.t1,
//                       fontSize: 12,
//                       fontWeight: FontWeight.w700)),
//               Text(v.$3,
//                   style: TextStyle(color: c.t2, fontSize: 10)),
//               const SizedBox(height: 2),
//               Text(v.$4,
//                   style: const TextStyle(
//                       color: kParcelPrimary,
//                       fontSize: 11,
//                       fontWeight: FontWeight.w700)),
//             ]),
//           ),
//         ),
//       ))
//           .toList(),
//     );
//   }
// }

// ─────────────────────────────────────────────────────────────────────────────
// SKELETON – RIDES TAB
// ─────────────────────────────────────────────────────────────────────────────

class SkeletonRidesTab extends StatelessWidget {
  const SkeletonRidesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const Shimmer(
            height: 56,
            borderRadius: BorderRadius.all(Radius.circular(28))),
        const SizedBox(height: 20),
        Row(children: const [
          Shimmer(
              width: 28,
              height: 28,
              borderRadius: BorderRadius.all(Radius.circular(8))),
          SizedBox(width: 10),
          Shimmer(
              width: 60,
              height: 13,
              borderRadius: BorderRadius.all(Radius.circular(6))),
        ]),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: c.sheet,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: c.divider),
          ),
          child: Column(
            children: List.generate(3, (i) {
              final isLast = i == 2;
              return Column(children: [
                Padding(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  child: Row(children: [
                    const Shimmer(
                        width: 36,
                        height: 36,
                        borderRadius: BorderRadius.all(Radius.circular(10))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Shimmer(
                                  width: 140,
                                  height: 13,
                                  borderRadius:
                                  BorderRadius.all(Radius.circular(6))),
                              SizedBox(height: 6),
                              Shimmer(
                                  width: 100,
                                  height: 11,
                                  borderRadius:
                                  BorderRadius.all(Radius.circular(6))),
                            ])),
                  ]),
                ),
                if (!isLast)
                  Divider(
                      color: c.divider, height: 1, indent: 62, endIndent: 14),
              ]);
            }),
          ),
        ),
        const SizedBox(height: 30),
        const Shimmer(
            width: 120,
            height: 20,
            borderRadius: BorderRadius.all(Radius.circular(6))),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 20,
          crossAxisSpacing: 20,
          childAspectRatio: 1.1,
          children: List.generate(
              4,
                  (_) => Container(
                decoration: BoxDecoration(
                    color: c.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: c.divider)),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Shimmer.circle(size: 38),
                      SizedBox(height: 10),
                      Shimmer(
                          width: 48,
                          height: 13,
                          borderRadius:
                          BorderRadius.all(Radius.circular(6))),
                      SizedBox(height: 5),
                      Shimmer(
                          width: 64,
                          height: 11,
                          borderRadius:
                          BorderRadius.all(Radius.circular(6))),
                    ]),
              )),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// GLOW SEARCH BAR
// ─────────────────────────────────────────────────────────────────────────────

class GlowSearchBar extends StatefulWidget {
  final AppColors c;
  final VoidCallback onTap;
  final bool isCompact;

  const GlowSearchBar({
    super.key,
    required this.c,
    required this.onTap,
    this.isCompact = false,
  });

  @override
  State<GlowSearchBar> createState() => _GlowSearchBarState();
}

class _GlowSearchBarState extends State<GlowSearchBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowCtrl;
  late Animation<double> _glowAnim;

  @override
  void initState() {
    super.initState();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _glowAnim =
        CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOutCirc);
  }

  @override
  void dispose() {
    _glowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: AnimatedBuilder(
        animation: _glowAnim,
        builder: (_, child) {
          final gv = _glowAnim.value;
          return Container(
            height: widget.isCompact ? 46 : 50,
            padding: EdgeInsets.symmetric(
              horizontal: 20,
              vertical: widget.isCompact ? 12 : 16,
            ),
            decoration: BoxDecoration(
              color: widget.c.sheet,
              borderRadius:
              BorderRadius.circular(widget.isCompact ? 23 : 28),
              border: Border.all(
                color: kAmber.withOpacity(0.25 + gv * 0.55),
                width: 1.2 + gv * 0.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08 + gv * 0.06),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
                BoxShadow(
                  color: kAmber.withOpacity(0.10 + gv * 0.18),
                  blurRadius: 12 + gv * 8,
                  spreadRadius: gv * 1.5,
                  offset: const Offset(0, 0),
                ),
                BoxShadow(
                  color: kAmber.withOpacity(0.05 + gv * 0.10),
                  blurRadius: 24 + gv * 16,
                  spreadRadius: gv * 3,
                  offset: const Offset(0, 0),
                ),
                if (isDark)
                  BoxShadow(
                    color:
                    Colors.white.withOpacity(0.03 + gv * 0.05),
                    blurRadius: 20,
                    spreadRadius: 1,
                  ),
              ],
            ),
            child: child,
          );
        },
        child: Row(
          children: [
            Icon(
              Icons.search_rounded,
              color: widget.isCompact ? kAmber : widget.c.t2,
              size: widget.isCompact ? 20 : 22,
            ),
            const SizedBox(width: 12),
            Text(
              'Where to?',
              style: TextStyle(
                color: widget.isCompact ? widget.c.t1 : widget.c.t2,
                fontSize: widget.isCompact ? 12 : 14,
                fontWeight: widget.isCompact
                    ? FontWeight.w600
                    : FontWeight.w400,
              ),
            ),
            if (widget.isCompact) ...[
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: kAmber.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Search',
                  style: TextStyle(
                    fontSize: 11,
                    color: kAmber,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HOME RECENT TILE
// ─────────────────────────────────────────────────────────────────────────────

class HomeRecentTile extends StatefulWidget {
  final Map<String, dynamic> location;
  final String timeAgo;
  final bool showDivider;
  final VoidCallback onTap;
  final AppColors c;

  const HomeRecentTile({
    super.key,
    required this.location,
    required this.timeAgo,
    required this.showDivider,
    required this.onTap,
    required this.c,
  });

  @override
  State<HomeRecentTile> createState() => _HomeRecentTileState();
}

class _HomeRecentTileState extends State<HomeRecentTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final addr = widget.location['address'] as String;
    final parts = addr.split(',');
    final mainText = parts.first.trim();
    final subText =
    parts.length > 1 ? parts.skip(1).join(',').trim() : '';

    return Column(mainAxisSize: MainAxisSize.min, children: [
      GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          color: _pressed
              ? Colors.white.withOpacity(.04)
              : Colors.transparent,
          padding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(children: [
            Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: c.surface2,
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.history_rounded, color: c.t3, size: 16)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(mainText,
                          style: TextStyle(
                              color: c.t1,
                              fontSize: 14,
                              fontWeight: FontWeight.w500),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      if (subText.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(subText,
                            style: TextStyle(color: c.t3, fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ])),
            Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (widget.timeAgo.isNotEmpty)
                    Text(widget.timeAgo,
                        style: TextStyle(color: c.t3, fontSize: 11)),
                  const SizedBox(height: 3),
                  Icon(Icons.north_west_rounded, color: c.t3, size: 12),
                ]),
          ]),
        ),
      ),
      if (widget.showDivider)
        Divider(
            color: c.divider, height: 1, indent: 62, endIndent: 14),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PARCEL WIDGETS (used in ParcelTab)
// ─────────────────────────────────────────────────────────────────────────────

class ParcelQuickTile extends StatelessWidget {
  final AppColors c;
  final VoidCallback onTap;

  const ParcelQuickTile({super.key, required this.c, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding:
        const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1C1C1E) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark
                ? const Color(0xFF3A3A3C)
                : const Color(0xFFEEEEEE),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50).withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.inventory_2_rounded,
                color: Color(0xFF4CAF50), size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Send Parcel',
                    style: TextStyle(
                        color: c.t1,
                        fontSize: 14,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('Fast & safe delivery',
                    style: TextStyle(color: c.t2, fontSize: 11)),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios_rounded, size: 14, color: c.t3),
        ]),
      ),
    );
  }
}

class ParcelLocationInput extends StatelessWidget {
  final Widget icon;
  final String hint;
  final String value;
  final VoidCallback onTap;
  final AppColors c;

  const ParcelLocationInput({
    super.key,
    required this.icon,
    required this.hint,
    required this.value,
    required this.onTap,
    required this.c,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF2C2C2E)
              : const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.divider),
        ),
        child: Row(children: [
          icon,
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : hint,
              style: TextStyle(
                color: value.isNotEmpty ? c.t1 : c.t2,
                fontSize: 15,
                fontWeight:
                value.isNotEmpty ? FontWeight.w500 : FontWeight.w400,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (value.isNotEmpty)
            Icon(Icons.edit_rounded, size: 16, color: c.t2),
        ]),
      ),
    );
  }
}

class GreenDot extends StatelessWidget {
  const GreenDot({super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 25,
    decoration: const BoxDecoration(
        color: Color(0xFF4CAF50), shape: BoxShape.circle),
  );
}

class OrangeDot extends StatelessWidget {
  const OrangeDot({super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(
      border: Border.all(color: kPrimaryColor, width: 2.5),
      shape: BoxShape.circle,
    ),
  );
}