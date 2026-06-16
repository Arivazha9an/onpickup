import 'dart:async';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:onpick/driver/model/ride/ride_request_model.dart';
import 'package:onpick/network/api_services.dart';

import '../parcel/DriverParcelController.dart';

class DriverRideQueueController extends GetxController {
  /// Ride queue
  RxList<Map<String, dynamic>> rideQueue = <Map<String, dynamic>>[].obs;

  final Dio _dio = Dio();

  /// timers for expiry
  final Map<String, Timer> _expiryTimers = {};

  /// ============================
  /// FETCH & ADD RIDE
  /// ============================
  Future<void> fetchAndAddRide(String requestId, int expiresIn) async {
    try {
      /// prevent duplicate ride
      if (rideQueue.any((r) => r["requestId"] == requestId)) {
        print("⚠ Duplicate ride ignored: $requestId");
        return;
      }

      final response = await _dio.get(
        "${ApiServices.riderequests}/api/v1/ride/requests/$requestId",
      );

      final apiRide = response.data["data"];

      /// convert API -> UI format
      final formattedRide = mapApiToScreenData(apiRide, expiresIn);

      rideQueue.insert(0, formattedRide);

      /// start expiry timer
      _startExpiryTimer(requestId, expiresIn);

      print("📥 Ride added to queue: $requestId");
    } catch (e) {
      print("❌ API fetch failed: $e");
    }
  }

  /// ============================
  /// START EXPIRY TIMER
  /// ============================
  void _startExpiryTimer(String requestId, int seconds) {
    /// cancel existing timer if exists
    _expiryTimers[requestId]?.cancel();

    _expiryTimers[requestId] = Timer(Duration(seconds: seconds), () {
      rideQueue.removeWhere((r) => r["requestId"] == requestId);

      _expiryTimers.remove(requestId);
      print("⏳ Ride expired and removed: $requestId");
    });
  }

  /// ============================
  /// REMOVE RIDE (cancel/accept/reject)
  /// ============================
  // void removeRide(String requestId) {
  //   rideQueue.removeWhere((r) => r["requestId"] == requestId);
  //
  //
  //   /// cancel timer
  //   _expiryTimers[requestId]?.cancel();
  //   _expiryTimers.remove(requestId);
  //
  //   print("🗑 Ride removed from queue: $requestId");
  // }
  void removeRide(String requestId, {bool rejectOffer = false}) {
    // Find the item before removing so we know its type
    final item = rideQueue.firstWhereOrNull((r) => r['requestId'] == requestId);

    // If it's a parcel and driver is rejecting (not just expiry/cancel),
    // emit parcel:offer:reject to the server
    if (rejectOffer && item != null && item['type'] == 'parcel') {
      if (Get.isRegistered<DriverParcelController>()) {
        Get.find<DriverParcelController>().rejectCustomerOffer();
      }
    }

    rideQueue.removeWhere((r) => r['requestId'] == requestId);

    _expiryTimers[requestId]?.cancel();
    _expiryTimers.remove(requestId);

    print('🗑 Removed from queue: $requestId');
  }
  /// ============================
  /// CLEAR ALL RIDES
  /// ============================
  void clearQueue() {
    rideQueue.clear();

    for (final timer in _expiryTimers.values) {
      timer.cancel();
    }

    _expiryTimers.clear();

    print("🧹 Ride queue cleared");
  }

  /// ============================
  /// CONTROLLER DISPOSE
  /// ============================
  @override
  void onClose() {
    for (final timer in _expiryTimers.values) {
      timer.cancel();
    }

    _expiryTimers.clear();

    super.onClose();
  }
}

