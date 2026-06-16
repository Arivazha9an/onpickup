import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/customer/controller/ride/controller/profile_update.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/utils/InternetChecker.dart';

class EditProfile extends StatelessWidget {
  EditProfile({super.key});

  final UpdateProfileController controller = Get.isRegistered<UpdateProfileController>()
      ? Get.find<UpdateProfileController>()
      : Get.put(UpdateProfileController(), permanent: true);

  static const _accent = Color(0xFF0A84FF);
  static const _bg = Color(0xFF111315);
  static const _surface = Color(0xFF1C1F24);
  static const _border = Color(0xFF2A2E35);
  static const _textPrimary = Color(0xFFE4E6EB);
  static const _textSecondary = Color(0xFF8A8F98);
  static const _sectionLabel = Color(0xFF5A5F6A);

  @override
  Widget build(BuildContext context) {
    final userId = AppConfig.pref.getString('user_id')!;

    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: ConnectivityChecker.checkInternetManagerWidget(
         Scaffold(
          backgroundColor: bg,
          appBar: _buildAppBar(context),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 28),

                // ── Profile Photo ──────────────────────────────────────────────
                _PhotoPicker(controller: controller),
                const SizedBox(height: 32),
                _SectionHeader(label: 'PROFILE'),
                const SizedBox(height: 10),
                _Section(
                  children: [
                    _Field(
                      icon: Icons.person_outline_rounded,
                      label: 'Full Name',
                      hint: 'Enter your full name',
                      controller: controller.firstNameController,
                    ),
                    _Divider(),
                    // _Field(
                    //   icon: Icons.person_outline_rounded,
                    //   label: 'Last Name',
                    //   hint: 'Enter last name',
                    //   controller: controller.lastNameController,
                    // ),
                    _Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 10,
                      ),
                      child: _GenderField(
                        controller: controller.genderController,
                      ),
                    ),
                    _Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 10,
                      ),
                      child: _DobField(
                        controller: controller.dateOfBirthController,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
          bottomNavigationBar: _SaveBar(controller: controller, userId: userId),
        ), () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (BuildContext context) =>  EditProfile()),
        );
      },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return AppBar(
      backgroundColor: bg,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      leading: GestureDetector(
        onTap: () => Get.back(),
        child: Container(
          margin: const EdgeInsets.only(left: 16),
          child:  Icon(
            Icons.arrow_back_ios_new_rounded,
            color: t1,
            size: 20,
          ),
        ),
      ),
      title: Text(
        'Edit Profile',
        style: GoogleFonts.sora(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: t1,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PHOTO PICKER
// ─────────────────────────────────────────────────────────────────────────────
class _PhotoPicker extends StatelessWidget {
  final UpdateProfileController controller;
  const _PhotoPicker({required this.controller});

  void _showSourceSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1F24),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2E35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              _SheetOption(
                icon: Icons.camera_alt_outlined,
                label: 'Take Photo',
                onTap: () {
                  Navigator.pop(context);
                  controller.pickImage(ImageSource.camera);
                },
              ),
              _SheetOption(
                icon: Icons.photo_library_outlined,
                label: 'Choose from Gallery',
                onTap: () {
                  Navigator.pop(context);
                  controller.pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        children: [
          // ── Avatar ────────────────────────────────────────────────────────
          Obx(() {
            final localFile = controller.pickedImage.value;
            final remoteUrl = controller.profilePhotoUrl.value;

            return Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF2A2E35), width: 2),
              ),
              child: ClipOval(
                child: localFile != null
                    ? Image.file(localFile, fit: BoxFit.cover)
                    : remoteUrl.isNotEmpty
                    ? Image.network(
                        remoteUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _PlaceholderAvatar(),
                      )
                    : _PlaceholderAvatar(),
              ),
            );
          }),

          // ── Upload progress overlay ────────────────────────────────────────
          Obx(
            () => controller.isUploadingPhoto.value
                ? Positioned.fill(
                    child: ClipOval(
                      child: Container(
                        color: Colors.black54,
                        child: const Center(
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // ── Edit badge ────────────────────────────────────────────────────
          Positioned(
            bottom: 0,
            right: 0,
            child: GestureDetector(
              onTap: () => _showSourceSheet(context),
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: const Color(0xFF0A84FF),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFF111315), width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  size: 15,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Container(
      color: bg,
      child: const Icon(
        Icons.person_rounded,
        size: 48,
        color: Color(0xFF3E4450),
      ),
    );
  }
}

class _SheetOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _SheetOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF8A8F98)),
      title: Text(
        label,
        style: GoogleFonts.sora(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: const Color(0xFFE4E6EB),
        ),
      ),
      onTap: onTap,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION LABEL
// ─────────────────────────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        label,
        style: GoogleFonts.sora(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: EditProfile._sectionLabel,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION CARD
// ─────────────────────────────────────────────────────────────────────────────
class _Section extends StatelessWidget {
  final List<Widget> children;
  const _Section({required this.children});

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EditProfile._border, width: 1),
      ),
      child: Column(children: children),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FIELD ROW
// ─────────────────────────────────────────────────────────────────────────────
class _Field extends StatelessWidget {
  final IconData icon;
  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType keyboardType;

  const _Field({
    required this.icon,
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.6);
    final primary = theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          /// 🔥 LEFT SIDE (ICON + LABEL)
          SizedBox(
            width: 110,
            child: Row(
              children: [
                Icon(icon, size: 18, color: t2), // ✅ dynamic
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    label,
                    style: theme.textTheme.bodySmall!.copyWith(
                      fontWeight: FontWeight.w500,
                      color: t2, // ✅ dynamic
                    ),
                  ),
                ),
              ],
            ),
          ),

          /// 🔥 DIVIDER
          Container(
            width: 1,
            height: 20,
            color: divider, // ✅ dynamic
            margin: const EdgeInsets.symmetric(horizontal: 12),
          ),

          /// 🔥 INPUT FIELD
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,

              /// ✅ Geist font from theme
              style: theme.textTheme.bodyMedium!.copyWith(
                fontWeight: FontWeight.w500,
                color: t1,
              ),

              cursorColor: primary,

              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle: theme.textTheme.bodyMedium!.copyWith(
                  color: t2,
                ),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// GENDER DROPDOWN
// ─────────────────────────────────────────────────────────────────────────────
class _GenderField extends StatelessWidget {
  final TextEditingController controller;
  const _GenderField({required this.controller});

  static const _options = ['Male', 'Female', 'Other'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          // Icon + label
          SizedBox(
            width: 110,
            child: Row(
              children: [
                const Icon(
                  Icons.wc_rounded,
                  size: 18,
                  color: EditProfile._textSecondary,
                ),
                const SizedBox(width: 10),
                Text(
                  'Gender',
                  style: GoogleFonts.sora(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: EditProfile._textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Vertical separator
          Container(
            width: 1,
            height: 20,
            color: EditProfile._border,
            margin: const EdgeInsets.symmetric(horizontal: 12),
          ),

          // Dropdown
          Expanded(
            child: DropdownButtonHideUnderline(
              child: StatefulBuilder(
                builder: (context, setState) {
                  return DropdownButton<String>(
                    value: _options.contains(controller.text)
                        ? controller.text
                        : null,
                    hint: Text(
                      'Select gender',
                      style: GoogleFonts.sora(
                        fontSize: 14,
                        color: const Color(0xFF3E4450),
                      ),
                    ),
                    dropdownColor: EditProfile._surface,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: EditProfile._textSecondary,
                      size: 20,
                    ),
                    isDense: true,
                    isExpanded: true,
                    items: _options
                        .map(
                          (g) => DropdownMenuItem(
                            value: g,
                            child: Text(
                              g,
                              style: GoogleFonts.sora(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: EditProfile._textPrimary,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        controller.text = val;
                        setState(() {});
                      }
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// THIN DIVIDER
// ─────────────────────────────────────────────────────────────────────────────
class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.only(left: 54),
      color: EditProfile._border,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SAVE BOTTOM BAR
// ─────────────────────────────────────────────────────────────────────────────
class _SaveBar extends StatelessWidget {
  final UpdateProfileController controller;
  final String userId;

  const _SaveBar({required this.controller, required this.userId});

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Container(
      color: bg,
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 16,
      ),
      child: Obx(
        () => GestureDetector(
          onTap: controller.isLoading.value
              ? null
              : () => controller.updateProfile(userId),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 54,
            decoration: BoxDecoration(
              color: controller.isLoading.value
                  ? kPrimaryColor.withOpacity(0.6)
                  : kPrimaryColor,
              borderRadius: BorderRadius.circular(14),
              boxShadow: controller.isLoading.value
                  ? []
                  : [
                      BoxShadow(
                        color: kPrimaryColor.withOpacity(0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Center(
              child: controller.isLoading.value
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Text(
                      'Save Changes',
                      style: GoogleFonts.sora(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.3,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DATE OF BIRTH PICKER
// ─────────────────────────────────────────────────────────────────────────────
class _DobField extends StatelessWidget {
  final TextEditingController controller;
  const _DobField({required this.controller});

  Future<void> _pickDate(BuildContext context) async {
    // Parse existing value so picker opens on the saved date
    DateTime initial = DateTime.now().subtract(const Duration(days: 365 * 18));
    try {
      if (controller.text.isNotEmpty) {
        initial = DateTime.parse(controller.text);
      }
    } catch (_) {}

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1940),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 10)),
      builder: (context, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF0A84FF),
            onPrimary: Colors.white,
            surface: Color(0xFF1C1F24),
            onSurface: Color(0xFFE4E6EB),
          ),
          dialogBackgroundColor: const Color(0xFF1C1F24),
        ),
        child: child!,
      ),
    );

    if (picked != null) {
      // Store as YYYY-MM-DD to match API format
      controller.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _pickDate(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            // Icon + label
            SizedBox(
              width: 110,
              child: Row(
                children: [
                  const Icon(
                    Icons.cake_outlined,
                    size: 18,
                    color: EditProfile._textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'DOB',
                    style: GoogleFonts.sora(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: EditProfile._textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // Vertical separator
            Container(
              width: 1,
              height: 20,
              color: EditProfile._border,
              margin: const EdgeInsets.symmetric(horizontal: 12),
            ),

            // Value display
            Expanded(
              child: StatefulBuilder(
                builder: (context, setState) {
                  // Listen to controller changes to re-render
                  controller.addListener(() => setState(() {}));
                  return Text(
                    controller.text.isNotEmpty
                        ? controller.text
                        : 'Select date',
                    style: GoogleFonts.sora(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: controller.text.isNotEmpty
                          ? EditProfile._textPrimary
                          : const Color(0xFF3E4450),
                    ),
                  );
                },
              ),
            ),

            // Calendar icon
            const Icon(
              Icons.calendar_month_outlined,
              size: 16,
              color: EditProfile._textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
