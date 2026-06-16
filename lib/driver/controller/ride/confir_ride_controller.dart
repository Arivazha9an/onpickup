// import 'package:dio/dio.dart';
// import 'package:get/get.dart';
// import 'package:onpick/network/api_services.dart';
// import 'package:onpick/driver/view/Ride/live_trip_screen.dart';
// import 'package:onpick/network/app_config.dart';
//
// class DriverLiveRideController extends GetxController {
//   bool _isFetching = false;
//
//   Future<void> handleRideConfirmed(
//     String requestId,
//     String rideId,
//     String customerId,
//   ) async {
//     if (_isFetching) return;
//     _isFetching = true;
//
//     try {
//       print("📡 Fetching ride request details for: $requestId");
//
//       final response = await ApiConfig.get(
//         ApiServices.auth,
//         "/api/v1/ride/requests/$requestId",
//       );
//
//       final profileResponse = await ApiConfig.get(
//         ApiServices.auth,
//         "/api/v1/users/profile/$customerId",
//       );
//
//       final apiRide = response.data["data"];
//       final profileData = profileResponse.data["data"];
//       print(apiRide.toString() + "APIRIDATA");
//       print(response.data["data"] + "APIRIDATA");
//
//       if (apiRide == null) {
//         print("❌ API returned null ride data");
//         return;
//       }
//
//       final Map<String, dynamic> rideData = {
//         "requestId": apiRide["requestId"],
//
//         "pickup": {
//           "address": apiRide["pickup"]?["address"] ?? "",
//           "location": {
//             "coordinates":
//                 apiRide["pickup"]?["location"]?["coordinates"] ?? [0.0, 0.0],
//           },
//         },
//
//         "drop": {
//           "address": apiRide["destination"]?["address"] ?? "",
//           "location": {
//             "coordinates":
//                 apiRide["destination"]?["location"]?["coordinates"] ??
//                 [0.0, 0.0],
//           },
//         },
//
//         "rider": {
//           "name": profileData?["name"] ?? "Customer",
//           "img": profileData?["profile_image_file_id"] ?? "",
//           "customerId": profileData?["customerId"] ?? "",
//         },
//         "customerId": apiRide?["customerId"] ?? "",
//
//         "fare":
//             apiRide["finalFare"] ?? 0,
//
//         "status": "accepted",
//
//         "rideId": rideId,
//         "vehicleType": apiRide["vehicleType"],
//       };
//
//       print("✅ Mapped Ride Data: $rideData");
//
//       Get.offAll(() => LiveTripScreen(rideData: rideData, rideId: rideId));
//     } catch (e, s) {
//       print("❌ Live Ride API failed: $e");
//       print("📛 Stack: $s");
//     } finally {
//       _isFetching = false;
//     }
//   }
// }
