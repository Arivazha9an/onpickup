import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:onpick/customer/controller/ride/driver_rating_service.dart';

import '../../../../utils/toast.dart';

class RateDriverController extends GetxController {
  final String driverId;
  final String orderId;
  final String customerId;

  RateDriverController({
    required this.driverId,
    required this.orderId,
    required this.customerId,
  });

  RxInt rating = 0.obs;
  RxBool isLoading = false.obs;

  final TextEditingController feedbackController = TextEditingController();

  Future<void> submitRating() async {
    if (rating.value == 0) {
      showAppToast("Rating required",type: ToastType.warning);
      // Fluttertoast.showToast(
      //   msg: "Rating required",
      //   toastLength: Toast.LENGTH_SHORT,
      //   gravity: ToastGravity.BOTTOM,
      //   timeInSecForIosWeb: 1,
      //   backgroundColor: Colors.red,
      //   textColor: Colors.white,
      //   fontSize: 16.0,
      // );
      return;
    }

    try {
      isLoading.value = true;

      await DriverRatingService.submitRating(
        driverId: driverId,
        orderId: orderId,
        customerId: customerId,
        rating: rating.value,
        review: feedbackController.text.trim(),
        tags: _buildTags(),
      );

      Get.back(); // close screen
      showAppToast('Thank you ⭐,Rating submitted successfully');
      // Get.snackbar("Thank you ⭐", "Rating submitted successfully");
    } catch (e) {
      showAppToast('Error,Failed to submit rating');
      // Get.snackbar("Error", "Failed to submit rating");
    } finally {
      isLoading.value = false;
    }
  }

  List<String> _buildTags() {
    if (rating.value >= 4) return ["fast_delivery"];
    if (rating.value <= 2) return ["poor_service"];
    return [];
  }

  @override
  void onClose() {
    feedbackController.dispose();
    super.onClose();
  }
}
