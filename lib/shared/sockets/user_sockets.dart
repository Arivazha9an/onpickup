import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
/// old // class UserSocketService {
//   static final UserSocketService _instance = UserSocketService._internal();
//   factory UserSocketService() => _instance;
//   UserSocketService._internal();
//   IO.Socket? socket;
//   Timer? _locationTimer;
//   Completer<void>? _connectionCompleter;
//
//   String? _trackedDriverId;
//
//   /// 🔥 GLOBAL CALLBACK — receives rideId + otp when driver is confirmed
//   void Function(String rideId, String otp)? _onRideConfirmed;
//
//   bool _coreListenersRegistered = false;
//
//   // ─── Reconnection state ────────────────────────────────────────────────────
//   String? _currentUserId;
//   String? _activeRideId;
//   String? _activeDriverId;
//
//   /// Active tracking callbacks — pre-registered by the screen and re-attached
//   /// after every reconnect.
//   void Function(Map<String, dynamic> data)? _onLocationUpdate;
//   void Function(String status)? _onStatusChange;
//
//   /// 🔥 Register once from your root/splash widget.
//   /// Called when recovery finds a live ride and no screen is open.
//   void Function(Map<String, dynamic> rideData)? onRecoveryNavigate;
//
//   bool _isNavigatingToTracking = false;
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // CONNECT
//   // ─────────────────────────────────────────────────────────────────────────
//   Future<void> connect(String userId, {bool forceReconnect = false}) async {
//     _currentUserId = userId;
//
//     if (forceReconnect && socket != null) {
//       debugPrint("🔄 UserSocket: force-reconnect — destroying old socket");
//       socket!.io.options!['reconnection'] = false; // stop auto-reconnect FIRST
//       socket!.clearListeners();
//       socket!.disconnect();
//       socket!.dispose();
//       socket = null;
//       _coreListenersRegistered = false;
//       await Future.delayed(
//         const Duration(milliseconds: 300),
//       ); // let transport close
//     }
//
//     if (socket != null) {
//       debugPrint("⚠ UserSocket: socket already exists — skipping");
//       return;
//     }
//
//     debugPrint("🔌 UserSocket: connecting userId=$userId userType=customer");
//     _connectionCompleter = Completer<void>();
//
//     socket = IO.io(
//       ApiServices.userSocketServiceBaseUrl,
//       IO.OptionBuilder()
//           .setTransports(['websocket'])
//           .setAuth({"userId": userId, "userType": "customer"})
//           .enableForceNew()
//           .enableReconnection()
//           .setReconnectionAttempts(999999)
//           .setReconnectionDelay(2000)
//           .setReconnectionDelayMax(5000)
//           .setTimeout(30000)
//           .disableAutoConnect()
//           .build(),
//     );
//
//     socket!.onConnect((_) {
//       debugPrint("🟢 UserSocket: CONNECTED");
//       _coreListenersRegistered = false; // always reset before re-registering
//       _registerCoreListeners();
//       _attemptReconnectRecovery();
//       _startHeartbeat();
//       if (!(_connectionCompleter?.isCompleted ?? true)) {
//         _connectionCompleter?.complete();
//       }
//     });
//
//     socket!.onReconnect((_) {
//       debugPrint("🔄 UserSocket: RECONNECTED");
//       _coreListenersRegistered = false;
//       _registerCoreListeners();
//       _attemptReconnectRecovery();
//     });
//
//     socket!.onDisconnect((_) => debugPrint("🔴 UserSocket: DISCONNECTED"));
//     socket!.onError((e) => debugPrint("❌ UserSocket: error: $e"));
//     socket!.onAny(
//       (event, data) => debugPrint("📡 UserSocket EVENT => $event : $data"),
//     );
//
//     socket!.connect();
//     await _connectionCompleter!.future;
//   }
//
//   void disconnect() {
//     socket?.io.options!['reconnection'] = false; // stop auto-reconnect FIRST
//     socket?.clearListeners();
//     socket?.disconnect();
//     socket?.dispose();
//     socket = null;
//     _coreListenersRegistered = false;
//     _stopLocationUpdates();
//     _clearActiveRide();
//     _healthTimer?.cancel();
//     _heartbeatTimer?.cancel();
//     debugPrint("🔴 UserSocket: fully disconnected and disposed");
//   }
//
//   //health check
//
//   Timer? _healthTimer;
//
//   void _startHealthCheck() {
//     _healthTimer?.cancel();
//
//     _healthTimer = Timer.periodic(const Duration(seconds: 10), (_) {
//       if (socket?.connected != true) {
//         debugPrint("⚠ User socket lost → reconnecting");
//
//         if (_currentUserId != null) {
//           connect(_currentUserId!);
//         }
//       }
//     });
//   }
//
//   //heartbeat
//
//   Timer? _heartbeatTimer;
//
//   void _startHeartbeat() {
//     _heartbeatTimer?.cancel();
//
//     _heartbeatTimer = Timer.periodic(const Duration(seconds: 15), (_) {
//       if (socket?.connected == true) {
//         socket!.emit("ping");
//       }
//     });
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // PRE-REGISTER CALLBACKS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void preRegisterCallbacks({
//     required String rideId,
//     required String driverId,
//     required void Function(Map<String, dynamic>) onLocationUpdate,
//     required void Function(String) onStatusChange,
//   }) {
//     _activeRideId = rideId;
//     _activeDriverId = driverId;
//     _onLocationUpdate = onLocationUpdate;
//     _onStatusChange = onStatusChange;
//     debugPrint("✅ Pre-registered callbacks for rideId=$rideId");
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
//     if (_activeRideId != null) lastKnownState["rideId"] = _activeRideId;
//     if (_activeDriverId != null) lastKnownState["driverId"] = _activeDriverId;
//
//     debugPrint("🔄 Emitting reconnect:recover with state=$lastKnownState");
//
//     socket!.emitWithAck(
//       "reconnect:recover",
//       {"lastKnownState": lastKnownState},
//       ack: (data) async {
//         debugPrint("🔄 Reconnect recovery response: $data");
//
//         if (data == null || data["success"] != true) {
//           debugPrint("⚠️ Recovery failed or no active session on server");
//           return;
//         }
//
//         final Map<String, dynamic>? confirmedRide =
//             data["confirmedRide"] != null
//             ? Map<String, dynamic>.from(data["confirmedRide"])
//             : null;
//
//         final String? rideStatus =
//             confirmedRide?["status"]?.toString() ??
//             data["rideStatus"]?.toString();
//
//         final String? rideId =
//             confirmedRide?["rideId"]?.toString() ?? data["rideId"]?.toString();
//
//         final String? driverId =
//             confirmedRide?["driverId"]?.toString() ??
//             data["driverId"]?.toString();
//
//         if (rideId != null) _activeRideId = rideId;
//         if (driverId != null) _activeDriverId = driverId;
//
//         debugPrint(
//           "🔄 Restoring user state for rideStatus=$rideStatus rideId=$rideId",
//         );
//
//         switch (rideStatus) {
//           case "driver_assigned":
//             _restoreDriverAssigned({...?confirmedRide, ...data});
//             break;
//
//           case "driver_arrived":
//             _restoreInProgress({...?confirmedRide, ...data});
//             _onStatusChange?.call("arrived");
//             break;
//
//           case "searching_driver":
//             debugPrint("🔍 Server still searching — no UI restore needed");
//             break;
//
//           case "in_progress":
//           case "started":
//             _restoreInProgress({...?confirmedRide, ...data});
//             break;
//
//           case "completed":
//           case "cancelled":
//             _clearActiveRide();
//             break;
//
//           default:
//             debugPrint("⚠️ Unknown rideStatus during recovery: $rideStatus");
//         }
//       },
//     );
//   }
//
//   Future<String?> _getProfileImageUrl(String fileId) async {
//     try {
//       if (fileId.isEmpty) return null;
//
//       final res = await AppConfig.get(
//         ApiServices.auth,
//         "/api/v1/files/$fileId",
//       );
//
//       return res.data["data"]?["url"];
//     } catch (e) {
//       print("❌ Image fetch failed: $e");
//       return null;
//     }
//   }
//   // ─────────────────────────────────────────────────────────────────────────
//   // FETCH DRIVER PROFILE (public)
//   // ─────────────────────────────────────────────────────────────────────────
//
//   /// Fetches driver name and profile image from the users profile API.
//   /// Returns { "name": "...", "img": "..." } or empty strings on failure.
//   Future<Map<String, String>> fetchDriverProfile(String driverId) async {
//     if (driverId.isEmpty) return {"name": "", "img": ""};
//     try {
//       final response = await AppConfig.get(
//         ApiServices.auth,
//         "/api/v1/users/profile/$driverId",
//       );
//       final profileData = response.data["data"];
//       final profileId = profileData?["profile_image_file_id"] ?? "";
//       final profileUrl = await _getProfileImageUrl(profileId);
//       return {
//         "name": profileData?["name"]?.toString() ?? "",
//         "img": profileUrl ?? "",
//       };
//     } catch (e) {
//       debugPrint("❌ Failed to fetch driver profile for driverId=$driverId: $e");
//       return {"name": "", "img": ""};
//     }
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//
//   void _restoreDriverAssigned(Map<String, dynamic> data) async {
//     final String? rideId = data["rideId"];
//     final String? otp = data["rideOtp"] ?? "";
//     final String? driverId = data["driverId"];
//
//     if (rideId == null) return;
//
//     final results = await Future.wait([
//       fetchRideDetails(rideId),
//       fetchDriverProfile(driverId ?? ""),
//     ]);
//
//     final rideDetails = results[0] as Map<String, dynamic>?;
//     final driverProfile = results[1] as Map<String, String>;
//
//     if (rideDetails == null) return;
//
//     socket?.emit("ride:confirmed:ack", {"rideId": rideId});
//     _attachBridgeListeners(rideId: rideId, driverId: driverId ?? "");
//
//     if (onRecoveryNavigate != null) {
//       onRecoveryNavigate!(
//         _buildRecoveryPayload(
//           rideDetails,
//           rideId,
//           driverId ?? "",
//           otp!,
//           driverProfile,
//         ),
//       );
//     }
//   }
//
//   void _restoreInProgress(Map<String, dynamic> data) async {
//     final String? rideId = data["rideId"];
//     final String? driverId = data["driverId"];
//
//     if (rideId == null) return;
//
//     final results = await Future.wait([
//       fetchRideDetails(rideId),
//       fetchDriverProfile(driverId ?? ""),
//     ]);
//
//     final rideDetails = results[0] as Map<String, dynamic>?;
//     final driverProfile = results[1] as Map<String, String>;
//
//     if (rideDetails == null) return;
//
//     socket?.emit("ride:confirmed:ack", {"rideId": rideId});
//     socket?.emit("track:driver", {"driverId": driverId, "rideId": rideId});
//
//     if (_onLocationUpdate != null &&
//         _onStatusChange != null &&
//         driverId != null) {
//       _reAttachTrackingListeners(
//         rideId: rideId,
//         driverId: driverId,
//         onLocationUpdate: _onLocationUpdate!,
//         onStatusChange: _onStatusChange!,
//       );
//       return;
//     }
//
//     _attachBridgeListeners(rideId: rideId, driverId: driverId ?? "");
//
//     if (onRecoveryNavigate != null) {
//       onRecoveryNavigate!(
//         _buildRecoveryPayload(
//           rideDetails,
//           rideId,
//           driverId ?? "",
//           "",
//           driverProfile,
//         ),
//       );
//     }
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // BRIDGE LISTENERS
//   // ─────────────────────────────────────────────────────────────────────────
//
//   void _attachBridgeListeners({
//     required String rideId,
//     required String driverId,
//   }) {
//     debugPrint("🌉 Attaching BRIDGE listeners for rideId=$rideId");
//
//     socket?.off("ride:completed");
//     socket?.on("ride:completed", (data) {
//       debugPrint("🏁 ride:completed (bridge): $data");
//       final parsed = data != null ? Map<String, dynamic>.from(data) : {};
//       final eventRideId = parsed["rideId"]?.toString();
//       if (eventRideId == null || eventRideId == rideId) {
//         _onStatusChange?.call("completed");
//       }
//     });
//
//     socket?.off("ride:started");
//     socket?.on("ride:started", (data) {
//       debugPrint("🚀 ride:started (bridge): $data");
//       final parsed = data != null ? Map<String, dynamic>.from(data) : {};
//       final eventRideId = parsed["rideId"]?.toString();
//       if (eventRideId == null || eventRideId == rideId) {
//         _onStatusChange?.call("started");
//       }
//     });
//
//     socket?.off("ride:arrived");
//     socket?.on("ride:arrived", (data) {
//       debugPrint("📍 ride:arrived (bridge): $data");
//       _onStatusChange?.call("arrived");
//     });
//
//     socket?.off("driver:location");
//     socket?.on("driver:location", (data) {
//       if (data == null) return;
//       final parsed = Map<String, dynamic>.from(data);
//       if (parsed["rideId"]?.toString() != rideId) return;
//       _onLocationUpdate?.call(parsed);
//     });
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // PAYLOAD BUILDER
//   // ─────────────────────────────────────────────────────────────────────────
//
//   Map<String, dynamic> _buildRecoveryPayload(
//     Map<String, dynamic> rideData,
//     String rideId,
//     String driverId,
//     String otp,
//     Map<String, String> driverProfile,
//   ) {
//     final pickupCoords = rideData["pickup"]["location"]["coordinates"];
//     final destCoords = rideData["destination"]["location"]["coordinates"];
//
//     return {
//       "rideId": rideId,
//       "driverId": driverId,
//       "otp": otp,
//       "initialRideStatus": rideData["status"],
//       "pickupLat": pickupCoords[1],
//       "pickupLng": pickupCoords[0],
//       "destLat": destCoords[1],
//       "destLng": destCoords[0],
//       "pickupAddress": rideData["pickup"]["address"],
//       "destAddress": rideData["destination"]["address"],
//       "offeredFare": (rideData["fare"] as num).toDouble(),
//       "driverName": driverProfile["name"] ?? "",
//       "driverImg": driverProfile["img"] ?? "",
//     };
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//
//   void _reAttachTrackingListeners({
//     required String rideId,
//     required String driverId,
//     required void Function(Map<String, dynamic>) onLocationUpdate,
//     required void Function(String) onStatusChange,
//   }) {
//     debugPrint("🔁 Re-attaching tracking listeners for rideId=$rideId");
//
//     socket?.off("driver:location");
//     socket?.on("driver:location", (data) {
//       if (data == null) return;
//       final parsed = Map<String, dynamic>.from(data);
//       if (parsed["rideId"]?.toString() != rideId) return;
//       onLocationUpdate(parsed);
//     });
//
//     socket?.off("ride:arrived");
//     socket?.on("ride:arrived", (data) {
//       debugPrint("📍 ride:arrived (recovered): $data");
//       onStatusChange("arrived");
//     });
//
//     socket?.off("ride:started");
//     socket?.on("ride:started", (data) {
//       debugPrint("🚀 ride:started (recovered): $data");
//       final parsed = data != null ? Map<String, dynamic>.from(data) : {};
//       final eventRideId = parsed["rideId"]?.toString();
//       if (eventRideId == null || eventRideId == rideId) {
//         onStatusChange("started");
//       }
//     });
//
//     socket?.off("ride:completed");
//     socket?.on("ride:completed", (data) {
//       debugPrint("🏁 ride:completed (recovered): $data");
//       final parsed = data != null ? Map<String, dynamic>.from(data) : {};
//       final eventRideId = parsed["rideId"]?.toString();
//       if (eventRideId == null || eventRideId == rideId) {
//         onStatusChange("completed");
//       }
//     });
//
//     socket?.off("ride:status");
//     socket?.on("ride:status", (data) {
//       if (data == null) return;
//       final status =
//           Map<String, dynamic>.from(data)["status"]?.toString() ?? "";
//       if (status.isNotEmpty) onStatusChange(status);
//     });
//   }
//
//   void _clearActiveRide() {
//     debugPrint("🧹 Clearing active ride state");
//     _activeRideId = null;
//     _activeDriverId = null;
//     _onLocationUpdate = null;
//     _onStatusChange = null;
//   }
//
//   Future<Map<String, dynamic>?> fetchRideDetails(String rideId) async {
//     try {
//       final response = await AppConfig.get(
//         ApiServices.auth,
//         "/api/v1/ride/rides/$rideId",
//       );
//       if (response.data["status"] == "success") {
//         return response.data["data"];
//       }
//     } catch (e) {
//       debugPrint("❌ Failed to fetch ride details: $e");
//     }
//     return null;
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // CORE GLOBAL LISTENERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void _registerCoreListeners() {
//     if (socket == null) return;
//     if (_coreListenersRegistered) return;
//
//     debugPrint("🧠 Registering CORE socket listeners");
//
//     socket!.off("ride:confirmed");
//     socket!.on("ride:confirmed", (data) {
//       debugPrint("🎉 GLOBAL ride:confirmed received: $data");
//       if (data == null) return;
//
//       final parsed = Map<String, dynamic>.from(data);
//       final rideId = parsed['rideId']?.toString() ?? "";
//       final otp = parsed['otp']?.toString() ?? "";
//       final autoTrack = parsed['autoTrack'] == true;
//
//       _activeRideId = rideId;
//
//       if (autoTrack && rideId.isNotEmpty) {
//         socket?.emit("ride:confirmed:ack", {"rideId": rideId});
//       }
//
//       if (_onRideConfirmed != null) {
//         _onRideConfirmed!(rideId, otp);
//         _onRideConfirmed = null;
//       } else {
//         debugPrint("⚠ ride:confirmed received but no callback registered");
//       }
//     });
//
//     _coreListenersRegistered = true;
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // NEARBY DRIVERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void findNearByDrivers(
//     LatLng latLng,
//     String vehicleType,
//     String radius,
//     Function(int count) onDriversUpdate,
//   ) {
//     if (socket?.connected != true) {
//       debugPrint("⚠ Socket not connected yet");
//       return;
//     }
//     socket!.emitWithAck(
//       "drivers:nearby",
//       {
//         "latitude": latLng.latitude,
//         "longitude": latLng.longitude,
//         "radius": radius,
//         "vehicleType": vehicleType,
//       },
//       ack: (data) {
//         if (data != null && data["drivers"] != null) {
//           onDriversUpdate((data["drivers"] as List).length);
//         }
//       },
//     );
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RIDE OFFER CREATE
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<void> rideOfferCreate(String requestId, int offeredFare) async {
//     if (requestId.isEmpty) return;
//     if (socket == null || socket!.connected != true) {
//       final uid = AppConfig.pref.getString("user_id");
//       await connect(uid!);
//     }
//     socket!.emitWithAck(
//       "ride:offer:create",
//       {"requestId": requestId, "offeredFare": offeredFare},
//       ack: (data) => debugPrint("✅ ride:offer:create ACK: $data"),
//     );
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // LISTEN FOR OFFERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void startListeningOffers({
//     required String requestId,
//     required void Function(Map<String, dynamic> data) onRequest,
//   }) {
//     if (socket == null) return;
//     socket!.off("ride:offers:update");
//     socket!.on("ride:offers:update", (data) {
//       if (data == null) return;
//       onRequest(Map<String, dynamic>.from(data));
//     });
//   }
//
//   void stopListeningOffers() {
//     socket?.off("ride:offers:update");
//     socket?.off("ride:offer");
//     socket?.off("ride:nearby:drivers");
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // SELECT DRIVER  🔥 Fixed: reconnect before emit + no infinite spinner
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<void> selectDriver({
//     required String requestId,
//     required String driverId,
//     required void Function(String rideId, String otp) onConfirmed,
//   }) async {
//     _activeDriverId = driverId;
//     _onRideConfirmed = onConfirmed;
//
//     // Reconnect if socket dropped before we can emit
//     if (socket?.connected != true) {
//       debugPrint("🔄 Socket not connected — reconnecting before selectDriver");
//       try {
//         await connect(_currentUserId ?? "customer");
//       } catch (e) {
//         debugPrint("❌ Reconnect failed in selectDriver: $e");
//         _onRideConfirmed = null;
//         return;
//       }
//     }
//
//     debugPrint(
//       "📤 Emitting ride:select:driver requestId=$requestId driverId=$driverId",
//     );
//     socket!.emit("ride:select:driver", {
//       "requestId": requestId,
//       "driverId": driverId,
//     });
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // CANCEL RIDE
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void cancelRide(String requestId) {
//     if (requestId.isEmpty) {
//       debugPrint("⚠️ cancelRide called with empty requestId — skipping emit");
//       return;
//     }
//     socket?.emit("ride:cancel_request", {
//       "requestId": requestId,
//       "reason": "Changed plan",
//     });
//     debugPrint("📤 Emitting ride:cancel_request requestId=$requestId");
//     _clearActiveRide();
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // TRACKING
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void startTracking({
//     required String rideId,
//     required String driverId,
//     required void Function(Map<String, dynamic> data) onLocationUpdate,
//     required void Function(String status) onStatusChange,
//   }) async {
//     if (rideId.isEmpty || driverId.isEmpty) return;
//
//     _activeRideId = rideId;
//     _activeDriverId = driverId;
//     _onLocationUpdate = onLocationUpdate;
//     _onStatusChange = onStatusChange;
//     _isNavigatingToTracking = false;
//
//     if (socket == null || socket!.connected != true) {
//       await connect(_currentUserId ?? "customer");
//     }
//
//     debugPrint("📡 Start tracking rideId: $rideId");
//
//     socket?.emit("ride:confirmed:ack", {"rideId": rideId});
//     socket?.emit("track:driver", {"driverId": driverId, "rideId": rideId});
//
//     _reAttachTrackingListeners(
//       rideId: rideId,
//       driverId: driverId,
//       onLocationUpdate: onLocationUpdate,
//       onStatusChange: onStatusChange,
//     );
//   }
//
//   void stopTracking(String rideId) {
//     final driverId = _trackedDriverId;
//     if (driverId != null && driverId.isNotEmpty) {
//       socket?.emit("track:stop", {"driverId": driverId});
//       _trackedDriverId = null;
//     }
//
//     if (rideId.isNotEmpty) socket?.off("tracking:$rideId");
//
//     socket?.off("driver:location");
//     socket?.off("ride:status");
//     socket?.off("ride:arrived");
//     socket?.off("ride:started");
//     socket?.off("ride:completed");
//
//     _onLocationUpdate = null;
//     _onStatusChange = null;
//
//     debugPrint("🛑 Fully stopped tracking + ride listeners for: $rideId");
//   }
//
//   void _stopLocationUpdates() {
//     _locationTimer?.cancel();
//     _locationTimer = null;
//   }
// }

// lib/shared/sockets/user_sockets.dart
//
// UserSocketService — handles BOTH ride and parcel events on a single
// authenticated customer WebSocket connection.
// class UserSocketService {
//   static final UserSocketService _instance = UserSocketService._internal();
//   factory UserSocketService() => _instance;
//   UserSocketService._internal();
//
//   IO.Socket? socket;
//   Timer? _locationTimer;
//   Completer<void>? _connectionCompleter;
//
//   String? _trackedDriverId;
//
//   /// Ride: called when driver is confirmed
//   void Function(String rideId, String otp)? _onRideConfirmed;
//
//   bool _coreListenersRegistered = false;
//
//   // ─── Reconnection state ────────────────────────────────────────────────────
//   String? _currentUserId;
//
//   // ── Ride state ────────────────────────────────────────────────────────────
//   String? _activeRideId;
//   String? _activeDriverId;
//   void Function(Map<String, dynamic> data)? _onLocationUpdate;
//   void Function(String status)? _onStatusChange;
//
//   // ── Parcel state ──────────────────────────────────────────────────────────
//   String? _activeParcelRequestId;
//   void Function(Map<String, dynamic>)? _onParcelDriverOffer;
//   void Function(Map<String, dynamic>)? _onParcelDriverSelected;
//   void Function(Map<String, dynamic>)? _onParcelRequestCancelled;
//   void Function(Map<String, dynamic>)? _onParcelCounterReceived;
//   void Function(Map<String, dynamic>)? _onParcelOfferAccepted;
//   void Function(Map<String, dynamic>)? _onParcelLocationUpdated;
//   void Function(Map<String, dynamic>)? _onParcelPickedUp;
//   void Function(Map<String, dynamic>)? _onParcelInTransit;
//   void Function(Map<String, dynamic>)? _onParcelDelivered;
//   void Function(Map<String, dynamic>)? _onParcelError;
//
//   /// Recovery navigation — registered once from root widget
//   void Function(Map<String, dynamic> rideData)? onRecoveryNavigate;
//
//   bool _isNavigatingToTracking = false;
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // CONNECT
//   // ─────────────────────────────────────────────────────────────────────────
//
//   Future<void> connect(String userId, {bool forceReconnect = false}) async {
//     _currentUserId = userId;
//
//     if (forceReconnect && socket != null) {
//       debugPrint("🔄 UserSocket: force-reconnect — destroying old socket");
//       socket!.io.options!['reconnection'] = false;
//       socket!.clearListeners();
//       socket!.disconnect();
//       socket!.dispose();
//       socket = null;
//       _coreListenersRegistered = false;
//       await Future.delayed(const Duration(milliseconds: 300));
//     }
//
//     if (socket != null) {
//       debugPrint("⚠ UserSocket: socket already exists — skipping");
//       return;
//     }
//
//     debugPrint("🔌 UserSocket: connecting userId=$userId userType=customer");
//     _connectionCompleter = Completer<void>();
//
//     socket = IO.io(
//       ApiServices.userSocketServiceBaseUrl,
//       IO.OptionBuilder()
//           .setTransports(['websocket'])
//           .setAuth({"userId": userId, "userType": "customer"})
//           .enableForceNew()
//           .enableReconnection()
//           .setReconnectionAttempts(999999)
//           .setReconnectionDelay(2000)
//           .setReconnectionDelayMax(5000)
//           .setTimeout(30000)
//           .disableAutoConnect()
//           .build(),
//     );
//
//     socket!.onConnect((_) {
//       debugPrint("🟢 UserSocket: CONNECTED");
//       _coreListenersRegistered = false;
//       _registerCoreListeners();
//       _attemptReconnectRecovery();
//       _startHeartbeat();
//       if (!(_connectionCompleter?.isCompleted ?? true)) {
//         _connectionCompleter?.complete();
//       }
//     });
//
//     socket!.onReconnect((_) {
//       debugPrint("🔄 UserSocket: RECONNECTED");
//       _coreListenersRegistered = false;
//       _registerCoreListeners();
//       _attemptReconnectRecovery();
//     });
//
//     socket!.onDisconnect((_) => debugPrint("🔴 UserSocket: DISCONNECTED"));
//     socket!.onError((e) => debugPrint("❌ UserSocket: error: $e"));
//     socket!.onAny(
//           (event, data) => debugPrint("📡 UserSocket EVENT => $event : $data"),
//     );
//
//     socket!.connect();
//     await _connectionCompleter!.future;
//   }
//
//   void disconnect() {
//     socket?.io.options!['reconnection'] = false;
//     socket?.clearListeners();
//     socket?.disconnect();
//     socket?.dispose();
//     socket = null;
//     _coreListenersRegistered = false;
//     _stopLocationUpdates();
//     _clearActiveRide();
//     _clearActiveParcel();
//     _healthTimer?.cancel();
//     _heartbeatTimer?.cancel();
//     debugPrint("🔴 UserSocket: fully disconnected and disposed");
//   }
//
//   // ── Health check ──────────────────────────────────────────────────────────
//
//   Timer? _healthTimer;
//
//   void _startHealthCheck() {
//     _healthTimer?.cancel();
//     _healthTimer = Timer.periodic(const Duration(seconds: 10), (_) {
//       if (socket?.connected != true && _currentUserId != null) {
//         debugPrint("⚠ User socket lost → reconnecting");
//         connect(_currentUserId!);
//       }
//     });
//   }
//
//   // ── Heartbeat ─────────────────────────────────────────────────────────────
//
//   Timer? _heartbeatTimer;
//
//   void _startHeartbeat() {
//     _heartbeatTimer?.cancel();
//     _heartbeatTimer = Timer.periodic(const Duration(seconds: 15), (_) {
//       if (socket?.connected == true) socket!.emit("ping");
//     });
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // CORE GLOBAL LISTENERS  (ride + parcel)
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void _registerCoreListeners() {
//     if (socket == null || _coreListenersRegistered) return;
//     debugPrint("🧠 Registering CORE socket listeners");
//
//     // ── Ride ──────────────────────────────────────────────────────────────
//     socket!.off("ride:confirmed");
//     socket!.on("ride:confirmed", (data) {
//       debugPrint("🎉 GLOBAL ride:confirmed received: $data");
//       if (data == null) return;
//       final parsed  = Map<String, dynamic>.from(data);
//       final rideId  = parsed['rideId']?.toString() ?? "";
//       final otp     = parsed['otp']?.toString() ?? "";
//       final autoTrack = parsed['autoTrack'] == true;
//       _activeRideId = rideId;
//       if (autoTrack && rideId.isNotEmpty) {
//         socket?.emit("ride:confirmed:ack", {"rideId": rideId});
//       }
//       if (_onRideConfirmed != null) {
//         _onRideConfirmed!(rideId, otp);
//         _onRideConfirmed = null;
//       } else {
//         debugPrint("⚠ ride:confirmed received but no callback registered");
//       }
//     });
//
//     // ── Parcel ────────────────────────────────────────────────────────────
//     _registerParcelCoreListeners();
//
//     _coreListenersRegistered = true;
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // PARCEL CORE LISTENERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   // void _registerParcelCoreListeners() {
//   //   if (socket == null) return;
//   //   debugPrint("📦 Registering PARCEL core listeners");
//   //
//   //   socket!.off("parcel:driver:offer");
//   //   socket!.on("parcel:driver:offer", (data) {
//   //     debugPrint("📦 parcel:driver:offer: $data");
//   //     if (data == null) return;
//   //     _onParcelDriverOffer?.call(Map<String, dynamic>.from(data));
//   //   });
//   //
//   //   socket!.off("parcel:driver:selected");
//   //   socket!.on("parcel:driver:selected", (data) {
//   //     debugPrint("📦 parcel:driver:selected: $data");
//   //     if (data == null) return;
//   //     _onParcelDriverSelected?.call(Map<String, dynamic>.from(data));
//   //   });
//   //
//   //   socket!.off("parcel:request:cancelled");
//   //   socket!.on("parcel:request:cancelled", (data) {
//   //     debugPrint("📦 parcel:request:cancelled: $data");
//   //     if (data == null) return;
//   //     _onParcelRequestCancelled?.call(Map<String, dynamic>.from(data));
//   //   });
//   //
//   //   socket!.off("parcel:counter:received");
//   //   socket!.on("parcel:counter:received", (data) {
//   //     debugPrint("📦 parcel:counter:received: $data");
//   //     if (data == null) return;
//   //     _onParcelCounterReceived?.call(Map<String, dynamic>.from(data));
//   //   });
//   //
//   //   socket!.off("parcel:offer:accepted");
//   //   socket!.on("parcel:offer:accepted", (data) {
//   //     debugPrint("📦 parcel:offer:accepted: $data");
//   //     if (data == null) return;
//   //     _onParcelOfferAccepted?.call(Map<String, dynamic>.from(data));
//   //   });
//   //
//   //   socket!.off("parcel:location:updated");
//   //   socket!.on("parcel:location:updated", (data) {
//   //     if (data == null) return;
//   //     _onParcelLocationUpdated?.call(Map<String, dynamic>.from(data));
//   //   });
//   //
//   //   socket!.off("parcel:pickedup");
//   //   socket!.on("parcel:pickedup", (data) {
//   //     debugPrint("📦 parcel:pickedup: $data");
//   //     if (data == null) return;
//   //     _onParcelPickedUp?.call(Map<String, dynamic>.from(data));
//   //   });
//   //
//   //   socket!.off("parcel:intransit");
//   //   socket!.on("parcel:intransit", (data) {
//   //     debugPrint("📦 parcel:intransit: $data");
//   //     if (data == null) return;
//   //     _onParcelInTransit?.call(Map<String, dynamic>.from(data));
//   //   });
//   //
//   //   socket!.off("parcel:delivery:confirmed");
//   //   socket!.on("parcel:delivery:confirmed", (data) {
//   //     debugPrint("📦 parcel:delivery:confirmed: $data");
//   //     if (data == null) return;
//   //     _onParcelDelivered?.call(Map<String, dynamic>.from(data));
//   //   });
//   //
//   //   socket!.off("parcel:error");
//   //   socket!.on("parcel:error", (data) {
//   //     debugPrint("📦 parcel:error: $data");
//   //     if (data == null) return;
//   //     _onParcelError?.call(Map<String, dynamic>.from(data));
//   //   });
//   // }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // PARCEL PUBLIC API  — called by ParcelSocketService
//   // ═══════════════════════════════════════════════════════════════════════════
//   // ═══════════════════════════════════════════════════════════
// // PARCEL CORE LISTENERS
// // ═══════════════════════════════════════════════════════════
//
//   void _registerParcelCoreListeners() {
//     if (socket == null) return;
//
//     debugPrint("📦 Registering PARCEL core listeners");
//
//     // DRIVER OFFER
//     socket!.off("parcel:driver:offer");
//     socket!.on("parcel:driver:offer", (data) {
//       debugPrint("📦 parcel:driver:offer => $data");
//
//       if (data == null) return;
//
//       _onParcelDriverOffer?.call(
//         Map<String, dynamic>.from(data),
//       );
//     });
//
//     // DRIVER SELECTED
//     socket!.off("parcel:driver:selected");
//     socket!.on("parcel:driver:selected", (data) {
//       debugPrint("📦 parcel:driver:selected => $data");
//
//       if (data == null) return;
//
//       _onParcelDriverSelected?.call(
//         Map<String, dynamic>.from(data),
//       );
//     });
//
//     // REQUEST CANCELLED
//     socket!.off("parcel:request:cancelled");
//     socket!.on("parcel:request:cancelled", (data) {
//       debugPrint("📦 parcel:request:cancelled => $data");
//
//       if (data == null) return;
//
//       _onParcelRequestCancelled?.call(
//         Map<String, dynamic>.from(data),
//       );
//     });
//
//     // ═══════════════════════════════════════════════
//     // COUNTER OFFER UPDATE
//     // ═══════════════════════════════════════════════
//
//     socket!.off("parcel:offers:update");
//
//     socket!.on("parcel:offers:update", (data) {
//       debugPrint("📦 parcel:offers:update => $data");
//
//       if (data == null) return;
//
//       final parsed = Map<String, dynamic>.from(data);
//
//       _onParcelCounterReceived?.call(parsed);
//     });
//
//     // OFFER ACCEPTED
//     socket!.off("parcel:offer:accepted");
//
//     socket!.on("parcel:offer:accepted", (data) {
//       debugPrint("📦 parcel:offer:accepted => $data");
//
//       if (data == null) return;
//
//       _onParcelOfferAccepted?.call(
//         Map<String, dynamic>.from(data),
//       );
//     });
//
//     // LOCATION UPDATED
//     socket!.off("parcel:location:update");
//
//     socket!.on("parcel:location:update", (data) {
//       debugPrint("📦 parcel:location:update => $data");
//
//       if (data == null) return;
//
//       _onParcelLocationUpdated?.call(
//         Map<String, dynamic>.from(data),
//       );
//     });
//
//     // PICKED UP
//     socket!.off("parcel:picked_up");
//
//     socket!.on("parcel:picked_up", (data) {
//       debugPrint("📦 parcel:picked_up => $data");
//
//       if (data == null) return;
//
//       _onParcelPickedUp?.call(
//         Map<String, dynamic>.from(data),
//       );
//     });
//
//     // IN TRANSIT
//     socket!.off("parcel:in_transit");
//
//     socket!.on("parcel:in_transit", (data) {
//       debugPrint("📦 parcel:in_transit => $data");
//
//       if (data == null) return;
//
//       _onParcelInTransit?.call(
//         Map<String, dynamic>.from(data),
//       );
//     });
//
//     // DELIVERED
//     socket!.off("parcel:delivered");
//
//     socket!.on("parcel:delivered", (data) {
//       debugPrint("📦 parcel:delivered => $data");
//
//       if (data == null) return;
//
//       _onParcelDelivered?.call(
//         Map<String, dynamic>.from(data),
//       );
//     });
//
//     // ERROR
//     socket!.off("parcel:error");
//
//     socket!.on("parcel:error", (data) {
//       debugPrint("❌ parcel:error => $data");
//
//       if (data == null) return;
//
//       _onParcelError?.call(
//         Map<String, dynamic>.from(data),
//       );
//     });
//   }
//
//   void registerParcelCallbacks({
//     required String requestId,
//     void Function(Map<String, dynamic>)? onDriverOffer,
//     void Function(Map<String, dynamic>)? onDriverSelected,
//     void Function(Map<String, dynamic>)? onRequestCancelled,
//     void Function(Map<String, dynamic>)? onCounterReceived,
//     void Function(Map<String, dynamic>)? onOfferAccepted,
//     void Function(Map<String, dynamic>)? onLocationUpdated,
//     void Function(Map<String, dynamic>)? onPickedUp,
//     void Function(Map<String, dynamic>)? onInTransit,
//     void Function(Map<String, dynamic>)? onDelivered,
//     void Function(Map<String, dynamic>)? onError,
//   }) {
//     _activeParcelRequestId = requestId;
//     _onParcelDriverOffer      = onDriverOffer;
//     _onParcelDriverSelected   = onDriverSelected;
//     _onParcelRequestCancelled = onRequestCancelled;
//     _onParcelCounterReceived  = onCounterReceived;
//     _onParcelOfferAccepted    = onOfferAccepted;
//     _onParcelLocationUpdated  = onLocationUpdated;
//     _onParcelPickedUp         = onPickedUp;
//     _onParcelInTransit        = onInTransit;
//     _onParcelDelivered        = onDelivered;
//     _onParcelError            = onError;
//     debugPrint("✅ Parcel callbacks registered for requestId=$requestId");
//   }
//
//   void clearParcelCallbacks() => _clearActiveParcel();
//
//   void _clearActiveParcel() {
//     _activeParcelRequestId    = null;
//     _onParcelDriverOffer      = null;
//     _onParcelDriverSelected   = null;
//     _onParcelRequestCancelled = null;
//     _onParcelCounterReceived  = null;
//     _onParcelOfferAccepted    = null;
//     _onParcelLocationUpdated  = null;
//     _onParcelPickedUp         = null;
//     _onParcelInTransit        = null;
//     _onParcelDelivered        = null;
//     _onParcelError            = null;
//     debugPrint("🧹 Parcel callbacks cleared");
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // PRE-REGISTER RIDE CALLBACKS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void preRegisterCallbacks({
//     required String rideId,
//     required String driverId,
//     required void Function(Map<String, dynamic>) onLocationUpdate,
//     required void Function(String) onStatusChange,
//   }) {
//     _activeRideId    = rideId;
//     _activeDriverId  = driverId;
//     _onLocationUpdate = onLocationUpdate;
//     _onStatusChange   = onStatusChange;
//     debugPrint("✅ Pre-registered ride callbacks for rideId=$rideId");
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
//     if (_activeRideId != null)         lastKnownState["rideId"]   = _activeRideId;
//     if (_activeDriverId != null)       lastKnownState["driverId"] = _activeDriverId;
//     if (_activeParcelRequestId != null) lastKnownState["parcelRequestId"] = _activeParcelRequestId;
//
//     debugPrint("🔄 Emitting reconnect:recover with state=$lastKnownState");
//
//     socket!.emitWithAck(
//       "reconnect:recover",
//       {"lastKnownState": lastKnownState},
//       ack: (data) async {
//         debugPrint("🔄 Reconnect recovery response: $data");
//         if (data == null || data["success"] != true) return;
//
//         final Map<String, dynamic>? confirmedRide =
//         data["confirmedRide"] != null
//             ? Map<String, dynamic>.from(data["confirmedRide"])
//             : null;
//
//         final String? rideStatus =
//             confirmedRide?["status"]?.toString() ?? data["rideStatus"]?.toString();
//         final String? rideId =
//             confirmedRide?["rideId"]?.toString() ?? data["rideId"]?.toString();
//         final String? driverId =
//             confirmedRide?["driverId"]?.toString() ?? data["driverId"]?.toString();
//
//         if (rideId != null)   _activeRideId   = rideId;
//         if (driverId != null) _activeDriverId = driverId;
//
//         switch (rideStatus) {
//           case "driver_assigned":
//             _restoreDriverAssigned({...?confirmedRide, ...data});
//             break;
//           case "driver_arrived":
//             _restoreInProgress({...?confirmedRide, ...data});
//             _onStatusChange?.call("arrived");
//             break;
//           case "searching_driver":
//             debugPrint("🔍 Server still searching");
//             break;
//           case "in_progress":
//           case "started":
//             _restoreInProgress({...?confirmedRide, ...data});
//             break;
//           case "completed":
//           case "cancelled":
//             _clearActiveRide();
//             break;
//           default:
//             debugPrint("⚠️ Unknown rideStatus: $rideStatus");
//         }
//       },
//     );
//   }
//
//   Future<String?> _getProfileImageUrl(String fileId) async {
//     try {
//       if (fileId.isEmpty) return null;
//       final res = await AppConfig.get(ApiServices.auth, "/api/v1/files/$fileId");
//       return res.data["data"]?["url"];
//     } catch (e) {
//       debugPrint("❌ Image fetch failed: $e");
//       return null;
//     }
//   }
//
//   Future<Map<String, String>> fetchDriverProfile(String driverId) async {
//     if (driverId.isEmpty) return {"name": "", "img": ""};
//     try {
//       final response = await AppConfig.get(
//           ApiServices.auth, "/api/v1/users/profile/$driverId");
//       final profileData = response.data["data"];
//       final profileId   = profileData?["profile_image_file_id"] ?? "";
//       final profileUrl  = await _getProfileImageUrl(profileId);
//       return {
//         "name": profileData?["name"]?.toString() ?? "",
//         "img":  profileUrl ?? "",
//       };
//     } catch (e) {
//       debugPrint("❌ Failed to fetch driver profile for driverId=$driverId: $e");
//       return {"name": "", "img": ""};
//     }
//   }
//
//   void _restoreDriverAssigned(Map<String, dynamic> data) async {
//     final String? rideId  = data["rideId"];
//     final String? otp     = data["rideOtp"] ?? "";
//     final String? driverId = data["driverId"];
//     if (rideId == null) return;
//     final results = await Future.wait([
//       fetchRideDetails(rideId),
//       fetchDriverProfile(driverId ?? ""),
//     ]);
//     final rideDetails   = results[0] as Map<String, dynamic>?;
//     final driverProfile = results[1] as Map<String, String>;
//     if (rideDetails == null) return;
//     socket?.emit("ride:confirmed:ack", {"rideId": rideId});
//     _attachBridgeListeners(rideId: rideId, driverId: driverId ?? "");
//     onRecoveryNavigate?.call(
//         _buildRecoveryPayload(rideDetails, rideId, driverId ?? "", otp!, driverProfile));
//   }
//
//   void _restoreInProgress(Map<String, dynamic> data) async {
//     final String? rideId  = data["rideId"];
//     final String? driverId = data["driverId"];
//     if (rideId == null) return;
//     final results = await Future.wait([
//       fetchRideDetails(rideId),
//       fetchDriverProfile(driverId ?? ""),
//     ]);
//     final rideDetails   = results[0] as Map<String, dynamic>?;
//     final driverProfile = results[1] as Map<String, String>;
//     if (rideDetails == null) return;
//     socket?.emit("ride:confirmed:ack", {"rideId": rideId});
//     socket?.emit("track:driver", {"driverId": driverId, "rideId": rideId});
//     if (_onLocationUpdate != null && _onStatusChange != null && driverId != null) {
//       _reAttachTrackingListeners(
//         rideId: rideId,
//         driverId: driverId,
//         onLocationUpdate: _onLocationUpdate!,
//         onStatusChange:   _onStatusChange!,
//       );
//       return;
//     }
//     _attachBridgeListeners(rideId: rideId, driverId: driverId ?? "");
//     onRecoveryNavigate?.call(
//         _buildRecoveryPayload(rideDetails, rideId, driverId ?? "", "", driverProfile));
//   }
//
//   void _attachBridgeListeners({required String rideId, required String driverId}) {
//     debugPrint("🌉 Attaching BRIDGE listeners for rideId=$rideId");
//
//     socket?.off("ride:completed");
//     socket?.on("ride:completed", (data) {
//       final parsed      = data != null ? Map<String, dynamic>.from(data) : {};
//       final eventRideId = parsed["rideId"]?.toString();
//       if (eventRideId == null || eventRideId == rideId) _onStatusChange?.call("completed");
//     });
//
//     socket?.off("ride:started");
//     socket?.on("ride:started", (data) {
//       final parsed      = data != null ? Map<String, dynamic>.from(data) : {};
//       final eventRideId = parsed["rideId"]?.toString();
//       if (eventRideId == null || eventRideId == rideId) _onStatusChange?.call("started");
//     });
//
//     socket?.off("ride:arrived");
//     socket?.on("ride:arrived", (_) => _onStatusChange?.call("arrived"));
//
//     socket?.off("driver:location");
//     socket?.on("driver:location", (data) {
//       if (data == null) return;
//       final parsed = Map<String, dynamic>.from(data);
//       if (parsed["rideId"]?.toString() != rideId) return;
//       _onLocationUpdate?.call(parsed);
//     });
//   }
//
//   Map<String, dynamic> _buildRecoveryPayload(
//       Map<String, dynamic> rideData,
//       String rideId,
//       String driverId,
//       String otp,
//       Map<String, String> driverProfile,
//       ) {
//     final pickupCoords = rideData["pickup"]["location"]["coordinates"];
//     final destCoords   = rideData["destination"]["location"]["coordinates"];
//     return {
//       "rideId":           rideId,
//       "driverId":         driverId,
//       "otp":              otp,
//       "initialRideStatus": rideData["status"],
//       "pickupLat":        pickupCoords[1],
//       "pickupLng":        pickupCoords[0],
//       "destLat":          destCoords[1],
//       "destLng":          destCoords[0],
//       "pickupAddress":    rideData["pickup"]["address"],
//       "destAddress":      rideData["destination"]["address"],
//       "offeredFare":      (rideData["fare"] as num).toDouble(),
//       "driverName":       driverProfile["name"] ?? "",
//       "driverImg":        driverProfile["img"] ?? "",
//     };
//   }
//
//   void _reAttachTrackingListeners({
//     required String rideId,
//     required String driverId,
//     required void Function(Map<String, dynamic>) onLocationUpdate,
//     required void Function(String) onStatusChange,
//   }) {
//     debugPrint("🔁 Re-attaching tracking listeners for rideId=$rideId");
//
//     socket?.off("driver:location");
//     socket?.on("driver:location", (data) {
//       if (data == null) return;
//       final parsed = Map<String, dynamic>.from(data);
//       if (parsed["rideId"]?.toString() != rideId) return;
//       onLocationUpdate(parsed);
//     });
//
//     socket?.off("ride:arrived");
//     socket?.on("ride:arrived", (_) => onStatusChange("arrived"));
//
//     socket?.off("ride:started");
//     socket?.on("ride:started", (data) {
//       final parsed      = data != null ? Map<String, dynamic>.from(data) : {};
//       final eventRideId = parsed["rideId"]?.toString();
//       if (eventRideId == null || eventRideId == rideId) onStatusChange("started");
//     });
//
//     socket?.off("ride:completed");
//     socket?.on("ride:completed", (data) {
//       final parsed      = data != null ? Map<String, dynamic>.from(data) : {};
//       final eventRideId = parsed["rideId"]?.toString();
//       if (eventRideId == null || eventRideId == rideId) onStatusChange("completed");
//     });
//
//     socket?.off("ride:status");
//     socket?.on("ride:status", (data) {
//       if (data == null) return;
//       final status = Map<String, dynamic>.from(data)["status"]?.toString() ?? "";
//       if (status.isNotEmpty) onStatusChange(status);
//     });
//   }
//
//   void _clearActiveRide() {
//     _activeRideId     = null;
//     _activeDriverId   = null;
//     _onLocationUpdate = null;
//     _onStatusChange   = null;
//   }
//
//   Future<Map<String, dynamic>?> fetchRideDetails(String rideId) async {
//     try {
//       final response =
//       await AppConfig.get(ApiServices.auth, "/api/v1/ride/rides/$rideId");
//       if (response.data["status"] == "success") return response.data["data"];
//     } catch (e) {
//       debugPrint("❌ Failed to fetch ride details: $e");
//     }
//     return null;
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // NEARBY DRIVERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void findNearByDrivers(
//       LatLng latLng,
//       String vehicleType,
//       String radius,
//       Function(int count) onDriversUpdate,
//       ) {
//     if (socket?.connected != true) return;
//     socket!.emitWithAck(
//       "drivers:nearby",
//       {
//         "latitude":    latLng.latitude,
//         "longitude":   latLng.longitude,
//         "radius":      radius,
//         "vehicleType": vehicleType,
//       },
//       ack: (data) {
//         if (data != null && data["drivers"] != null) {
//           onDriversUpdate((data["drivers"] as List).length);
//         }
//       },
//     );
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RIDE OFFER CREATE
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<void> rideOfferCreate(String requestId, int offeredFare) async {
//     if (requestId.isEmpty) return;
//     if (socket == null || socket!.connected != true) {
//       final uid = AppConfig.pref.getString("user_id");
//       await connect(uid!);
//     }
//     socket!.emitWithAck(
//       "ride:offer:create",
//       {"requestId": requestId, "offeredFare": offeredFare},
//       ack: (data) => debugPrint("✅ ride:offer:create ACK: $data"),
//     );
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // LISTEN FOR OFFERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void startListeningOffers({
//     required String requestId,
//     required void Function(Map<String, dynamic> data) onRequest,
//   }) {
//     if (socket == null) return;
//     socket!.off("ride:offers:update");
//     socket!.on("ride:offers:update", (data) {
//       if (data == null) return;
//       onRequest(Map<String, dynamic>.from(data));
//     });
//   }
//
//   void stopListeningOffers() {
//     socket?.off("ride:offers:update");
//     socket?.off("ride:offer");
//     socket?.off("ride:nearby:drivers");
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // SELECT DRIVER
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<void> selectDriver({
//     required String requestId,
//     required String driverId,
//     required void Function(String rideId, String otp) onConfirmed,
//   }) async {
//     _activeDriverId  = driverId;
//     _onRideConfirmed = onConfirmed;
//     if (socket?.connected != true) {
//       try {
//         await connect(_currentUserId ?? "customer");
//       } catch (e) {
//         debugPrint("❌ Reconnect failed in selectDriver: $e");
//         _onRideConfirmed = null;
//         return;
//       }
//     }
//     socket!.emit("ride:select:driver", {
//       "requestId": requestId,
//       "driverId":  driverId,
//     });
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // CANCEL RIDE
//   // ═══════════════════════════════════════════════════════════════════════════
// // ═════════════════════════════════════════════════════════════
// // CANCEL PARCEL REQUEST
// // ═════════════════════════════════════════════════════════════
//
//   void cancelParcelRequest({
//     required String parcelId,
//     required String reason,
//   }) {
//     if (parcelId.isEmpty) return;
//
//     debugPrint("📦 EMIT => parcel:cancel_by_customer");
//
//     socket?.emit(
//       "parcel:cancel_by_customer",
//       {
//         "parcelId": parcelId,
//         "reason": reason,
//       },
//     );
//
//     _clearActiveParcel();
//   }
//
//   void cancelRide(String requestId ) {
//     if (requestId.isEmpty) return;
//     socket?.emit("ride:cancel_by_customer", {
//       "requestId": requestId,
//       // "parcelId" : parcelId,
//       "reason":    "Changed plan",
//     });
//     _clearActiveRide();
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RIDE TRACKING
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void startTracking({
//     required String rideId,
//     required String driverId,
//     required void Function(Map<String, dynamic> data) onLocationUpdate,
//     required void Function(String status) onStatusChange,
//   }) async {
//     if (rideId.isEmpty || driverId.isEmpty) return;
//     _activeRideId     = rideId;
//     _activeDriverId   = driverId;
//     _onLocationUpdate = onLocationUpdate;
//     _onStatusChange   = onStatusChange;
//     _isNavigatingToTracking = false;
//     if (socket == null || socket!.connected != true) {
//       await connect(_currentUserId ?? "customer");
//     }
//     socket?.emit("ride:confirmed:ack", {"rideId": rideId});
//     socket?.emit("track:driver",       {"driverId": driverId, "rideId": rideId});
//     _reAttachTrackingListeners(
//       rideId:           rideId,
//       driverId:         driverId,
//       onLocationUpdate: onLocationUpdate,
//       onStatusChange:   onStatusChange,
//     );
//   }
//
//   void stopTracking(String rideId) {
//     final driverId = _trackedDriverId;
//     if (driverId != null && driverId.isNotEmpty) {
//       socket?.emit("track:stop", {"driverId": driverId});
//       _trackedDriverId = null;
//     }
//     socket?.off("driver:location");
//     socket?.off("ride:status");
//     socket?.off("ride:arrived");
//     socket?.off("ride:started");
//     socket?.off("ride:completed");
//     _onLocationUpdate = null;
//     _onStatusChange   = null;
//   }
//
//   void _stopLocationUpdates() {
//     _locationTimer?.cancel();
//     _locationTimer = null;
//   }
// }

import 'dart:async';
import 'package:flutter/material.dart';

// class UserSocketService {
//   static final UserSocketService _instance = UserSocketService._internal();
//   factory UserSocketService() => _instance;
//   UserSocketService._internal();
//
//   IO.Socket? socket;
//   Timer? _locationTimer;
//   Completer<void>? _connectionCompleter;
//
//   String? _trackedDriverId;
//   bool _coreListenersRegistered = false;
//
//   String? _currentUserId;
//
//   // ── Ride state ─────────────────────────────────────────────────────────────
//   String? _activeRideId;
//   String? _activeDriverId;
//   void Function(String rideId, String otp)? _onRideConfirmed;
//   void Function(Map<String, dynamic>)? _onLocationUpdate;
//   void Function(String status)? _onStatusChange;
//
//   // ── Parcel state ───────────────────────────────────────────────────────────
//   String? _activeParcelRequestId;
//   void Function(Map<String, dynamic>)? _onParcelDriverOffer;
//   void Function(Map<String, dynamic>)? _onParcelDriverSelected;
//   void Function(Map<String, dynamic>)? _onParcelRequestCancelled;
//   void Function(Map<String, dynamic>)? _onParcelOffersUpdate;
//   void Function(Map<String, dynamic>)? _onParcelOfferAccepted;
//   void Function(Map<String, dynamic>)? _onParcelLocationUpdated;
//   void Function(Map<String, dynamic>)? _onParcelPickedUp;
//   void Function(Map<String, dynamic>)? _onParcelInTransit;
//   void Function(Map<String, dynamic>)? _onParcelDelivered;
//   void Function(Map<String, dynamic>)? _onParcelError;
//   void Function(Map<String, dynamic>)? _onParcelConfirmed;
//   void Function(Map<String, dynamic>)? _onParcelDriverArrived;
//
//   void Function(Map<String, dynamic> rideData)? onRecoveryNavigate;
//
//   bool get isConnected => socket?.connected ?? false;
//
//   // ───────────────────────────────────────────────────────────────────────────
//   // CONNECT
//   // ───────────────────────────────────────────────────────────────────────────
//
//   Future<void> connect(String userId, {bool forceReconnect = false}) async {
//     _currentUserId = userId;
//
//     if (forceReconnect && socket != null) {
//       debugPrint("🔄 UserSocket: force-reconnect — destroying old socket");
//       socket!.io.options!['reconnection'] = false;
//       socket!.clearListeners();
//       socket!.disconnect();
//       socket!.dispose();
//       socket = null;
//       _coreListenersRegistered = false;
//       await Future.delayed(const Duration(milliseconds: 300));
//     }
//
//     if (socket != null) {
//       debugPrint("⚠ UserSocket: socket already exists — skipping");
//       return;
//     }
//
//     debugPrint("🔌 UserSocket: connecting userId=$userId userType=customer");
//     _connectionCompleter = Completer<void>();
//
//     socket = IO.io(
//       ApiServices.userSocketServiceBaseUrl,
//       IO.OptionBuilder()
//           .setTransports(['websocket'])
//           .setAuth({"userId": userId, "userType": "customer"})
//           .enableForceNew()
//           .enableReconnection()
//           .setReconnectionAttempts(999999)
//           .setReconnectionDelay(2000)
//           .setReconnectionDelayMax(5000)
//           .setTimeout(30000)
//           .disableAutoConnect()
//           .build(),
//     );
//
//     socket!.onConnect((_) {
//       debugPrint("🟢 UserSocket: CONNECTED");
//       _coreListenersRegistered = false;
//       _registerCoreListeners();
//       _attemptReconnectRecovery();
//       _startHeartbeat();
//       if (!(_connectionCompleter?.isCompleted ?? true)) {
//         _connectionCompleter?.complete();
//       }
//     });
//
//     socket!.onReconnect((_) {
//       debugPrint("🔄 UserSocket: RECONNECTED");
//       _coreListenersRegistered = false;
//       _registerCoreListeners();
//       _attemptReconnectRecovery();
//     });
//
//     socket!.onDisconnect((_) => debugPrint("🔴 UserSocket: DISCONNECTED"));
//     socket!.onError((e) => debugPrint("❌ UserSocket: error: $e"));
//
//     // ── RAW event spy — uncomment to diagnose location event names ─────────────
//     // Remove/comment out in production
//     socket!.onAny((event, data) {
//       final e = event.toString().toLowerCase();
//       if (e.contains('parcel') || e.contains('location')) {
//         debugPrint("🔍 [RAW SOCKET] event=$event  data=$data");
//       }
//     });
//
//     socket!.connect();
//     await _connectionCompleter!.future;
//   }
//
//   void disconnect() {
//     socket?.io.options!['reconnection'] = false;
//     socket?.clearListeners();
//     socket?.disconnect();
//     socket?.dispose();
//     socket = null;
//     _coreListenersRegistered = false;
//     _stopLocationUpdates();
//     _clearActiveRide();
//     _clearActiveParcel();
//     _healthTimer?.cancel();
//     _heartbeatTimer?.cancel();
//     debugPrint("🔴 UserSocket: fully disconnected and disposed");
//   }
//
//   // ── Health check ───────────────────────────────────────────────────────────
//
//   Timer? _healthTimer;
//
//   void _startHealthCheck() {
//     _healthTimer?.cancel();
//     _healthTimer = Timer.periodic(const Duration(seconds: 10), (_) {
//       if (socket?.connected != true && _currentUserId != null) {
//         debugPrint("⚠ UserSocket: lost → reconnecting");
//         connect(_currentUserId!);
//       }
//     });
//   }
//
//   // ── Heartbeat ──────────────────────────────────────────────────────────────
//
//   Timer? _heartbeatTimer;
//
//   void _startHeartbeat() {
//     _heartbeatTimer?.cancel();
//     _heartbeatTimer = Timer.periodic(const Duration(seconds: 15), (_) {
//       if (socket?.connected == true) socket!.emit("ping");
//     });
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // CORE LISTENERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void _registerCoreListeners() {
//     if (socket == null || _coreListenersRegistered) return;
//     debugPrint("🧠 UserSocket: registering core listeners");
//
//     socket!.off("ride:confirmed");
//     socket!.on("ride:confirmed", (data) {
//       debugPrint("🎉 ride:confirmed: $data");
//       if (data == null) return;
//       final parsed = Map<String, dynamic>.from(data);
//       final rideId = parsed['rideId']?.toString() ?? "";
//       final otp    = parsed['otp']?.toString() ?? "";
//       _activeRideId = rideId;
//       if (parsed['autoTrack'] == true && rideId.isNotEmpty) {
//         socket?.emit("ride:confirmed:ack", {"rideId": rideId});
//       }
//       if (_onRideConfirmed != null) {
//         _onRideConfirmed!(rideId, otp);
//         _onRideConfirmed = null;
//       } else {
//         debugPrint("⚠ ride:confirmed — no callback registered");
//       }
//     });
//
//     _registerParcelListeners();
//
//     _coreListenersRegistered = true;
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // PARCEL — INTERNAL LISTENERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void _registerParcelListeners() {
//     if (socket == null) return;
//     debugPrint("📦 UserSocket: registering parcel listeners");
//
//     // ── Driver offer ───────────────────────────────────────────────────────────
//     socket!.off("parcel:driver:offer");
//     socket!.on("parcel:driver:offer", (data) {
//       debugPrint("📦 parcel:driver:offer => $data");
//       if (data == null) return;
//       _onParcelDriverOffer?.call(Map<String, dynamic>.from(data));
//     });
//
//     // ── Driver selected ────────────────────────────────────────────────────────
//     socket!.off("parcel:driver:selected");
//     socket!.on("parcel:driver:selected", (data) {
//       debugPrint("📦 parcel:driver:selected => $data");
//       if (data == null) return;
//       _onParcelDriverSelected?.call(Map<String, dynamic>.from(data));
//     });
//
//     // ── Request cancelled ──────────────────────────────────────────────────────
//     socket!.off("parcel:request:cancelled");
//     socket!.on("parcel:request:cancelled", (data) {
//       debugPrint("📦 parcel:request:cancelled => $data");
//       if (data == null) return;
//       _onParcelRequestCancelled?.call(Map<String, dynamic>.from(data));
//     });
//
//     // ── Offers update ──────────────────────────────────────────────────────────
//     socket!.off("parcel:offers:update");
//     socket!.on("parcel:offers:update", (data) {
//       debugPrint("📦 parcel:offers:update => $data");
//       if (data == null) return;
//       _onParcelOffersUpdate?.call(Map<String, dynamic>.from(data));
//     });
//
//     // ── Offer accepted ─────────────────────────────────────────────────────────
//     socket!.off("parcel:offer:accepted");
//     socket!.on("parcel:offer:accepted", (data) {
//       debugPrint("📦 parcel:offer:accepted => $data");
//       if (data == null) return;
//       _onParcelOfferAccepted?.call(Map<String, dynamic>.from(data));
//     });
//
//     // ── LOCATION UPDATE ────────────────────────────────────────────────────────
//     // Listens on TWO event names because servers differ:
//     //   • "parcel:location:update"   — the standard name (matches driver emit)
//     //   • "parcel:location:updated"  — some server builds use this variant
//     // Both funnel into the same _onParcelLocationUpdated callback.
//     // The RAW spy in connect() will show you which name your server actually fires.
//
//     // socket!.off("parcel:location:update");
//     // socket!.on("parcel:location:update", (data) {
//     //   debugPrint(
//     //     "📦📍 parcel:location:update"
//     //         "  lat=${data?['lat']}  lng=${data?['lng']}"
//     //         "  requestId=${data?['requestId']}  parcelId=${data?['parcelId']}"
//     //         "  callbackSet=${_onParcelLocationUpdated != null}",
//     //   );
//     //   if (data == null) return;
//     //   _onParcelLocationUpdated?.call(Map<String, dynamic>.from(data));
//     // });
//     //
//     // // Alternate event name — covers servers that broadcast with "updated"
//     // socket!.off("parcel:location:update");
//     // socket!.on("parcel:location:update", (data) {
//     //   debugPrint(
//     //     "📦📍 parcel:location:updated (alt)"
//     //         "  lat=${data?['lat']}  lng=${data?['lng']}"
//     //         "  callbackSet=${_onParcelLocationUpdated != null}",
//     //   );
//     //   if (data == null) return;
//     //   _onParcelLocationUpdated?.call(Map<String, dynamic>.from(data));
//     // });
//
//     // ── Picked up ──────────────────────────────────────────────────────────────
//     socket!.off("parcel:picked_up");
//     socket!.on("parcel:picked_up", (data) {
//       debugPrint("📦 parcel:picked_up => $data");
//       if (data == null) return;
//       _onParcelPickedUp?.call(Map<String, dynamic>.from(data));
//     });
//
//     // ── In transit ─────────────────────────────────────────────────────────────
//     socket!.off("parcel:in_transit");
//     socket!.on("parcel:in_transit", (data) {
//       debugPrint("📦 parcel:in_transit => $data");
//       if (data == null) return;
//       _onParcelInTransit?.call(Map<String, dynamic>.from(data));
//     });
//
//     // ── Delivered ──────────────────────────────────────────────────────────────
//     socket!.off("parcel:delivered");
//     socket!.on("parcel:delivered", (data) {
//       debugPrint("📦 parcel:delivered => $data");
//       if (data == null) return;
//       _onParcelDelivered?.call(Map<String, dynamic>.from(data));
//     });
//
//     // ── Error ──────────────────────────────────────────────────────────────────
//     socket!.off("parcel:error");
//     socket!.on("parcel:error", (data) {
//       debugPrint("❌ parcel:error => $data");
//       if (data == null) return;
//       _onParcelError?.call(Map<String, dynamic>.from(data));
//     });
//
//     // ── Parcel confirmed ───────────────────────────────────────────────────────
//     socket!.off("parcel:confirmed");
//     socket!.on("parcel:confirmed", (data) {
//       debugPrint("📦 parcel:confirmed => $data");
//       if (data == null) return;
//       _onParcelConfirmed?.call(Map<String, dynamic>.from(data));
//     });
//
//     // ── Driver arrived at pickup ───────────────────────────────────────────────
//     socket!.off("parcel:driver:arrived");
//     socket!.on("parcel:driver:arrived", (data) {
//       debugPrint("📦 parcel:driver:arrived => $data");
//       if (data == null) return;
//       _onParcelDriverArrived?.call(Map<String, dynamic>.from(data));
//     });
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // PARCEL — PUBLIC CALLBACK REGISTRATION
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void registerParcelCallbacks({
//     required String requestId,
//     void Function(Map<String, dynamic>)? onDriverOffer,
//     void Function(Map<String, dynamic>)? onDriverSelected,
//     void Function(Map<String, dynamic>)? onRequestCancelled,
//     void Function(Map<String, dynamic>)? onOffersUpdate,
//     void Function(Map<String, dynamic>)? onOfferAccepted,
//     void Function(Map<String, dynamic>)? onLocationUpdated,
//     void Function(Map<String, dynamic>)? onPickedUp,
//     void Function(Map<String, dynamic>)? onInTransit,
//     void Function(Map<String, dynamic>)? onDelivered,
//     void Function(Map<String, dynamic>)? onError,
//     void Function(Map<String, dynamic>)? onParcelConfirmed,
//     void Function(Map<String, dynamic>)? onDriverArrived,
//   }) {
//     _activeParcelRequestId    = requestId;
//     _onParcelDriverOffer      = onDriverOffer;
//     _onParcelDriverSelected   = onDriverSelected;
//     _onParcelRequestCancelled = onRequestCancelled;
//     _onParcelOffersUpdate     = onOffersUpdate;
//     _onParcelOfferAccepted    = onOfferAccepted;
//     _onParcelLocationUpdated  = onLocationUpdated;
//     _onParcelPickedUp         = onPickedUp;
//     _onParcelInTransit        = onInTransit;
//     _onParcelDelivered        = onDelivered;
//     _onParcelError            = onError;
//     _onParcelConfirmed        = onParcelConfirmed;
//     _onParcelDriverArrived    = onDriverArrived;
//     debugPrint(
//       "✅ UserSocket: parcel callbacks registered"
//           "  requestId=$requestId"
//           "  locationCb=${onLocationUpdated != null}",
//     );
//   }
//
//   void clearParcelCallbacks() => _clearActiveParcel();
//
//   void _clearActiveParcel() {
//     _activeParcelRequestId    = null;
//     _onParcelDriverOffer      = null;
//     _onParcelDriverSelected   = null;
//     _onParcelRequestCancelled = null;
//     _onParcelOffersUpdate     = null;
//     _onParcelOfferAccepted    = null;
//     _onParcelLocationUpdated  = null;
//     _onParcelPickedUp         = null;
//     _onParcelInTransit        = null;
//     _onParcelDelivered        = null;
//     _onParcelError            = null;
//     _onParcelConfirmed        = null;
//     _onParcelDriverArrived    = null;
//     debugPrint("🧹 UserSocket: parcel callbacks cleared");
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // PARCEL — PUBLIC EMIT HELPERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<void> parcelEmitOfferCreate(String requestId, double baseFare) =>
//       _parcelEmit('parcel:offer:create', {
//         'requestId': requestId,
//         'basePrice': baseFare,
//       });
//
//   Future<void> parcelEmitSelectDriver({
//     required String requestId,
//     required String driverId,
//   }) =>
//       _parcelEmit('parcel:select:driver', {
//         'requestId': requestId,
//         'driverId':  driverId,
//       });
//
//   Future<void> parcelEmitCancelRequest({
//     required String requestId,
//     required String reason,
//   }) =>
//       _parcelEmit('parcel:cancel_by_customer', {
//         'requestId': requestId,
//         'reason':    reason,
//       });
//
//   Future<void> parcelEmitConfirmBeforeCancelRequest({
//     required String requestId,
//     required String reason,
//   }) =>
//       _parcelEmit('parcel:cancel_request', {
//         'requestId': requestId,
//         'reason':    reason,
//       });
//
//   Future<void> parcelEmitCounterOffer({
//     required String requestId,
//     required double price,
//   }) =>
//       _parcelEmit('parcel:offer:counter', {
//         'requestId': requestId,
//         'price':     price,
//       });
//
//   Future<void> parcelEmitAcceptOffer(String requestId) =>
//       _parcelEmit('parcel:offer:accept', {'requestId': requestId});
//
//   Future<void> parcelEmitLocationUpdate({
//     required String requestId,
//     required String parcelId,
//     required double lat,
//     required double lng,
//   }) {
//     // Send BOTH ids — server routes on whichever is populated
//     final payload = <String, dynamic>{
//       'lat': lat,
//       'lng': lng,
//     };
//     if (requestId.isNotEmpty) payload['requestId'] = requestId;
//     if (parcelId.isNotEmpty)  payload['parcelId']  = parcelId;
//     return _parcelEmit('parcel:location:update', payload);
//   }
//
//   Future<void> parcelEmitPickup(String parcelId) =>
//       _parcelEmit('parcel:pickup', {'parcelId': parcelId});
//
//   Future<void> parcelEmitInTransit(String parcelId) =>
//       _parcelEmit('parcel:in_transit', {'parcelId': parcelId});
//
//   Future<void> parcelEmitDelivered(String parcelId) =>
//       _parcelEmit('parcel:delivered', {'parcelId': parcelId});
//
//   Future<void> _parcelEmit(
//       String event,
//       Map<String, dynamic> data, {
//         int maxWaitMs = 8000,
//       }) async {
//     if (isConnected) {
//       debugPrint('[UserSocket:Parcel] 📡 $event → $data');
//       socket!.emit(event, data);
//       return;
//     }
//     debugPrint('[UserSocket:Parcel] ⏳ waiting for socket — "$event"');
//     final steps = maxWaitMs ~/ 100;
//     for (int i = 0; i < steps; i++) {
//       await Future.delayed(const Duration(milliseconds: 100));
//       if (isConnected) {
//         debugPrint('[UserSocket:Parcel] 📡 $event → $data');
//         socket!.emit(event, data);
//         return;
//       }
//     }
//     debugPrint(
//         '[UserSocket:Parcel] ❌ socket not ready after ${maxWaitMs}ms — "$event" dropped');
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RIDE — PRE-REGISTER CALLBACKS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void preRegisterCallbacks({
//     required String rideId,
//     required String driverId,
//     required void Function(Map<String, dynamic>) onLocationUpdate,
//     required void Function(String) onStatusChange,
//   }) {
//     _activeRideId     = rideId;
//     _activeDriverId   = driverId;
//     _onLocationUpdate = onLocationUpdate;
//     _onStatusChange   = onStatusChange;
//     debugPrint(
//         "✅ UserSocket: ride callbacks pre-registered for rideId=$rideId");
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
//     if (_activeRideId != null)
//       lastKnownState["rideId"] = _activeRideId;
//     if (_activeDriverId != null)
//       lastKnownState["driverId"] = _activeDriverId;
//     if (_activeParcelRequestId != null)
//       lastKnownState["parcelRequestId"] = _activeParcelRequestId;
//
//     debugPrint(
//         "🔄 UserSocket: reconnect:recover state=$lastKnownState");
//
//     socket!.emitWithAck(
//       "reconnect:recover",
//       {"lastKnownState": lastKnownState},
//       ack: (data) async {
//         debugPrint("🔄 UserSocket: recovery response: $data");
//         if (data == null || data["success"] != true) return;
//
//         final Map<String, dynamic>? confirmedRide =
//         data["confirmedRide"] != null
//             ? Map<String, dynamic>.from(data["confirmedRide"])
//             : null;
//
//         final String? rideStatus = confirmedRide?["status"]?.toString() ??
//             data["rideStatus"]?.toString();
//         final String? rideId = confirmedRide?["rideId"]?.toString() ??
//             data["rideId"]?.toString();
//         final String? driverId = confirmedRide?["driverId"]?.toString() ??
//             data["driverId"]?.toString();
//
//         if (rideId != null) _activeRideId = rideId;
//         if (driverId != null) _activeDriverId = driverId;
//
//         switch (rideStatus) {
//           case "driver_assigned":
//             _restoreDriverAssigned({...?confirmedRide, ...data});
//             break;
//           case "driver_arrived":
//             _restoreInProgress({...?confirmedRide, ...data});
//             _onStatusChange?.call("arrived");
//             break;
//           case "in_progress":
//           case "started":
//             _restoreInProgress({...?confirmedRide, ...data});
//             break;
//           case "searching_driver":
//             debugPrint("🔍 UserSocket: still searching — no restore needed");
//             break;
//           case "completed":
//           case "cancelled":
//             _clearActiveRide();
//             break;
//           default:
//             debugPrint("⚠️ UserSocket: unknown rideStatus: $rideStatus");
//         }
//       },
//     );
//   }
//
//   Future<String?> _getProfileImageUrl(String fileId) async {
//     try {
//       if (fileId.isEmpty) return null;
//       final res =
//       await AppConfig.get(ApiServices.auth, "/api/v1/files/$fileId");
//       return res.data["data"]?["url"];
//     } catch (e) {
//       debugPrint("❌ Image fetch failed: $e");
//       return null;
//     }
//   }
//
//   Future<Map<String, String>> fetchDriverProfile(String driverId) async {
//     if (driverId.isEmpty) return {"name": "", "img": ""};
//     try {
//       final response = await AppConfig.get(
//           ApiServices.auth, "/api/v1/users/profile/$driverId");
//       final profileData = response.data["data"];
//       final profileId = profileData?["profile_image_file_id"] ?? "";
//       final profileUrl = await _getProfileImageUrl(profileId);
//       return {
//         "name": profileData?["name"]?.toString() ?? "",
//         "img":  profileUrl ?? "",
//       };
//     } catch (e) {
//       debugPrint("❌ Failed to fetch driver profile: $e");
//       return {"name": "", "img": ""};
//     }
//   }
//
//   void _restoreDriverAssigned(Map<String, dynamic> data) async {
//     final String? rideId = data["rideId"];
//     final String? otp = data["rideOtp"] ?? "";
//     final String? driverId = data["driverId"];
//     if (rideId == null) return;
//     final results = await Future.wait([
//       fetchRideDetails(rideId),
//       fetchDriverProfile(driverId ?? ""),
//     ]);
//     final rideDetails = results[0] as Map<String, dynamic>?;
//     final driverProfile = results[1] as Map<String, String>;
//     if (rideDetails == null) return;
//     socket?.emit("ride:confirmed:ack", {"rideId": rideId});
//     _attachBridgeListeners(rideId: rideId, driverId: driverId ?? "");
//     onRecoveryNavigate?.call(
//         _buildRecoveryPayload(
//             rideDetails, rideId, driverId ?? "", otp!, driverProfile));
//   }
//
//   void _restoreInProgress(Map<String, dynamic> data) async {
//     final String? rideId = data["rideId"];
//     final String? driverId = data["driverId"];
//     if (rideId == null) return;
//     final results = await Future.wait([
//       fetchRideDetails(rideId),
//       fetchDriverProfile(driverId ?? ""),
//     ]);
//     final rideDetails = results[0] as Map<String, dynamic>?;
//     final driverProfile = results[1] as Map<String, String>;
//     if (rideDetails == null) return;
//     socket?.emit("ride:confirmed:ack", {"rideId": rideId});
//     socket?.emit("track:driver", {"driverId": driverId, "rideId": rideId});
//     if (_onLocationUpdate != null &&
//         _onStatusChange != null &&
//         driverId != null) {
//       _reAttachTrackingListeners(
//         rideId:           rideId,
//         driverId:         driverId,
//         onLocationUpdate: _onLocationUpdate!,
//         onStatusChange:   _onStatusChange!,
//       );
//       return;
//     }
//     _attachBridgeListeners(rideId: rideId, driverId: driverId ?? "");
//     onRecoveryNavigate?.call(
//         _buildRecoveryPayload(
//             rideDetails, rideId, driverId ?? "", "", driverProfile));
//   }
//
//   void _attachBridgeListeners(
//       {required String rideId, required String driverId}) {
//     debugPrint(
//         "🌉 UserSocket: attaching bridge listeners for rideId=$rideId");
//
//     socket?.off("ride:completed");
//     socket?.on("ride:completed", (data) {
//       final parsed = data != null ? Map<String, dynamic>.from(data) : {};
//       final eventRideId = parsed["rideId"]?.toString();
//       if (eventRideId == null || eventRideId == rideId)
//         _onStatusChange?.call("completed");
//     });
//
//     socket?.off("ride:started");
//     socket?.on("ride:started", (data) {
//       final parsed = data != null ? Map<String, dynamic>.from(data) : {};
//       final eventRideId = parsed["rideId"]?.toString();
//       if (eventRideId == null || eventRideId == rideId)
//         _onStatusChange?.call("started");
//     });
//
//     socket?.off("ride:arrived");
//     socket?.on("ride:arrived", (_) => _onStatusChange?.call("arrived"));
//
//     socket?.off("driver:location");
//     socket?.on("driver:location", (data) {
//       if (data == null) return;
//       final parsed = Map<String, dynamic>.from(data);
//       if (parsed["rideId"]?.toString() != rideId) return;
//       _onLocationUpdate?.call(parsed);
//     });
//   }
//
//   Map<String, dynamic> _buildRecoveryPayload(
//       Map<String, dynamic> rideData,
//       String rideId,
//       String driverId,
//       String otp,
//       Map<String, String> driverProfile,
//       ) {
//     final pickupCoords = rideData["pickup"]["location"]["coordinates"];
//     final destCoords = rideData["destination"]["location"]["coordinates"];
//     return {
//       "rideId":            rideId,
//       "driverId":          driverId,
//       "otp":               otp,
//       "initialRideStatus": rideData["status"],
//       "pickupLat":         pickupCoords[1],
//       "pickupLng":         pickupCoords[0],
//       "destLat":           destCoords[1],
//       "destLng":           destCoords[0],
//       "pickupAddress":     rideData["pickup"]["address"],
//       "destAddress":       rideData["destination"]["address"],
//       "offeredFare":       (rideData["fare"] as num).toDouble(),
//       "driverName":        driverProfile["name"] ?? "",
//       "driverImg":         driverProfile["img"] ?? "",
//     };
//   }
//
//   void _reAttachTrackingListeners({
//     required String rideId,
//     required String driverId,
//     required void Function(Map<String, dynamic>) onLocationUpdate,
//     required void Function(String) onStatusChange,
//   }) {
//     debugPrint(
//         "🔁 UserSocket: re-attaching tracking listeners for rideId=$rideId");
//
//     socket?.off("driver:location");
//     socket?.on("driver:location", (data) {
//       if (data == null) return;
//       final parsed = Map<String, dynamic>.from(data);
//       if (parsed["rideId"]?.toString() != rideId) return;
//       onLocationUpdate(parsed);
//     });
//
//     socket?.off("ride:arrived");
//     socket?.on("ride:arrived", (_) => onStatusChange("arrived"));
//
//     socket?.off("ride:started");
//     socket?.on("ride:started", (data) {
//       final parsed = data != null ? Map<String, dynamic>.from(data) : {};
//       final eventRideId = parsed["rideId"]?.toString();
//       if (eventRideId == null || eventRideId == rideId)
//         onStatusChange("started");
//     });
//
//     socket?.off("ride:completed");
//     socket?.on("ride:completed", (data) {
//       final parsed = data != null ? Map<String, dynamic>.from(data) : {};
//       final eventRideId = parsed["rideId"]?.toString();
//       if (eventRideId == null || eventRideId == rideId)
//         onStatusChange("completed");
//     });
//
//     socket?.off("ride:status");
//     socket?.on("ride:status", (data) {
//       if (data == null) return;
//       final status =
//           Map<String, dynamic>.from(data)["status"]?.toString() ?? "";
//       if (status.isNotEmpty) onStatusChange(status);
//     });
//   }
//
//   void _clearActiveRide() {
//     _activeRideId     = null;
//     _activeDriverId   = null;
//     _onLocationUpdate = null;
//     _onStatusChange   = null;
//   }
//
//   Future<Map<String, dynamic>?> fetchRideDetails(String rideId) async {
//     try {
//       final response =
//       await AppConfig.get(ApiServices.auth, "/api/v1/ride/rides/$rideId");
//       if (response.data["status"] == "success") return response.data["data"];
//     } catch (e) {
//       debugPrint("❌ Failed to fetch ride details: $e");
//     }
//     return null;
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RIDE — NEARBY DRIVERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void findNearByDrivers(
//       LatLng latLng,
//       String vehicleType,
//       String radius,
//       Function(int count) onDriversUpdate,
//       ) {
//     if (socket?.connected != true) return;
//     socket!.emitWithAck(
//       "drivers:nearby",
//       {
//         "latitude":    latLng.latitude,
//         "longitude":   latLng.longitude,
//         "radius":      radius,
//         "vehicleType": vehicleType,
//       },
//       ack: (data) {
//         if (data != null && data["drivers"] != null) {
//           onDriversUpdate((data["drivers"] as List).length);
//         }
//       },
//     );
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RIDE — OFFER CREATE
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<void> rideOfferCreate(String requestId, int offeredFare) async {
//     if (requestId.isEmpty) return;
//     if (socket == null || socket!.connected != true) {
//       final uid = AppConfig.pref.getString("user_id");
//       await connect(uid!);
//     }
//     socket!.emitWithAck(
//       "ride:offer:create",
//       {"requestId": requestId, "offeredFare": offeredFare},
//       ack: (data) => debugPrint("✅ ride:offer:create ACK: $data"),
//     );
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RIDE — LISTEN / STOP OFFERS
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void startListeningOffers({
//     required String requestId,
//     required void Function(Map<String, dynamic>) onRequest,
//   }) {
//     if (socket == null) return;
//     socket!.off("ride:offers:update");
//     socket!.on("ride:offers:update", (data) {
//       if (data == null) return;
//       onRequest(Map<String, dynamic>.from(data));
//     });
//   }
//
//   void stopListeningOffers() {
//     socket?.off("ride:offers:update");
//     socket?.off("ride:offer");
//     socket?.off("ride:nearby:drivers");
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RIDE — SELECT DRIVER
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   Future<void> selectDriver({
//     required String requestId,
//     required String driverId,
//     required void Function(String rideId, String otp) onConfirmed,
//   }) async {
//     _activeDriverId  = driverId;
//     _onRideConfirmed = onConfirmed;
//     if (socket?.connected != true) {
//       try {
//         await connect(_currentUserId ?? "customer");
//       } catch (e) {
//         debugPrint("❌ Reconnect failed in selectDriver: $e");
//         _onRideConfirmed = null;
//         return;
//       }
//     }
//     socket!.emit("ride:select:driver", {
//       "requestId": requestId,
//       "driverId":  driverId,
//     });
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RIDE — CANCEL
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void cancelRide(String requestId) {
//     if (requestId.isEmpty) return;
//     socket?.emit("ride:cancel_by_customer", {
//       "requestId": requestId,
//       "reason":    "Changed plan",
//     });
//     _clearActiveRide();
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // RIDE — TRACKING
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void startTracking({
//     required String rideId,
//     required String driverId,
//     required void Function(Map<String, dynamic>) onLocationUpdate,
//     required void Function(String status) onStatusChange,
//   }) async {
//     if (rideId.isEmpty || driverId.isEmpty) return;
//     _activeRideId     = rideId;
//     _activeDriverId   = driverId;
//     _onLocationUpdate = onLocationUpdate;
//     _onStatusChange   = onStatusChange;
//     if (socket == null || socket!.connected != true) {
//       await connect(_currentUserId ?? "customer");
//     }
//     socket?.emit("ride:confirmed:ack", {"rideId": rideId});
//     socket?.emit("track:driver",       {"driverId": driverId, "rideId": rideId});
//     _reAttachTrackingListeners(
//       rideId:           rideId,
//       driverId:         driverId,
//       onLocationUpdate: onLocationUpdate,
//       onStatusChange:   onStatusChange,
//     );
//   }
//
//   void stopTracking(String rideId) {
//     final driverId = _trackedDriverId;
//     if (driverId != null && driverId.isNotEmpty) {
//       socket?.emit("track:stop", {"driverId": driverId});
//       _trackedDriverId = null;
//     }
//     socket?.off("driver:location");
//     socket?.off("ride:status");
//     socket?.off("ride:arrived");
//     socket?.off("ride:started");
//     socket?.off("ride:completed");
//     _onLocationUpdate = null;
//     _onStatusChange   = null;
//   }
//
//   // ═══════════════════════════════════════════════════════════════════════════
//   // PARCEL — CANCEL
//   // ═══════════════════════════════════════════════════════════════════════════
//
//   void cancelParcelRequest({
//     required String parcelId,
//     required String reason,
//   }) {
//     if (parcelId.isEmpty) return;
//     debugPrint("📦 UserSocket: EMIT => parcel:cancel_by_customer");
//     socket?.emit("parcel:cancel_by_customer", {
//       "parcelId": parcelId,
//       "reason":   reason,
//     });
//     _clearActiveParcel();
//   }
//
//   void _stopLocationUpdates() {
//     _locationTimer?.cancel();
//     _locationTimer = null;
//   }
// }



class UserSocketService {
  static final UserSocketService _instance = UserSocketService._internal();
  factory UserSocketService() => _instance;
  UserSocketService._internal();

  IO.Socket? socket;
  Timer? _locationTimer;
  Completer<void>? _connectionCompleter;

  String? _trackedDriverId;
  bool _coreListenersRegistered = false;

  String? _currentUserId;

  // ── Ride state ─────────────────────────────────────────────────────────────
  String? _activeRideId;
  String? _activeDriverId;
  void Function(String rideId, String otp)? _onRideConfirmed;
  void Function(Map<String, dynamic>)? _onLocationUpdate;
  void Function(String status)? _onStatusChange;

  // ── Parcel state ───────────────────────────────────────────────────────────
  String? _activeParcelRequestId;
  String? _activeParcelId;
  void Function(Map<String, dynamic>)? _onParcelDriverOffer;
  void Function(Map<String, dynamic>)? _onParcelDriverSelected;
  void Function(Map<String, dynamic>)? _onParcelRequestCancelled;
  void Function(Map<String, dynamic>)? _onParcelOffersUpdate;
  void Function(Map<String, dynamic>)? _onParcelOfferAccepted;
  void Function(Map<String, dynamic>)? _onParcelLocationUpdated;
  void Function(Map<String, dynamic>)? _onParcelPickedUp;
  void Function(Map<String, dynamic>)? _onParcelInTransit;
  void Function(Map<String, dynamic>)? _onParcelDelivered;
  void Function(Map<String, dynamic>)? _onParcelError;
  void Function(Map<String, dynamic>)? _onParcelConfirmed;
  void Function(Map<String, dynamic>)? _onParcelDriverArrived;
  // FIX: added missing callback for offer declined
  void Function(Map<String, dynamic>)? _onParcelOfferDeclined;

  void Function(Map<String, dynamic> rideData)? onRecoveryNavigate;

  bool get isConnected => socket?.connected ?? false;

  // ═══════════════════════════════════════════════════════════════════════════
  // CONNECT
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> connect(String userId, {bool forceReconnect = false}) async {
    _currentUserId = userId;

    if (forceReconnect && socket != null) {
      debugPrint('🔄 UserSocket: force-reconnect — destroying old socket');
      socket!.io.options!['reconnection'] = false;
      socket!.clearListeners();
      socket!.disconnect();
      socket!.dispose();
      socket = null;
      _coreListenersRegistered = false;
      await Future.delayed(const Duration(milliseconds: 300));
    }

    if (socket != null) {
      debugPrint('⚠ UserSocket: socket already exists — skipping');
      return;
    }

    debugPrint('🔌 UserSocket: connecting userId=$userId userType=customer');
    _connectionCompleter = Completer<void>();

    socket = IO.io(
      ApiServices.userSocketServiceBaseUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'userId': userId, 'userType': 'customer'})
          .enableForceNew()
          .enableReconnection()
          .setReconnectionAttempts(999999)
          .setReconnectionDelay(2000)
          .setReconnectionDelayMax(5000)
          .setTimeout(30000)
          .disableAutoConnect()
          .build(),
    );

    socket!.onConnect((_) {
      debugPrint('🟢 UserSocket: CONNECTED');
      _coreListenersRegistered = false;
      _registerCoreListeners();
      _attemptReconnectRecovery();
      _startHeartbeat();
      if (!(_connectionCompleter?.isCompleted ?? true)) {
        _connectionCompleter?.complete();
      }
    });

    socket!.onReconnect((_) {
      debugPrint('🔄 UserSocket: RECONNECTED');
      _coreListenersRegistered = false;
      _registerCoreListeners();
      _attemptReconnectRecovery();
    });

    socket!.onDisconnect((_) => debugPrint('🔴 UserSocket: DISCONNECTED'));
    socket!.onError((e) => debugPrint('❌ UserSocket: error: $e'));

    // Raw event spy — helps diagnose which event name your server fires
    socket!.onAny((event, data) {
      final e = event.toString().toLowerCase();
      if (e.contains('parcel') || e.contains('location')) {
        debugPrint('🔍 [RAW SOCKET] event=$event  data=$data');
      }
    });

    socket!.connect();
    await _connectionCompleter!.future;
  }

  void disconnect() {
    socket?.io.options!['reconnection'] = false;
    socket?.clearListeners();
    socket?.disconnect();
    socket?.dispose();
    socket = null;
    _coreListenersRegistered = false;
    _stopLocationUpdates();
    _clearActiveRide();
    _clearActiveParcel();
    _healthTimer?.cancel();
    _heartbeatTimer?.cancel();
    debugPrint('🔴 UserSocket: fully disconnected and disposed');
  }

  // ── Health check ───────────────────────────────────────────────────────────

  Timer? _healthTimer;

  void _startHealthCheck() {
    _healthTimer?.cancel();
    _healthTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (socket?.connected != true && _currentUserId != null) {
        debugPrint('⚠ UserSocket: lost → reconnecting');
        connect(_currentUserId!);
      }
    });
  }

  // ── Heartbeat ──────────────────────────────────────────────────────────────

  Timer? _heartbeatTimer;

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (socket?.connected == true) socket!.emit('ping');
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CORE LISTENERS
  // ═══════════════════════════════════════════════════════════════════════════

  void _registerCoreListeners() {
    if (socket == null || _coreListenersRegistered) return;
    debugPrint('🧠 UserSocket: registering core listeners');

    socket!.off('ride:confirmed');
    socket!.on('ride:confirmed', (data) {
      debugPrint('🎉 ride:confirmed: $data');
      if (data == null) return;
      final parsed = Map<String, dynamic>.from(data);
      final rideId = parsed['rideId']?.toString() ?? '';
      final otp    = parsed['otp']?.toString() ?? '';
      _activeRideId = rideId;
      if (parsed['autoTrack'] == true && rideId.isNotEmpty) {
        socket?.emit('ride:confirmed:ack', {'rideId': rideId});
      }
      if (_onRideConfirmed != null) {
        _onRideConfirmed!(rideId, otp);
        _onRideConfirmed = null;
      } else {
        debugPrint('⚠ ride:confirmed — no callback registered');
      }
    });

    _registerParcelListeners();

    _coreListenersRegistered = true;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PARCEL — INTERNAL LISTENERS
  // ═══════════════════════════════════════════════════════════════════════════

  void _registerParcelListeners() {
    if (socket == null) return;
    debugPrint('📦 UserSocket: registering parcel listeners');

    // ── Driver offer ───────────────────────────────────────────────────────
    socket!.off('parcel:driver:offer');
    socket!.on('parcel:driver:offer', (data) {
      debugPrint('📦 parcel:driver:offer => $data');
      if (data == null) return;
      _onParcelDriverOffer?.call(Map<String, dynamic>.from(data));
    });

    // ── Driver selected ────────────────────────────────────────────────────
    socket!.off('parcel:driver:selected');
    socket!.on('parcel:driver:selected', (data) {
      debugPrint('📦 parcel:driver:selected => $data');
      if (data == null) return;
      _onParcelDriverSelected?.call(Map<String, dynamic>.from(data));
    });

    // ── Request cancelled (before driver assigned) ─────────────────────────
    socket!.off('parcel:request:cancelled');
    socket!.on('parcel:request:cancelled', (data) {
      debugPrint('📦 parcel:request:cancelled => $data');
      if (data == null) return;
      _onParcelRequestCancelled?.call(Map<String, dynamic>.from(data));
    });

    // ── Offers update ──────────────────────────────────────────────────────
    socket!.off('parcel:offers:update');
    socket!.on('parcel:offers:update', (data) {
      debugPrint('📦 parcel:offers:update => $data');
      if (data == null) return;
      _onParcelOffersUpdate?.call(Map<String, dynamic>.from(data));
    });

    // ── Offer accepted ─────────────────────────────────────────────────────
    socket!.off('parcel:offer:accepted');
    socket!.on('parcel:offer:accepted', (data) {
      debugPrint('📦 parcel:offer:accepted => $data');
      if (data == null) return;
      _onParcelOfferAccepted?.call(Map<String, dynamic>.from(data));
    });

    // FIX: added — driver declined the customer's counter offer ───────────
    socket!.off('parcel:offer:declined');
    socket!.on('parcel:offer:declined', (data) {
      debugPrint('📦 parcel:offer:declined => $data');
      if (data == null) return;
      _onParcelOfferDeclined?.call(Map<String, dynamic>.from(data));
    });

    // ── Location update ────────────────────────────────────────────────────
    // FIX: was fully commented out — parcel live tracking was broken.
    // Listening on both event names since server builds differ.
    socket!.off('parcel:location:update');
    socket!.on('parcel:location:update', (data) {
      debugPrint(
        '📦📍 parcel:location:update'
            '  lat=${data?["lat"]}  lng=${data?["lng"]}'
            '  requestId=${data?["requestId"]}  parcelId=${data?["parcelId"]}'
            '  callbackSet=${_onParcelLocationUpdated != null}',
      );
      if (data == null) return;
      _onParcelLocationUpdated?.call(Map<String, dynamic>.from(data));
    });

    // Alternate event name — some server builds broadcast with "updated"
    socket!.off('parcel:location:updated');
    socket!.on('parcel:location:updated', (data) {
      debugPrint(
        '📦📍 parcel:location:updated (alt)'
            '  lat=${data?["lat"]}  lng=${data?["lng"]}'
            '  callbackSet=${_onParcelLocationUpdated != null}',
      );
      if (data == null) return;
      _onParcelLocationUpdated?.call(Map<String, dynamic>.from(data));
    });

    // ── Picked up ──────────────────────────────────────────────────────────
    socket!.off('parcel:picked_up');
    socket!.on('parcel:picked_up', (data) {
      debugPrint('📦 parcel:picked_up => $data');
      if (data == null) return;
      _onParcelPickedUp?.call(Map<String, dynamic>.from(data));
    });

    // ── In transit ─────────────────────────────────────────────────────────
    socket!.off('parcel:in_transit');
    socket!.on('parcel:in_transit', (data) {
      debugPrint('📦 parcel:in_transit => $data');
      if (data == null) return;
      _onParcelInTransit?.call(Map<String, dynamic>.from(data));
    });

    // ── Delivered ──────────────────────────────────────────────────────────
    socket!.off('parcel:delivered');
    socket!.on('parcel:delivered', (data) {
      debugPrint('📦 parcel:delivered => $data');
      if (data == null) return;
      _onParcelDelivered?.call(Map<String, dynamic>.from(data));
    });

    // ── Error ──────────────────────────────────────────────────────────────
    socket!.off('parcel:error');
    socket!.on('parcel:error', (data) {
      debugPrint('❌ parcel:error => $data');
      if (data == null) return;
      _onParcelError?.call(Map<String, dynamic>.from(data));
    });

    // ── Parcel confirmed ───────────────────────────────────────────────────
    socket!.off('parcel:confirmed');
    socket!.on('parcel:confirmed', (data) {
      debugPrint('📦 parcel:confirmed => $data');
      if (data == null) return;
      final parsed = Map<String, dynamic>.from(data);
      _activeParcelId = parsed['parcelId']?.toString();
      _onParcelConfirmed?.call(parsed);
    });

    // ── Driver arrived at pickup ───────────────────────────────────────────
    socket!.off('parcel:driver:arrived');
    socket!.on('parcel:driver:arrived', (data) {
      debugPrint('📦 parcel:driver:arrived => $data');
      if (data == null) return;
      _onParcelDriverArrived?.call(Map<String, dynamic>.from(data));
    });

    // ── Driver cancelled after assignment ─────────────────────────────────
    socket!.off('parcel:cancelled_by_driver');
    socket!.on('parcel:cancelled_by_driver', (data) {
      debugPrint('📦 parcel:cancelled_by_driver => $data');
      if (data == null) return;
      _clearActiveParcel();
      _onParcelRequestCancelled?.call(Map<String, dynamic>.from(data));
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PARCEL — PUBLIC CALLBACK REGISTRATION
  // ═══════════════════════════════════════════════════════════════════════════

  void registerParcelCallbacks({
    required String requestId,
    void Function(Map<String, dynamic>)? onDriverOffer,
    void Function(Map<String, dynamic>)? onDriverSelected,
    void Function(Map<String, dynamic>)? onRequestCancelled,
    void Function(Map<String, dynamic>)? onOffersUpdate,
    void Function(Map<String, dynamic>)? onOfferAccepted,
    // FIX: added onOfferDeclined
    void Function(Map<String, dynamic>)? onOfferDeclined,
    void Function(Map<String, dynamic>)? onLocationUpdated,
    void Function(Map<String, dynamic>)? onPickedUp,
    void Function(Map<String, dynamic>)? onInTransit,
    void Function(Map<String, dynamic>)? onDelivered,
    void Function(Map<String, dynamic>)? onError,
    void Function(Map<String, dynamic>)? onParcelConfirmed,
    void Function(Map<String, dynamic>)? onDriverArrived,
  }) {
    _activeParcelRequestId    = requestId;
    _onParcelDriverOffer      = onDriverOffer;
    _onParcelDriverSelected   = onDriverSelected;
    _onParcelRequestCancelled = onRequestCancelled;
    _onParcelOffersUpdate     = onOffersUpdate;
    _onParcelOfferAccepted    = onOfferAccepted;
    _onParcelOfferDeclined    = onOfferDeclined;
    _onParcelLocationUpdated  = onLocationUpdated;
    _onParcelPickedUp         = onPickedUp;
    _onParcelInTransit        = onInTransit;
    _onParcelDelivered        = onDelivered;
    _onParcelError            = onError;
    _onParcelConfirmed        = onParcelConfirmed;
    _onParcelDriverArrived    = onDriverArrived;
    debugPrint(
      '✅ UserSocket: parcel callbacks registered'
          '  requestId=$requestId'
          '  locationCb=${onLocationUpdated != null}',
    );
  }

  void clearParcelCallbacks() => _clearActiveParcel();

  void _clearActiveParcel() {
    _activeParcelRequestId    = null;
    _activeParcelId           = null;
    _onParcelDriverOffer      = null;
    _onParcelDriverSelected   = null;
    _onParcelRequestCancelled = null;
    _onParcelOffersUpdate     = null;
    _onParcelOfferAccepted    = null;
    _onParcelOfferDeclined    = null;
    _onParcelLocationUpdated  = null;
    _onParcelPickedUp         = null;
    _onParcelInTransit        = null;
    _onParcelDelivered        = null;
    _onParcelError            = null;
    _onParcelConfirmed        = null;
    _onParcelDriverArrived    = null;
    debugPrint('🧹 UserSocket: parcel callbacks cleared');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PARCEL — PUBLIC EMIT HELPERS
  // ═══════════════════════════════════════════════════════════════════════════

  // ── Customer: Cancel request before driver assigned ───────────────────────
  // Button: "Cancel Request" on the searching-for-driver screen
  // FIX: was sending 'parcel:cancel_by_customer' — now correctly sends 'parcel:cancel_request'
  // 42["parcel:cancel_request", { "requestId": "pr_xxx" }]
  Future<void> parcelEmitCancelRequest({
    required String requestId,
    String reason = '',
  }) async {
    await _parcelEmit('parcel:cancel_request', {
      'requestId': requestId,
      if (reason.isNotEmpty) 'reason': reason,
    });
    _clearActiveParcel();
  }

  // ── Customer: Decline a specific driver's offer ───────────────────────────
  // Button: "Decline" per-driver row on the offer list screen
  // FIX: was missing entirely — added now
  // 42["parcel:offer:decline", { "requestId": "pr_xxx", "driverId": "driver_1" }]
  Future<void> parcelEmitDeclineDriver({
    required String requestId,
    required String driverId,
  }) =>
      _parcelEmit('parcel:offer:decline', {
        'requestId': requestId,
        'driverId':  driverId,
      });

  // ── Customer: Cancel after driver accepted ────────────────────────────────
  // Button: "Cancel Delivery" on the live tracking screen
  // Uses _activeParcelId which is stored when parcel:confirmed fires
  // 42["parcel:cancel_by_customer", { "parcelId": "parcel_xxx", "reason": "..." }]
  void cancelParcelRequest({
    required String parcelId,
    required String reason,
  }) {
    if (parcelId.isEmpty) return;
    debugPrint('📦 UserSocket: EMIT => parcel:cancel_by_customer');
    socket?.emit('parcel:cancel_by_customer', {
      'parcelId': parcelId,
      'reason':   reason,
    });
    _clearActiveParcel();
  }

  // Convenience getter so UI can access stored parcelId without extra state
  String? get activeParcelId => _activeParcelId;

  // ── Customer: Send initial offer / open negotiation ───────────────────────
  // Button: "Send Offer" or "Book Now" on the parcel booking screen
  // 42["parcel:offer:create", { "requestId": "pr_xxx", "basePrice": 120 }]
  Future<void> parcelEmitOfferCreate(String requestId, double baseFare) =>
      _parcelEmit('parcel:offer:create', {
        'requestId': requestId,
        'basePrice': baseFare,
      });

  // ── Customer: Select a specific driver ───────────────────────────────────
  // Button: "Select Driver" on the offer list screen
  // 42["parcel:select:driver", { "requestId": "pr_xxx", "driverId": "driver_1" }]
  Future<void> parcelEmitSelectDriver({
    required String requestId,
    required String driverId,
  }) =>
      _parcelEmit('parcel:select:driver', {
        'requestId': requestId,
        'driverId':  driverId,
      });

  // ── Customer: Counter the driver's offer ─────────────────────────────────
  // Button: "Make Counter Offer" on the negotiation screen
  // 42["parcel:offer:counter", { "requestId": "pr_xxx", "price": 100 }]
  Future<void> parcelEmitCounterOffer({
    required String requestId,
    required double price,
  }) =>
      _parcelEmit('parcel:offer:counter', {
        'requestId': requestId,
        'price':     price,
      });

  // ── Customer: Accept driver's offered price ───────────────────────────────
  // Button: "Accept Offer" on the negotiation screen
  // 42["parcel:offer:accept", { "requestId": "pr_xxx" }]
  Future<void> parcelEmitAcceptOffer(String requestId) =>
      _parcelEmit('parcel:offer:accept', {'requestId': requestId});

  // ── Customer: Cancel before driver assigned (alternative entry point) ─────
  // 42["parcel:cancel_request", { "requestId": "pr_xxx" }]
  Future<void> parcelEmitConfirmBeforeCancelRequest({
    required String requestId,
    required String reason,
  }) =>
      _parcelEmit('parcel:cancel_request', {
        'requestId': requestId,
        'reason':    reason,
      });

  // ── Location update (driver emits this, kept here for completeness) ───────
  Future<void> parcelEmitLocationUpdate({
    required String requestId,
    required String parcelId,
    required double lat,
    required double lng,
  }) {
    final payload = <String, dynamic>{
      'lat': lat,
      'lng': lng,
    };
    if (requestId.isNotEmpty) payload['requestId'] = requestId;
    if (parcelId.isNotEmpty)  payload['parcelId']  = parcelId;
    return _parcelEmit('parcel:location:update', payload);
  }

  Future<void> parcelEmitPickup(String parcelId) =>
      _parcelEmit('parcel:pickup', {'parcelId': parcelId});

  Future<void> parcelEmitInTransit(String parcelId) =>
      _parcelEmit('parcel:in_transit', {'parcelId': parcelId});

  Future<void> parcelEmitDelivered(String parcelId) =>
      _parcelEmit('parcel:delivered', {'parcelId': parcelId});

  Future<void> _parcelEmit(
      String event,
      Map<String, dynamic> data, {
        int maxWaitMs = 8000,
      }) async {
    if (isConnected) {
      debugPrint('[UserSocket:Parcel] 📡 $event → $data');
      socket!.emit(event, data);
      return;
    }
    debugPrint('[UserSocket:Parcel] ⏳ waiting for socket — "$event"');
    final steps = maxWaitMs ~/ 100;
    for (int i = 0; i < steps; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
      if (isConnected) {
        debugPrint('[UserSocket:Parcel] 📡 $event → $data');
        socket!.emit(event, data);
        return;
      }
    }
    debugPrint(
      '[UserSocket:Parcel] ❌ socket not ready after ${maxWaitMs}ms — "$event" dropped',
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // RIDE — PRE-REGISTER CALLBACKS
  // ═══════════════════════════════════════════════════════════════════════════

  void preRegisterCallbacks({
    required String rideId,
    required String driverId,
    required void Function(Map<String, dynamic>) onLocationUpdate,
    required void Function(String) onStatusChange,
  }) {
    _activeRideId     = rideId;
    _activeDriverId   = driverId;
    _onLocationUpdate = onLocationUpdate;
    _onStatusChange   = onStatusChange;
    debugPrint(
        '✅ UserSocket: ride callbacks pre-registered for rideId=$rideId');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // RECONNECT RECOVERY
  // ═══════════════════════════════════════════════════════════════════════════

  void _attemptReconnectRecovery() {
    if (socket?.connected != true) return;

    final Map<String, dynamic> lastKnownState = {};
    if (_activeRideId != null)
      lastKnownState['rideId'] = _activeRideId;
    if (_activeDriverId != null)
      lastKnownState['driverId'] = _activeDriverId;
    if (_activeParcelRequestId != null)
      lastKnownState['parcelRequestId'] = _activeParcelRequestId;

    debugPrint('🔄 UserSocket: reconnect:recover state=$lastKnownState');

    socket!.emitWithAck(
      'reconnect:recover',
      {'lastKnownState': lastKnownState},
      ack: (data) async {
        debugPrint('🔄 UserSocket: recovery response: $data');
        if (data == null || data['success'] != true) return;

        final Map<String, dynamic>? confirmedRide =
        data['confirmedRide'] != null
            ? Map<String, dynamic>.from(data['confirmedRide'])
            : null;

        final String? rideStatus = confirmedRide?['status']?.toString() ??
            data['rideStatus']?.toString();
        final String? rideId = confirmedRide?['rideId']?.toString() ??
            data['rideId']?.toString();
        final String? driverId = confirmedRide?['driverId']?.toString() ??
            data['driverId']?.toString();

        if (rideId != null) _activeRideId = rideId;
        if (driverId != null) _activeDriverId = driverId;

        switch (rideStatus) {
          case 'driver_assigned':
            _restoreDriverAssigned({...?confirmedRide, ...data});
            break;
          case 'driver_arrived':
            _restoreInProgress({...?confirmedRide, ...data});
            _onStatusChange?.call('arrived');
            break;
          case 'in_progress':
          case 'started':
            _restoreInProgress({...?confirmedRide, ...data});
            break;
          case 'searching_driver':
            debugPrint('🔍 UserSocket: still searching — no restore needed');
            break;
          case 'completed':
          case 'cancelled':
            _clearActiveRide();
            break;
          default:
            debugPrint('⚠️ UserSocket: unknown rideStatus: $rideStatus');
        }
      },
    );
  }

  Future<String?> _getProfileImageUrl(String fileId) async {
    try {
      if (fileId.isEmpty) return null;
      final res =
      await AppConfig.get(ApiServices.auth, '/api/v1/files/$fileId');
      return res.data['data']?['url'];
    } catch (e) {
      debugPrint('❌ Image fetch failed: $e');
      return null;
    }
  }

  Future<Map<String, String>> fetchDriverProfile(String driverId) async {
    if (driverId.isEmpty) return {'name': '', 'img': ''};
    try {
      final response = await AppConfig.get(
          ApiServices.auth, '/api/v1/users/profile/$driverId');
      final profileData = response.data['data'];
      final profileId = profileData?['profile_image_file_id'] ?? '';
      final profileUrl = await _getProfileImageUrl(profileId);
      return {
        'name': profileData?['name']?.toString() ?? '',
        'img':  profileUrl ?? '',
      };
    } catch (e) {
      debugPrint('❌ Failed to fetch driver profile: $e');
      return {'name': '', 'img': ''};
    }
  }

  void _restoreDriverAssigned(Map<String, dynamic> data) async {
    final String? rideId  = data['rideId'];
    final String? otp     = data['rideOtp'] ?? '';
    final String? driverId = data['driverId'];
    if (rideId == null) return;
    final results = await Future.wait([
      fetchRideDetails(rideId),
      fetchDriverProfile(driverId ?? ''),
    ]);
    final rideDetails   = results[0] as Map<String, dynamic>?;
    final driverProfile = results[1] as Map<String, String>;
    if (rideDetails == null) return;
    socket?.emit('ride:confirmed:ack', {'rideId': rideId});
    _attachBridgeListeners(rideId: rideId, driverId: driverId ?? '');
    onRecoveryNavigate?.call(
        _buildRecoveryPayload(
            rideDetails, rideId, driverId ?? '', otp!, driverProfile));
  }

  void _restoreInProgress(Map<String, dynamic> data) async {
    final String? rideId   = data['rideId'];
    final String? driverId = data['driverId'];
    if (rideId == null) return;
    final results = await Future.wait([
      fetchRideDetails(rideId),
      fetchDriverProfile(driverId ?? ''),
    ]);
    final rideDetails   = results[0] as Map<String, dynamic>?;
    final driverProfile = results[1] as Map<String, String>;
    if (rideDetails == null) return;
    socket?.emit('ride:confirmed:ack', {'rideId': rideId});
    socket?.emit('track:driver', {'driverId': driverId, 'rideId': rideId});
    if (_onLocationUpdate != null &&
        _onStatusChange != null &&
        driverId != null) {
      _reAttachTrackingListeners(
        rideId:           rideId,
        driverId:         driverId,
        onLocationUpdate: _onLocationUpdate!,
        onStatusChange:   _onStatusChange!,
      );
      return;
    }
    _attachBridgeListeners(rideId: rideId, driverId: driverId ?? '');
    onRecoveryNavigate?.call(
        _buildRecoveryPayload(
            rideDetails, rideId, driverId ?? '', '', driverProfile));
  }

  void _attachBridgeListeners(
      {required String rideId, required String driverId}) {
    debugPrint(
        '🌉 UserSocket: attaching bridge listeners for rideId=$rideId');

    socket?.off('ride:completed');
    socket?.on('ride:completed', (data) {
      final parsed = data != null ? Map<String, dynamic>.from(data) : {};
      final eventRideId = parsed['rideId']?.toString();
      if (eventRideId == null || eventRideId == rideId)
        _onStatusChange?.call('completed');
    });

    socket?.off('ride:started');
    socket?.on('ride:started', (data) {
      final parsed = data != null ? Map<String, dynamic>.from(data) : {};
      final eventRideId = parsed['rideId']?.toString();
      if (eventRideId == null || eventRideId == rideId)
        _onStatusChange?.call('started');
    });

    socket?.off('ride:arrived');
    socket?.on('ride:arrived', (_) => _onStatusChange?.call('arrived'));

    socket?.off('driver:location');
    socket?.on('driver:location', (data) {
      if (data == null) return;
      final parsed = Map<String, dynamic>.from(data);
      if (parsed['rideId']?.toString() != rideId) return;
      _onLocationUpdate?.call(parsed);
    });
  }

  Map<String, dynamic> _buildRecoveryPayload(
      Map<String, dynamic> rideData,
      String rideId,
      String driverId,
      String otp,
      Map<String, String> driverProfile,
      ) {
    final pickupCoords = rideData['pickup']['location']['coordinates'];
    final destCoords   = rideData['destination']['location']['coordinates'];
    return {
      'rideId':            rideId,
      'driverId':          driverId,
      'otp':               otp,
      'initialRideStatus': rideData['status'],
      'pickupLat':         pickupCoords[1],
      'pickupLng':         pickupCoords[0],
      'destLat':           destCoords[1],
      'destLng':           destCoords[0],
      'pickupAddress':     rideData['pickup']['address'],
      'destAddress':       rideData['destination']['address'],
      'offeredFare':       (rideData['fare'] as num).toDouble(),
      'driverName':        driverProfile['name'] ?? '',
      'driverImg':         driverProfile['img'] ?? '',
    };
  }

  void _reAttachTrackingListeners({
    required String rideId,
    required String driverId,
    required void Function(Map<String, dynamic>) onLocationUpdate,
    required void Function(String) onStatusChange,
  }) {
    debugPrint(
        '🔁 UserSocket: re-attaching tracking listeners for rideId=$rideId');

    socket?.off('driver:location');
    socket?.on('driver:location', (data) {
      if (data == null) return;
      final parsed = Map<String, dynamic>.from(data);
      if (parsed['rideId']?.toString() != rideId) return;
      onLocationUpdate(parsed);
    });

    socket?.off('ride:arrived');
    socket?.on('ride:arrived', (_) => onStatusChange('arrived'));

    socket?.off('ride:started');
    socket?.on('ride:started', (data) {
      final parsed = data != null ? Map<String, dynamic>.from(data) : {};
      final eventRideId = parsed['rideId']?.toString();
      if (eventRideId == null || eventRideId == rideId)
        onStatusChange('started');
    });

    socket?.off('ride:completed');
    socket?.on('ride:completed', (data) {
      final parsed = data != null ? Map<String, dynamic>.from(data) : {};
      final eventRideId = parsed['rideId']?.toString();
      if (eventRideId == null || eventRideId == rideId)
        onStatusChange('completed');
    });

    socket?.off('ride:status');
    socket?.on('ride:status', (data) {
      if (data == null) return;
      final status =
          Map<String, dynamic>.from(data)['status']?.toString() ?? '';
      if (status.isNotEmpty) onStatusChange(status);
    });
  }

  void _clearActiveRide() {
    _activeRideId     = null;
    _activeDriverId   = null;
    _onLocationUpdate = null;
    _onStatusChange   = null;
  }

  Future<Map<String, dynamic>?> fetchRideDetails(String rideId) async {
    try {
      final response =
      await AppConfig.get(ApiServices.auth, '/api/v1/ride/rides/$rideId');
      if (response.data['status'] == 'success') return response.data['data'];
    } catch (e) {
      debugPrint('❌ Failed to fetch ride details: $e');
    }
    return null;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // RIDE — NEARBY DRIVERS
  // ═══════════════════════════════════════════════════════════════════════════

  void findNearByDrivers(
      LatLng latLng,
      String vehicleType,
      String radius,
      Function(int count) onDriversUpdate,
      ) {
    if (socket?.connected != true) return;
    socket!.emitWithAck(
      'drivers:nearby',
      {
        'latitude':    latLng.latitude,
        'longitude':   latLng.longitude,
        'radius':      radius,
        'vehicleType': vehicleType,
      },
      ack: (data) {
        if (data != null && data['drivers'] != null) {
          onDriversUpdate((data['drivers'] as List).length);
        }
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // RIDE — OFFER CREATE
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> rideOfferCreate(String requestId, int offeredFare) async {
    if (requestId.isEmpty) return;
    if (socket == null || socket!.connected != true) {
      final uid = AppConfig.pref.getString('user_id');
      await connect(uid!);
    }
    socket!.emitWithAck(
      'ride:offer:create',
      {'requestId': requestId, 'offeredFare': offeredFare},
      ack: (data) => debugPrint('✅ ride:offer:create ACK: $data'),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // RIDE — LISTEN / STOP OFFERS
  // ═══════════════════════════════════════════════════════════════════════════

  void startListeningOffers({
    required String requestId,
    required void Function(Map<String, dynamic>) onRequest,
  }) {
    if (socket == null) return;
    socket!.off('ride:offers:update');
    socket!.on('ride:offers:update', (data) {
      if (data == null) return;
      onRequest(Map<String, dynamic>.from(data));
    });
  }

  void stopListeningOffers() {
    socket?.off('ride:offers:update');
    socket?.off('ride:offer');
    socket?.off('ride:nearby:drivers');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // RIDE — SELECT DRIVER
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> selectDriver({
    required String requestId,
    required String driverId,
    required void Function(String rideId, String otp) onConfirmed,
  }) async {
    _activeDriverId  = driverId;
    _onRideConfirmed = onConfirmed;
    if (socket?.connected != true) {
      try {
        await connect(_currentUserId ?? 'customer');
      } catch (e) {
        debugPrint('❌ Reconnect failed in selectDriver: $e');
        _onRideConfirmed = null;
        return;
      }
    }
    socket!.emit('ride:select:driver', {
      'requestId': requestId,
      'driverId':  driverId,
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // RIDE — CANCEL
  // ═══════════════════════════════════════════════════════════════════════════

  void cancelRide(String requestId) {
    if (requestId.isEmpty) return;
    socket?.emit('ride:cancel_by_customer', {
      'requestId': requestId,
      'reason':    'Changed plan',
    });
    _clearActiveRide();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // RIDE — TRACKING
  // ═══════════════════════════════════════════════════════════════════════════

  void startTracking({
    required String rideId,
    required String driverId,
    required void Function(Map<String, dynamic>) onLocationUpdate,
    required void Function(String status) onStatusChange,
  }) async {
    if (rideId.isEmpty || driverId.isEmpty) return;
    _activeRideId     = rideId;
    _activeDriverId   = driverId;
    _onLocationUpdate = onLocationUpdate;
    _onStatusChange   = onStatusChange;
    if (socket == null || socket!.connected != true) {
      await connect(_currentUserId ?? 'customer');
    }
    socket?.emit('ride:confirmed:ack', {'rideId': rideId});
    socket?.emit('track:driver', {'driverId': driverId, 'rideId': rideId});
    _reAttachTrackingListeners(
      rideId:           rideId,
      driverId:         driverId,
      onLocationUpdate: onLocationUpdate,
      onStatusChange:   onStatusChange,
    );
  }

  void stopTracking(String rideId) {
    final driverId = _trackedDriverId;
    if (driverId != null && driverId.isNotEmpty) {
      socket?.emit('track:stop', {'driverId': driverId});
      _trackedDriverId = null;
    }
    socket?.off('driver:location');
    socket?.off('ride:status');
    socket?.off('ride:arrived');
    socket?.off('ride:started');
    socket?.off('ride:completed');
    _onLocationUpdate = null;
    _onStatusChange   = null;
  }

  void _stopLocationUpdates() {
    _locationTimer?.cancel();
    _locationTimer = null;
  }
}