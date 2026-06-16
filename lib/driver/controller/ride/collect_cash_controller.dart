import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

class CollectCashController extends GetxController {
  Future<double?> collectCash(
      String rideId,
      String customerId,
      double amount,
      String currency,
      ) async {
    try {
      final driverId = AppConfig.pref.getString("user_id");
      debugPrint(
        "driverId: $driverId , rideId = $rideId , customerId = $customerId , Amount = $amount",
      );
      final response = await AppConfig.post(
        ApiServices.auth,
        "/api/v1/payments/cash/complete",
        body: {
          "ride_id": rideId,
          "driver_id": driverId,
          "customer_id": customerId,
          "amount": amount,
          "currency": currency,
        },
      );

      final data = response?.data;
      debugPrint("Cash API response: $data");

      if (data != null && data["status"] == "success") {
        final earning = data["data"]?["driverEarning"];
        debugPrint("✅ driverEarning raw: $earning");

        final double driverEarning = earning is double
            ? earning
            : earning is int
            ? earning.toDouble()
            : double.tryParse(earning?.toString() ?? "") ?? 0.0;

        debugPrint("✅ driverEarning parsed: $driverEarning");
        return driverEarning;
      }

      debugPrint("❌ Cash API failed — unexpected response: $data");
      return null;
    } catch (e, s) {
      debugPrint("❌ Cash API failed: $e");
      debugPrint("📛 Stack: $s");
      return null;
    }
  }
}