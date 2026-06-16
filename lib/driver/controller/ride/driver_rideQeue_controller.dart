import 'dart:async';
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:onpick/driver/model/ride/ride_request_model.dart';
import 'package:onpick/network/api_services.dart';

// class DriverRideQueueController extends GetxController {
//   /// Ride queue
//   RxList<Map<String, dynamic>> rideQueue = <Map<String, dynamic>>[].obs;
//
//   final Dio _dio = Dio();
//
//   /// timers for expiry
//   final Map<String, Timer> _expiryTimers = {};
//
//   /// ============================
//   /// FETCH & ADD RIDE
//   /// ============================
//   Future<void> fetchAndAddRide(String requestId, int expiresIn) async {
//     try {
//       /// prevent duplicate ride
//       if (rideQueue.any((r) => r["requestId"] == requestId)) {
//         print("⚠ Duplicate ride ignored: $requestId");
//         return;
//       }
//
//       final response = await _dio.get(
//         "${ApiServices.riderequests}/api/v1/ride/requests/$requestId",
//       );
//
//       final apiRide = response.data["data"];
//
//       /// convert API -> UI format
//       final formattedRide = mapApiToScreenData(apiRide, expiresIn);
//
//       rideQueue.insert(0, formattedRide);
//
//       /// start expiry timer
//       _startExpiryTimer(requestId, expiresIn);
//
//       print("📥 Ride added to queue: $requestId");
//     } catch (e) {
//       print("❌ API fetch failed: $e");
//     }
//   }
//
//   /// ============================
//   /// START EXPIRY TIMER
//   /// ============================
//   void _startExpiryTimer(String requestId, int seconds) {
//     /// cancel existing timer if exists
//     _expiryTimers[requestId]?.cancel();
//
//     _expiryTimers[requestId] = Timer(Duration(seconds: seconds), () {
//       rideQueue.removeWhere((r) => r["requestId"] == requestId);
//
//       _expiryTimers.remove(requestId);
//
//       print("⏳ Ride expired and removed: $requestId");
//     });
//   }
//
//   /// ============================
//   /// REMOVE RIDE (cancel/accept/reject)
//   /// ============================
//   void removeRide(String requestId) {
//     rideQueue.removeWhere((r) => r["requestId"] == requestId);
//
//     /// cancel timer
//     _expiryTimers[requestId]?.cancel();
//     _expiryTimers.remove(requestId);
//
//     print("🗑 Ride removed from queue: $requestId");
//   }
//
//   /// ============================
//   /// CLEAR ALL RIDES
//   /// ============================
//   void clearQueue() {
//     rideQueue.clear();
//
//     for (final timer in _expiryTimers.values) {
//       timer.cancel();
//     }
//
//     _expiryTimers.clear();
//
//     print("🧹 Ride queue cleared");
//   }
//
//   /// ============================
//   /// CONTROLLER DISPOSE
//   /// ============================
//   @override
//   void onClose() {
//     for (final timer in _expiryTimers.values) {
//       timer.cancel();
//     }
//
//     _expiryTimers.clear();
//
//     super.onClose();
//   }
// }


class DriverRideQueueController extends GetxController {
  /// Unified queue — holds both rides and parcels
  RxList<Map<String, dynamic>> rideQueue = <Map<String, dynamic>>[].obs;

  final Dio _dio = Dio();
  final Map<String, Timer> _expiryTimers = {};

  // ════════════════════════════════════════════════════════════════════════════
  // FETCH & ADD  —  auto-detect ride vs parcel by requestId prefix or type
  // For parcels we skip the API (no endpoint) and use socket data directly.
  // ════════════════════════════════════════════════════════════════════════════

  Future<void> fetchAndAddRide(
      String requestId,
      int expiresIn, {
        String type = 'ride',           // 'ride' | 'parcel'
        Map<String, dynamic>? socketData, // raw socket payload for parcels
      }) async {
    // ── Duplicate guard ──────────────────────────────────────────────────────
    if (rideQueue.any((r) => r['requestId'] == requestId)) {
      print('⚠ Duplicate ignored: $requestId');
      return;
    }

    if (type == 'parcel') {
      // ── PARCEL: build queue item directly from socket data ─────────────────
      final item = _buildParcelItem(requestId, expiresIn, socketData ?? {});
      rideQueue.insert(0, item);
      _startExpiryTimer(requestId, expiresIn);
      print('📦 Parcel added to queue: $requestId');
    } else {
      // ── RIDE: fetch from API as before ─────────────────────────────────────
      try {
        final response = await _dio.get(
          '${ApiServices.riderequests}/api/v1/ride/requests/$requestId',
        );
        final apiRide = response.data['data'];
        final formattedRide = mapApiToScreenData(apiRide, expiresIn);
        rideQueue.insert(0, formattedRide);
        _startExpiryTimer(requestId, expiresIn);
        print('📥 Ride added to queue: $requestId');
      } catch (e) {
        print('❌ API fetch failed: $e');
      }
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Build a queue-compatible map from parcel socket payload
  // ─────────────────────────────────────────────────────────────────────────
  Map<String, dynamic> _buildParcelItem(
      String requestId,
      int expiresIn,
      Map<String, dynamic> socketData,
      ) {
    return {
      'requestId': requestId,
      'type': 'parcel',
      'basePrice': socketData['basePrice'] ?? 0,
      'offeredFare': socketData['basePrice'] ?? 0,   // alias for shared UI
      'customerOfferedFare': socketData['basePrice'] ?? 0,
      'expiresIn': expiresIn,
      // Pickup / drop may not be in the socket payload yet — show placeholders
      'pickup': socketData['pickup'] ?? {'address': 'Pickup location'},
      'drop': socketData['drop'] ?? {'address': 'Drop location'},
      'weight': socketData['weight'],
      'description': socketData['description'],
      'senderName': socketData['senderName'],
      'receiverName': socketData['receiverName'],
      // Pass through everything else for the detail screen
      ...socketData,
    };
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Map ride API response → screen format  (unchanged)
  // ─────────────────────────────────────────────────────────────────────────
  Map<String, dynamic> mapApiToScreenData(
      Map<String, dynamic> apiRide, int expiresIn) {
    return {
      'requestId': apiRide['_id'] ?? apiRide['requestId'],
      'type': 'ride',
      'offeredFare': apiRide['offeredFare'] ?? 0,
      'customerOfferedFare': apiRide['customerOfferedFare'] ?? apiRide['offeredFare'] ?? 0,
      'expiresIn': expiresIn,
      'pickup': {
        'address': apiRide['pickup']?['address'] ?? '',
        'location': apiRide['pickup']?['location'],
      },
      'drop': {
        'address': apiRide['drop']?['address'] ?? '',
        'location': apiRide['drop']?['location'],
      },
      'distance': apiRide['distance'],
      'duration': apiRide['duration'],
      'vehicleType': apiRide['vehicleType'],
      'customerId': apiRide['customerId'],
      ...apiRide,
    };
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Expiry timer
  // ─────────────────────────────────────────────────────────────────────────
  void _startExpiryTimer(String requestId, int seconds) {
    _expiryTimers[requestId]?.cancel();
    _expiryTimers[requestId] = Timer(Duration(seconds: seconds), () {
      rideQueue.removeWhere((r) => r['requestId'] == requestId);
      _expiryTimers.remove(requestId);
      print('⏳ Request expired and removed: $requestId');
    });
  }

  void removeRide(String requestId) {
    rideQueue.removeWhere((r) => r['requestId'] == requestId);
    _expiryTimers[requestId]?.cancel();
    _expiryTimers.remove(requestId);
    print('🗑 Removed from queue: $requestId');
  }

  void clearQueue() {
    rideQueue.clear();
    for (final t in _expiryTimers.values) {
      t.cancel();
    }
    _expiryTimers.clear();
    print('🧹 Queue cleared');
  }

  @override
  void onClose() {
    for (final t in _expiryTimers.values) {
      t.cancel();
    }
    _expiryTimers.clear();
    super.onClose();
  }
}
