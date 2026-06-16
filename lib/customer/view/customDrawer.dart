import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../const/colors.dart';
import '../../driver/view/profile/edit_profile.dart';
import '../../network/app_config.dart';
import '../../shared/auth/view/login.dart';
import '../../widgets/role_switcher.dart';
import '../bottombarController.dart';
import '../controller/ride/controller/homeController.dart';
import '../controller/ride/controller/profile_controller.dart';
import '../controller/ride/controller/profile_update.dart';
import '../widgets.dart';
import 'Ride_Booking/RideHistoryScreen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// CUSTOMER DRAWER
// ─────────────────────────────────────────────────────────────────────────────

class CustomerDrawer extends StatelessWidget {
  /// Called when City is tapped  → switches home sub-tab to 'rides'
  final VoidCallback onCityTap;

  /// Called when Parcel is tapped → switches home sub-tab to 'parcel'
  final VoidCallback onParcelTap;

  const CustomerDrawer({
    super.key,
    required this.onCityTap,
    required this.onParcelTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final profileC = Get.isRegistered<ProfileController>()
        ? Get.find<ProfileController>()
        : Get.put(ProfileController(), permanent: true);
    final updateC = Get.isRegistered<UpdateProfileController>()
        ? Get.find<UpdateProfileController>()
        : Get.put(UpdateProfileController(), permanent: true);
    final navC = Get.find<BottomNavController>();

    final sw = MediaQuery.of(context).size.width;
    final sh = MediaQuery.of(context).size.height;

    return Drawer(
      width: sw * 0.72,
      backgroundColor: c.bg,
      elevation: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: sh * 0.06),

          // ── Header ─────────────────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sw * 0.06),
            child: Obx(() {
              final profile = profileC.profile.value;
              if (profile == null) {
                return const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 20),
                      Shimmer.circle(size: 76),
                      SizedBox(height: 16),
                      Shimmer(
                          width: 110,
                          height: 13,
                          borderRadius: BorderRadius.all(Radius.circular(6))),
                      SizedBox(height: 8),
                      Shimmer(
                          width: 160,
                          height: 20,
                          borderRadius: BorderRadius.all(Radius.circular(6))),
                    ]);
              }
              return InkWell(
                onTap: () => Get.to(() => EditProfile()),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(colors: [
                                  kPrimaryColor.withOpacity(0.6),
                                  kPrimaryColor
                                ]),
                              ),
                              child: Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: c.surface2),
                                child: ClipOval(
                                  child: Obx(() {
                                    final url =
                                        updateC.profilePhotoUrl.value ?? '';
                                    return CachedNetworkImage(
                                      key: ValueKey(url),
                                      imageUrl: url,
                                      fit: BoxFit.cover,
                                      cacheKey: url,
                                      placeholder: (_, __) => const Center(
                                          child: SizedBox(
                                              height: 18,
                                              width: 18,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: kAmber))),
                                      errorWidget: (_, __, ___) => Icon(
                                          Icons.person,
                                          color: c.t2,
                                          size: 30),
                                    );
                                  }),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(profile.name,
                                          style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                              color: c.t1),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 4),
                                      Row(children: [
                                        ...List.generate(
                                            4,
                                                (_) => const Icon(Icons.star,
                                                color: Colors.amber, size: 14)),
                                        const Icon(Icons.star_half,
                                            color: Colors.amber, size: 14),
                                        const SizedBox(width: 4),
                                        Text('4.5',
                                            style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: c.t2)),
                                      ]),
                                    ])),
                            Icon(Icons.arrow_forward_ios,
                                size: 16, color: c.t2),
                          ]),
                      const SizedBox(height: 14),
                    ]),
              );
            }),
          ),

          const SizedBox(height: 18),
          Divider(color: c.divider, height: 1),
          const SizedBox(height: 12),

          // ── Menu ───────────────────────────────────────────────────────────
          Expanded(
            child: Obx(() {
              final currentTab = navC.selectedIndex.value;

              // activeDrawerItem is stored in HomeController
              // 'city'   → Home tab + rides sub-tab
              // 'parcel' → Home tab + parcel sub-tab
              final homeC = Get.isRegistered<HomeController>()
                  ? Get.find<HomeController>()
                  : null;
              final activeSubTab = homeC?.activeTab.value ?? 'rides';

              // City is highlighted when on Home AND rides sub-tab is active
              final cityActive = currentTab == 0 && activeSubTab == 'rides';

              // Parcel is highlighted when on Home AND parcel sub-tab is active
              final parcelActive = currentTab == 0 && activeSubTab == 'parcel';

              return ListView(padding: EdgeInsets.zero, children: [
                // ── City ──────────────────────────────────────────────────
                DrawerItem(
                  icon: Icons.local_taxi_outlined,
                  title: 'City',
                  isActive: cityActive,
                  c: c,
                  onTap: () {
                    navC.changeTab(0);   // go to Home tab
                    Get.back();
                    onCityTap();         // set rides sub-tab
                  },
                ),

                // ── Parcel ────────────────────────────────────────────────
                DrawerItem(
                  icon: Icons.local_shipping_rounded,
                  title: 'Parcel',
                  isActive: parcelActive,
                  c: c,
                  onTap: () {
                    navC.changeTab(0);   // go to Home tab
                    Get.back();
                    onParcelTap();       // set parcel sub-tab
                  },
                ),

                // ── My Rides ──────────────────────────────────────────────
                DrawerItem(
                  icon: Icons.history_rounded,
                  title: 'My Rides',
                  isActive: false,
                  c: c,
                  onTap: () {
                    Get.back();
                    Get.to(() => RideHistoryScreen());
                  },
                ),

                // ── Settings ──────────────────────────────────────────────
                DrawerItem(
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                  isActive: currentTab == 3,
                  c: c,
                  onTap: () {
                    Navigator.pop(context);
                    navC.changeTab(3);
                  },
                ),

                // ── Support ───────────────────────────────────────────────
                DrawerItem(
                  icon: Icons.support_agent_outlined,
                  title: 'Support',
                  isActive: false,
                  c: c,
                  onTap: () => Get.back(),
                ),
              ]);
            }),
          ),

          Divider(color: c.divider, height: 1),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: RoleSwitchButton(),
          ),
          const SizedBox(height: 36),

          // ── Logout ─────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GestureDetector(
              onTap: () => _showLogoutDialog(context, c),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.logout_rounded,
                        color: Colors.red.shade400, size: 22),
                    const SizedBox(width: 12),
                    Text('Logout',
                        style: TextStyle(
                            fontSize: 17,
                            color: Colors.red.shade400,
                            fontWeight: FontWeight.w600)),
                  ]),
            ),
          ),
          const SizedBox(height: 25),
        ],
      ),
    );
  }

  Future<void> _handleLogout() async {
    try {
      await AppConfig.pref.clear();
      if (Get.isRegistered<ProfileController>())
        Get.delete<ProfileController>(force: true);
      if (Get.isRegistered<UpdateProfileController>())
        Get.delete<UpdateProfileController>(force: true);
      await Get.offAll(() => LoginScreen());
    } catch (e) {
      Get.snackbar('Error', 'Failed to logout. Please try again.',
          backgroundColor: Colors.red, colorText: Colors.white);
    }
  }

  void _showLogoutDialog(BuildContext context, AppColors c) {
    Get.dialog(Dialog(
      backgroundColor: c.card,
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.logout, color: Colors.red, size: 40),
          const SizedBox(height: 15),
          Text('Logout',
              style: TextStyle(
                  color: c.t1, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text('Are you sure you want to logout?',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.t2, fontSize: 14)),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      side: BorderSide(color: c.divider),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12))),
                  onPressed: () => Get.back(),
                  child: Text('Cancel', style: TextStyle(color: c.t1)),
                )),
            const SizedBox(width: 10),
            Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12))),
                  onPressed: () async {
                    Get.back();
                    await _handleLogout();
                  },
                  child: const Text('Logout',
                      style: TextStyle(color: Colors.white)),
                )),
          ]),
        ]),
      ),
    ));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DRAWER ITEM
// ─────────────────────────────────────────────────────────────────────────────

class DrawerItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool isActive;
  final AppColors c;

  const DrawerItem({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    required this.c,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isActive ? kAmber.withOpacity(0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          Icon(icon, color: isActive ? kAmber : c.t1, size: 22),
          const SizedBox(width: 18),
          Text(title,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: isActive ? kAmber : c.t1)),
          if (isActive) ...[
            const Spacer(),
            Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                    color: kAmber, shape: BoxShape.circle)),
          ],
        ]),
      ),
    );
  }
}