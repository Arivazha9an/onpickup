// lib/shared/auth/view/LoginScreen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/shared/auth/controller/LoginController.dart';

class LoginScreen extends StatelessWidget {
  LoginScreen({super.key});

  final LoginController controller = Get.put(LoginController());

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // ── Theme-aware colors ──────────────────────────
    final bg        = theme.scaffoldBackgroundColor;
    final cardBg    = isDark ? const Color(0xFF1C1E21) : const Color(0xFFF5F5F5);
    final border    = isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.10);
    final t1        = theme.colorScheme.onSurface;
    final t2        = theme.colorScheme.onSurface.withOpacity(0.5);
    final inputText = isDark ? Colors.white : Colors.black87;
    final hintText  = isDark ? Colors.white.withOpacity(0.4) : Colors.black38;
    final fillColor = isDark ? const Color(0xFF1C1E21) : Colors.white;

    return WillPopScope(
      onWillPop: () async {
        SystemNavigator.pop();
        return false;
      },
      child: Scaffold(
        backgroundColor: bg,
        // ✅ resizeToAvoidBottomInset: keyboard வரும்போது

        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Column(
            children: [
              // ── Scrollable top content ──────────────
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.symmetric(horizontal: w * 0.06),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: h * 0.06),

                      // APP LOGO
                      // Center(
                      //   child: SizedBox(
                      //     height: 110,
                      //     width: 110,
                      //     child: Image.asset("assets/images/logo.png"),
                      //   ),
                      // ),
                      //
                      // SizedBox(height: h * 0.04),

                      // TITLE
                      Text(
                        "What's your\nmobile number ?",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: t1,
                          height: 1.2,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        "We'll send you a verification code",
                        style: TextStyle(fontSize: 15, color: t2),
                      ),

                      SizedBox(height: h * 0.035),

                      // LOGIN / SIGNUP TOGGLE
                      Obx(() => Row(
                        children: [
                          _modeButton(
                            title: "Login",
                            selected: controller.authMode.value == AuthMode.login,
                            onTap: () => controller.switchMode(AuthMode.login),
                            isDark: isDark,
                          ),
                          const SizedBox(width: 10),
                          _modeButton(
                            title: "Signup",
                            selected: controller.authMode.value == AuthMode.signup,
                            onTap: () => controller.switchMode(AuthMode.signup),
                            isDark: isDark,
                          ),
                        ],
                      )),

                      SizedBox(height: h * 0.025),

                      // EMAIL FIELD (SIGNUP ONLY)
                      Obx(() => controller.authMode.value == AuthMode.signup
                          ? Column(children: [
                        _inputField(
                          controller: controller.emailController,
                          hint: "Email address",
                          keyboard: TextInputType.emailAddress,
                          fillColor: fillColor,
                          border: border,
                          inputText: inputText,
                          hintText: hintText,
                          isDark: isDark,
                        ),
                        const SizedBox(height: 14),
                      ])
                          : const SizedBox()),

                      // PHONE FIELD
                      _phoneField(
                        context: context,
                        fillColor: fillColor,
                        border: border,
                        inputText: inputText,
                        hintText: hintText,
                        isDark: isDark,
                      ),

                      const SizedBox(height: 6),

                      // VALIDATION ERROR
                      Obx(() => controller.mobileError.value.isEmpty
                          ? const SizedBox()
                          : Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          controller.mobileError.value,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 13,
                          ),
                        ),
                      )),

                      // Bottom padding so content isn't hidden behind button
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),

              // ── Sticky bottom button ────────────────
              Container(
                padding: EdgeInsets.fromLTRB(
                  w * 0.06,
                  12,
                  w * 0.06,
                  MediaQuery.of(context).padding.bottom > 0
                      ? MediaQuery.of(context).padding.bottom
                      : 20,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  border: Border(
                    top: BorderSide(
                      color: isDark
                          ? Colors.white.withOpacity(0.07)
                          : Colors.black.withOpacity(0.07),
                    ),
                  ),
                ),
                child: Obx(() => SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimaryColor,
                      disabledBackgroundColor: Colors.grey.withOpacity(0.3),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: controller.isLoading.value
                        ? null
                        : () {
                      if (controller.authMode.value == AuthMode.login) {
                        controller.sendLoginOtp();
                      } else {
                        controller.sendSignupOtp();
                      }
                    },
                    child: controller.isLoading.value
                        ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                        : const Text(
                      "Continue",
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                )),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Input field (theme-aware) ───────────────────────
  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required TextInputType keyboard,
    required Color fillColor,
    required Color border,
    required Color inputText,
    required Color hintText,
    required bool isDark,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      style: TextStyle(color: inputText, fontSize: 16),
      cursorColor: kPrimaryColor,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: hintText),
        filled: true,
        fillColor: fillColor,
        counterText: "",
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kPrimaryColor, width: 1.5),
        ),
      ),
    );
  }

  // ── Phone field (theme-aware) ───────────────────────
  Widget _phoneField({
    required BuildContext context,
    required Color fillColor,
    required Color border,
    required Color inputText,
    required Color hintText,
    required bool isDark,
  }) {
    return IntlPhoneField(
      controller: controller.mobileController,
      initialCountryCode: 'JM',
      cursorColor: kPrimaryColor,
      style: TextStyle(color: inputText, fontSize: 16),
      dropdownTextStyle: TextStyle(color: inputText, fontSize: 16),
      dropdownIcon: Icon(Icons.arrow_drop_down, color: inputText),
      decoration: InputDecoration(
        hintText: "Mobile number",
        hintStyle: TextStyle(color: hintText),
        counterText: "",
        filled: true,
        fillColor: fillColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kPrimaryColor, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
      ),
      searchText: 'Search country',
      invalidNumberMessage: 'Invalid phone number',
      onChanged: (phone) {
        controller.countryCode.value = phone.countryCode;
      },
      onCountryChanged: (country) {
        controller.countryCode.value = '+${country.dialCode}';
      },
    );
  }

  // ── Mode toggle button ──────────────────────────────
  Widget _modeButton({
    required String title,
    required bool selected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? kPrimaryColor
                : (isDark ? const Color(0xFF2A2C2F) : Colors.grey.shade200),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            title,
            style: TextStyle(
              color: selected
                  ? Colors.white
                  : (isDark ? Colors.white60 : Colors.black54),
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}