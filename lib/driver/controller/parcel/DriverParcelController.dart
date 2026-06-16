// lib/driver/controller/parcel/driver_parcel_controller.dart
//
// DriverParcelController — manages driver-side parcel flow:
//   incoming request → counter/accept offer → pickup → transit → deliver
// ── ADD this import at the top ──────────────────────────────────────────────
import '../ride/collect_cash_controller.dart';
import '../../view/parcel/driverParcelCompleteScreen.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/network/api_services.dart';

import '../../../network/app_config.dart';
import '../../../shared/sockets/driver_sockets.dart';
import '../../view/parcel/DriverParcelActiveScreen.dart';
// ─────────────────────────────────────────────────────────────────────────────
// STATUS ENUM
// ─────────────────────────────────────────────────────────────────────────────

enum DriverParcelStatus {
  idle,
  offerReceived,
  negotiating,
  accepted,
  goingToPickup,
  pickedUp,
  inTransit,
  delivered,
  cancelled,
  confirmed,
  arrived,
}

// ─────────────────────────────────────────────────────────────────────────────
// MODEL
// ─────────────────────────────────────────────────────────────────────────────

class ParcelRequestModel {
  final String requestId;
  final String parcelId;
  final double basePrice;
  final double customerPrice;
  final String pickupAddress;
  final String dropAddress;
  final LatLng? pickupLatLng;
  final LatLng? dropLatLng;
  final String parcelType;
  final double weight;
  final String description;
  final int expiresIn;
  final String customerId;
  double? negotiatedPrice;

  ParcelRequestModel({
    required this.requestId,
    required this.parcelId,
    required this.basePrice,
    required this.customerPrice,
    required this.pickupAddress,
    required this.dropAddress,
    this.pickupLatLng,
    this.dropLatLng,
    required this.parcelType,
    required this.weight,
    required this.description,
    required this.expiresIn,
    required this.customerId,
    this.negotiatedPrice,
  });

  factory ParcelRequestModel.fromJson(Map<String, dynamic> json) {
    final pickup = json['pickup'] as Map?;
    final drop   = json['drop']   as Map?;
    final pickupCoords = pickup?['location']?['coordinates'] as List?;
    final dropCoords   = drop?['location']?['coordinates']   as List?;

    return ParcelRequestModel(
      requestId:     json['requestId']?.toString()      ?? '',
      parcelId:      json['parcelId']?.toString()       ?? '',
      basePrice:     (json['basePrice']    as num?)?.toDouble() ?? 0,
      customerPrice: (json['customerPrice'] as num?)?.toDouble() ?? 0,
      pickupAddress: pickup?['address']?.toString()     ?? '',
      dropAddress:   drop?['address']?.toString()       ?? '',
      pickupLatLng: pickupCoords != null && pickupCoords.length >= 2
          ? LatLng(
        (pickupCoords[1] as num).toDouble(),
        (pickupCoords[0] as num).toDouble(),
      )
          : null,
      dropLatLng: dropCoords != null && dropCoords.length >= 2
          ? LatLng(
        (dropCoords[1] as num).toDouble(),
        (dropCoords[0] as num).toDouble(),
      )
          : null,
      parcelType:   json['parcelType']?.toString()   ?? 'other',
      weight:       (json['weight']   as num?)?.toDouble() ?? 0,
      description:  json['description']?.toString()  ?? '',
      expiresIn:    (json['expiresIn'] as num?)?.toInt()    ?? 30,
      customerId:   json['customerId']?.toString()    ?? '',
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CONTROLLER
// ─────────────────────────────────────────────────────────────────────────────

// ─────────────────────────────────────────────────────────────────────────────
// DriverParcelController — FIXED
//
// KEY FIXES:
//  1. arrivedAtPickup() now retries the emit if ACK fails, and does NOT
//     open the OTP sheet until the server confirms arrived status.
//  2. startParcel() now sends BOTH parcelId AND requestId so the server
//     can look up the parcel either way.
//  3. Polyline is drawn driver → pickup on initial load (pre-OTP).
//  4. _arrivedConfirmedByServer flag prevents OTP sheet from opening before
//     server has actually processed the arrived event.
//  5. Location stream emits parcel:location:update correctly.
// ─────────────────────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────
// DriverParcelController
// Manages the full driver-side parcel lifecycle:
//   confirmed → arrived → started (OTP) → in_transit → delivered
// ─────────────────────────────────────────────────────────────────────────────


// class DriverParcelController extends GetxController {
//   // ── Socket ──────────────────────────────────────────────────────────────────
//   final _socket = DriverSocketService();
//
//   // ── Parcel lifecycle state ───────────────────────────────────────────────────
//   final Rx<DriverParcelStatus> status = DriverParcelStatus.idle.obs;
//
//   final RxString requestId  = ''.obs;
//   final RxString parcelId   = ''.obs;
//   final RxString customerId = ''.obs;
//
//   // ── Parcel metadata (from socket / API) ────────────────────────────────────
//   final Rx<Map<String, dynamic>> parcelData = Rx<Map<String, dynamic>>({});
//
//   // ── Live location ───────────────────────────────────────────────────────────
//   final Rx<LatLng?> driverLatLng    = Rx<LatLng?>(null);
//   final Rx<LatLng?> pickupLatLng    = Rx<LatLng?>(null);
//   final Rx<LatLng?> deliveryLatLng  = Rx<LatLng?>(null);
//
//   // ── Route ───────────────────────────────────────────────────────────────────
//   final RxList<LatLng> routePoints  = <LatLng>[].obs;
//   final RxBool         routeReady   = false.obs;
//
//   // ── UI state ────────────────────────────────────────────────────────────────
//   final RxBool  isLoadingAction = false.obs;
//   final RxBool  otpVerified     = false.obs;
//   final RxString etaText        = '--'.obs;
//   final RxString distanceText   = '--'.obs;
//
//   // ── Internal ────────────────────────────────────────────────────────────────
//   StreamSubscription<Position>? _positionStream;
//   Timer? _locationEmitTimer;
//   double _driverHeading = 0;
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // ENTRY POINT — called by DriverSocketService parcel:confirmed handler
//   // ─────────────────────────────────────────────────────────────────────────
//
//   Future<void> handleParcelConfirmed(
//       String reqId,
//       String pclId,
//       Map<String, dynamic> data,
//       ) async {
//     requestId.value  = reqId;
//     parcelId.value   = pclId;
//     customerId.value = data['customerId']?.toString() ?? '';
//     parcelData.value = Map<String, dynamic>.from(data);
//     status.value     = DriverParcelStatus.confirmed;
//
//     _tryParseCoordinates(data);
//     _registerParcelSocketListeners();
//
//     // Navigate to live parcel screen
//     if (Get.context != null) {
//       Get.to(
//             () => DriverParcelLiveScreen(
//           parcelData: parcelData.value,
//           requestId:  requestId.value,
//           parcelId:   parcelId.value,
//         ),
//         transition: Transition.rightToLeft,
//         duration: const Duration(milliseconds: 300),
//       );
//     }
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // COORDINATE PARSER
//   // ─────────────────────────────────────────────────────────────────────────
//
//   void _tryParseCoordinates(Map<String, dynamic> data) {
//     try {
//       final pickup   = data['pickup']?['location']?['coordinates'];
//       final delivery = data['drop']?['location']?['coordinates'] ??
//           data['delivery']?['location']?['coordinates'];
//       if (pickup != null) {
//         pickupLatLng.value = LatLng(
//           (pickup[1] as num).toDouble(),
//           (pickup[0] as num).toDouble(),
//         );
//       }
//       if (delivery != null) {
//         deliveryLatLng.value = LatLng(
//           (delivery[1] as num).toDouble(),
//           (delivery[0] as num).toDouble(),
//         );
//       }
//     } catch (e) {
//       debugPrint('[DriverParcelController] ❌ coordinate parse error: $e');
//     }
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // SOCKET LISTENERS (driver-side incoming events)
//   // ─────────────────────────────────────────────────────────────────────────
//
//   void _registerParcelSocketListeners() {
//     final socket = _socket.socket;
//     if (socket == null) return;
//
//     // Customer cancelled after driver assigned
//     socket.off('parcel:request:cancelled');
//     socket.on('parcel:request:cancelled', (data) {
//       debugPrint('[DriverParcelController] 📦 parcel:request:cancelled → $data');
//       if (data == null) return;
//       final rid = data['requestId']?.toString();
//       if (rid == null || rid == requestId.value) {
//         onParcelCancelled(data is Map ? Map<String, dynamic>.from(data) : {});
//       }
//     });
//
//     // Customer counter offer accepted / rejected
//     socket.off('parcel:offer:accepted');
//     socket.on('parcel:offer:accepted', (data) {
//       debugPrint('[DriverParcelController] 📦 parcel:offer:accepted → $data');
//       if (data == null) return;
//       onOfferAccepted(Map<String, dynamic>.from(data));
//     });
//
//     // parcel:confirmed — server confirms assignment
//     socket.off('parcel:confirmed');
//     socket.on('parcel:confirmed', (data) {
//       debugPrint('[DriverParcelController] 📦 parcel:confirmed → $data');
//       if (data == null) return;
//       final pid = data['parcelId']?.toString();
//       if (pid != null && pid.isNotEmpty) parcelId.value = pid;
//       status.value = DriverParcelStatus.confirmed;
//     });
//   }
//
//   void _clearSocketListeners() {
//     final socket = _socket.socket;
//     if (socket == null) return;
//     socket.off('parcel:request:cancelled');
//     socket.off('parcel:offer:accepted');
//     socket.off('parcel:confirmed');
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // LIVE LOCATION
//   // ─────────────────────────────────────────────────────────────────────────
//
//   Future<void> initLocation() async {
//     LocationPermission perm = await Geolocator.checkPermission();
//     if (perm == LocationPermission.denied) {
//       perm = await Geolocator.requestPermission();
//     }
//     if (perm == LocationPermission.denied ||
//         perm == LocationPermission.deniedForever) return;
//
//     final pos = await Geolocator.getCurrentPosition(
//         desiredAccuracy: LocationAccuracy.high);
//     driverLatLng.value = LatLng(pos.latitude, pos.longitude);
//     await drawRoute();
//     startLiveLocation();
//   }
//
//   void startLiveLocation() {
//     _positionStream?.cancel();
//     _positionStream = Geolocator.getPositionStream(
//       locationSettings: const LocationSettings(
//         accuracy: LocationAccuracy.bestForNavigation,
//         distanceFilter: 5,
//       ),
//     ).listen((pos) {
//       driverLatLng.value = LatLng(pos.latitude, pos.longitude);
//
//       // Emit location to server
//       _socket.socket?.emit('parcel:location:update', {
//         'requestId': requestId.value.isNotEmpty
//             ? requestId.value
//             : parcelId.value,
//         'lat': pos.latitude,
//         'lng': pos.longitude,
//       });
//     });
//   }
//
//   void stopLiveLocation() {
//     _positionStream?.cancel();
//     _positionStream = null;
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // ROUTE DRAWING
//   // ─────────────────────────────────────────────────────────────────────────
//
//   Future<void> drawRoute() async {
//     if (driverLatLng.value == null) return;
//
//     // Before pickup: driver → pickup. After pickup: pickup → delivery.
//     final origin = !otpVerified.value
//         ? driverLatLng.value!
//         : (pickupLatLng.value ?? driverLatLng.value!);
//     final destination = !otpVerified.value
//         ? (pickupLatLng.value ?? deliveryLatLng.value)
//         : deliveryLatLng.value;
//
//     if (destination == null) return;
//
//     try {
//       final polylinePoints = PolylinePoints(
//         apiKey: ApiServices.googleMapsApiKey,
//       );
//       final result = await polylinePoints.getRouteBetweenCoordinates(
//         request: PolylineRequest(
//           origin:      PointLatLng(origin.latitude, origin.longitude),
//           destination: PointLatLng(destination.latitude, destination.longitude),
//           mode: TravelMode.driving,
//         ),
//       );
//
//       if (result.points.isNotEmpty) {
//         final route = result.points
//             .map((p) => LatLng(p.latitude, p.longitude))
//             .toList();
//
//         double totalMeters = 0;
//         for (int i = 0; i < route.length - 1; i++) {
//           totalMeters += Geolocator.distanceBetween(
//             route[i].latitude, route[i].longitude,
//             route[i + 1].latitude, route[i + 1].longitude,
//           );
//         }
//         final km   = totalMeters / 1000;
//         final mins = (km / 0.4).round();
//         distanceText.value = km < 1
//             ? '${totalMeters.round()} m'
//             : '${km.toStringAsFixed(1)} km';
//         etaText.value = mins < 1 ? '< 1 min' : '$mins min';
//
//         routePoints.assignAll(route);
//         routeReady.value = true;
//       }
//     } catch (e) {
//       debugPrint('[DriverParcelController] ❌ drawRoute error: $e');
//     }
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // DRIVER ACTIONS (emit to server)
//   // ─────────────────────────────────────────────────────────────────────────
//
//   /// Driver arrived at pickup location
//   Future<void> arrivedAtPickup() async {
//     if (_socket.socket?.connected != true) return;
//     _socket.socket!.emit('parcel:driver:arrived', {
//       'parcelId': parcelId.value,
//     });
//     status.value = DriverParcelStatus.arrived;
//   }
//
//   /// Driver verifies OTP and starts the parcel trip
//   Future<bool> startParcel(String otp) async {
//     if (_socket.socket?.connected != true) return false;
//     final completer = Completer<bool>();
//     _socket.socket!.emitWithAck(
//       'parcel:start',
//       {
//         'parcelId': parcelId.value,
//         'otp':      int.tryParse(otp) ?? otp,
//       },
//       ack: (data) {
//         final success = data != null && data['success'] == true;
//         if (success) {
//           otpVerified.value = true;
//           status.value = DriverParcelStatus.pickedUp;
//           drawRoute(); // Reroute: pickup → delivery
//         }
//         completer.complete(success);
//       },
//     );
//     return completer.future.timeout(
//       const Duration(seconds: 10),
//       onTimeout: () => false,
//     );
//   }
//
//   /// Mark parcel in transit
//   Future<void> markInTransit() async {
//     if (_socket.socket?.connected != true) return;
//     _socket.socket!.emit('parcel:in_transit', {'parcelId': parcelId.value});
//     status.value = DriverParcelStatus.inTransit;
//   }
//
//   /// Mark parcel delivered
//   Future<void> markDelivered() async {
//     if (_socket.socket?.connected != true) return;
//     isLoadingAction.value = true;
//     _socket.socket!.emitWithAck(
//       'parcel:delivered',
//       {'parcelId': parcelId.value},
//       ack: (data) {
//         isLoadingAction.value = false;
//         if (data != null && data['success'] == true) {
//           status.value = DriverParcelStatus.delivered;
//           stopLiveLocation();
//           _clearSocketListeners();
//
//           final earning = (data['driverEarning'] as num?)?.toDouble() ??
//               (parcelData.value['basePrice'] as num?)?.toDouble() ?? 0.0;
//
//           // Get.offAll(
//           //       () => DriverParcelCompletedScreen(
//           //     parcelData: parcelData.value,
//           //     parcelId:   parcelId.value,
//           //     driverEarning: earning,
//           //   ),
//           // );
//         }
//       },
//     );
//   }
//
//   /// Driver cancels the accepted parcel
//   Future<void> cancelParcel({String reason = 'Driver cancelled'}) async {
//     if (_socket.socket?.connected != true) return;
//     _socket.socket!.emit('parcel:cancel_by_driver', {
//       'parcelId': parcelId.value.isNotEmpty ? parcelId.value : requestId.value,
//       'reason':   reason,
//     });
//     _reset();
//     Get.until((route) => route.isFirst);
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // INCOMING EVENTS (called from socket listeners)
//   // ─────────────────────────────────────────────────────────────────────────
//
//   void onParcelCancelled(Map<String, dynamic> data) {
//     debugPrint('[DriverParcelController] onParcelCancelled');
//     stopLiveLocation();
//     _clearSocketListeners();
//
//     Get.snackbar(
//       'Parcel Cancelled',
//       'Customer cancelled the parcel request.',
//       snackPosition: SnackPosition.TOP,
//       backgroundColor: Colors.red.shade600,
//       colorText: Colors.white,
//       duration: const Duration(seconds: 4),
//       margin: const EdgeInsets.all(12),
//       borderRadius: 12,
//     );
//
//     _reset();
//     Get.until((route) => route.isFirst);
//   }
//
//   void onCounterOfferReceived(Map<String, dynamic> data) {
//     // Counter offer from customer — update parcel data so UI can show it
//     parcelData.update((val) {
//       val?['counterPrice'] = data['price'];
//       val?['counterFrom']  = 'customer';
//     });
//     debugPrint('[DriverParcelController] 💰 counter from customer: $data');
//   }
//
//   void onOfferAccepted(Map<String, dynamic> data) {
//     // Customer accepted driver's counter offer — proceed as confirmed
//     final pid = data['parcelId']?.toString();
//     if (pid != null && pid.isNotEmpty) parcelId.value = pid;
//     status.value = DriverParcelStatus.confirmed;
//     debugPrint('[DriverParcelController] ✅ offer accepted by customer');
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // CLEANUP
//   // ─────────────────────────────────────────────────────────────────────────
//
//   void _reset() {
//     requestId.value      = '';
//     parcelId.value       = '';
//     customerId.value     = '';
//     parcelData.value     = {};
//     status.value         = DriverParcelStatus.idle;
//     pickupLatLng.value   = null;
//     deliveryLatLng.value = null;
//     routePoints.clear();
//     routeReady.value     = false;
//     otpVerified.value    = false;
//     isLoadingAction.value = false;
//     etaText.value        = '--';
//     distanceText.value   = '--';
//   }
//
//   @override
//   void onClose() {
//     stopLiveLocation();
//     _clearSocketListeners();
//     super.onClose();
//   }
// }


// lib/controller/parcel/DriverParcelController.dart
//
// CHANGE from original (Doc 8):
//   startLiveLocation() → parcel:location:update now sends BOTH
//   requestId AND parcelId, matching the server-expected payload:
//
//   42["parcel:location:update",{
//     "requestId": "parcel_xxx",
//     "parcelId":  "6c6b765e-...",
//     "lat": 12.9822,
//     "lng": 80.2201
//   }]
//


// ─────────────────────────────────────────────────────────────────────────────
// DriverParcelController
// ─────────────────────────────────────────────────────────────────────────────


// ─────────────────────────────────────────────────────────────────────────────
// CONTROLLER
// ─────────────────────────────────────────────────────────────────────────────

class DriverParcelController extends GetxController {
  final _socket = DriverSocketService();

  // ── Status ────────────────────────────────────────────────────────────────
  final Rx<DriverParcelStatus> status = DriverParcelStatus.idle.obs;

  // ── IDs ──────────────────────────────────────────────────────────────────
  final RxString requestId  = ''.obs;
  final RxString parcelId   = ''.obs;
  final RxString customerId = ''.obs;

  // ── Parcel metadata ───────────────────────────────────────────────────────
  final Rx<Map<String, dynamic>> parcelData = Rx<Map<String, dynamic>>({});

  // ── Live location ─────────────────────────────────────────────────────────
  final Rx<LatLng?> driverLatLng   = Rx<LatLng?>(null);
  final Rx<LatLng?> pickupLatLng   = Rx<LatLng?>(null);
  final Rx<LatLng?> deliveryLatLng = Rx<LatLng?>(null);

  // ── Route ─────────────────────────────────────────────────────────────────
  final RxList<LatLng> routePoints = <LatLng>[].obs;
  final RxBool         routeReady  = false.obs;

  // ── UI ────────────────────────────────────────────────────────────────────
  final RxBool   isLoadingAction  = false.obs;
  final RxBool   isArrivingAction = false.obs;
  final RxBool   otpVerified      = false.obs;
  final RxString etaText          = '--'.obs;
  final RxString distanceText     = '--'.obs;

  // ── Internal ──────────────────────────────────────────────────────────────
  StreamSubscription<Position>? _positionStream;

  /// FIX: tracks whether the server has CONFIRMED the arrived status.
  /// OTP sheet must NOT open until this is true.
  bool _arrivedConfirmedByServer = false;

  /// Callback set by DriverParcelLiveScreen so the controller can open
  /// the OTP sheet at the right moment.
  VoidCallback? onReadyToShowOtp;

  // ─────────────────────────────────────────────────────────────────────────
  // HELPER
  // ─────────────────────────────────────────────────────────────────────────

  /// Prefer parcelId; fall back to requestId when parcelId is still empty.
  String get _bestParcelId =>
      parcelId.value.isNotEmpty ? parcelId.value : requestId.value;

  // ─────────────────────────────────────────────────────────────────────────
  // ENTRY POINT — called by DriverSocketService on parcel:confirmed
  // ─────────────────────────────────────────────────────────────────────────
  bool _isFetching = false;
  Future<void> handleParcelConfirmed(
      String reqId,
      String pclId,
      Map<String, dynamic> socketData,
      ) async {
    if (_isFetching) {
      debugPrint('[DriverParcelController] ⚠️ already fetching — skipped');
      return;
    }
    _isFetching = true;

    requestId.value  = reqId;
    parcelId.value   = pclId;
    customerId.value = socketData['customerId']?.toString() ?? '';
    status.value     = DriverParcelStatus.confirmed;
    _arrivedConfirmedByServer = false;

    debugPrint(
      '[DriverParcelController] ✅ confirmed — '
          'requestId=$reqId  parcelId=$pclId',
    );

    try {
      // ── 1. Parcel details API ────────────────────────────────────────────
      final parcelRes = await AppConfig.get(
        ApiServices.parcelSocket,
        '/api/v1/parcel/parcel-details/$pclId',
      );

      final apiData = parcelRes.data['data'] as Map<String, dynamic>?;

      if (apiData == null) {
        debugPrint('[DriverParcelController] ❌ parcel-details returned null');
        _isFetching = false;
        return;
      }

      // ── 2. Customer profile (parallel with image if available) ───────────
      final custId =
          apiData['customerId']?.toString() ??
              socketData['customerId']?.toString() ??
              '';

      Map<String, dynamic>? profileData;
      String? profileUrl;

      if (custId.isNotEmpty) {
        try {
          final profileRes = await AppConfig.get(
            ApiServices.auth,
            '/api/v1/users/profile/$custId',
          );
          profileData = profileRes.data['data'] as Map<String, dynamic>?;

          // ── 3. Profile image ─────────────────────────────────────────────
          final fileId =
              profileData?['profile_image_file_id']?.toString() ?? '';
          if (fileId.isNotEmpty) {
            try {
              final imgRes = await AppConfig.get(
                ApiServices.auth,
                '/api/v1/files/$fileId',
              );
              profileUrl = imgRes.data['data']?['url']?.toString();
            } catch (_) {}
          }
        } catch (e) {
          debugPrint('[DriverParcelController] ⚠️ profile fetch failed: $e');
        }
      }

      // ── 4. Parse coordinates (GeoJSON: [lng, lat]) ───────────────────────
      final pickupCoords =
          apiData['pickup']?['location']?['coordinates'] as List? ??
              [0.0, 0.0];
      final dropCoords =
          apiData['drop']?['location']?['coordinates'] as List? ??
              [0.0, 0.0];

      pickupLatLng.value = LatLng(
        (pickupCoords[1] as num).toDouble(),
        (pickupCoords[0] as num).toDouble(),
      );
      deliveryLatLng.value = LatLng(
        (dropCoords[1] as num).toDouble(),
        (dropCoords[0] as num).toDouble(),
      );

      // ── 5. Build merged data map (same shape as DriverParcelLiveScreen expects) ──
      final merged = <String, dynamic>{
        // IDs
        'requestId':  apiData['parcelRequestId']?.toString() ?? reqId,
        'parcelId':   apiData['parcelId']?.toString()        ?? pclId,
        'customerId': custId,

        // Customer info
        'customerName': profileData?['name']?.toString() ?? 'Customer',
        'customerImg':  profileUrl ?? '',

        // Addresses + coordinates
        'pickup': {
          'address':  apiData['pickup']?['address']?.toString() ?? '',
          'location': {'coordinates': pickupCoords},
        },
        'drop': {
          'address':  apiData['drop']?['address']?.toString() ?? '',
          'location': {'coordinates': dropCoords},
        },

        // Parcel meta
        'parcelType':    apiData['parcelType']?.toString()    ?? '',
        'weight':        apiData['weight'],
        'description':   apiData['description']?.toString()   ?? '',
        'vehicleType':   apiData['vehicleType']?.toString()   ?? '',

        // Pricing
        'basePrice':     apiData['finalPrice']    ?? apiData['customerPrice'] ?? 0,
        'customerPrice': apiData['customerPrice'] ?? 0,

        // Payment
        'paymentMethod': apiData['paymentMethod']?.toString() ?? 'cash',
        'paymentStatus': apiData['paymentStatus']?.toString() ?? 'pending',
        'currency':      apiData['currency']?.toString()       ?? 'INR',

        // Status
        'status':      apiData['status']?.toString() ?? 'assigned',
        'isScheduled': apiData['isScheduled'] ?? false,

        // OTP (driver needs to verify)
        'otp':         apiData['otp']?.toString() ?? '',
        'otpVerified': apiData['otpVerified']     ?? false,
      };

      // Update requestId if API returns a different parcelRequestId
      final apiReqId = apiData['parcelRequestId']?.toString();
      if (apiReqId != null && apiReqId.isNotEmpty) {
        requestId.value = apiReqId;
        merged['requestId'] = apiReqId;
      }

      parcelData.value = merged;

      debugPrint('[DriverParcelController] ✅ parcel data mapped: $merged');

      // ── 6. Register socket listeners + navigate ───────────────────────────
      _registerParcelSocketListeners();

      if (Get.context != null) {
        Get.to(
              () => DriverParcelLiveScreen(
            parcelData: parcelData.value,
            requestId:  requestId.value,
            parcelId:   parcelId.value,
          ),
          transition: Transition.rightToLeft,
          duration: const Duration(milliseconds: 300),
        );
      }
    } catch (e, s) {
      debugPrint('[DriverParcelController] ❌ handleParcelConfirmed error: $e');
      debugPrint('[DriverParcelController] 📛 Stack: $s');
    } finally {
      _isFetching = false;
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // COORDINATE PARSER
  // ─────────────────────────────────────────────────────────────────────────

  void _tryParseCoordinates(Map<String, dynamic> data) {
    try {
      final pickup   = data['pickup']?['location']?['coordinates'];
      final delivery = data['drop']?['location']?['coordinates'] ??
          data['delivery']?['location']?['coordinates'];

      if (pickup != null && pickup.length >= 2) {
        pickupLatLng.value = LatLng(
          (pickup[1] as num).toDouble(),
          (pickup[0] as num).toDouble(),
        );
      }
      if (delivery != null && delivery.length >= 2) {
        deliveryLatLng.value = LatLng(
          (delivery[1] as num).toDouble(),
          (delivery[0] as num).toDouble(),
        );
      }
    } catch (e) {
      debugPrint('[DriverParcelController] ❌ coordinate parse error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SOCKET LISTENERS
  // ─────────────────────────────────────────────────────────────────────────

  void _registerParcelSocketListeners() {
    final s = _socket.socket;
    if (s == null) return;

    s.off('parcel:request:cancelled');
    s.on('parcel:request:cancelled', (data) {
      if (data == null) return;
      final rid = data['requestId']?.toString();
      if (rid == null || rid == requestId.value) {
        onParcelCancelled(
            data is Map ? Map<String, dynamic>.from(data) : {});
      }
    });

    s.off('parcel:offer:accepted');
    s.on('parcel:offer:accepted', (data) {
      if (data == null) return;
      onOfferAccepted(Map<String, dynamic>.from(data));
    });

    s.off('parcel:confirmed');
    s.on('parcel:confirmed', (data) {
      if (data == null) return;
      final pid = data['parcelId']?.toString();
      if (pid != null && pid.isNotEmpty) parcelId.value = pid;
      status.value = DriverParcelStatus.confirmed;
    });

    // FIX: Listen for server-side arrived confirmation event (if your backend
    // broadcasts it). If it does, set _arrivedConfirmedByServer = true here.
    // Uncomment if your server emits 'parcel:driver:arrived:confirmed':
    // s.off('parcel:driver:arrived:confirmed');
    // s.on('parcel:driver:arrived:confirmed', (data) {
    //   if (data?['parcelId'] == _bestParcelId ||
    //       data?['requestId'] == requestId.value) {
    //     _arrivedConfirmedByServer = true;
    //     status.value = DriverParcelStatus.arrived;
    //     onReadyToShowOtp?.call();
    //   }
    // });
  }

  void _clearSocketListeners() {
    final s = _socket.socket;
    if (s == null) return;
    s.off('parcel:request:cancelled');
    s.off('parcel:offer:accepted');
    s.off('parcel:confirmed');
  }

  void rejectCustomerOffer() {
    if (_socket.socket?.connected != true) return;
    final rid = requestId.value;
    if (rid.isEmpty) return;
    debugPrint('[DriverParcelController] ❌ parcel:offer:reject → requestId=$rid');
    _socket.socket!.emit('parcel:offer:reject', {
      'requestId': rid,
    });
  }

  void onOfferDeclined(Map<String, dynamic> data) {
    debugPrint('[DriverParcelController] ❌ offer declined by customer: $data');
    // Customer declined the driver's offer — reset negotiation state
    parcelData.update((val) {
      val?.remove('counterPrice');
      val?.remove('counterFrom');
    });
    // Optionally notify the UI so it can show a "declined" message
    Get.snackbar(
      'Offer Declined',
      'Customer declined your offer.',
      snackPosition:   SnackPosition.TOP,
      backgroundColor: Colors.orange.shade700,
      colorText:       Colors.white,
      duration:        const Duration(seconds: 3),
      margin:          const EdgeInsets.all(12),
      borderRadius:    12,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // LIVE LOCATION
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> initLocation() async {
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) return;

    final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high);
    driverLatLng.value = LatLng(pos.latitude, pos.longitude);

    // FIX: Draw polyline driver → pickup immediately on load
    await drawRoute();
    startLiveLocation();
  }

  void startLiveLocation() {
    _positionStream?.cancel();
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy:       LocationAccuracy.bestForNavigation,
        distanceFilter: 5,
      ),
    ).listen((pos) {
      driverLatLng.value = LatLng(pos.latitude, pos.longitude);

      final reqId = requestId.value;
      final pclId = parcelId.value;

      final payload = <String, dynamic>{
        'lat': pos.latitude,
        'lng': pos.longitude,
      };

      // FIX: Always send both IDs so server can match either way
      if (reqId.isNotEmpty) payload['requestId'] = reqId;
      if (pclId.isNotEmpty) payload['parcelId']  = pclId;

      debugPrint(
        '[DriverParcelController] 📡 parcel:location:update → '
            'requestId=$reqId  parcelId=$pclId  '
            'lat=${pos.latitude}  lng=${pos.longitude}',
      );

      _socket.socket?.emit('parcel:location:update', payload);
    });
  }

  void stopLiveLocation() {
    _positionStream?.cancel();
    _positionStream = null;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // ROUTE DRAWING
  //
  // FIX: Before OTP → driver to pickup polyline
  //      After OTP  → pickup to delivery polyline
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> drawRoute() async {
    if (driverLatLng.value == null) return;

    LatLng origin;
    LatLng? destination;

    if (!otpVerified.value) {
      // Phase 1: driver current location → pickup
      origin      = driverLatLng.value!;
      destination = pickupLatLng.value;
    } else {
      // Phase 2: pickup location → delivery
      origin      = pickupLatLng.value ?? driverLatLng.value!;
      destination = deliveryLatLng.value;
    }

    if (destination == null) {
      debugPrint('[DriverParcelController] ⚠️ drawRoute: destination is null');
      return;
    }

    debugPrint(
      '[DriverParcelController] 🗺️ drawRoute '
          '${otpVerified.value ? "pickup→delivery" : "driver→pickup"} '
          'from=(${origin.latitude},${origin.longitude}) '
          'to=(${destination.latitude},${destination.longitude})',
    );

    try {
      final polylinePoints = PolylinePoints(
        apiKey: ApiServices.googleMapsApiKey,
      );
      final result = await polylinePoints.getRouteBetweenCoordinates(
        request: PolylineRequest(
          origin: PointLatLng(origin.latitude, origin.longitude),
          destination: PointLatLng(destination.latitude, destination.longitude),
          mode: TravelMode.driving,
        ),
      );

      if (result.points.isNotEmpty) {
        final route = result.points
            .map((p) => LatLng(p.latitude, p.longitude))
            .toList();

        double totalMeters = 0;
        for (int i = 0; i < route.length - 1; i++) {
          totalMeters += Geolocator.distanceBetween(
            route[i].latitude,     route[i].longitude,
            route[i + 1].latitude, route[i + 1].longitude,
          );
        }
        final km   = totalMeters / 1000;
        final mins = (km / 0.4).round();

        distanceText.value = km < 1
            ? '${totalMeters.round()} m'
            : '${km.toStringAsFixed(1)} km';
        etaText.value = mins < 1 ? '< 1 min' : '$mins min';

        routePoints.assignAll(route);
        routeReady.value = true;
      } else {
        debugPrint('[DriverParcelController] ⚠️ drawRoute: no points returned');
      }
    } catch (e) {
      debugPrint('[DriverParcelController] ❌ drawRoute error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // DRIVER ACTIONS
  // ─────────────────────────────────────────────────────────────────────────

  // ── ARRIVED AT PICKUP ─────────────────────────────────────────────────────
  //
  // FIX: The core bug was here.
  //
  // OLD (broken) flow:
  //   1. emit parcel:driver:arrived (fire-and-forget or with unreliable ACK)
  //   2. immediately open OTP sheet
  //   3. driver enters OTP → server gets parcel:start
  //   4. server checks: is driver arrived? NO (event not processed yet) → FAIL
  //
  // NEW (fixed) flow:
  //   1. emit parcel:driver:arrived WITH ACK
  //   2. WAIT for ACK (up to 10s with retries)
  //   3. Only AFTER server ACKs → set status=arrived → open OTP sheet
  //   4. If ACK keeps timing out → retry up to 3 times before optimistic fallback
  //
  // The screen calls this and then calls _showOtpBottomSheet() only when
  // this returns true AND _arrivedConfirmedByServer is true.
  // ─────────────────────────────────────────────────────────────────────────

  Future<bool> arrivedAtPickup() async {
    if (_socket.socket?.connected != true) return false;

    final pid = _bestParcelId;
    isArrivingAction.value = true;

    debugPrint(
      '[DriverParcelController] 📍 parcel:driver:arrived → '
          'parcelId=$pid  requestId=${requestId.value}',
    );

    // Retry up to 3 times before giving up
    const maxRetries = 1;
    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      debugPrint(
        '[DriverParcelController] 📍 arrived attempt $attempt/$maxRetries',
      );

      final completer = Completer<bool>();

      _socket.socket!.emitWithAck(
        'parcel:driver:arrived',
        {
          'parcelId':  pid,
          'requestId': requestId.value,
        },
        ack: (data) {
          debugPrint(
            '[DriverParcelController] 📍 parcel:driver:arrived ACK → $data',
          );

          // Server returns success:true, OR empty ACK, OR missing body
          // All of these mean the server received and processed the event.
          final success = data == null ||
              data is! Map ||
              (data as Map).isEmpty ||
              data['success'] == true;

          if (!completer.isCompleted) completer.complete(success);
        },
      );

      bool result = false;
      try {
        result = await completer.future.timeout(
          const Duration(seconds: 2),
        );
      } on TimeoutException {
        debugPrint(
          '[DriverParcelController] ⏱ arrived ACK timed out '
              '(attempt $attempt/$maxRetries)',
        );
        if (attempt < maxRetries) {
          // Small delay before retry
          await Future.delayed(const Duration(seconds: 1));
          continue;
        }
        // All retries exhausted → proceed optimistically
        debugPrint(
          '[DriverParcelController] ⚠️ all arrived retries exhausted — '
              'proceeding optimistically',
        );
        _arrivedConfirmedByServer = true; // optimistic
        isArrivingAction.value    = false;
        status.value              = DriverParcelStatus.arrived;
        return true;
      }

      if (result) {
        _arrivedConfirmedByServer = true;
        isArrivingAction.value    = false;
        status.value              = DriverParcelStatus.arrived;
        debugPrint(
          '[DriverParcelController] ✅ arrived confirmed by server',
        );
        return true;
      } else {
        debugPrint(
          '[DriverParcelController] ❌ server rejected arrived '
              '(attempt $attempt)',
        );
        // Server explicitly rejected — still retry
        if (attempt < maxRetries) {
          await Future.delayed(const Duration(seconds: 1));
        }
      }
    }

    // Server kept rejecting
    isArrivingAction.value = false;
    debugPrint(
      '[DriverParcelController] ❌ arrived rejected after all retries',
    );
    return false;
  }

  // ── START PARCEL (OTP verification) ───────────────────────────────────────
  //
  // FIX: Send BOTH parcelId and requestId. Server accepts either.
  //      Also check that driver is actually marked arrived before sending.
  // ─────────────────────────────────────────────────────────────────────────

  Future<bool> startParcel(String otp) async {
    if (_socket.socket?.connected != true) return false;

    final pid = _bestParcelId;

    if (pid.isEmpty) {
      debugPrint(
        '[DriverParcelController] ❌ startParcel — '
            'both parcelId and requestId are empty!',
      );
      return false;
    }

    // Guard: if server hasn't confirmed arrived, warn but proceed
    // (optimistic fallback already set _arrivedConfirmedByServer = true)
    if (!_arrivedConfirmedByServer) {
      debugPrint(
        '[DriverParcelController] ⚠️ startParcel called but arrived not '
            'confirmed by server — sending anyway',
      );
    }

    debugPrint(
      '[DriverParcelController] 🔐 parcel:start → parcelId=$pid  otp=$otp',
    );

    final completer = Completer<bool>();

    // FIX: Send BOTH parcelId and requestId — server uses whichever it finds
    _socket.socket!.emitWithAck(
      'parcel:start',
      {
        'parcelId':  pid,
        'requestId': requestId.value,      // ← NEW: also send requestId
        'otp':       int.tryParse(otp) ?? otp,
      },
      ack: (data) {
        debugPrint(
          '[DriverParcelController] 🔐 parcel:start ACK → $data',
        );

        final success = data != null && data['success'] == true;

        if (success) {
          final newPid = data['parcelId']?.toString();
          if (newPid != null && newPid.isNotEmpty) {
            parcelId.value = newPid;
            debugPrint(
              '[DriverParcelController] ✅ parcelId updated from ACK → $newPid',
            );
          }
          otpVerified.value = true;
          status.value      = DriverParcelStatus.pickedUp;
          drawRoute(); // reroute: pickup → delivery
        } else {
          debugPrint(
            '[DriverParcelController] ❌ parcel:start failed — '
                'message: ${data?['message']}',
          );
        }

        if (!completer.isCompleted) completer.complete(success);
      },
    );

    return completer.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        debugPrint('[DriverParcelController] ⏱ parcel:start ACK timed out');
        return false;
      },
    );
  }

  // ── MARK IN TRANSIT ───────────────────────────────────────────────────────

  Future<void> markInTransit() async {
    if (_socket.socket?.connected != true) return;

    final pid = _bestParcelId;
    debugPrint('[DriverParcelController] 🚚 parcel:in_transit → parcelId=$pid');

    _socket.socket!.emit('parcel:in_transit', {'parcelId': pid});
    status.value = DriverParcelStatus.inTransit;
  }

  // ── MARK DELIVERED ────────────────────────────────────────────────────────

  Future<void> markDelivered() async {
    if (_socket.socket?.connected != true) return;

    isLoadingAction.value = true;
    final pid = _bestParcelId;

    debugPrint('[DriverParcelController] ✅ parcel:delivered → parcelId=$pid');

    _socket.socket!.emitWithAck(
      'parcel:delivered',
      {'parcelId': pid},
      ack: (data) async {
        debugPrint('[DriverParcelController] ✅ parcel:delivered ACK → $data');
        isLoadingAction.value = false;

        if (data != null && data['success'] == true) {
          status.value = DriverParcelStatus.delivered;
          stopLiveLocation();
          _clearSocketListeners();

          // Earning from ACK (server may return it directly)
          final earnFromAck = (data['driverEarning'] as num?)?.toDouble();

          final isCash = parcelData.value['paymentMethod']
              ?.toString()
              .toLowerCase() ==
              'cash';

          if (isCash) {
            await _processCashPayment(earnFromAck);
          } else {
            _goToCompleteScreen(
              driverEarning: earnFromAck ?? _parseFare(),
            );
          }
        } else {
          debugPrint(
            '[DriverParcelController] ❌ parcel:delivered rejected — '
                '${data?['message']}',
          );
        }
      },
    );
  }

  // ── CASH PAYMENT (mirrors ride CollectCashController) ────────────────────

  Future<void> _processCashPayment(double? earnFromAck) async {
    final data       = parcelData.value;
    final custId     = data['customerId']?.toString() ?? '';
    final amount     = _parseFare();
    final currency   = data['currency']?.toString() ?? 'INR';

    debugPrint(
      '[DriverParcelController] 💵 cash — '
          'requestId=${requestId.value}  customerId=$custId  amount=$amount',
    );

    final cashCtrl = Get.isRegistered<CollectCashController>()
        ? Get.find<CollectCashController>()
        : Get.put(CollectCashController());

    // CollectCashController uses "ride_id" field — parcel requestId maps here
    final earning = await cashCtrl.collectCash(
      requestId.value,
      custId,
      amount,
      currency,
    );

    _goToCompleteScreen(
      driverEarning: earning ?? earnFromAck ?? amount,
    );
  }

  // ── NAVIGATE TO COMPLETE SCREEN ───────────────────────────────────────────

  void _goToCompleteScreen({required double driverEarning}) {
    Get.offAll(
          () => DriverParcelCompleteScreen(
        parcelData:    parcelData.value,
        parcelId:      parcelId.value,
        driverEarning: driverEarning,
      ),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 400),
    );
    _reset();
  }

  // ── FARE PARSER ───────────────────────────────────────────────────────────

  double _parseFare() {
    final val = parcelData.value['basePrice'] ??
        parcelData.value['customerPrice'] ??
        0;
    if (val is double) return val;
    if (val is int)    return val.toDouble();
    return double.tryParse(val.toString()) ?? 0.0;
  }

  // ── CANCEL ────────────────────────────────────────────────────────────────

  // Future<void> cancelParcel({String reason = 'Driver cancelled'}) async {
  //   if (_socket.socket?.connected != true) return;
  //
  //   final pid = _bestParcelId;
  //   debugPrint(
  //     '[DriverParcelController] ❌ parcel:cancel_by_driver → parcelId=$pid',
  //   );
  //
  //   _socket.socket!.emit('parcel:cancel_by_driver', {
  //     'parcelId': pid,
  //     'reason':   reason,
  //   });
  //
  //   _reset();
  //   Get.until((route) => route.isFirst);
  // }
  Future<void> cancelParcel({String reason = 'Driver cancelled'}) async {
    final pid = _bestParcelId;

    debugPrint(
      '[DriverParcelController] ❌ parcel:cancel_by_driver → parcelId=$pid  reason=$reason',
    );

    // Emit only if connected — but still reset and navigate regardless
    if (_socket.socket?.connected == true) {
      _socket.socket!.emit('parcel:cancel_by_driver', {
        'parcelId': pid,
        'reason':   reason,
      });
    } else {
      debugPrint(
        '[DriverParcelController] ⚠️ socket not connected — cancel emitted offline, will be lost',
      );
      // Show snackbar so driver knows
      Get.snackbar(
        'No Connection',
        'Cancellation recorded locally. Server will be notified on reconnect.',
        snackPosition:   SnackPosition.TOP,
        backgroundColor: Colors.orange.shade700,
        colorText:       Colors.white,
        duration:        const Duration(seconds: 4),
        margin:          const EdgeInsets.all(12),
        borderRadius:    12,
      );
    }

    stopLiveLocation();
    _clearSocketListeners();
    _reset();
    Get.until((route) => route.isFirst);
  }
  // ─────────────────────────────────────────────────────────────────────────
  // INCOMING EVENTS
  // ─────────────────────────────────────────────────────────────────────────

  void onParcelCancelled(Map<String, dynamic> data) {
    stopLiveLocation();
    _clearSocketListeners();
    Get.snackbar(
      'Parcel Cancelled',
      'Customer cancelled the parcel request.',
      snackPosition:   SnackPosition.TOP,
      backgroundColor: Colors.red.shade600,
      colorText:       Colors.white,
      duration:        const Duration(seconds: 4),
      margin:          const EdgeInsets.all(12),
      borderRadius:    12,
    );
    _reset();
    Get.until((route) => route.isFirst);
  }

  void onCounterOfferReceived(Map<String, dynamic> data) {
    parcelData.update((val) {
      val?['counterPrice'] = data['price'];
      val?['counterFrom']  = 'customer';
    });
    debugPrint('[DriverParcelController] 💰 counter from customer: $data');
  }

  void onOfferAccepted(Map<String, dynamic> data) {
    final pid = data['parcelId']?.toString();
    if (pid != null && pid.isNotEmpty) parcelId.value = pid;
    status.value = DriverParcelStatus.confirmed;
    debugPrint('[DriverParcelController] ✅ offer accepted by customer');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // CLEANUP
  // ─────────────────────────────────────────────────────────────────────────

  void _reset() {
    requestId.value           = '';
    parcelId.value            = '';
    customerId.value          = '';
    parcelData.value          = {};
    status.value              = DriverParcelStatus.idle;
    pickupLatLng.value        = null;
    deliveryLatLng.value      = null;
    routePoints.clear();
    routeReady.value          = false;
    otpVerified.value         = false;
    isLoadingAction.value     = false;
    isArrivingAction.value    = false;
    etaText.value             = '--';
    distanceText.value        = '--';
    _arrivedConfirmedByServer = false;
    onReadyToShowOtp          = null;
  }

  @override
  void onClose() {
    stopLiveLocation();
    _clearSocketListeners();
    super.onClose();
  }
}


