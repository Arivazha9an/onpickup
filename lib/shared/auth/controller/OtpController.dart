import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:dio/dio.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/main.dart' show AppUserType, kUserTypeCustomer, CustomerStartupRouter;

import '../../../utils/toast.dart';

class OtpController extends GetxController {
  RxString otpValue = "".obs;
  RxString otpError = "".obs;
  RxBool isLoading = false.obs;

  final TextEditingController otpTextController = TextEditingController();

  // ─────────────────────────────────────────────
  // VALIDATE OTP
  // ─────────────────────────────────────────────
  bool validateOtp() {
    otpError.value = "";
    if (otpValue.value.length != 6) {
      otpError.value = "Enter a valid 6-digit OTP";
      return false;
    }
    return true;
  }

  // ─────────────────────────────────────────────
  // RESEND OTP
  // ─────────────────────────────────────────────
  Future<void> resendOtp({required String mobile}) async {
    try {
      await AppConfig.post(
        ApiServices.auth,
        "/api/v1/auth/resend-otp",
        body: {"username": mobile},
      );
      showAppToast('OTP Sent');
      // Get.snackbar(
      //   "OTP Sent",
      //   "A new OTP has been sent",
      //   snackPosition: SnackPosition.BOTTOM,
      // );
    } on DioException catch (e) {

      showAppToast(e.response?.data?["message"] ?? "Failed to resend OTP");
      // Get.snackbar(
      //   "Error",
      //   e.response?.data?["message"] ?? "Failed to resend OTP",
      //   snackPosition: SnackPosition.BOTTOM,
      // );
    }
  }

  // ─────────────────────────────────────────────
  // GET DEVICE INFO (platform-aware)
  // Returns: { "device_id": "...", "platform": "android" | "ios" }
  // ─────────────────────────────────────────────
  Future<Map<String, String>> _getDeviceInfo() async {
    try {
      final deviceInfo = DeviceInfoPlugin();

      if (Platform.isAndroid) {
        final android = await deviceInfo.androidInfo;
        return {
          "device_id": android.id ?? "", // Android hardware ID
          "platform": "android",
        };
      } else if (Platform.isIOS) {
        final ios = await deviceInfo.iosInfo;
        return {
          "device_id": ios.identifierForVendor ?? "", // iOS vendor UUID
          "platform": "ios",
        };
      }

      return {"device_id": "", "platform": "unknown"};
    } catch (e) {
      debugPrint("❌ Device info error: $e");
      return {"device_id": "", "platform": "unknown"};
    }
  }

  // ─────────────────────────────────────────────
  // REGISTER DEVICE API
  // ─────────────────────────────────────────────
  Future<void> registerDevice() async {
    try {
      String fcmToken = "";
      try {
        fcmToken = await FirebaseMessaging.instance.getToken() ?? "";
      } catch (e) {
        debugPrint("❌ FCM fetch failed: $e");
      }

      final deviceInfo = await _getDeviceInfo();
      final deviceId = deviceInfo["device_id"] ?? "";
      final platform = deviceInfo["platform"] ?? "";

      if (fcmToken.isEmpty || deviceId.isEmpty) {
        debugPrint("⚠️ registerDevice — Missing FCM or Device ID");
        return;
      }

      final res = await AppConfig.post(
        ApiServices.auth,
        "/api/v1/auth/devices/register",
        body: {
          "fcm_token": fcmToken,
          "platform": platform,
          "device_id": deviceId,
        },
      );

      debugPrint("✅ Device Registered: ${res.data}");
    } catch (e) {
      debugPrint("❌ Device Register Failed: $e");
    }
  }

  // ─────────────────────────────────────────────
  // VERIFY OTP
  // ─────────────────────────────────────────────
  Future<void> verifyOtp({required String mobile}) async {
    if (isLoading.value) return;
    if (!validateOtp()) return;

    // ── Fetch live — never rely on prefs for these ─────────────────────
    // pref.clear() on logout wipes fcm_token/device_id, so we always
    // fetch directly from Firebase and device_info_plus.
    String fcmToken = "";
    try {
      fcmToken = await FirebaseMessaging.instance.getToken() ?? "";
    } catch (e) {
      debugPrint("❌ FCM fetch failed: $e");
    }

    final deviceInfo = await _getDeviceInfo();
    final deviceId = deviceInfo["device_id"] ?? "";
    final platform = deviceInfo["platform"] ?? "";

    // Cache for other uses (registerDevice, etc.)
    final prefs = AppConfig.pref;
    if (fcmToken.isNotEmpty) await prefs.setString("fcm_token", fcmToken);
    if (deviceId.isNotEmpty) await prefs.setString("device_id", deviceId);

    // ── Guard ──────────────────────────────────────────────────────────
    if (fcmToken.isEmpty || deviceId.isEmpty) {
      otpError.value = "Device setup incomplete. Please restart the app.";
      debugPrint(
          "⚠️ FCM: '$fcmToken' | DeviceId: '$deviceId' | Platform: '$platform'");
      return; // isLoading still false — no stuck spinner
    }

    isLoading.value = true;

    try {
      final response = await AppConfig.post(
        ApiServices.auth,
        "/api/v1/auth/verify-otp",
        body: {
          "phone": mobile,
          "otp": otpValue.value,
          "fcm_token": fcmToken,
          "platform": platform,
          "device_id": deviceId,
        },
      );

      final data = response.data["data"] ?? {};
      final tokens = data["tokens"] ?? {};

      final accessToken = tokens["access_token"]?.toString();
      if (accessToken == null) throw Exception("Access token missing");

      // ── Save tokens ──────────────────────────────────────────────────
      await prefs.setString("access_token", accessToken);
      if (tokens["refresh_token"] != null) {
        await prefs.setString("refresh_token", tokens["refresh_token"]);
      }
      if (tokens["id_token"] != null) {
        await prefs.setString("id_token", tokens["id_token"]);
      }
      if (tokens["expires_in"] is int) {
        await prefs.setInt("expires_in", tokens["expires_in"]);
      }
      if (data["user_id"] != null) {
        await prefs.setString("user_id", data["user_id"].toString());
      }
      if (data["email"] != null) {
        await prefs.setString("email", data["email"].toString());
      }

      final roles = data["roles"] as List?;
      final role = (roles != null && roles.isNotEmpty)
          ? roles[0]["role"].toString()
          : kUserTypeCustomer;
      await prefs.setString("role", role);

      await prefs.setInt(
        "token_saved_at",
        DateTime
            .now()
            .millisecondsSinceEpoch,
      );

      // Fluttertoast.showToast(msg: "OTP Verified!");

      // ── Navigate via AppUserType.setOnLogin ──────────────────────────
      // Saves role, configures EasyLoading, inits correct socket
      // (driver or customer), calls Get.until(isFirst) so AppShell's
      // Obx re-renders → CustomerStartupRouter or DriverStartupRouter.
      await AppUserType.setOnLogin(role);
      // Get.offAll(() => const CustomerStartupRouter());
    } on DioException catch (e) {
      otpError.value = e.response?.data?["message"] ?? "Invalid OTP";
    } catch (e) {
      otpError.value = "Something went wrong";
      debugPrint("❌ OTP Verify Error: $e");
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    otpTextController.dispose();
    super.onClose();
  }
}