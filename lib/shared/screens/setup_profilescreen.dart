import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:onpick/customer/view/homescreen.dart';
import 'package:onpick/driver/view/Ride/DriverDashboardScreen.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/utils/toast.dart';
import '../../network/api_services.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:onpick/customer/view/homescreen.dart';
import 'package:onpick/driver/view/Ride/DriverDashboardScreen.dart';
import 'package:onpick/network/app_config.dart';
import '../../network/api_services.dart';

class SetupProfileScreen extends StatefulWidget {
  const SetupProfileScreen({super.key});

  @override
  State<SetupProfileScreen> createState() => _SetupProfileScreenState();
}

class _SetupProfileScreenState extends State<SetupProfileScreen>
    with SingleTickerProviderStateMixin {
  final _firstNameController = TextEditingController();
  bool _isLoading = false;
  String? _firstNameError;

  late final AnimationController _entryCtrl;

  static const _amber = Color(0xFFFFA500);

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _firstNameController.dispose();
    super.dispose();
  }

  bool _validate() {
    bool valid = true;
    setState(() {
      _firstNameError = _firstNameController.text.trim().isEmpty
          ? 'First name is required'
          : null;
    });
    if (_firstNameError != null) valid = false;
    return valid;
  }

  Future<void> _submit() async {
    if (!_validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      final res = await AppConfig.patch(
        ApiServices.auth,
        "/api/v1/users/me/profile",
        body: {
          "profile": {
            "full_name": _firstNameController.text.trim(),
          },
        },
      );

      if (res.data["status"] == "success") {
        if (AppConfig.pref.getString('user_type') == 'customer') {
          Get.offAll(() => const HomeScreen());
        } else {
          Get.offAll(() => const DriverDashboardScreen());
        }
      } else {
        showAppToast(res.data["message"]);
        showAppToast('Could not save profile');
        // Get.snackbar("Error", "Could not save profile");
      }
    } catch (e) {
      showAppToast('Something went wrong');
      // Get.snackbar("Error", "Something went wrong");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    // Base design reference (iPhone 11 / common UI size)
    const baseWidth = 375;
    const baseHeight = 812;

    final scaleW = size.width / baseWidth;
    final scaleH = size.height / baseHeight;

    final theme = Theme.of(context);
    final bg = theme.scaffoldBackgroundColor;
    final t1 = theme.colorScheme.onSurface;
    final t2 = theme.colorScheme.onSurface.withOpacity(0.5);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: bg,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: AnimatedBuilder(
            animation: _entryCtrl,
            builder: (_, child) => Opacity(
              opacity: _entryCtrl.value,
              child: Transform.translate(
                offset: Offset(0, 30 * (1 - _entryCtrl.value) * scaleH),
                child: child,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24 * scaleW),
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: size.height - (40 * scaleH),
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: 48 * scaleH),

                        /// ICON
                        Container(
                          width: 56 * scaleW,
                          height: 56 * scaleW,
                          decoration: BoxDecoration(
                            color: _amber.withOpacity(0.12),
                            borderRadius:
                            BorderRadius.circular(16 * scaleW),
                            border: Border.all(
                              color: _amber.withOpacity(0.3),
                              width: 1.5 * scaleW,
                            ),
                          ),
                          child: Icon(
                            Icons.person_rounded,
                            color: _amber,
                            size: 28 * scaleW,
                          ),
                        ),

                        SizedBox(height: 28 * scaleH),

                        /// TITLE
                        Text(
                          "What's your\nname?",
                          style:
                          theme.textTheme.headlineMedium!.copyWith(
                            fontWeight: FontWeight.w700,
                            color: t1,
                            fontSize: (theme.textTheme.headlineMedium!.fontSize ?? 24) * scaleW,
                          ),
                        ),

                        SizedBox(height: 10 * scaleH),

                        Text(
                          "Add your name to personalize your experience.",
                          style: theme.textTheme.bodyMedium!.copyWith(
                            color: t2,
                            fontSize: (theme.textTheme.bodyMedium!.fontSize ?? 14) * scaleW,
                          ),
                        ),

                        SizedBox(height: 40 * scaleH),

                        /// INPUT
                        _InputField(
                          controller: _firstNameController,
                          label: 'First Name',
                          hint: 'e.g. Praveen',
                          error: _firstNameError,
                          onChanged: (_) {
                            if (_firstNameError != null) {
                              setState(() => _firstNameError = null);
                            }
                          },
                        ),

                        SizedBox(height: 20 * scaleH),

                        const Spacer(),

                        /// BUTTON
                        SizedBox(
                          width: double.infinity,
                          height: 56 * scaleH,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _submit,
                            child: _isLoading
                                ? SizedBox(
                              width: 20 * scaleW,
                              height: 20 * scaleW,
                              child: const CircularProgressIndicator(strokeWidth: 2),
                            )
                                : Text(
                              "Continue",
                              style: TextStyle(fontSize: 16 * scaleW),
                            ),
                          ),
                        ),

                        SizedBox(height: 32 * scaleH),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String? error;
  final ValueChanged<String>? onChanged;

  const _InputField({
    required this.controller,
    required this.label,
    required this.hint,
    this.error,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t1 = theme.colorScheme.onSurface;
    final t2 = theme.colorScheme.onSurface.withOpacity(0.5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          onChanged: onChanged,
          style: theme.textTheme.bodyMedium,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: t2),
          ),
        ),
        if (error != null)
          Text(
            error!,
            style: TextStyle(color: theme.colorScheme.error),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────
// REUSABLE INPUT FIELD
// ─────────────────────────────────────────────────────


