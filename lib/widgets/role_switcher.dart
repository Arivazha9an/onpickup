import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:onpick/const/colors.dart';

import 'package:onpick/main.dart'; // AppUserType, kUserTypeDriver, kUserTypeCustomer

// ─────────────────────────────────────────────────────────────────────────────
// CONTROLLER
// ─────────────────────────────────────────────────────────────────────────────
class RoleSwitcherController extends GetxController {
  static RoleSwitcherController get to => Get.find();

  final RxString role = (AppUserType.current ?? kUserTypeCustomer).obs;
  final RxBool switching = false.obs;

  bool get isDriver => role.value == kUserTypeDriver;

  Future<void> toggle() async {
    if (switching.value) return;

    switching.value = true;
    HapticFeedback.mediumImpact();

    try {
      final newRole = isDriver ? kUserTypeCustomer : kUserTypeDriver;
      await AppUserType.switchTo(newRole);
    } finally {
      switching.value = false;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ROLE SWITCH BUTTON
//
// When in Passenger mode  →  button says "Switch to Driver"
// When in Driver mode     →  button says "Switch to Passenger"
//
// Usage:
//   const RoleSwitchButton()
// ─────────────────────────────────────────────────────────────────────────────
class RoleSwitchButton extends StatelessWidget {
  const RoleSwitchButton({super.key});

  static final _lime = kPrimaryColor;
  static const _dark = Color(0xFF1A1A1A);

  @override
  Widget build(BuildContext context) {
    final ctrl = RoleSwitcherController.to;

    return Obx(() {
      final isDriver = ctrl.isDriver;
      final isBusy = ctrl.switching.value;

      // When driver → offer "Passenger mode", and vice versa
      final nextLabel = isDriver ? 'Passenger Mode' : 'Driver Mode';
      final nextIcon = isDriver
          ? Icons.person_outline_rounded
          : Icons.directions_car_outlined;

      return AnimatedOpacity(
        opacity: isBusy ? 0.5 : 1.0,
        duration: const Duration(milliseconds: 180),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isBusy ? null : ctrl.toggle,
            borderRadius: BorderRadius.circular(12),
            splashColor: _lime.withOpacity(0.12),
            highlightColor: _lime.withOpacity(0.06),
            child: Container(
              width: 220,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: LinearGradient(
                  colors: [kPrimaryColor.withOpacity(0.9), kPrimaryColor],
                ),
                boxShadow: [
                  BoxShadow(
                    color: kPrimaryColor.withOpacity(0.35),
                    blurRadius: 28,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              // padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  isBusy
                      ? SizedBox(
                          width: 25,
                          height: 25,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            valueColor: AlwaysStoppedAnimation(_lime),
                          ),
                        )
                      : Icon(nextIcon, size: 18, color: Colors.black),
                  const SizedBox(width: 8),
                  Text(
                    isBusy ? 'Switching…' : nextLabel,
                    style: GoogleFonts.barlow(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: _dark,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// USAGE
// ─────────────────────────────────────────────────────────────────────────────
//
//   // In your AppBar or anywhere on the screen:
//   AppBar(
//     actions: [
//       Padding(
//         padding: const EdgeInsets.only(right: 12),
//         child: Center(child: const RoleSwitchButton()),
//       ),
//     ],
//   )
//
//   // Or inline on the screen body:
//   const RoleSwitchButton()
//
