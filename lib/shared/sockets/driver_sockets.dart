import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:onpick/driver/controller/ride/driver_dashboard_controller.dart';
import 'package:onpick/driver/controller/ride/driver_rideQeue_controller.dart';
import 'package:onpick/driver/controller/ride/ride_controller.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:geolocator/geolocator.dart';

import '../../driver/controller/parcel/DriverParcelController.dart';

/// old
// class DriverSocketService {
//   static final DriverSocketService _instance = DriverSocketService._internal();
//   factory DriverSocketService() => _instance;
//   DriverSocketService._internal();
//
//   IO.Socket? socket;
//   Timer? _locationTimer;
//
//   String? _currentDriverId;
//   String? _activeRideId;
//   String? _activeRequestId;
//   String? _lastVehicleType;
//
//   bool get isConnected => socket?.connected ?? false;
//   String? get connectedUserId => _connectedUserId;
//   String? _connectedUserId;
//
//   void Function(bool isOnline, bool isOnRide)? onDriverStatusRecovered;
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // CONNECT
//   //
//   // FIX: Added `forceReconnect` flag.
//   // On a role switch (Customer → Driver), the old socket object may still
//   // exist (from a previous Driver session before the user switched away).
//   // The old guard `if (socket != null && socket!.connected) return;` silently
//   // skipped reconnection, leaving the server believing the client is still
//   // a customer. We now destroy and recreate the socket when forceReconnect
//   // is true so the server receives a fresh auth handshake with userType=driver.
//   // ─────────────────────────────────────────────────────────────────────────
// void connect(String userId, {bool forceReconnect = false}) async {
//     _connectedUserId = userId;
//
//     if (forceReconnect && socket != null) {
//       debugPrint("🔄 DriverSocket: force-reconnect — destroying old socket");
//       socket!.io.options!['reconnection'] = false; // stop auto-reconnect FIRST
//       socket!.clearListeners();
//       socket!.disconnect();
//       socket!.dispose();
//       socket = null;
//       await Future.delayed(
//         const Duration(milliseconds: 300),
//       ); // let transport close
//     }
//
//     // If already connected (e.g. called twice during init), bail out
//     if (socket != null) {
//       debugPrint("⚠️ DriverSocket: socket already exists — skipping");
//       return;
//     }
//
//     debugPrint("🔌 DriverSocket: connecting userId=$userId userType=driver");
//
//     socket = IO.io(
//       ApiServices.socketBaseUrl,
//       IO.OptionBuilder()
//           .setTransports(['websocket'])
//           .setAuth({"userId": userId, "userType": "driver"})
//           .enableForceNew()
//           .disableAutoConnect()
//           .enableReconnection()
//           .setReconnectionAttempts(999999)
//           .setReconnectionDelay(2000)
//           .setReconnectionDelayMax(5000)
//           .setTimeout(30000)
//           .build(),
//     );
//
//     socket!.connect();
//
//     socket!.onConnect((_) {
//       debugPrint("🟢 DriverSocket: CONNECTED as driver userId=$userId");
//       _registerCoreListeners();
//       _registerParcelListeners();
//      // _attemptReconnectRecovery();
//     });
//
//     socket!.onReconnect((_) {
//       debugPrint("🔄 DriverSocket: RECONNECTED");
//       _registerCoreListeners(); // re-register on reconnect too
//      // _attemptReconnectRecovery();
//     });
//
//     socket!.onDisconnect((_) {
//       debugPrint("🔴 DriverSocket: DISCONNECTED");
//       _stopLocationUpdates();
//     });
//
//     socket!.onConnectError(
//       (err) => debugPrint("❌ DriverSocket: connect error: $err"),
//     );
//     socket!.onError((err) => debugPrint("❌ DriverSocket: socket error: $err"));
//     socket!.onAny(
//       (event, data) => debugPrint("📡 DriverSocket EVENT => $event : $data"),
//     );
//   }
//
//   void disconnect() {
//     debugPrint("🔴 DriverSocket: disconnecting...");
//     socket?.io.options!['reconnection'] = false; // STOP auto-reconnect first
//     socket?.clearListeners();
//     socket?.disconnect();
//     socket?.dispose();
//     socket = null;
//     _connectedUserId = null;
//     _stopLocationUpdates();
//     debugPrint("🔴 DriverSocket: fully disconnected and disposed");
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RECONNECT RECOVERY (unchanged)
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void _attemptReconnectRecovery() {
//     if (socket?.connected != true) return;
//
//     final Map<String, dynamic> lastKnownState = {};
//     if (_activeRideId != null) lastKnownState["rideId"] = _activeRideId;
//     if (_activeRequestId != null) {
//       lastKnownState["requestId"] = _activeRequestId;
//     }
//
//     debugPrint(
//       "🔄 DriverSocket: emitting reconnect:recover state=$lastKnownState",
//     );
//
//     socket!.emitWithAck(
//       "reconnect:recover",
//       {"lastKnownState": lastKnownState},
//       ack: (data) async {
//         debugPrint("🔄 DriverSocket: recovery response: $data");
//
//         if (data == null || data["success"] != true) {
//           debugPrint("⚠️ DriverSocket: recovery failed or no active session");
//           return;
//         }
//
//         final rawDriverStatus = data["driverStatus"];
//         final Map<String, dynamic>? driverStatus = rawDriverStatus != null
//             ? Map<String, dynamic>.from(rawDriverStatus)
//             : null;
//
//         final bool wasOnline = driverStatus?["isOnline"] == true;
//         final bool isOnRide = driverStatus?["isOnRide"] == true;
//
//         onDriverStatusRecovered?.call(wasOnline, isOnRide);
//
//         final Map<String, dynamic>? rideBlock =
//             (data["activeRide"] != null
//                 ? Map<String, dynamic>.from(data["activeRide"])
//                 : null) ??
//             (data["confirmedRide"] != null
//                 ? Map<String, dynamic>.from(data["confirmedRide"])
//                 : null);
//
//         final String? rideStatus =
//             rideBlock?["status"]?.toString() ?? data["rideStatus"]?.toString();
//         final String? rideId =
//             rideBlock?["rideId"]?.toString() ?? data["rideId"]?.toString();
//
//         if (rideId != null) _activeRideId = rideId;
//
//         if (isOnRide && rideId != null && rideStatus != null) {
//           final Map<String, dynamic> merged = {
//             ...data,
//             ...?rideBlock,
//             "rideId": rideId,
//           };
//           await _restoreByStatus(rideStatus, merged);
//         } else if (wasOnline && !isOnRide) {
//           debugPrint(
//             "📡 DriverSocket: re-emitting driver:online after reconnect",
//           );
//           final success = await goOnline(_lastVehicleType ?? "economy");
//           debugPrint(
//             success
//                 ? "✅ driver:online re-emitted"
//                 : "⚠️ driver:online re-emit failed",
//           );
//         }
//       },
//     );
//   }
//
//   Future<void> _restoreByStatus(
//     String rideStatus,
//     Map<String, dynamic> data,
//   ) async {
//     switch (rideStatus) {
//       case "driver_assigned":
//         await _restoreDriverAssigned(data);
//         break;
//       case "driver_arrived":
//       case "in_progress":
//       case "started":
//         await _restoreInProgress(data);
//         break;
//       case "searching_driver":
//         debugPrint("🔍 DriverSocket: still searching — no restore needed");
//         break;
//       case "completed":
//       case "cancelled":
//         _clearActiveRide();
//         break;
//       default:
//         debugPrint(
//           "⚠️ DriverSocket: unknown rideStatus during recovery: $rideStatus",
//         );
//     }
//   }
//
//   Future<void> _restoreDriverAssigned(Map<String, dynamic> data) async {
//     final String? rideId = data["rideId"];
//     if (rideId == null) return;
//     final String? requestId =
//         _activeRequestId ?? await _fetchRequestIdByRideId(rideId);
//     if (requestId == null) return;
//     _activeRequestId = requestId;
//     final ctrl = _getOrCreateLiveRideController();
//     await ctrl.handleRideConfirmed(requestId, rideId, data["customerId"] ?? "");
//   }
//
//   Future<void> _restoreInProgress(Map<String, dynamic> data) async {
//     final String? rideId = data["rideId"];
//     if (rideId == null) return;
//     final String? requestId =
//         _activeRequestId ?? await _fetchRequestIdByRideId(rideId);
//     if (requestId == null) return;
//     _activeRequestId = requestId;
//     final ctrl = _getOrCreateLiveRideController();
//     await ctrl.handleRideConfirmed(requestId, rideId, data["customerId"] ?? "");
//     _startLocationUpdates();
//   }
//
//   void _clearActiveRide() {
//     _activeRideId = null;
//     _activeRequestId = null;
//   }
//
//   DriverLiveRideController _getOrCreateLiveRideController() {
//     if (Get.isRegistered<DriverLiveRideController>()) {
//       return Get.find<DriverLiveRideController>();
//     }
//     return Get.put(DriverLiveRideController(), permanent: true);
//   }
//
//   Future<String?> _fetchRequestIdByRideId(String rideId) async {
//     try {
//       final response = await AppConfig.get(
//         ApiServices.auth,
//         "/api/v1/ride/rides/$rideId",
//       );
//       final body = response.data;
//       if (body["status"] == "success") {
//         return body["data"]?["rideRequestId"]?.toString();
//       }
//     } catch (e) {
//       debugPrint("❌ DriverSocket: failed to fetch rideRequestId: $e");
//     }
//     return null;
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // CORE LISTENERS (unchanged)
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void _registerCoreListeners() {
//     socket?.off("ride:request:new");
//     socket?.off("ride:confirmed");
//     socket?.off("ride:request_cancelled");
//
//     socket?.on("ride:confirmed", (data) async {
//       final requestId = data["requestId"];
//       final rideId = data["rideId"];
//       if (requestId == null || rideId == null) return;
//       _activeRideId = rideId;
//       _activeRequestId = requestId;
//       final ctrl = _getOrCreateLiveRideController();
//       await ctrl.handleRideConfirmed(requestId, rideId, data["customerId"]);
//     });
//
//     socket?.on("ride:request_cancelled", (data) {
//       final requestId = data["requestId"];
//       if (requestId == null) return;
//       if (_activeRequestId == requestId) _clearActiveRide();
//       if (Get.isRegistered<DriverRideQueueController>()) {
//         Get.find<DriverRideQueueController>().removeRide(requestId);
//       }
//     });
//
//     socket?.on("ride:request:new", (data) async {
//       if (Get.isRegistered<DriverDashboardController>()) {
//         if (!Get.find<DriverDashboardController>().isOnline.value) return;
//       }
//       final requestId = data["requestId"];
//       if (requestId == null) return;
//
//       DriverRideQueueController queueController;
//       if (Get.isRegistered<DriverRideQueueController>()) {
//         queueController = Get.find<DriverRideQueueController>();
//       } else {
//         queueController = Get.put(DriverRideQueueController(), permanent: true);
//       }
//       await queueController.fetchAndAddRide(requestId, data["expiresIn"] ?? 30);
//
//       // if (Get.isRegistered<AppLifecycleService>()) {
//       //   final lifecycle = Get.find<AppLifecycleService>();
//       //   if (lifecycle.isInBackground.value) {
//       //     await OverlayService.showRideRequest({
//       //       "requestId": requestId,
//       //       "expiresIn": data["expiresIn"],
//       //     });
//       //   }
//       // }
//     });
//   }
//
//   void _registerParcelListeners() {
//     socket?.off("parcel:request:new");
//
//     socket?.on("parcel:request:new", (data) async {
//       debugPrint("📦 NEW PARCEL REQUEST: $data");
//
//       final requestId = data["requestId"];
//       if (requestId == null) return;
//
//       // ✅ Check driver online
//       if (Get.isRegistered<DriverDashboardController>()) {
//         if (!Get.find<DriverDashboardController>().isOnline.value) {
//           debugPrint("❌ Driver offline → ignoring parcel request");
//           return;
//         }
//       }
//
//       // ✅ Use queue controller (reuse or create new)
//       DriverRideQueueController queueController;
//
//       if (Get.isRegistered<DriverRideQueueController>()) {
//         queueController = Get.find<DriverRideQueueController>();
//       } else {
//         queueController = Get.put(DriverRideQueueController(), permanent: true);
//       }
//
//       // ✅ Add parcel request to queue
//       await queueController.fetchAndAddRide(
//         requestId,
//         data["expiresIn"] ?? 30,
//       );
//
//       debugPrint("✅ Parcel request added to queue → $requestId");
//     });
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // GO ONLINE / OFFLINE / RIDE ACTIONS (unchanged)
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<bool> goOnline(String vehicleType) async {
//     _lastVehicleType = vehicleType;
//     if (socket?.connected != true) return false;
//
//     try {
//       if (!await Geolocator.isLocationServiceEnabled()) return false;
//       LocationPermission permission = await Geolocator.checkPermission();
//       if (permission == LocationPermission.denied) {
//         permission = await Geolocator.requestPermission();
//       }
//       if (permission == LocationPermission.denied ||
//           permission == LocationPermission.deniedForever)
//         return false;
//
//       final position = await Geolocator.getCurrentPosition(
//         desiredAccuracy: LocationAccuracy.high,
//       );
//
//       final completer = Completer<bool>();
//       socket!.emitWithAck(
//         "driver:online",
//         {
//           "vehicleType": vehicleType,
//           "location": {
//             "latitude": position.latitude,
//             "longitude": position.longitude,
//           },
//         },
//         ack: (data) =>
//             completer.complete(data != null && data["success"] == true),
//       );
//
//       final result = await completer.future;
//       if (result) _startLocationUpdates();
//       return result;
//     } catch (e) {
//       debugPrint("❌ DriverSocket: goOnline error: $e");
//       return false;
//     }
//   }
//
//   Future<void> startRide(
//     String rideId,
//     String otp,
//     String driverId, {
//     Function()? onSuccess,
//     Function(String)? onError,
//   }) async {
//     if (socket?.connected != true) {
//       onError?.call("Socket not connected");
//       return;
//     }
//     socket!.emitWithAck(
//       "ride:start",
//       {"rideId": rideId, "otp": otp, "driverId": driverId},
//       ack: (data) {
//         if (data != null && data["success"] == true) {
//           onSuccess?.call();
//         } else {
//           onError?.call(data?["message"] ?? "OTP verification failed");
//         }
//       },
//     );
//   }
//
//   void _startLocationUpdates() {
//     _locationTimer?.cancel();
//     _locationTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
//       if (socket?.connected != true) return;
//       final position = await Geolocator.getCurrentPosition(
//         desiredAccuracy: LocationAccuracy.high,
//       );
//       socket!.emit("location:update", {
//         "latitude": position.latitude,
//         "longitude": position.longitude,
//         "speed": position.speed,
//         "vehicleType": _lastVehicleType ?? "economy",
//       });
//     });
//   }
//
//   void goOffline() {
//     if (socket?.connected != true) return;
//     socket!.emit("driver:offline");
//     _stopLocationUpdates();
//   }
//
//   void _stopLocationUpdates() {
//     _locationTimer?.cancel();
//     _locationTimer = null;
//   }
//
//   void selectDriver(String requestId, String driverId) {
//     if (socket?.connected != true) return;
//     socket!.emitWithAck("ride:offer:select", {
//       "requestId": requestId,
//       "driverId": driverId,
//     }, ack: (data) => debugPrint("✅ ride:offer:select: $data"));
//   }
//
//   Future<void> rideOfferCreate(String requestId, int offeredFare) async {
//     if (socket?.connected != true) return;
//     socket!.emitWithAck("ride:offer:create", {
//       "requestId": requestId,
//       "offeredFare": offeredFare,
//     }, ack: (data) => debugPrint("✅ ride:offer:create: $data"));
//   }
// }

// lib/shared/sockets/driver_socket_service.dart
//
// DriverSocketService — handles BOTH ride and parcel events on a single
// authenticated driver WebSocket connection.


//
// class DriverSocketService {
//   static final DriverSocketService _instance = DriverSocketService._internal();
//   factory DriverSocketService() => _instance;
//   DriverSocketService._internal();
//
//   IO.Socket? socket;
//   Timer? _locationTimer;
//
//   String? _currentDriverId;
//   String? _activeRideId;
//   String? _activeRequestId;
//   String? _lastVehicleType;
//
//   // ── Parcel state ──────────────────────────────────────────────────────────
//   String? _activeParcelRequestId;
//   String? _activeParcelId;
//
//   bool get isConnected => socket?.connected ?? false;
//   String? get connectedUserId => _connectedUserId;
//   String? _connectedUserId;
//
//   void Function(bool isOnline, bool isOnRide)? onDriverStatusRecovered;
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // CONNECT
//   // ─────────────────────────────────────────────────────────────────────────
//
//   void connect(String userId, {bool forceReconnect = false}) async {
//     _connectedUserId = userId;
//
//     if (forceReconnect && socket != null) {
//       debugPrint('🔄 DriverSocket: force-reconnect — destroying old socket');
//       socket!.io.options!['reconnection'] = false;
//       socket!.clearListeners();
//       socket!.disconnect();
//       socket!.dispose();
//       socket = null;
//       await Future.delayed(const Duration(milliseconds: 300));
//     }
//
//     if (socket != null) {
//       debugPrint('⚠️ DriverSocket: socket already exists — skipping');
//       return;
//     }
//
//     debugPrint('🔌 DriverSocket: connecting userId=$userId userType=driver');
//
//     socket = IO.io(
//       ApiServices.socketBaseUrl,
//       IO.OptionBuilder()
//           .setTransports(['websocket'])
//           .setAuth({'userId': userId, 'userType': 'driver'})
//           .enableForceNew()
//           .disableAutoConnect()
//           .enableReconnection()
//           .setReconnectionAttempts(999999)
//           .setReconnectionDelay(2000)
//           .setReconnectionDelayMax(5000)
//           .setTimeout(30000)
//           .build(),
//     );
//
//     socket!.connect();
//
//     socket!.onConnect((_) {
//       debugPrint('🟢 DriverSocket: CONNECTED as driver userId=$userId');
//       _registerCoreListeners();
//       _registerParcelListeners();
//     });
//
//     socket!.onReconnect((_) {
//       debugPrint('🔄 DriverSocket: RECONNECTED');
//       _registerCoreListeners();
//       _registerParcelListeners();
//     });
//
//     socket!.onDisconnect((_) {
//       debugPrint('🔴 DriverSocket: DISCONNECTED');
//       _stopLocationUpdates();
//     });
//
//     socket!.onConnectError(
//             (err) => debugPrint('❌ DriverSocket: connect error: $err'));
//     socket!.onError(
//             (err) => debugPrint('❌ DriverSocket: socket error: $err'));
//     socket!.onAny(
//           (event, data) => debugPrint('📡 DriverSocket EVENT => $event : $data'),
//     );
//   }
//
//   void disconnect() {
//     debugPrint('🔴 DriverSocket: disconnecting...');
//     socket?.io.options!['reconnection'] = false;
//     socket?.clearListeners();
//     socket?.disconnect();
//     socket?.dispose();
//     socket = null;
//     _connectedUserId = null;
//     _stopLocationUpdates();
//     debugPrint('🔴 DriverSocket: fully disconnected and disposed');
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RECONNECT RECOVERY
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void _attemptReconnectRecovery() {
//     if (socket?.connected != true) return;
//
//     final Map<String, dynamic> lastKnownState = {};
//     if (_activeRideId != null)          lastKnownState['rideId']          = _activeRideId;
//     if (_activeRequestId != null)       lastKnownState['requestId']       = _activeRequestId;
//     if (_activeParcelRequestId != null) lastKnownState['parcelRequestId'] = _activeParcelRequestId;
//
//     socket!.emitWithAck(
//       'reconnect:recover',
//       {'lastKnownState': lastKnownState},
//       ack: (data) async {
//         debugPrint('🔄 DriverSocket: recovery response: $data');
//         if (data == null || data['success'] != true) return;
//
//         final rawDriverStatus = data['driverStatus'];
//         final Map<String, dynamic>? driverStatus = rawDriverStatus != null
//             ? Map<String, dynamic>.from(rawDriverStatus)
//             : null;
//
//         final bool wasOnline = driverStatus?['isOnline'] == true;
//         final bool isOnRide  = driverStatus?['isOnRide']  == true;
//
//         onDriverStatusRecovered?.call(wasOnline, isOnRide);
//
//         final Map<String, dynamic>? rideBlock =
//             (data['activeRide'] != null
//                 ? Map<String, dynamic>.from(data['activeRide'])
//                 : null) ??
//                 (data['confirmedRide'] != null
//                     ? Map<String, dynamic>.from(data['confirmedRide'])
//                     : null);
//
//         final String? rideStatus =
//             rideBlock?['status']?.toString() ?? data['rideStatus']?.toString();
//         final String? rideId =
//             rideBlock?['rideId']?.toString() ?? data['rideId']?.toString();
//
//         if (rideId != null) _activeRideId = rideId;
//
//         if (isOnRide && rideId != null && rideStatus != null) {
//           final Map<String, dynamic> merged = {
//             ...data,
//             ...?rideBlock,
//             'rideId': rideId,
//           };
//           await _restoreByStatus(rideStatus, merged);
//         } else if (wasOnline && !isOnRide) {
//           final success = await goOnline(_lastVehicleType ?? 'economy');
//           debugPrint(success
//               ? '✅ driver:online re-emitted'
//               : '⚠️ driver:online re-emit failed');
//         }
//       },
//     );
//   }
//
//   Future<void> _restoreByStatus(
//       String rideStatus, Map<String, dynamic> data) async {
//     switch (rideStatus) {
//       case 'driver_assigned':
//         await _restoreDriverAssigned(data);
//         break;
//       case 'driver_arrived':
//       case 'in_progress':
//       case 'started':
//         await _restoreInProgress(data);
//         break;
//       case 'searching_driver':
//         debugPrint('🔍 DriverSocket: still searching — no restore needed');
//         break;
//       case 'completed':
//       case 'cancelled':
//         _clearActiveRide();
//         break;
//       default:
//         debugPrint('⚠️ DriverSocket: unknown rideStatus: $rideStatus');
//     }
//   }
//
//   Future<void> _restoreDriverAssigned(Map<String, dynamic> data) async {
//     final String? rideId = data['rideId'];
//     if (rideId == null) return;
//     final String? requestId =
//         _activeRequestId ?? await _fetchRequestIdByRideId(rideId);
//     if (requestId == null) return;
//     _activeRequestId = requestId;
//     final ctrl = _getOrCreateLiveRideController();
//     await ctrl.handleRideConfirmed(requestId, rideId, data['customerId'] ?? '');
//   }
//
//   Future<void> _restoreInProgress(Map<String, dynamic> data) async {
//     final String? rideId = data['rideId'];
//     if (rideId == null) return;
//     final String? requestId =
//         _activeRequestId ?? await _fetchRequestIdByRideId(rideId);
//     if (requestId == null) return;
//     _activeRequestId = requestId;
//     final ctrl = _getOrCreateLiveRideController();
//     await ctrl.handleRideConfirmed(requestId, rideId, data['customerId'] ?? '');
//     _startLocationUpdates();
//   }
//
//   void _clearActiveRide() {
//     _activeRideId    = null;
//     _activeRequestId = null;
//   }
//
//   DriverLiveRideController _getOrCreateLiveRideController() {
//     if (Get.isRegistered<DriverLiveRideController>())
//       return Get.find<DriverLiveRideController>();
//     return Get.put(DriverLiveRideController(), permanent: true);
//   }
//
//   Future<String?> _fetchRequestIdByRideId(String rideId) async {
//     try {
//       final response =
//       await AppConfig.get(ApiServices.auth, '/api/v1/ride/rides/$rideId');
//       final body = response.data;
//       if (body['status'] == 'success')
//         return body['data']?['rideRequestId']?.toString();
//     } catch (e) {
//       debugPrint('❌ DriverSocket: failed to fetch rideRequestId: $e');
//     }
//     return null;
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RIDE CORE LISTENERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void _registerCoreListeners() {
//     socket?.off('ride:request:new');
//     socket?.off('ride:confirmed');
//     socket?.off('ride:request_cancelled');
//
//     socket?.on('ride:confirmed', (data) async {
//       final requestId = data['requestId'];
//       final rideId    = data['rideId'];
//       if (requestId == null || rideId == null) return;
//       _activeRideId    = rideId;
//       _activeRequestId = requestId;
//       final ctrl = _getOrCreateLiveRideController();
//       await ctrl.handleRideConfirmed(requestId, rideId, data['customerId']);
//     });
//
//     socket?.on('ride:request_cancelled', (data) {
//       final requestId = data['requestId'];
//       if (requestId == null) return;
//       if (_activeRequestId == requestId) _clearActiveRide();
//       if (Get.isRegistered<DriverRideQueueController>()) {
//         Get.find<DriverRideQueueController>().removeRide(requestId);
//       }
//     });
//
//     socket?.on('ride:request:new', (data) async {
//       if (Get.isRegistered<DriverDashboardController>()) {
//         if (!Get.find<DriverDashboardController>().isOnline.value) return;
//       }
//       final requestId = data['requestId'];
//       if (requestId == null) return;
//
//       DriverRideQueueController queueController;
//       if (Get.isRegistered<DriverRideQueueController>()) {
//         queueController = Get.find<DriverRideQueueController>();
//       } else {
//         queueController = Get.put(DriverRideQueueController(), permanent: true);
//       }
//
//       await queueController.fetchAndAddRide(
//         requestId,
//         data['expiresIn'] ?? 30,
//       );
//     });
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // PARCEL LISTENERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void _registerParcelListeners() {
//     socket?.off('parcel:request:new');
//     socket?.off('parcel:confirmed');
//     socket?.off('parcel:request:cancelled');
//     socket?.off('parcel:offer:counter');
//     socket?.off('parcel:offer:accept');
//
//     // ── New parcel request ────────────────────────────────────────────────
//     socket?.on('parcel:request:new', (data) async {
//       debugPrint('📦 NEW PARCEL REQUEST: $data');
//       final requestId = data['requestId'];
//       if (requestId == null) return;
//
//       if (Get.isRegistered<DriverDashboardController>()) {
//         if (!Get.find<DriverDashboardController>().isOnline.value) {
//           debugPrint('❌ Driver offline → ignoring parcel request');
//           return;
//         }
//       }
//
//       DriverRideQueueController queueController;
//       if (Get.isRegistered<DriverRideQueueController>()) {
//         queueController = Get.find<DriverRideQueueController>();
//       } else {
//         queueController = Get.put(DriverRideQueueController(), permanent: true);
//       }
//
//       await queueController.fetchAndAddRide(
//         requestId,
//         (data['expiresIn'] as num?)?.toInt() ?? 30,
//         type:       'parcel',
//         socketData: Map<String, dynamic>.from(data),
//       );
//
//       debugPrint('✅ Parcel request added to queue → $requestId');
//     });
//
//     // ── Parcel confirmed (driver accepted) ────────────────────────────────
//     socket?.on('parcel:confirmed', (data) async {
//       debugPrint('📦 parcel:confirmed → $data');
//       if (data == null) return;
//
//       final requestId = data['requestId']?.toString();
//       final parcelId  = data['parcelId']?.toString();
//
//       debugPrint(
//         '📦 parcel:confirmed parsed — requestId=$requestId  parcelId=$parcelId',
//       );
//
//       if (requestId == null) {
//         debugPrint('❌ parcel:confirmed missing requestId — ignoring');
//         return;
//       }
//
//       _activeParcelRequestId = requestId;
//       _activeParcelId        = parcelId;
//
//       _getOrCreateDriverParcelController()
//           .handleParcelConfirmed(requestId, parcelId ?? '', data);
//     });
//
//     // ── Customer cancelled parcel request ─────────────────────────────────
//     socket?.on('parcel:request:cancelled', (data) {
//       debugPrint('📦 parcel:request:cancelled → $data');
//       if (data == null) return;
//
//       final requestId = data['requestId']?.toString();
//       if (requestId != null && requestId == _activeParcelRequestId) {
//         _clearActiveParcel();
//       }
//       if (Get.isRegistered<DriverParcelController>()) {
//         Get.find<DriverParcelController>().onParcelCancelled(
//           data is Map ? Map<String, dynamic>.from(data) : {},
//         );
//       }
//       if (Get.isRegistered<DriverRideQueueController>() && requestId != null) {
//         Get.find<DriverRideQueueController>().removeRide(requestId);
//       }
//     });
//
//     // ── Customer counter offer ────────────────────────────────────────────
//     socket?.on('parcel:offer:counter', (data) {
//       debugPrint('📦 parcel:offer:counter → $data');
//       if (data == null) return;
//       if (Get.isRegistered<DriverParcelController>()) {
//         Get.find<DriverParcelController>()
//             .onCounterOfferReceived(Map<String, dynamic>.from(data));
//       }
//     });
//
//     // ── Customer accepted driver offer ────────────────────────────────────
//     socket?.on('parcel:offer:accept', (data) {
//       debugPrint('📦 parcel:offer:accept → $data');
//       if (data == null) return;
//
//       final requestId = data['requestId']?.toString();
//       _activeParcelRequestId = requestId;
//
//       if (Get.isRegistered<DriverParcelController>()) {
//         Get.find<DriverParcelController>()
//             .onOfferAccepted(Map<String, dynamic>.from(data));
//       }
//     });
//   }
//
//   DriverParcelController _getOrCreateDriverParcelController() {
//     if (Get.isRegistered<DriverParcelController>())
//       return Get.find<DriverParcelController>();
//     return Get.put(DriverParcelController(), permanent: true);
//   }
//
//   void _clearActiveParcel() {
//     _activeParcelRequestId = null;
//     _activeParcelId        = null;
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // PARCEL EMIT ACTIONS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   // Customer: Start Negotiation
//   // 42["parcel:offer:create", { "requestId": "pr_xxx" }]
//   Future<void> parcelMakeOffer({
//     required String requestId,
//     required double offeredPrice,
//   }) async {
//     if (socket?.connected != true) return;
//     socket!.emitWithAck(
//       'parcel:offer:create',
//       {'requestId': requestId, 'offeredPrice': offeredPrice},
//       ack: (data) => debugPrint('✅ parcel:offer:create ACK: $data'),
//     );
//   }
//
//   // Driver: Counter Offer
//   // 42["parcel:offer:counter", { "requestId": "pr_xxx", "price": 150 }]
//   Future<void> parcelCounterOffer({
//     required String requestId,
//     required double price,
//   }) async {
//     if (socket?.connected != true) return;
//     socket!.emit('parcel:offer:counter', {
//       'requestId': requestId,
//       'price':     price,
//     });
//   }
//
//   // Driver: Accept Base Price
//   // 42["parcel:offer:accept", { "requestId": "pr_xxx" }]
//   Future<void> parcelAcceptOffer(String requestId) async {
//     if (socket?.connected != true) return;
//     socket!.emitWithAck(
//       'parcel:offer:accept',
//       {'requestId': requestId},
//       ack: (data) => debugPrint('✅ parcel:offer:accept ACK: $data'),
//     );
//   }
//
//   // Customer: Select Driver
//   // 42["parcel:select:driver", { "requestId": "pr_xxx", "driverId": "driver_1" }]
//   Future<void> parcelSelectDriver({
//     required String requestId,
//     required String driverId,
//   }) async {
//     if (socket?.connected != true) return;
//     socket!.emitWithAck(
//       'parcel:select:driver',
//       {'requestId': requestId, 'driverId': driverId},
//       ack: (data) => debugPrint('✅ parcel:select:driver ACK: $data'),
//     );
//   }
//
//   // Customer: Decline Driver Offer
//   // 42["parcel:offer:decline", { "requestId": "pr_xxx", "driverId": "driver_1" }]
//   Future<void> parcelDeclineDriverOffer({
//     required String requestId,
//     required String driverId,
//   }) async {
//     if (socket?.connected != true) return;
//     socket!.emit('parcel:offer:decline', {
//       'requestId': requestId,
//       'driverId':  driverId,
//     });
//   }
//
//   // Driver: Reject Customer Offer
//   // 42["parcel:offer:reject", { "requestId": "pr_xxx" }]
//   Future<void> parcelRejectOffer(String requestId) async {
//     if (socket?.connected != true) return;
//     socket!.emit('parcel:offer:reject', {
//       'requestId': requestId,
//     });
//   }
//
//   // Driver: In Transit
//   // 42["parcel:in_transit", { "parcelId": "parcel_xxx" }]
//   Future<void> parcelInTransit(String parcelId) async {
//     if (socket?.connected != true) return;
//     socket!.emit('parcel:in_transit', {'parcelId': parcelId});
//   }
//
//   // Driver: Delivered
//   // 42["parcel:delivered", { "parcelId": "parcel_xxx" }]
//   Future<void> parcelDelivered(String parcelId) async {
//     if (socket?.connected != true) return;
//     socket!.emit('parcel:delivered', {'parcelId': parcelId});
//   }
//
//   // Customer: Cancel after assigned
//   // 42["parcel:cancel_by_customer", { "parcelId": "pr_xxx", "reason": "..." }]
//   Future<void> parcelCancelByCustomer({
//     required String parcelId,
//     required String reason,
//   }) async {
//     if (socket?.connected != true) return;
//     socket!.emit('parcel:cancel_by_customer', {
//       'parcelId': parcelId,
//       'reason':   reason,
//     });
//     _clearActiveParcel();
//   }
//
//   // Customer: Cancel before driver assigned
//   // 42["parcel:cancel_request", { "requestId": "pr_xxx" }]
//   Future<void> parcelCancelRequest(String requestId) async {
//     if (socket?.connected != true) return;
//     socket!.emit('parcel:cancel_request', {
//       'requestId': requestId,
//     });
//     _clearActiveParcel();
//   }
//
//   // Driver: Cancel
//   // 42["parcel:cancel_by_driver", { "parcelId": "pr_xxx", "reason": "..." }]
//   Future<void> parcelCancelByDriver({
//     required String parcelId,
//     required String reason,
//   }) async {
//     if (socket?.connected != true) return;
//     socket!.emit('parcel:cancel_by_driver', {
//       'parcelId': parcelId,
//       'reason':   reason,
//     });
//     _clearActiveParcel();
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // GO ONLINE / OFFLINE / RIDE ACTIONS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<bool> goOnline(String vehicleType) async {
//     _lastVehicleType = vehicleType;
//     if (socket?.connected != true) return false;
//     try {
//       if (!await Geolocator.isLocationServiceEnabled()) return false;
//       LocationPermission permission = await Geolocator.checkPermission();
//       if (permission == LocationPermission.denied) {
//         permission = await Geolocator.requestPermission();
//       }
//       if (permission == LocationPermission.denied ||
//           permission == LocationPermission.deniedForever) return false;
//
//       final position = await Geolocator.getCurrentPosition(
//           desiredAccuracy: LocationAccuracy.high);
//
//       final completer = Completer<bool>();
//       socket!.emitWithAck(
//         'driver:online',
//         {
//           'vehicleType': vehicleType,
//           'location': {
//             'latitude':  position.latitude,
//             'longitude': position.longitude,
//           },
//         },
//         ack: (data) =>
//             completer.complete(data != null && data['success'] == true),
//       );
//
//       final result = await completer.future;
//       if (result) _startLocationUpdates();
//       return result;
//     } catch (e) {
//       debugPrint('❌ DriverSocket: goOnline error: $e');
//       return false;
//     }
//   }
//
//   Future<void> startRide(
//       String rideId,
//       String otp,
//       String driverId, {
//         Function()? onSuccess,
//         Function(String)? onError,
//       }) async {
//     if (socket?.connected != true) {
//       onError?.call('Socket not connected');
//       return;
//     }
//     socket!.emitWithAck(
//       'ride:start',
//       {'rideId': rideId, 'otp': otp, 'driverId': driverId},
//       ack: (data) {
//         if (data != null && data['success'] == true) {
//           onSuccess?.call();
//         } else {
//           onError?.call(data?['message'] ?? 'OTP verification failed');
//         }
//       },
//     );
//   }
//
//   void _startLocationUpdates() {
//     _locationTimer?.cancel();
//     _locationTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
//       if (socket?.connected != true) return;
//       final position = await Geolocator.getCurrentPosition(
//           desiredAccuracy: LocationAccuracy.high);
//       socket!.emit('location:update', {
//         'latitude':    position.latitude,
//         'longitude':   position.longitude,
//         'speed':       position.speed,
//         'vehicleType': _lastVehicleType ?? 'economy',
//       });
//     });
//   }
//
//   void goOffline() {
//     if (socket?.connected != true) return;
//     socket!.emit('driver:offline');
//     _stopLocationUpdates();
//   }
//
//   void _stopLocationUpdates() {
//     _locationTimer?.cancel();
//     _locationTimer = null;
//   }
//
//   void selectDriver(String requestId, String driverId) {
//     if (socket?.connected != true) return;
//     socket!.emitWithAck('ride:offer:select', {
//       'requestId': requestId,
//       'driverId':  driverId,
//     }, ack: (data) => debugPrint('✅ ride:offer:select: $data'));
//   }
//
//   Future<void> rideOfferCreate(String requestId, int offeredFare) async {
//     if (socket?.connected != true) return;
//     socket!.emitWithAck('ride:offer:create', {
//       'requestId':  requestId,
//       'offeredFare': offeredFare,
//     }, ack: (data) => debugPrint('✅ ride:offer:create: $data'));
//   }
// }





class DriverSocketService {
  static final DriverSocketService _instance = DriverSocketService._internal();
  factory DriverSocketService() => _instance;
  DriverSocketService._internal();

  IO.Socket? socket;
  Timer? _locationTimer;

  String? _currentDriverId;
  String? _activeRideId;
  String? _activeRequestId;
  String? _lastVehicleType;

  // ── Parcel state ──────────────────────────────────────────────────────────
  String? _activeParcelRequestId;
  String? _activeParcelId;

  bool get isConnected => socket?.connected ?? false;
  String? get connectedUserId => _connectedUserId;
  String? _connectedUserId;

  void Function(bool isOnline, bool isOnRide)? onDriverStatusRecovered;

  // ═══════════════════════════════════════════════════════════════════════════
  // CONNECT
  // ═══════════════════════════════════════════════════════════════════════════

  void connect(String userId, {bool forceReconnect = false}) async {
    _connectedUserId = userId;

    if (forceReconnect && socket != null) {
      debugPrint('🔄 DriverSocket: force-reconnect — destroying old socket');
      socket!.io.options!['reconnection'] = false;
      socket!.clearListeners();
      socket!.disconnect();
      socket!.dispose();
      socket = null;
      await Future.delayed(const Duration(milliseconds: 300));
    }

    if (socket != null) {
      debugPrint('⚠️ DriverSocket: socket already exists — skipping');
      return;
    }

    debugPrint('🔌 DriverSocket: connecting userId=$userId userType=driver');

    socket = IO.io(
      ApiServices.socketBaseUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'userId': userId, 'userType': 'driver'})
          .enableForceNew()
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(999999)
          .setReconnectionDelay(2000)
          .setReconnectionDelayMax(5000)
          .setTimeout(30000)
          .build(),
    );

    socket!.connect();

    socket!.onConnect((_) {
      debugPrint('🟢 DriverSocket: CONNECTED as driver userId=$userId');
      _registerCoreListeners();
      _registerParcelListeners();
      _attemptReconnectRecovery();
    });

    socket!.onReconnect((_) {
      debugPrint('🔄 DriverSocket: RECONNECTED');
      _registerCoreListeners();
      _registerParcelListeners();
      _attemptReconnectRecovery();
    });

    socket!.onDisconnect((_) {
      debugPrint('🔴 DriverSocket: DISCONNECTED');
      _stopLocationUpdates();
    });

    socket!.onConnectError(
            (err) => debugPrint('❌ DriverSocket: connect error: $err'));
    socket!.onError(
            (err) => debugPrint('❌ DriverSocket: socket error: $err'));
    socket!.onAny(
          (event, data) => debugPrint('📡 DriverSocket EVENT => $event : $data'),
    );
  }

  void disconnect() {
    debugPrint('🔴 DriverSocket: disconnecting...');
    socket?.io.options!['reconnection'] = false;
    socket?.clearListeners();
    socket?.disconnect();
    socket?.dispose();
    socket = null;
    _connectedUserId = null;
    _stopLocationUpdates();
    debugPrint('🔴 DriverSocket: fully disconnected and disposed');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // RECONNECT RECOVERY
  // ═══════════════════════════════════════════════════════════════════════════

  void _attemptReconnectRecovery() {
    if (socket?.connected != true) return;

    final Map<String, dynamic> lastKnownState = {};
    if (_activeRideId != null)          lastKnownState['rideId']          = _activeRideId;
    if (_activeRequestId != null)       lastKnownState['requestId']       = _activeRequestId;
    if (_activeParcelRequestId != null) lastKnownState['parcelRequestId'] = _activeParcelRequestId;

    socket!.emitWithAck(
      'reconnect:recover',
      {'lastKnownState': lastKnownState},
      ack: (data) async {
        debugPrint('🔄 DriverSocket: recovery response: $data');
        if (data == null || data['success'] != true) return;

        final rawDriverStatus = data['driverStatus'];
        final Map<String, dynamic>? driverStatus = rawDriverStatus != null
            ? Map<String, dynamic>.from(rawDriverStatus)
            : null;

        final bool wasOnline = driverStatus?['isOnline'] == true;
        final bool isOnRide  = driverStatus?['isOnRide']  == true;

        onDriverStatusRecovered?.call(wasOnline, isOnRide);

        final Map<String, dynamic>? rideBlock =
            (data['activeRide'] != null
                ? Map<String, dynamic>.from(data['activeRide'])
                : null) ??
                (data['confirmedRide'] != null
                    ? Map<String, dynamic>.from(data['confirmedRide'])
                    : null);

        final String? rideStatus =
            rideBlock?['status']?.toString() ?? data['rideStatus']?.toString();
        final String? rideId =
            rideBlock?['rideId']?.toString() ?? data['rideId']?.toString();

        if (rideId != null) _activeRideId = rideId;

        if (isOnRide && rideId != null && rideStatus != null) {
          final Map<String, dynamic> merged = {
            ...data,
            ...?rideBlock,
            'rideId': rideId,
          };
          await _restoreByStatus(rideStatus, merged);
        } else if (wasOnline && !isOnRide) {
          final success = await goOnline(_lastVehicleType ?? 'economy');
          debugPrint(success
              ? '✅ driver:online re-emitted'
              : '⚠️ driver:online re-emit failed');
        }
      },
    );
  }

  Future<void> _restoreByStatus(
      String rideStatus, Map<String, dynamic> data) async {
    switch (rideStatus) {
      case 'driver_assigned':
        await _restoreDriverAssigned(data);
        break;
      case 'driver_arrived':
      case 'in_progress':
      case 'started':
        await _restoreInProgress(data);
        break;
      case 'searching_driver':
        debugPrint('🔍 DriverSocket: still searching — no restore needed');
        break;
      case 'completed':
      case 'cancelled':
        _clearActiveRide();
        break;
      default:
        debugPrint('⚠️ DriverSocket: unknown rideStatus: $rideStatus');
    }
  }

  Future<void> _restoreDriverAssigned(Map<String, dynamic> data) async {
    final String? rideId = data['rideId'];
    if (rideId == null) return;
    final String? requestId =
        _activeRequestId ?? await _fetchRequestIdByRideId(rideId);
    if (requestId == null) return;
    _activeRequestId = requestId;
    final ctrl = _getOrCreateLiveRideController();
    await ctrl.handleRideConfirmed(requestId, rideId, data['customerId'] ?? '');
  }

  Future<void> _restoreInProgress(Map<String, dynamic> data) async {
    final String? rideId = data['rideId'];
    if (rideId == null) return;
    final String? requestId =
        _activeRequestId ?? await _fetchRequestIdByRideId(rideId);
    if (requestId == null) return;
    _activeRequestId = requestId;
    final ctrl = _getOrCreateLiveRideController();
    await ctrl.handleRideConfirmed(requestId, rideId, data['customerId'] ?? '');
    _startLocationUpdates();
  }

  void _clearActiveRide() {
    _activeRideId    = null;
    _activeRequestId = null;
  }

  DriverLiveRideController _getOrCreateLiveRideController() {
    if (Get.isRegistered<DriverLiveRideController>())
      return Get.find<DriverLiveRideController>();
    return Get.put(DriverLiveRideController(), permanent: true);
  }

  Future<String?> _fetchRequestIdByRideId(String rideId) async {
    try {
      final response =
      await AppConfig.get(ApiServices.auth, '/api/v1/ride/rides/$rideId');
      final body = response.data;
      if (body['status'] == 'success')
        return body['data']?['rideRequestId']?.toString();
    } catch (e) {
      debugPrint('❌ DriverSocket: failed to fetch rideRequestId: $e');
    }
    return null;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // RIDE CORE LISTENERS
  // ═══════════════════════════════════════════════════════════════════════════

  void _registerCoreListeners() {
    socket?.off('ride:request:new');
    socket?.off('ride:confirmed');
    socket?.off('ride:request_cancelled');

    socket?.on('ride:confirmed', (data) async {
      final requestId = data['requestId'];
      final rideId    = data['rideId'];
      if (requestId == null || rideId == null) return;
      _activeRideId    = rideId;
      _activeRequestId = requestId;
      final ctrl = _getOrCreateLiveRideController();
      await ctrl.handleRideConfirmed(requestId, rideId, data['customerId']);
    });

    socket?.on('ride:request_cancelled', (data) {
      final requestId = data['requestId'];
      if (requestId == null) return;
      if (_activeRequestId == requestId) _clearActiveRide();
      if (Get.isRegistered<DriverRideQueueController>()) {
        Get.find<DriverRideQueueController>().removeRide(requestId);
      }
    });

    socket?.on('ride:request:new', (data) async {
      if (Get.isRegistered<DriverDashboardController>()) {
        if (!Get.find<DriverDashboardController>().isOnline.value) return;
      }
      final requestId = data['requestId'];
      if (requestId == null) return;

      DriverRideQueueController queueController;
      if (Get.isRegistered<DriverRideQueueController>()) {
        queueController = Get.find<DriverRideQueueController>();
      } else {
        queueController = Get.put(DriverRideQueueController(), permanent: true);
      }

      await queueController.fetchAndAddRide(
        requestId,
        data['expiresIn'] ?? 30,
      );
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PARCEL LISTENERS
  // ═══════════════════════════════════════════════════════════════════════════

  void _registerParcelListeners() {
    socket?.off('parcel:request:new');
    socket?.off('parcel:confirmed');
    socket?.off('parcel:request:cancelled');
    socket?.off('parcel:offer:counter');
    socket?.off('parcel:offer:accept');

    // ── New parcel request ────────────────────────────────────────────────
    socket?.on('parcel:request:new', (data) async {
      debugPrint('📦 NEW PARCEL REQUEST: $data');
      final requestId = data['requestId'];
      if (requestId == null) return;

      if (Get.isRegistered<DriverDashboardController>()) {
        if (!Get.find<DriverDashboardController>().isOnline.value) {
          debugPrint('❌ Driver offline → ignoring parcel request');
          return;
        }
      }

      DriverRideQueueController queueController;
      if (Get.isRegistered<DriverRideQueueController>()) {
        queueController = Get.find<DriverRideQueueController>();
      } else {
        queueController = Get.put(DriverRideQueueController(), permanent: true);
      }

      await queueController.fetchAndAddRide(
        requestId,
        (data['expiresIn'] as num?)?.toInt() ?? 30,
        type:       'parcel',
        socketData: Map<String, dynamic>.from(data),
      );

      debugPrint('✅ Parcel request added to queue → $requestId');
    });

    // ── Parcel confirmed (driver accepted) ────────────────────────────────
    socket?.on('parcel:confirmed', (data) async {
      debugPrint('📦 parcel:confirmed → $data');
      if (data == null) return;

      final requestId = data['requestId']?.toString();
      final parcelId  = data['parcelId']?.toString();

      debugPrint(
        '📦 parcel:confirmed parsed — requestId=$requestId  parcelId=$parcelId',
      );

      if (requestId == null) {
        debugPrint('❌ parcel:confirmed missing requestId — ignoring');
        return;
      }

      _activeParcelRequestId = requestId;
      _activeParcelId        = parcelId;

      _getOrCreateDriverParcelController()
          .handleParcelConfirmed(requestId, parcelId ?? '', data);
    });

    // ── Customer cancelled parcel request ─────────────────────────────────
    // FIX: also handle parcel:request:cancelled (before driver assigned)
    socket?.on('parcel:request:cancelled', (data) {
      debugPrint('📦 parcel:request:cancelled → $data');
      if (data == null) return;

      final requestId = data['requestId']?.toString();
      if (requestId != null && requestId == _activeParcelRequestId) {
        _clearActiveParcel();
      }
      if (Get.isRegistered<DriverParcelController>()) {
        Get.find<DriverParcelController>().onParcelCancelled(
          data is Map ? Map<String, dynamic>.from(data) : {},
        );
      }
      if (Get.isRegistered<DriverRideQueueController>() && requestId != null) {
        Get.find<DriverRideQueueController>().removeRide(requestId);
      }
    });

    // ── Customer cancelled after driver assigned ──────────────────────────
    socket?.off('parcel:cancelled_by_customer');
    socket?.on('parcel:cancelled_by_customer', (data) {
      debugPrint('📦 parcel:cancelled_by_customer → $data');
      if (data == null) return;

      final parcelId = data['parcelId']?.toString();
      if (parcelId != null && parcelId == _activeParcelId) {
        _clearActiveParcel();
      }
      if (Get.isRegistered<DriverParcelController>()) {
        Get.find<DriverParcelController>().onParcelCancelled(
          data is Map ? Map<String, dynamic>.from(data) : {},
        );
      }
    });

    // ── Customer counter offer ────────────────────────────────────────────
    socket?.on('parcel:offer:counter', (data) {
      debugPrint('📦 parcel:offer:counter → $data');
      if (data == null) return;
      if (Get.isRegistered<DriverParcelController>()) {
        Get.find<DriverParcelController>()
            .onCounterOfferReceived(Map<String, dynamic>.from(data));
      }
    });

    // ── Customer accepted driver offer ────────────────────────────────────
    socket?.on('parcel:offer:accept', (data) {
      debugPrint('📦 parcel:offer:accept → $data');
      if (data == null) return;

      final requestId = data['requestId']?.toString();
      _activeParcelRequestId = requestId;

      if (Get.isRegistered<DriverParcelController>()) {
        Get.find<DriverParcelController>()
            .onOfferAccepted(Map<String, dynamic>.from(data));
      }
    });

    // ── Customer declined driver's offer ──────────────────────────────────
    socket?.off('parcel:offer:declined');
    socket?.on('parcel:offer:declined', (data) {
      debugPrint('📦 parcel:offer:declined → $data');
      if (data == null) return;
      if (Get.isRegistered<DriverParcelController>()) {
        Get.find<DriverParcelController>()
            .onOfferDeclined(Map<String, dynamic>.from(data));
      }
    });
  }

  DriverParcelController _getOrCreateDriverParcelController() {
    if (Get.isRegistered<DriverParcelController>())
      return Get.find<DriverParcelController>();
    return Get.put(DriverParcelController(), permanent: true);
  }

  void _clearActiveParcel() {
    _activeParcelRequestId = null;
    _activeParcelId        = null;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PARCEL EMIT ACTIONS
  // ═══════════════════════════════════════════════════════════════════════════

  // ── Driver: Make initial offer ────────────────────────────────────────────
  // Button: "Make Offer" on the incoming parcel request card
  // 42["parcel:offer:create", { "requestId": "pr_xxx", "offeredPrice": 150 }]
  Future<void> parcelMakeOffer({
    required String requestId,
    required double offeredPrice,
  }) async {
    if (socket?.connected != true) return;
    socket!.emitWithAck(
      'parcel:offer:create',
      {'requestId': requestId, 'offeredPrice': offeredPrice},
      ack: (data) => debugPrint('✅ parcel:offer:create ACK: $data'),
    );
  }

  // ── Driver: Counter offer (respond to customer counter) ───────────────────
  // Button: "Send Counter Offer" on the negotiation screen
  // 42["parcel:offer:counter", { "requestId": "pr_xxx", "price": 150 }]
  Future<void> parcelCounterOffer({
    required String requestId,
    required double price,
  }) async {
    if (socket?.connected != true) return;
    socket!.emit('parcel:offer:counter', {
      'requestId': requestId,
      'price':     price,
    });
  }

  // ── Driver: Accept customer's base price or counter offer ─────────────────
  // Button: "Accept Price" on the negotiation screen
  // 42["parcel:offer:accept", { "requestId": "pr_xxx" }]
  Future<void> parcelAcceptOffer(String requestId) async {
    if (socket?.connected != true) return;
    socket!.emitWithAck(
      'parcel:offer:accept',
      {'requestId': requestId},
      ack: (data) => debugPrint('✅ parcel:offer:accept ACK: $data'),
    );
  }

  // ── Driver: Reject customer's counter offer ───────────────────────────────
  // Button: "Reject Offer" on the negotiation screen (when customer counters)
  // FIX: was correct, keeping as-is
  // 42["parcel:offer:reject", { "requestId": "pr_xxx" }]
  Future<void> parcelRejectOffer(String requestId) async {
    if (socket?.connected != true) return;
    socket!.emit('parcel:offer:reject', {
      'requestId': requestId,
    });
  }

  // ── Driver: Cancel after customer accepted ────────────────────────────────
  // Button: "Cancel Pickup" on the active parcel / en-route screen
  // Uses _activeParcelId — pass it from the controller
  // 42["parcel:cancel_by_driver", { "parcelId": "parcel_xxx", "reason": "..." }]
  Future<void> parcelCancelByDriver({
    required String parcelId,
    required String reason,
  }) async {
    if (socket?.connected != true) return;
    socket!.emit('parcel:cancel_by_driver', {
      'parcelId': parcelId,
      'reason':   reason,
    });
    _clearActiveParcel();
  }

  // ── Customer: Select Driver (called from customer side via driver socket) ──
  // Button: "Select Driver" on the offer list
  // 42["parcel:select:driver", { "requestId": "pr_xxx", "driverId": "driver_1" }]
  Future<void> parcelSelectDriver({
    required String requestId,
    required String driverId,
  }) async {
    if (socket?.connected != true) return;
    socket!.emitWithAck(
      'parcel:select:driver',
      {'requestId': requestId, 'driverId': driverId},
      ack: (data) => debugPrint('✅ parcel:select:driver ACK: $data'),
    );
  }

  // ── Driver: Mark parcel as picked up ─────────────────────────────────────
  // Button: "Confirm Pickup" after arriving at sender
  // 42["parcel:pickup", { "parcelId": "parcel_xxx" }]
  Future<void> parcelPickup(String parcelId) async {
    if (socket?.connected != true) return;
    socket!.emit('parcel:pickup', {'parcelId': parcelId});
  }

  // ── Driver: Mark parcel in transit ───────────────────────────────────────
  // Button: "Start Delivery" after pickup confirmed
  // 42["parcel:in_transit", { "parcelId": "parcel_xxx" }]
  Future<void> parcelInTransit(String parcelId) async {
    if (socket?.connected != true) return;
    socket!.emit('parcel:in_transit', {'parcelId': parcelId});
  }

  // ── Driver: Mark parcel delivered ────────────────────────────────────────
  // Button: "Mark as Delivered" on the in-transit screen
  // 42["parcel:delivered", { "parcelId": "parcel_xxx" }]
  Future<void> parcelDelivered(String parcelId) async {
    if (socket?.connected != true) return;
    socket!.emit('parcel:delivered', {'parcelId': parcelId});
  }

  // ── [DEPRECATED — use parcelCancelRequest for pre-assign cancel] ──────────
  // Customer: Cancel before driver assigned
  // 42["parcel:cancel_request", { "requestId": "pr_xxx" }]
  Future<void> parcelCancelRequest(String requestId) async {
    if (socket?.connected != true) return;
    socket!.emit('parcel:cancel_request', {
      'requestId': requestId,
    });
    _clearActiveParcel();
  }

  // ── Customer: Cancel after driver assigned ────────────────────────────────
  // 42["parcel:cancel_by_customer", { "parcelId": "parcel_xxx", "reason": "..." }]
  Future<void> parcelCancelByCustomer({
    required String parcelId,
    required String reason,
  }) async {
    if (socket?.connected != true) return;
    socket!.emit('parcel:cancel_by_customer', {
      'parcelId': parcelId,
      'reason':   reason,
    });
    _clearActiveParcel();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // GO ONLINE / OFFLINE / RIDE ACTIONS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<bool> goOnline(String vehicleType) async {
    _lastVehicleType = vehicleType;
    if (socket?.connected != true) return false;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) return false;

      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      final completer = Completer<bool>();
      socket!.emitWithAck(
        'driver:online',
        {
          'vehicleType': vehicleType,
          'location': {
            'latitude':  position.latitude,
            'longitude': position.longitude,
          },
        },
        ack: (data) =>
            completer.complete(data != null && data['success'] == true),
      );

      final result = await completer.future;
      if (result) _startLocationUpdates();
      return result;
    } catch (e) {
      debugPrint('❌ DriverSocket: goOnline error: $e');
      return false;
    }
  }

  void goOffline() {
    if (socket?.connected != true) return;
    socket!.emit('driver:offline');
    _stopLocationUpdates();
  }

  Future<void> startRide(
      String rideId,
      String otp,
      String driverId, {
        Function()? onSuccess,
        Function(String)? onError,
      }) async {
    if (socket?.connected != true) {
      onError?.call('Socket not connected');
      return;
    }
    socket!.emitWithAck(
      'ride:start',
      {'rideId': rideId, 'otp': otp, 'driverId': driverId},
      ack: (data) {
        if (data != null && data['success'] == true) {
          onSuccess?.call();
        } else {
          onError?.call(data?['message'] ?? 'OTP verification failed');
        }
      },
    );
  }

  void selectDriver(String requestId, String driverId) {
    if (socket?.connected != true) return;
    socket!.emitWithAck('ride:offer:select', {
      'requestId': requestId,
      'driverId':  driverId,
    }, ack: (data) => debugPrint('✅ ride:offer:select: $data'));
  }

  Future<void> rideOfferCreate(String requestId, int offeredFare) async {
    if (socket?.connected != true) return;
    socket!.emitWithAck('ride:offer:create', {
      'requestId':   requestId,
      'offeredFare': offeredFare,
    }, ack: (data) => debugPrint('✅ ride:offer:create: $data'));
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // LOCATION UPDATES
  // ═══════════════════════════════════════════════════════════════════════════

  void _startLocationUpdates() {
    _locationTimer?.cancel();
    _locationTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (socket?.connected != true) return;
      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      socket!.emit('location:update', {
        'latitude':    position.latitude,
        'longitude':   position.longitude,
        'speed':       position.speed,
        'vehicleType': _lastVehicleType ?? 'economy',
      });
    });
  }

  void _stopLocationUpdates() {
    _locationTimer?.cancel();
    _locationTimer = null;
  }
}