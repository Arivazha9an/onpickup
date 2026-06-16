import 'package:dio/dio.dart' as dio;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/shared/auth/view/otp_verification.dart';

import '../../../utils/toast.dart';
import '../view/login.dart';

enum AuthMode { login, signup }


class LoginController extends GetxController {
  final mobileController = TextEditingController();
  final emailController  = TextEditingController();

  Rx<AuthMode> authMode = AuthMode.login.obs;

  /// Full dial code with leading +, e.g. "+1", "+44"
  RxString countryCode = "+1".obs;

  /// Complete phone as produced by intl_phone_field, e.g. "+18761234567"
  RxString completePhone = "".obs;

  RxBool isLoading = false.obs;

  // Inline field-level error messages
  RxString mobileError = "".obs;
  RxString emailError  = "".obs;

  // ─────────────────────────────────────────────────────────────────────────
  // Country / Phone callbacks
  // ─────────────────────────────────────────────────────────────────────────

  void onCountryChanged(String dialCode) {
    countryCode.value =
    dialCode.startsWith('+') ? dialCode : '+$dialCode';
  }

  void onPhoneChanged(String fullNumber) {
    completePhone.value = fullNumber;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Mode switch
  // ─────────────────────────────────────────────────────────────────────────

  void switchMode(AuthMode mode) {
    authMode.value   = mode;
    mobileError.value = "";
    emailError.value  = "";
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Validation
  // ─────────────────────────────────────────────────────────────────────────

  bool _validateLogin() {
    mobileError.value = "";

    if (mobileController.text.trim().isEmpty) {
      mobileError.value = "Mobile number is required";
      return false;
    }
    if (mobileController.text.trim().length < 4) {
      mobileError.value = "Enter a valid mobile number";
      return false;
    }
    return true;
  }

  bool _validateSignup() {
    mobileError.value = "";
    emailError.value  = "";

    final email = emailController.text.trim();

    if (email.isEmpty) {
      emailError.value = "Email is required";
      return false;
    }
    // Simple RFC-style check — tighten with a regex if needed
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
      emailError.value = "Enter a valid email address";
      return false;
    }
    if (mobileController.text.trim().isEmpty) {
      mobileError.value = "Mobile number is required";
      return false;
    }
    if (mobileController.text.trim().length < 4) {
      mobileError.value = "Enter a valid mobile number";
      return false;
    }
    return true;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────────────────────────

  /// Phone string sent to the API — prefers the full number from
  /// intl_phone_field; falls back to manual concat.
  String get _phoneForApi {
    if (completePhone.value.isNotEmpty) return completePhone.value;
    return "${countryCode.value}${mobileController.text.trim()}";
  }

  /// Lightweight local toast for validation / UI-only messages.
  /// API-level toasts are handled centrally by ApiStatusHandler.
  void _showToast(String message, {Color bg = Colors.red}) {
    showAppToast(message);
    // Fluttertoast.showToast(
    //   msg: message,
    //   backgroundColor: bg,
    //   textColor: Colors.white,
    //   gravity: ToastGravity.BOTTOM,
    //   toastLength: Toast.LENGTH_SHORT,
    // );
  }

  /// Parses the server's top-level "status" and "message" fields and returns
  /// true only when status == "success".
  /// Shows a toast with the server message on failure so the user always
  /// gets feedback even for non-exception (2xx body) failures.
  bool _isSuccess(Map<String, dynamic> data, {String fallback = "Something went wrong"}) {
    if (data["status"] == "success") return true;
    final msg = data["message"]?.toString() ?? fallback;
    _showToast(msg);
    return false;
  }

  void _saveSession(String phone, String email) {
    AppConfig.pref.setString("phone", phone);
    AppConfig.pref.setString("email", email);
  }

  void clearFields() {
    mobileController.clear();
    emailController.clear();
    completePhone.value = "";
    mobileError.value   = "";
    emailError.value    = "";
  }

  // ─────────────────────────────────────────────────────────────────────────
  // LOGIN — send OTP
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> sendLoginOtp() async {
    if (!_validateLogin()) return;

    isLoading.value = true;

    try {
      final response = await AppConfig.post(
        ApiServices.auth,
        "/api/v1/auth/login",
        body: {"phone": _phoneForApi},
      );

      final data = response.data as Map<String, dynamic>;

      if (!_isSuccess(data, fallback: "Login failed. Please try again.")) return;

      final otp    = data["data"]?["otp"]?.toString() ?? "";
      final phone  = _phoneForApi;
      final email  = emailController.text.trim();

      _showToast("OTP sent successfully", bg: Colors.green);
      _saveSession(phone, email);
      clearFields();

      Get.to(() => OtpVerificationScreen(Otp: otp, mobile: phone));

    } on dio.DioException catch (e) {
      clearFields();
      // ApiConfig interceptor already shows a toast for HTTP errors.
      // We only handle cases where it can't (e.g. the interceptor re-threw).
      debugPrint("❌ sendLoginOtp DioException: ${e.response?.statusCode} ${e.message}");
      // No extra toast — ApiStatusHandler already fired one.

    } catch (e, st) {
      clearFields();
      debugPrint("❌ sendLoginOtp unexpected error: $e\n$st");
      _showToast("An unexpected error occurred. Please try again.");

    } finally {
      isLoading.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SIGNUP — send OTP
  // ─────────────────────────────────────────────────────────────────────────



  Future<void> sendSignupOtp() async {
    if (!_validateSignup()) return;

    isLoading.value = true;

    try {
      final response = await AppConfig.post(
        ApiServices.auth,
        "/api/v1/auth/signup/customer",
        body: {
          "email": emailController.text.trim(),
          "phone": _phoneForApi,
        },
      );

      final data = response.data as Map<String, dynamic>;

      if (!_isSuccess(data, fallback: "Signup failed. Please try again.")) return;

      final otp   = data["data"]?["otp"]?.toString() ?? "";
      final phone = _phoneForApi;
      final email = emailController.text.trim();
      print("otp: $otp");

      _showToast("OTP sent successfully", bg: Colors.green);
      _saveSession(phone, email);
      clearFields();

      Get.to(() => OtpVerificationScreen(Otp: otp, mobile: phone));

    } on dio.DioException catch (e) {
      final responseData = e.response?.data;

      String msg = "Signup failed";

      if (responseData != null) {
        if (responseData["message"] is String) {
          msg = responseData["message"];
        } else if (responseData["message"] is Map) {
          msg = responseData["message"]["message"] ?? msg;
        }
      }

      /// ✅ HANDLE "EMAIL ALREADY EXISTS" (409)
      if (msg.toLowerCase().contains("already exists")) {
        _showToast("Account already exists. Redirecting to login...", bg: Colors.orange);

        Get.offAll(() => LoginScreen());

        await sendLoginOtp();
        return;
      }

      _showToast(msg);
    } catch (e, st) {
      debugPrint("❌ sendSignupOtp unexpected error: $e\n$st");
      _showToast("An unexpected error occurred. Please try again.");
    } finally {
      isLoading.value = false;
    }
  }


  // ─────────────────────────────────────────────────────────────────────────
  // Dispose
  // ─────────────────────────────────────────────────────────────────────────

  @override
  void onClose() {
    mobileController.dispose();
    emailController.dispose();
    super.onClose();
  }
}
