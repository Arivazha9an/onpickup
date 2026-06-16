import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/customer/controller/ride/controller/profile_controller.dart';
import 'package:onpick/customer/controller/ride/controller/profile_update.dart';
import 'package:onpick/customer/view/Ride_Booking/NotificationScreen.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/shared/auth/view/login.dart';
import 'package:onpick/utils/InternetChecker.dart';
import '../../const/themes.dart';
import 'ProfileEditScreen.dart';
import 'package:cached_network_image/cached_network_image.dart';

const Color _amber = Color(0xFFFFA500);

class ProfileMainScreen extends StatelessWidget {
  const ProfileMainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ProfileController profileC =
    Get.put(ProfileController());
    final UpdateProfileController updateProfileController =
    Get.put(UpdateProfileController());
    final ThemeController themeC = Get.find<ThemeController>();
    final height = MediaQuery.of(context).size.height;

    // ✅ GetBuilder — theme change ஆனா முழு screen rebuild ஆகும்
    return GetBuilder<ThemeController>(
      builder: (_) {
        final theme   = Theme.of(context);
        final bg      = theme.scaffoldBackgroundColor;
        final card    = theme.cardColor;
        final divider = theme.dividerColor;
        final t1      = theme.colorScheme.onSurface;
        final t2      = theme.colorScheme.onSurface.withValues(alpha: 0.5);

        return ConnectivityChecker.checkInternetManagerWidget(
          Scaffold(
            backgroundColor: bg,
            appBar: AppBar(
              backgroundColor: bg,
              elevation: 0,
              centerTitle: true,
              title: Text(
                "Profile",
                style: TextStyle(
                  color: t1,
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                ),
              ),
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SizedBox(height: height * 0.02),
                  const SizedBox(height: 15),

                  /// ── AVATAR + NAME ──────────────────────────
                  Obx(() {
                    final profile = profileC.profile.value;
                    if (profile == null) {
                      return const Center(
                        child: CircularProgressIndicator(color: _amber),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        /// Avatar
                        Obx(() {
                          final imageUrl =
                              updateProfileController.profilePhotoUrl.value;

                          if (imageUrl.isEmpty) {
                            return CircleAvatar(
                              radius: 38,
                              backgroundColor: card,
                              child: Icon(Icons.person, color: t2, size: 30),
                            );
                          }

                          return CachedNetworkImage(
                            imageUrl: imageUrl,
                            imageBuilder: (context, imageProvider) =>
                                CircleAvatar(
                                  radius: 38,
                                  backgroundImage: imageProvider,
                                ),
                            placeholder: (context, url) => CircleAvatar(
                              radius: 38,
                              backgroundColor: card,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _amber,
                              ),
                            ),
                            errorWidget: (context, url, error) => CircleAvatar(
                              radius: 38,
                              backgroundColor: card,
                              child:
                              Icon(Icons.person, color: t2, size: 30),
                            ),
                          );
                        }),

                        const SizedBox(height: 20),

                        Text(
                          profile.name,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: t1,
                          ),
                        ),

                        const SizedBox(height: 6),
                      ],
                    );
                  }),

                  SizedBox(height: height * 0.04),

                  /// ── SETTINGS CARD ──────────────────────────
                  Container(
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: divider),
                    ),
                    child: Column(
                      children: [
                        _buildItem(
                          icon: Icons.person_outline,
                          title: "Edit Profile",
                          t1: t1, t2: t2, divider: divider,
                          onTap: () => Get.to(() => EditProfile()),
                        ),
                        _buildDivider(divider),
                        _buildItem(
                          icon: Icons.notifications_outlined,
                          title: "Notifications",
                          t1: t1, t2: t2, divider: divider,
                          onTap: () => Get.to(() => NotificationScreen()),
                        ),
                        _buildDivider(divider),
                        _buildThemeItem(
                          themeC: themeC,
                          t1: t1, t2: t2, divider: divider, card: card,
                        ),
                        _buildDivider(divider),
                        _buildItem(
                          icon: Icons.lock_outline,
                          title: "Privacy & Security",
                          t1: t1, t2: t2, divider: divider,
                          onTap: () {},
                        ),
                        _buildDivider(divider),
                        _buildItem(
                          icon: Icons.help_outline,
                          title: "Help & Support",
                          t1: t1, t2: t2, divider: divider,
                          onTap: () {},
                        ),
                        _buildDivider(divider),
                        _buildItem(
                          icon: Icons.info_outline,
                          title: "About App",
                          t1: t1, t2: t2, divider: divider,
                          onTap: () {},
                        ),
                        _buildDivider(divider),
                        _buildItem(
                          icon: Icons.logout,
                          title: "Logout",
                          t1: t1, t2: t2, divider: divider,
                          onTap: () => _showLogoutDialog(
                            card: card, t1: t1, t2: t2, divider: divider,
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: height * 0.04),
                ],
              ),
            ),
          ),
              () {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (BuildContext context) => const ProfileMainScreen(),
              ),
            );
          },
        );
      },
    );
  }

  // ────────────────────────────────────────────────────────────
  // SETTINGS ITEM
  // ────────────────────────────────────────────────────────────
  Widget _buildItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    required Color t1,
    required Color t2,
    required Color divider,
  }) {
    return ListTile(
      leading: Icon(icon, color: _amber, size: 26),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: t1,
        ),
      ),
      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: t2),
      onTap: onTap,
    );
  }

  // ────────────────────────────────────────────────────────────
  // DIVIDER
  // ────────────────────────────────────────────────────────────
  Widget _buildDivider(Color divider) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Divider(color: divider, height: 1),
    );
  }

  // ────────────────────────────────────────────────────────────
  // THEME TILE
  // ────────────────────────────────────────────────────────────
  Widget _buildThemeItem({
    required ThemeController themeC,
    required Color t1,
    required Color t2,
    required Color divider,
    required Color card,
  }) {
    final labels = ["System", "Light", "Dark"];
    final icons  = [Icons.brightness_auto, Icons.light_mode, Icons.dark_mode];

    return Obx(() {
      final current = themeC.themeIndex.value;

      return ListTile(
        leading: Icon(icons[current], color: _amber, size: 26),
        title: Text(
          "App Theme",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: t1,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _amber.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _amber.withValues(alpha: 0.4)),
              ),
              child: Text(
                labels[current],
                style: const TextStyle(
                  color: _amber,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.arrow_forward_ios, size: 16, color: t2),
          ],
        ),
        onTap: () => _showThemeDialog(
          themeC: themeC,
          t1: t1, t2: t2, divider: divider, card: card,
        ),
      );
    });
  }

  // ────────────────────────────────────────────────────────────
  // THEME PICKER DIALOG
  // ────────────────────────────────────────────────────────────
  void _showThemeDialog({
    required ThemeController themeC,
    required Color t1,
    required Color t2,
    required Color divider,
    required Color card,
  }) {
    final options = [
      {"label": "System Default", "icon": Icons.brightness_auto, "index": 0},
      {"label": "Light Mode",     "icon": Icons.light_mode,       "index": 1},
      {"label": "Dark Mode",      "icon": Icons.dark_mode,        "index": 2},
    ];

    Get.dialog(
      Dialog(
        backgroundColor: card,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Choose Theme",
                style: TextStyle(
                  color: t1,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "Select your preferred appearance",
                style: TextStyle(color: t2, fontSize: 13),
              ),
              const SizedBox(height: 20),

              Obx(() => Column(
                children: options.map((opt) {
                  final idx        = opt["index"] as int;
                  final isSelected = themeC.themeIndex.value == idx;

                  return GestureDetector(
                    onTap: () {
                      themeC.setTheme(idx);
                      Get.back();
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? _amber.withValues(alpha: 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? _amber : divider,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            opt["icon"] as IconData,
                            color: isSelected ? _amber : t2,
                            size: 22,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              opt["label"] as String,
                              style: TextStyle(
                                color: isSelected ? _amber : t1,
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          if (isSelected)
                            const Icon(
                              Icons.check_circle,
                              color: _amber,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              )),
            ],
          ),
        ),
      ),
    );
  }

  // ────────────────────────────────────────────────────────────
  // LOGOUT HANDLER
  // ────────────────────────────────────────────────────────────
  Future<void> _handleLogout() async {
    try {
      await AppConfig.pref.clear();
      await Get.offAll(() => LoginScreen());
    } catch (e) {
      Get.snackbar(
        "Error",
        "Failed to logout. Please try again.",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // ────────────────────────────────────────────────────────────
  // LOGOUT DIALOG
  // ────────────────────────────────────────────────────────────
  void _showLogoutDialog({
    required Color card,
    required Color t1,
    required Color t2,
    required Color divider,
  }) {
    Get.dialog(
      Dialog(
        backgroundColor: card,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.logout, color: Colors.red, size: 40),
              const SizedBox(height: 15),
              Text(
                "Logout",
                style: TextStyle(
                  color: t1,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "Are you sure you want to logout?",
                textAlign: TextAlign.center,
                style: TextStyle(color: t2, fontSize: 14),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: divider),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Get.back(),
                      child: Text("Cancel", style: TextStyle(color: t1)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () async {
                        Get.back();
                        await _handleLogout();
                      },
                      child: const Text(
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
}