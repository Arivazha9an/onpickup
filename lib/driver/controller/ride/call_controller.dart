import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/utils/toast.dart';
import 'package:url_launcher/url_launcher.dart';

class CallController extends GetxController {
  RxBool isLoading = false.obs;

  Future<void> initiateCall(String rideId) async {
    final model = InitiateCallModel(rideId: rideId);

    try {
      isLoading.value = true;

      final res = await AppConfig.post(
        ApiServices.driverdetails,
        "/api/v1/calls/initiate",
        body: model.toJson(),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final number = res.data["data"]["telnyx_number"];

        if (number != null) {
          _makePhoneCall(number);
        } else {
          showAppToast("Call number not available",type: ToastType.error);
          // showToast("Call number not available");
        }
      }
    } catch (e) {
      debugPrint("❌ Call Initiate Error: $e");
      showAppToast("Failed to initiate call",type: ToastType.error);
      // showToast("Failed to initiate call");
    } finally {
      isLoading.value = false;
    }
  }

  /// Open phone dialer
  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri uri = Uri(scheme: 'tel', path: phoneNumber);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      showAppToast("Cannot open dialer",type: ToastType.error);
      // showToast("Cannot open dialer");
    }
  }
}

class InitiateCallModel {
  final String rideId;

  InitiateCallModel({required this.rideId});

  Map<String, dynamic> toJson() {
    return {"ride_id": rideId};
  }
}

class InitiateCallResponse {
  final String telnyxNumber;

  InitiateCallResponse({required this.telnyxNumber});

  factory InitiateCallResponse.fromJson(Map<String, dynamic> json) {
    return InitiateCallResponse(
      telnyxNumber: json["data"]["telnyx_number"] ?? "",
    );
  }
}
