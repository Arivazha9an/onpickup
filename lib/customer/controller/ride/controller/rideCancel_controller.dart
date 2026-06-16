import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:onpick/network/api_services.dart';

import '../../../../network/app_config.dart';
import '../../../../utils/toast.dart';
class RideCancelController extends GetxController {
  RxBool isLoading = false.obs;

  final List<String> reasons = [
    "Driver took too long to arrive",
    "Driver asked me to cancel",
    "I found another ride",
    "My plans have changed",
    "I made a mistake in my booking",
    "Other reason",
  ];

  Future<void> cancelRide(String rideId, String reason) async {
    try {
      isLoading.value = true;

      await AppConfig.post(
      //  ApiServices.cancelRide,
        ApiServices.auth,
        "/api/v1/ride/requests/$rideId/cancel",
        body: {"reason": reason},
      );

    //  Get.off(() => const CancellationSuccessScreen());
    } catch (e) {
      showAppToast("Failed to cancel ride",type: ToastType.error);
      // Fluttertoast.showToast(
      //   msg: "Failed to cancel ride",
      //   backgroundColor: Colors.red,
      // );
    } finally {
      isLoading.value = false;
    }
  }
}
