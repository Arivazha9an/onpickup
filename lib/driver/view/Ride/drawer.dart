import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/customer/controller/ride/controller/profile_controller.dart';
import 'package:onpick/customer/controller/ride/controller/profile_update.dart';
import 'package:onpick/customer/view/ProfileEditScreen.dart';
import 'package:onpick/customer/view/Ride_Booking/RideHistoryScreen.dart';
import 'package:onpick/driver/controller/dash%20board/drawe_rating.dart';
import 'package:onpick/driver/controller/ride/driver_dashboard_controller.dart';
import 'package:onpick/driver/view/Ride/EarningsScreen.dart';
import 'package:onpick/driver/view/Ride/WalletScreen.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/shared/auth/view/login.dart';
import 'package:onpick/shared/sockets/driver_sockets.dart';
import 'package:onpick/widgets/role_switcher.dart';

import '../../../const/colors.dart';
import '../../../utils/toast.dart';

/// DARK THEME COLORS
const Color _bg = Color(0xFF0F1012);
const Color _card = Color(0xFF1C1E21);
const Color _divider = Color(0xFF2A2D32);
const Color _t1 = Color(0xFFE8EAED);
const Color _t2 = Color(0xFF8E9199);
const Color _amber = Color(0xFFFFA500);


class AppDrawer extends StatelessWidget {
  AppDrawer({super.key});

  final ProfileController profileC = Get.put(ProfileController());
  final RatingController ratingC = Get.put(RatingController());
  final UpdateProfileController updateC = Get.put(UpdateProfileController());



  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Drawer(
      width: w * 0.75,
      backgroundColor: bg,
      child: Column(
        children: [
          /// 🔥 HEADER (MODERN CARD STYLE)
          InkWell(
            onTap: () {
              Get.to(() => EditProfile());
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
              decoration: BoxDecoration(
                // gradient: LinearGradient(
                //   // colors: [kPrimaryColor.withOpacity(0.9), kPrimaryColor],
                //   begin: Alignment.topLeft,
                //   end: Alignment.bottomRight,
                // ),
              ),
              child: Obx(() {
                final profile = profileC.profile.value;

                if (profile == null) {
                  return const CircularProgressIndicator(color: Colors.white);
                }

                return Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white,
                      child: ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: updateC.profilePhotoUrl.value,
                          fit: BoxFit.cover,
                          width: 60,
                          height: 60,
                          errorWidget: (_, __, ___) =>
                              const Icon(Icons.person, size: 30),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    /// Name + Rating
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.name,
                            style:  TextStyle(
                              color:t1,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),

                          Obx(
                            () => Row(
                              children: [
                                const Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  ratingC.averageRating.value.toStringAsFixed(1),
                                  style:  TextStyle(color: t1),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    Icon(
                      Icons.arrow_forward_ios,
                      color: t1.withOpacity(0.7),
                      size: 16,
                    ),
                  ],
                );
              }),
            ),
          ),
          Divider(color: divider),

          /// 🔥 MENU (SCROLLABLE)
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 10),
              children: [
                _modernItem(
                  context,
                  Icons.person_outline,
                  "Edit Profile",
                      () => Get.to(() => EditProfile()),
                ),

                _modernItem(
                  context,
                  Icons.account_balance_wallet_outlined,
                  "Wallet",
                      () => Get.to(() => WalletScreen()),
                ),

                _modernItem(
                  context,
                  Icons.car_rental,
                  "My Trips",
                      () => Get.to(() => RideHistoryScreen()),
                ),

                _modernItem(
                  context,
                  Icons.bar_chart,
                  "Earnings",
                      () => Get.to(() => EarningsScreen()),
                ),

                _modernItem(
                  context,
                  Icons.support_agent,
                  "Support",
                      () => Get.back(),
                ),

                _modernItem(
                  context,
                  Icons.settings,
                  "Settings",
                      () => Get.back(),
                ),

                const SizedBox(height: 60),

                /// 🔥 THEME-AWARE DIVIDER
                Divider(color: Theme.of(context).dividerColor),

                const SizedBox(height: 20),

                /// Role switch
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: RoleSwitchButton(),
                ),

                const SizedBox(height: 20),

                /// Logout
                Row(
                  children: [
                    const SizedBox(width: 55),
                    Expanded(
                      child: _modernItem(
                        context,
                        Icons.logout,
                        "Logout",
                            () async {
                          showLogoutDialog(context);
                        },
                        isLogout: true,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void showLogoutDialog(context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    Get.dialog(
      Dialog(
        backgroundColor: card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              /// ICON
               Icon(Icons.logout, color: t1, size: 40),

              const SizedBox(height: 15),

              /// TITLE
               Text(
                "Logout",
                style: TextStyle(
                  color: t1,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 10),

              /// MESSAGE
               Text(
                "Are you sure you want to logout?",
                textAlign: TextAlign.center,
                style: TextStyle(color: t2, fontSize: 14),
              ),

              const SizedBox(height: 20),

              /// BUTTONS
              Row(
                children: [
                  /// CANCEL
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: _divider),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Get.back(),
                      child:  Text("Cancel", style: TextStyle(color: t1)),
                    ),
                  ),

                  const SizedBox(width: 10),

                  /// LOGOUT
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        Get.back(); // close dialog first
                        await _handleLogout();
                      },
                      child: Text(
                        "Logout",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    try {
      await AppConfig.pref.clear();
      await Get.offAll(() => LoginScreen());

    } catch (e) {
      showAppToast('Error,Failed to logout. Please try again.');
      // Get.snackbar(
      //   "Error",
      //   "Failed to logout. Please try again.",
      //   backgroundColor: Colors.red,
      //   colorText: Colors.white,
      // );
    }
  }
  /// 🔥 MODERN ITEM DESIGN
  Widget _modernItem(
      BuildContext context,
      IconData icon,
      String title,
      VoidCallback onTap, {
        bool isLogout = false,
      }) {
    final theme = Theme.of(context);

    final t1 = theme.colorScheme.onSurface;
    final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
    final card = theme.cardColor;
    final divider = theme.dividerColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          // color: card, // ✅ auto dark/light
          borderRadius: BorderRadius.circular(14),
          // border: Border.all(color: divider),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isLogout ? Colors.red : t1, // ✅ dynamic
              size: 22,
            ),

            const SizedBox(width: 14),

            Text(
              title,
              style: TextStyle(
                color: isLogout ? Colors.red : t1, // ✅ dynamic
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),

            const Spacer(),

            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: t2, // ✅ dynamic secondary text
            ),
          ],
        ),
      ),
    );
  }
}
