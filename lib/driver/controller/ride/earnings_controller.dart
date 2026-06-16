import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/driver/model/ride/AllFeature/earnings_model.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

class EarningsController extends GetxController {
  var isLoading = false.obs;
  var totalEarnings = 0.0.obs;
  var alltypetotalEarnings = 0.0.obs;
  var weeklyDays = <DayEarning>[].obs;
  var selectedType = "all".obs;
  late EarningsResponse _response;

  void applySelectedType() {
    switch (selectedType.value) {
      case "trip":
        totalEarnings.value = _response.tripTotal;
        break;
      case "order":
        totalEarnings.value = _response.orderTotal;
        break;
      case "parcel":
        totalEarnings.value = _response.parcelTotal;
        break;
      case "rent":
        totalEarnings.value = _response.rentTotal;
        break;
      default:
        totalEarnings.value = _response.total;
    }
    print("✅ Applied Total: ${totalEarnings.value}");
  }

  Future<void> loadWeeklyEarnings({
    required String driverId,
    required String startDate,
    required String endDate,
  }) async {
    try {
      isLoading.value = true;

      final dioResponse = await AppConfig.get(
        ApiServices.ridedetails,
        '/api/v1/driver/earnings/$driverId/breakdown'
        '?startDate=$startDate&endDate=$endDate',
      );

      final json =
          AppConfig.handleResponse(dioResponse) as Map<String, dynamic>;

      _response = EarningsResponse.fromJson(json);

      weeklyDays.assignAll(_response.days);
      applySelectedType();
    } catch (e, s) {
      debugPrint('❌ Earnings API error: $e');
      debugPrint('$s');
    } finally {
      isLoading.value = false;
    }
  }
}
