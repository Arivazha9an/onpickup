import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/utils/toast.dart';

class AcceptRideController extends GetxController {
  RxBool isLoading = false.obs;

  Future<void> acceptRide(String rideId) async {
    String? driverId = AppConfig.pref.getString("user_id");
    final model = AcceptRideModel(driverId: driverId!);

    try {
      isLoading.value = true;

      final res = await AppConfig.post(
        ApiServices.driverdetails,
        "api/v1/ride/requests/$rideId/accept",
        body: model.toJson(),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        showAppToast("Ride accepted successfully",type: ToastType.success);
        // showToast("Ride accepted successfully");
        // Get.offAll(() => BottomScreen());
      }
    } catch (e) {
      debugPrint("❌ Accept Ride Error: $e");
      showAppToast("Failed to accept ride",type: ToastType.error);
      // showToast("Failed to accept ride");
    } finally {
      isLoading.value = false;
    }
  }
    Future<void> rejectRide(String rideId) async {
   
    try {
      isLoading.value = true;
      final res = await AppConfig.post(
        ApiServices.driverdetails,
        "api/v1/ride/requests/$rideId/reject",
        body: {},
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
       // showToast("Ride rejected successfully");
        // Get.offAll(() => BottomScreen());
      }
    } catch (e) {
      debugPrint("❌ Reject Ride Error: $e");
      // showToast("Failed to accept ride");
    } finally {
      isLoading.value = false;
    }
  }
}

class AcceptRideModel {
  final String driverId;

  AcceptRideModel({required this.driverId});

  Map<String, dynamic> toJson() {
    return {"driverId": driverId};
  }
}
