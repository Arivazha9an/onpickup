// rating_controller.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

class RatingController extends GetxController {
  RxDouble averageRating = 0.0.obs;
  RxInt totalRatings = 0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchRating();
  }

  Future<void> fetchRating() async {
    try {
      final driverId = AppConfig.pref.getString('user_id') ?? '';
      final res = await AppConfig.get(
        ApiServices.auth,
        "/api/v1/driver/ratings/$driverId/avgRating",
      );
      if (res.data["success"] == true) {
        final data = res.data["data"];
        averageRating.value = (data["average_rating"] as num).toDouble();
        totalRatings.value = (data["total_ratings"] as num).toInt();
      }
    } catch (e) {
      debugPrint("Rating fetch error: $e");
    }
  }
}
