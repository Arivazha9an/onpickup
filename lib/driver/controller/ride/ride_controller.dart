import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:onpick/driver/view/Ride/live_trip_screen.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

class DriverLiveRideController extends GetxController {
  bool _isFetching = false;

  /// 🔥 Get Profile Image URL (FIXED)
  Future<String?> _getProfileImageUrl(String fileId) async {
    try {
      if (fileId.isEmpty) return null;

      final res = await AppConfig.get(
        ApiServices.auth,
        "/api/v1/files/$fileId",
      );

      return res.data["data"]?["url"];
    } catch (e) {
      print("❌ Image fetch failed: $e");
      return null;
    }
  }

  Future<void> handleRideConfirmed(
    String requestId,
    String rideId,
    String customerId,
      // int socketFare,
  ) async {
    if (_isFetching) return;
    _isFetching = true;

    try {
      print("📡 Fetching ride request details for: $requestId");

      /// 🔥 PARALLEL API CALLS (FASTER 🚀)
      final responses = await Future.wait([
        AppConfig.get(ApiServices.auth, "/api/v1/ride/requests/$requestId"),
        AppConfig.get(ApiServices.auth, "/api/v1/users/profile/$customerId"),
      ]);

      final rideResponse = responses[0];
      final profileResponse = responses[1];

      final apiRide = rideResponse.data["data"];
      final profileData = profileResponse.data["data"];

      if (apiRide == null) {
        print("❌ API returned null ride data");
        return;
      }

      /// 🔥 PROFILE IMAGE
      final profileId = profileData?["profile_image_file_id"] ?? "";
      final profileUrl = await _getProfileImageUrl(profileId);

      /// 🔥 SAFE DATA MAPPING
      final pickupCoords =
          apiRide["pickup"]?["location"]?["coordinates"] ?? [0.0, 0.0];

      final dropCoords =
          apiRide["destination"]?["location"]?["coordinates"] ?? [0.0, 0.0];

      final Map<String, dynamic> rideData = {
        "requestId": apiRide["requestId"],

        "pickup": {
          "address": apiRide["pickup"]?["address"] ?? "",
          "location": {"coordinates": pickupCoords},
        },

        "drop": {
          "address": apiRide["destination"]?["address"] ?? "",
          "location": {"coordinates": dropCoords},
        },

        "rider": {
          "name": profileData?["name"] ?? "Customer",
          "img": profileUrl ?? "",
          "customerId": profileData?["customerId"] ?? "",
        },

        "customerId": apiRide["customerId"] ?? "",

        "fare":
            apiRide["finalFare"] ??
            0,

        "status": "accepted",
        "rideId": rideId,
        "vehicleType": apiRide["vehicleType"] ?? "",
      };

      print("✅ Mapped Ride Data: $rideData");

      /// 🚀 NAVIGATION
      Get.offAll(() => LiveTripScreen(rideData: rideData, rideId: rideId));
    } catch (e, s) {
      print("❌ Live Ride API failed: $e");
      print("📛 Stack: $s");
    } finally {
      _isFetching = false;
    }
  }
}
