// lib/Parcel/controller/parcelController.dart
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/shared/sockets/user_sockets.dart';
import 'package:onpick/utils/toast.dart';
import '../socketService/service.dart';
import '../view/parcelCompletionScreen.dart';
import '../view/parcelModel.dart';
import '../view/parcelOtpScreen.dart';
// class ParcelController extends GetxController {
//   // ── Google Maps ───────────────────────────────────────────────
//   GoogleMapController? mapController;
//   final Rx<LatLng> currentLocation = const LatLng(11.0168, 76.9558).obs;
//   final Rx<LatLng> mapCenter       = const LatLng(11.0168, 76.9558).obs;
//
//   // ── Order State ───────────────────────────────────────────────
//   final Rx<ParcelOrder>  order          = ParcelOrder().obs;
//   final RxList<LatLng>   polylinePoints = <LatLng>[].obs;
//   final RxSet<Marker>    markers        = <Marker>{}.obs;
//   final RxSet<Polyline>  polylines      = <Polyline>{}.obs;
//
//   // ── Address ───────────────────────────────────────────────────
//   final RxString pickupAddress      = ''.obs;
//   final RxString dropoffAddress     = ''.obs;
//   final RxString mapPinnedAddress   = 'Locating...'.obs;
//   final RxBool   isResolvingAddress = false.obs;
//
//   // ── Parcel Details ────────────────────────────────────────────
//   final RxString parcelType   = 'documents'.obs;
//   final RxDouble parcelWeight = 1.0.obs;
//   final RxString vehicleType  = 'economy'.obs;
//
//   // ── Fare & Comment ────────────────────────────────────────────
//   final RxDouble fare    = 0.0.obs;
//   final RxString comment = ''.obs;
//
//   // ── Schedule ──────────────────────────────────────────────────
//   final RxBool        isNow         = true.obs;
//   final Rx<DateTime?> scheduledTime = Rx<DateTime?>(null);
//
//   // ── Driver Search ─────────────────────────────────────────────
//   final Rx<SearchingState>  searchingState   = SearchingState.idle.obs;
//   final RxList<DriverModel> availableDrivers = <DriverModel>[].obs;
//   final Rx<DriverModel?>    selectedDriver   = Rx<DriverModel?>(null);
//
//   // ── Delivery Status ───────────────────────────────────────────
//   final Rx<ParcelDeliveryStatus> deliveryStatus = ParcelDeliveryStatus.idle.obs;
//
//   // ── API state ─────────────────────────────────────────────────
//   final RxBool   isSubmitting    = false.obs;
//   final RxString submissionError = ''.obs;
//   final RxString parcelRequestId = ''.obs;
//   final RxString parcelId        = ''.obs;
//
//   // ── Live driver location ──────────────────────────────────────
//   final Rx<LatLng?> driverLiveLocation = Rx<LatLng?>(null);
//
//   // ── UI ────────────────────────────────────────────────────────
//   final RxBool isLoading = false.obs;
//   final RxBool mapMoved  = false.obs;
//
//   // ── Internal ──────────────────────────────────────────────────
//   final _socket = ParcelSocketService();
//   Timer? _addressDebounce;
//
//   // Polls until UserSocket is live, then registers parcel listeners once.
//   Timer? _socketReadyPoller;
//   bool   _listenersRegistered = false;
//
//   // ── Static Options ────────────────────────────────────────────
//   static const List<Map<String, dynamic>> parcelTypes = [
//     {'value': 'documents',   'label': 'Documents',   'icon': '📄'},
//     {'value': 'electronics', 'label': 'Electronics', 'icon': '💻'},
//     {'value': 'food',        'label': 'Food',        'icon': '🍱'},
//     {'value': 'clothes',     'label': 'Clothes',     'icon': '👕'},
//     {'value': 'medicine',    'label': 'Medicine',    'icon': '💊'},
//     {'value': 'other',       'label': 'Other',       'icon': '📦'},
//   ];
//
//   static const List<Map<String, dynamic>> vehicleTypes = [
//     {'value': 'economy', 'label': 'Car', 'icon': '🚗'},
//   ];
//
//   // ─────────────────────────────────────────────────────────────
//   // LIFECYCLE
//   // ─────────────────────────────────────────────────────────────
//
//   @override
//   void onInit() {
//     super.onInit();
//     debugPrint('[ParcelController] onInit');
//     _initLocation();
//     _waitAndRegisterListeners();
//
//   }
//
//   @override
//   void onClose() {
//     debugPrint('[ParcelController] onClose');
//     _addressDebounce?.cancel();
//     _socketReadyPoller?.cancel();
//     _socket.offAll();
//     super.onClose();
//   }
//
//   // ─────────────────────────────────────────────────────────────
//   // SOCKET READY POLLER
//   //
//   // ParcelController is put as permanent BEFORE login, so at onInit()
//   // the UserSocket may not be connected yet. We poll every 500ms until
//   // it's live, then register once. After login/reconnect call
//   // reRegisterListeners() to re-attach everything cleanly.
//   // ─────────────────────────────────────────────────────────────
//
//   void _waitAndRegisterListeners() {
//     if (UserSocketService().socket?.connected == true) {
//       _registerSocketListeners();
//       return;
//     }
//
//     debugPrint('[ParcelController] UserSocket not ready — polling every 500ms...');
//     _socketReadyPoller?.cancel();
//     _socketReadyPoller = Timer.periodic(const Duration(milliseconds: 500), (t) {
//       if (UserSocketService().socket?.connected == true) {
//         t.cancel();
//         _socketReadyPoller = null;
//         debugPrint('[ParcelController] UserSocket ready — registering parcel listeners');
//         _registerSocketListeners();
//       }
//     });
//   }
//
//   /// Call this after login or socket reconnect to re-attach listeners.
//   void reRegisterListeners() {
//     _listenersRegistered = false;
//     _socketReadyPoller?.cancel();
//     _waitAndRegisterListeners();
//   }
//
//   // ─────────────────────────────────────────────────────────────
//   // SOCKET LISTENERS
//   // ─────────────────────────────────────────────────────────────
//
//   void _registerSocketListeners() {
//     // Always remove old handlers before re-adding to prevent duplicates
//     _socket.offAll();
//     _listenersRegistered = true;
//
//     debugPrint('[ParcelController] ✅ Registering parcel listeners | connected: ${_socket.isConnected}');
//
//     _socket.onDriverOffer((data) {
//       debugPrint('[Socket] 🚖 parcel:driver:offer → $data');
//       final driver = _driverFromSocketData(data);
//       if (driver != null && !availableDrivers.any((d) => d.id == driver.id)) {
//         availableDrivers.add(driver);
//         searchingState.value = SearchingState.found;
//         deliveryStatus.value = ParcelDeliveryStatus.driverFound;
//         debugPrint('[Socket] Driver added — total: ${availableDrivers.length}');
//       }
//     });
//
//     _socket.onDriverSelected((data) {
//       debugPrint('[Socket] ✅ parcel:driver:selected → $data');
//       deliveryStatus.value = ParcelDeliveryStatus.driverSelected;
//     });
//
//     _socket.onRequestCancelled((data) {
//       debugPrint('[Socket] 🚫 parcel:request:cancelled → $data');
//       deliveryStatus.value = ParcelDeliveryStatus.cancelled;
//     });
//
//     _socket.onCounterReceived((data) {
//       debugPrint('[Socket] 💰 parcel:counter:received → $data');
//       final counterPrice = (data['price'] as num?)?.toDouble();
//       if (counterPrice != null) {
//         Get.snackbar(
//           'Driver Counter Offer',
//           'Driver offered ₹${counterPrice.toStringAsFixed(0)}. Accept or counter.',
//           snackPosition: SnackPosition.TOP,
//           duration: const Duration(seconds: 6),
//         );
//       }
//     });
//
//     _socket.onOfferAccepted((data) {
//       debugPrint('[Socket] 🤝 parcel:offer:accepted → $data');
//     });
//
//     _socket.onLocationUpdated((data) {
//       final lat = (data['lat'] as num?)?.toDouble();
//       final lng = (data['lng'] as num?)?.toDouble();
//       if (lat != null && lng != null) {
//         final latLng = LatLng(lat, lng);
//         driverLiveLocation.value = latLng;
//         _updateDriverMarker(latLng);
//       }
//     });
//
//     _socket.onParcelPickedUp((data) {
//       debugPrint('[Socket] 📦 parcel:pickedup → $data');
//       deliveryStatus.value = ParcelDeliveryStatus.pickedUp;
//       Get.snackbar('Parcel Picked Up', 'Your parcel is with the driver.',
//           snackPosition: SnackPosition.TOP);
//     });
//
//     _socket.onParcelInTransit((data) {
//       debugPrint('[Socket] 🚚 parcel:intransit → $data');
//       deliveryStatus.value = ParcelDeliveryStatus.inTransit;
//       Get.snackbar('On The Way!', 'Your parcel is heading to the destination.',
//           snackPosition: SnackPosition.TOP);
//     });
//
//     _socket.onParcelDelivered((data) {
//       debugPrint('[Socket] ✅ parcel:delivery:confirmed → $data');
//       deliveryStatus.value = ParcelDeliveryStatus.delivered;
//       Get.snackbar('✅ Delivered!', 'Your parcel has been delivered successfully.',
//           snackPosition: SnackPosition.TOP,
//           duration: const Duration(seconds: 5));
//     });
//
//     _socket.onError((data) {
//       debugPrint('[Socket] ❌ parcel:error → $data');
//       Get.snackbar('Error', data['message']?.toString() ?? 'Socket error',
//           snackPosition: SnackPosition.BOTTOM);
//     });
//   }
//
//   DriverModel? _driverFromSocketData(Map<String, dynamic> data) {
//     try {
//       final loc = data['location'] as Map?;
//       return DriverModel(
//         id:            data['driverId']?.toString()      ?? '',
//         name:          data['driverName']?.toString()    ?? 'Driver',
//         vehicleModel:  data['vehicleModel']?.toString()  ?? '',
//         vehicleNumber: data['vehicleNumber']?.toString() ?? '',
//         rating:        (data['rating']     as num?)?.toDouble() ?? 4.5,
//         totalRides:    (data['totalRides'] as num?)?.toInt()    ?? 0,
//         photoUrl:      data['photoUrl']?.toString() ?? '',
//         location: LatLng(
//           (loc?['lat'] as num?)?.toDouble() ?? currentLocation.value.latitude,
//           (loc?['lng'] as num?)?.toDouble() ?? currentLocation.value.longitude,
//         ),
//         eta:        (data['eta'] as num?)?.toInt() ?? 5,
//         isPlatinum: data['isPlatinum'] == true,
//       );
//     } catch (e) {
//       debugPrint('[ParcelController] ❌ Failed to parse driver: $e');
//       return null;
//     }
//   }
//
//   // ─────────────────────────────────────────────────────────────
//   // LOCATION
//   // ─────────────────────────────────────────────────────────────
//
//   Future<void> _initLocation() async {
//     try {
//       if (!await Geolocator.isLocationServiceEnabled()) return;
//       LocationPermission perm = await Geolocator.checkPermission();
//       if (perm == LocationPermission.denied) {
//         perm = await Geolocator.requestPermission();
//         if (perm == LocationPermission.denied) return;
//       }
//       if (perm == LocationPermission.deniedForever) return;
//
//       final pos    = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
//       final latLng = LatLng(pos.latitude, pos.longitude);
//       currentLocation.value = latLng;
//       mapCenter.value       = latLng;
//       await _resolveAddress(latLng);
//     } catch (e) {
//       debugPrint('[ParcelController] ❌ Location error: $e');
//     }
//   }
//
//   Future<void> goToCurrentLocation() async {
//     await _initLocation();
//     mapController?.animateCamera(
//       CameraUpdate.newCameraPosition(CameraPosition(target: currentLocation.value, zoom: 15)),
//     );
//   }
//
//   void onMapCameraMove(CameraPosition pos) {
//     mapCenter.value        = pos.target;
//     mapPinnedAddress.value = 'Locating...';
//     _addressDebounce?.cancel();
//     _addressDebounce = Timer(
//       const Duration(milliseconds: 600),
//           () => _resolveAddress(pos.target),
//     );
//   }
//
//   Future<void> _resolveAddress(LatLng latLng) async {
//     isResolvingAddress.value = true;
//     try {
//       final placemarks = await placemarkFromCoordinates(latLng.latitude, latLng.longitude);
//       if (placemarks.isNotEmpty) {
//         final p     = placemarks.first;
//         final parts = [p.name, p.subLocality, p.locality]
//             .where((s) => s != null && s.isNotEmpty).toList();
//         mapPinnedAddress.value = parts.join(', ');
//       }
//     } catch (_) {
//       mapPinnedAddress.value = 'Unknown location';
//     } finally {
//       isResolvingAddress.value = false;
//     }
//   }
//
//   // ─────────────────────────────────────────────────────────────
//   // ORDER SETTERS
//   // ─────────────────────────────────────────────────────────────
//
//   Future<void> confirmPickupFromMap() async {
//     final address = mapPinnedAddress.value;
//     order.value.pickup = ParcelLocation(
//       address: address,
//       shortAddress: address.split(',').take(2).join(','),
//       latLng: mapCenter.value,
//     );
//     pickupAddress.value = address;
//     order.refresh();
//   }
//
//   Future<void> confirmDropoffFromMap() async {
//     final address = mapPinnedAddress.value;
//     order.value.dropoff = ParcelLocation(
//       address: address,
//       shortAddress: address.split(',').take(2).join(','),
//       latLng: mapCenter.value,
//     );
//     dropoffAddress.value = address;
//     order.refresh();
//     await _buildPolyline();
//   }
//
//   Future<ParcelLocation?> searchAndSelectLocation(String query) async {
//     try {
//       final locations = await locationFromAddress(query);
//       if (locations.isEmpty) return null;
//       final loc        = locations.first;
//       final latLng     = LatLng(loc.latitude, loc.longitude);
//       final placemarks = await placemarkFromCoordinates(loc.latitude, loc.longitude);
//       String address   = query;
//       if (placemarks.isNotEmpty) {
//         final p     = placemarks.first;
//         final parts = [p.name, p.subLocality, p.locality, p.administrativeArea]
//             .where((s) => s != null && s.isNotEmpty).toList();
//         address = parts.join(', ');
//       }
//       return ParcelLocation(
//         address:      address,
//         shortAddress: address.split(',').take(2).join(','),
//         latLng:       latLng,
//       );
//     } catch (e) {
//       debugPrint('[ParcelController] ❌ searchAndSelectLocation error: $e');
//       return null;
//     }
//   }
//
//   void setPickup(ParcelLocation loc) {
//     order.value.pickup  = loc;
//     pickupAddress.value = loc.address;
//     order.refresh();
//   }
//
//   void setDropoff(ParcelLocation loc) {
//     order.value.dropoff  = loc;
//     dropoffAddress.value = loc.address;
//     order.refresh();
//     _buildPolyline();
//   }
//
//   void setSenderReceiver(SenderReceiverDetails details) {
//     order.value.senderReceiver = details;
//     order.refresh();
//   }
//
//   void setSchedule({bool now = true, DateTime? time}) {
//     isNow.value               = now;
//     scheduledTime.value       = time;
//     order.value.isNow         = now;
//     order.value.scheduledTime = time;
//     order.refresh();
//   }
//
//   void setParcelType(String type)  => parcelType.value  = type;
//   void setParcelWeight(double w)   => parcelWeight.value = w;
//   void setVehicleType(String type) => vehicleType.value  = type;
//
//   void setComment(String c) {
//     comment.value       = c;
//     order.value.comment = c;
//   }
//
//   void increaseFare() { fare.value += 10; order.value.fare = fare.value; }
//   void decreaseFare() {
//     if (fare.value >= 10) { fare.value -= 10; order.value.fare = fare.value; }
//   }
//
//   // ─────────────────────────────────────────────────────────────
//   // MAP / POLYLINE
//   // ─────────────────────────────────────────────────────────────
//
//   Future<void> _buildPolyline() async {
//     final pickup  = order.value.pickup;
//     final dropoff = order.value.dropoff;
//     if (pickup == null || dropoff == null) return;
//
//     final points = _createSmoothCurve(pickup.latLng, dropoff.latLng);
//
//     polylines.value = {
//       Polyline(
//         polylineId: const PolylineId('curve_route'),
//         points:    points,
//         color:     Colors.blue.shade700,
//         width:     6,
//         startCap:  Cap.roundCap,
//         endCap:    Cap.roundCap,
//         jointType: JointType.round,
//       ),
//     };
//
//     markers.value = {
//       Marker(
//         markerId: const MarkerId('pickup'),
//         position: pickup.latLng,
//         icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
//       ),
//       Marker(
//         markerId: const MarkerId('dropoff'),
//         position: dropoff.latLng,
//         icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
//       ),
//     };
//
//     _fitCamera(pickup.latLng, dropoff.latLng);
//   }
//
//   List<LatLng> _createSmoothCurve(LatLng start, LatLng end) {
//     final List<LatLng> points = [];
//     final midLat = (start.latitude  + end.latitude)  / 2;
//     final midLng = (start.longitude + end.longitude) / 2;
//     final dx     = end.latitude  - start.latitude;
//     final dy     = end.longitude - start.longitude;
//     final length = sqrt(dx * dx + dy * dy);
//     if (length == 0) return [start, end];
//
//     final normX        = -dy / length;
//     final normY        =  dx / length;
//     final curveFactor  = min(max(length * 0.15, 0.005), 0.03);
//     final controlPoint = LatLng(
//       midLat + normX * curveFactor,
//       midLng + normY * curveFactor,
//     );
//
//     for (double t = 0; t <= 1; t += 0.02) {
//       final lat = pow(1 - t, 2) * start.latitude
//           + 2 * (1 - t) * t * controlPoint.latitude
//           + pow(t, 2) * end.latitude;
//       final lng = pow(1 - t, 2) * start.longitude
//           + 2 * (1 - t) * t * controlPoint.longitude
//           + pow(t, 2) * end.longitude;
//       points.add(LatLng(lat.toDouble(), lng.toDouble()));
//     }
//     return points;
//   }
//
//   void _fitCamera(LatLng start, LatLng end) {
//     mapController?.animateCamera(CameraUpdate.newLatLngBounds(
//       LatLngBounds(
//         southwest: LatLng(min(start.latitude, end.latitude), min(start.longitude, end.longitude)),
//         northeast: LatLng(max(start.latitude, end.latitude), max(start.longitude, end.longitude)),
//       ),
//       80,
//     ));
//   }
//
//   void _updateDriverMarker(LatLng driverLatLng) {
//     final rest = markers.where((m) => m.markerId.value != 'driver').toSet();
//     rest.add(Marker(
//       markerId:   const MarkerId('driver'),
//       position:   driverLatLng,
//       icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
//       infoWindow: InfoWindow(title: selectedDriver.value?.name ?? 'Driver'),
//     ));
//     markers.assignAll(rest);
//   }
//
//   // ─────────────────────────────────────────────────────────────
//   // MAIN FLOW
//   // ─────────────────────────────────────────────────────────────
//
//   RxMap<String, dynamic> latestCounterOffer =
//       <String, dynamic>{}.obs;
//
//   Future<void> findDriver() async {
//     debugPrint('[ParcelController] 🔍 findDriver() | UserSocket: ${_socket.isConnected}');
//     searchingState.value = SearchingState.searching;
//     deliveryStatus.value = ParcelDeliveryStatus.searching;
//     await _submitParcelRequest();
//   }
//
//   Future<void> _submitParcelRequest() async {
//     if (order.value.pickup == null || order.value.dropoff == null) {
//       submissionError.value = 'Pickup and drop-off locations are required.';
//       searchingState.value  = SearchingState.idle;
//       deliveryStatus.value  = ParcelDeliveryStatus.idle;
//       return;
//     }
//
//     isSubmitting.value    = true;
//     submissionError.value = '';
//
//     final userId = AppConfig.pref.getString("user_id").toString();
//
//     final payload = ParcelRequestPayload(
//       pickupAddress: order.value.pickup!.address,
//       pickupLat:     order.value.pickup!.latLng.latitude,
//       pickupLng:     order.value.pickup!.latLng.longitude,
//       dropAddress:   order.value.dropoff!.address,
//       dropLat:       order.value.dropoff!.latLng.latitude,
//       dropLng:       order.value.dropoff!.latLng.longitude,
//       parcelType:    parcelType.value,
//       weight:        parcelWeight.value,
//       description:   comment.value.isEmpty ? 'No description' : comment.value,
//       vehicleType:   vehicleType.value,
//       customerPrice: fare.value,
//       isScheduled:  !isNow.value,
//       scheduledFor:  isNow.value ? null : scheduledTime.value,
//     );
//
//     debugPrint('[API] 📤 POST /api/v1/parcel/requests — customerId: $userId');
//
//     final response = await ParcelApiService.createParcelRequest(
//       customerId: userId,
//       payload:    payload,
//     );
//
//     isSubmitting.value = false;
//     debugPrint('[API] 📥 success: ${response.success} | requestId: ${response.requestId}');
//
//     if (response.success) {
//       final requestId = response.requestId?.isNotEmpty == true
//           ? response.requestId!
//           : (response.data?['data']?['request']?['requestId'] as String? ?? '');
//
//       parcelRequestId.value = requestId;
//       deliveryStatus.value  = ParcelDeliveryStatus.requested;
//
//       if (parcelRequestId.value.isEmpty) {
//         submissionError.value = 'Missing request ID from server.';
//         searchingState.value  = SearchingState.idle;
//         deliveryStatus.value  = ParcelDeliveryStatus.idle;
//         return;
//       }
//
//       debugPrint('[ParcelController] ✅ requestId: ${parcelRequestId.value}');
//       _emitOfferCreate();
//     } else {
//       submissionError.value = response.error ?? 'Something went wrong.';
//       searchingState.value  = SearchingState.idle;
//       deliveryStatus.value  = ParcelDeliveryStatus.idle;
//       showAppToast(response.error ?? 'Failed to submit parcel request.');
//     }
//   }
//
//   // ─────────────────────────────────────────────────────────────
//   // EMIT ACTIONS
//   // ─────────────────────────────────────────────────────────────
//
//   void _emitOfferCreate() {
//     if (parcelRequestId.value.isEmpty) return;
//     debugPrint('[Socket] 📡 parcel:offer:create → ${parcelRequestId.value}');
//     _socket.emitOfferCreate(parcelRequestId.value,fare.value);
//   }
//
//   void selectDriver(DriverModel driver) {
//     selectedDriver.value = driver;
//     if (parcelRequestId.value.isNotEmpty) {
//       _socket.emitSelectDriver(requestId: parcelRequestId.value, driverId: driver.id);
//     }
//     deliveryStatus.value = ParcelDeliveryStatus.driverSelected;
//   }
//
//   void counterOffer(double newPrice) {
//     if (parcelRequestId.value.isEmpty) return;
//     fare.value = newPrice;
//     _socket.emitCounterOffer(requestId: parcelRequestId.value, price: newPrice);
//   }
//
//   void acceptOffer() {
//     if (parcelRequestId.value.isEmpty) return;
//     _socket.emitAcceptOffer(parcelRequestId.value);
//   }
//
//   void sendLocationUpdate({required double lat, required double lng}) {
//     if (parcelRequestId.value.isEmpty) return;
//     _socket.emitLocationUpdate(requestId: parcelRequestId.value, lat: lat, lng: lng);
//   }
//
//   void markPickedUp() {
//     if (_activeId.isEmpty) return;
//     _socket.emitPickup(_activeId);
//     deliveryStatus.value = ParcelDeliveryStatus.pickedUp;
//   }
//
//   void markInTransit() {
//     if (_activeId.isEmpty) return;
//     _socket.emitInTransit(_activeId);
//     deliveryStatus.value = ParcelDeliveryStatus.inTransit;
//   }
//
//   void markDelivered() {
//     if (_activeId.isEmpty) return;
//     _socket.emitDelivered(_activeId);
//     deliveryStatus.value = ParcelDeliveryStatus.delivered;
//   }
//
//   void cancelSearch({String reason = 'Changed mind'}) {
//     if (parcelRequestId.value.isNotEmpty) {
//       _socket.emitCancelRequest(requestId: parcelRequestId.value, reason: reason);
//     }
//     searchingState.value = SearchingState.cancelled;
//     deliveryStatus.value = ParcelDeliveryStatus.cancelled;
//     availableDrivers.clear();
//     selectedDriver.value = null;
//   }
//
//   void cancelOrder({String reason = 'Changed mind'}) {
//     cancelSearch(reason: reason);
//     order.value              = ParcelOrder();
//     pickupAddress.value      = '';
//     dropoffAddress.value     = '';
//     fare.value               = 0;
//     comment.value            = '';
//     parcelRequestId.value    = '';
//     parcelId.value           = '';
//     polylines.clear();
//     markers.clear();
//     polylinePoints.clear();
//     driverLiveLocation.value = null;
//     deliveryStatus.value     = ParcelDeliveryStatus.idle;
//     searchingState.value     = SearchingState.idle;
//   }
//
//   // ─────────────────────────────────────────────────────────────
//   // HELPERS
//   // ─────────────────────────────────────────────────────────────
//
//   String get _activeId =>
//       parcelId.value.isNotEmpty ? parcelId.value : parcelRequestId.value;
//
//   String get customerId => AppConfig.pref.getString("user_id").toString();
//
//   bool get hasPickup  => order.value.pickup  != null;
//   bool get hasDropoff => order.value.dropoff != null;
//   bool get hasRoute   => hasPickup && hasDropoff;
//   bool get hasContact =>
//       order.value.senderReceiver != null &&
//           order.value.senderReceiver!.senderName.isNotEmpty;
// }
// lib/Parcel/controller/parcelController.dart


enum SearchingState { idle, searching, found, cancelled }

enum ParcelDeliveryStatus {
  idle, requested, searching, driverFound, driverSelected,
  pickedUp, inTransit, delivered, cancelled,
}

class ParcelController extends GetxController {
  // ── Google Maps ────────────────────────────────────────────────────────────
  GoogleMapController? mapController;
  final Rx<LatLng> currentLocation = const LatLng(11.0168, 76.9558).obs;
  final Rx<LatLng> mapCenter       = const LatLng(11.0168, 76.9558).obs;

  // ── Order State ────────────────────────────────────────────────────────────
  final Rx<ParcelOrder>  order          = ParcelOrder().obs;
  final RxList<LatLng>   polylinePoints = <LatLng>[].obs;
  final RxSet<Marker>    markers        = <Marker>{}.obs;
  final RxSet<Polyline>  polylines      = <Polyline>{}.obs;

  // ── Address ────────────────────────────────────────────────────────────────
  final RxString pickupAddress      = ''.obs;
  final RxString dropoffAddress     = ''.obs;
  final RxString mapPinnedAddress   = 'Locating...'.obs;
  final RxBool   isResolvingAddress = false.obs;

  // ── Parcel Details ─────────────────────────────────────────────────────────
  final RxString parcelType   = 'documents'.obs;
  final RxDouble parcelWeight = 1.0.obs;
  final RxString vehicleType  = 'economy'.obs;

  // ── Fare & Comment ─────────────────────────────────────────────────────────
  final RxDouble fare    = 0.0.obs;
  final RxString comment = ''.obs;

  // ── Schedule ───────────────────────────────────────────────────────────────
  final RxBool        isNow         = true.obs;
  final Rx<DateTime?> scheduledTime = Rx<DateTime?>(null);

  // ── Driver Search ──────────────────────────────────────────────────────────
  final Rx<SearchingState>  searchingState   = SearchingState.idle.obs;
  final RxList<DriverModel> availableDrivers = <DriverModel>[].obs;
  final Rx<DriverModel?>    selectedDriver   = Rx<DriverModel?>(null);

  // ── Delivery Status ────────────────────────────────────────────────────────
  final Rx<ParcelDeliveryStatus> deliveryStatus = ParcelDeliveryStatus.idle.obs;

  // ── API state ──────────────────────────────────────────────────────────────
  final RxBool   isSubmitting    = false.obs;
  final RxString submissionError = ''.obs;
  final RxString parcelRequestId = ''.obs;
  final RxString parcelId        = ''.obs;

  // ── Live driver location ───────────────────────────────────────────────────
  final Rx<LatLng?> driverLiveLocation = Rx<LatLng?>(null);

  // ── UI ─────────────────────────────────────────────────────────────────────
  final RxBool isLoading = false.obs;
  final RxBool mapMoved  = false.obs;

  // ── Counter Offers: driverId → price ──────────────────────────────────────
  final RxMap<String, double> driverCounterOffers = <String, double>{}.obs;

  // ── Internal ───────────────────────────────────────────────────────────────
  // Direct reference — no separate ParcelSocketService
  final _userSocket = UserSocketService();
  Timer? _addressDebounce;
  Timer? _socketReadyPoller;

  // ── Static Options ─────────────────────────────────────────────────────────
  static const List<Map<String, dynamic>> parcelTypes = [
    {'value': 'documents',   'label': 'Documents',   'icon': '📄'},
    {'value': 'electronics', 'label': 'Electronics', 'icon': '💻'},
    {'value': 'food',        'label': 'Food',        'icon': '🍱'},
    {'value': 'clothes',     'label': 'Clothes',     'icon': '👕'},
    {'value': 'medicine',    'label': 'Medicine',    'icon': '💊'},
    {'value': 'other',       'label': 'Other',       'icon': '📦'},
  ];

  static const List<Map<String, dynamic>> vehicleTypes = [
    {'value': 'economy', 'label': 'Car', 'icon': '🚗'},
  ];

  // ───────────────────────────────────────────────────────────────────────────
  // LIFECYCLE
  // ───────────────────────────────────────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();
    debugPrint('[ParcelController] onInit');
    _initLocation();
    _waitAndRegisterCallbacks();
  }

  @override
  void onClose() {
    debugPrint('[ParcelController] onClose');
    _addressDebounce?.cancel();
    _socketReadyPoller?.cancel();
    _userSocket.clearParcelCallbacks();
    super.onClose();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // WAIT FOR SOCKET THEN REGISTER CALLBACKS
  // ───────────────────────────────────────────────────────────────────────────

  void _waitAndRegisterCallbacks() {
    if (_userSocket.isConnected) {
      _registerParcelCallbacks();
      return;
    }
    debugPrint('[ParcelController] UserSocket not ready — polling...');
    _socketReadyPoller?.cancel();
    _socketReadyPoller = Timer.periodic(const Duration(milliseconds: 300), (t) {
      if (_userSocket.isConnected) {
        t.cancel();
        _socketReadyPoller = null;
        debugPrint('[ParcelController] UserSocket ready — registering callbacks');
        _registerParcelCallbacks();
      }
    });
  }

  void reRegisterCallbacks() {
    _socketReadyPoller?.cancel();
    _waitAndRegisterCallbacks();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // REGISTER PARCEL CALLBACKS INTO UserSocketService
  // ───────────────────────────────────────────────────────────────────────────

  // void _registerParcelCallbacks() {
  //   _userSocket.registerParcelCallbacks(
  //     requestId: parcelRequestId.value,
  //
  //     // ── Driver offer ───────────────────────────────────────────────────────
  //     onDriverOffer: (data) {
  //       debugPrint('[ParcelController] 🚖 parcel:driver:offer → $data');
  //       final driver = _driverFromSocketData(data);
  //       if (driver == null) return;
  //       _upsertDriver(driver);
  //       searchingState.value = SearchingState.found;
  //       deliveryStatus.value = ParcelDeliveryStatus.driverFound;
  //     },
  //
  //     // ── Driver selected ────────────────────────────────────────────────────
  //     onDriverSelected: (data) {
  //       debugPrint('[ParcelController] ✅ parcel:driver:selected → $data');
  //       final driverId = data['driverId']?.toString() ?? '';
  //       if (driverId.isNotEmpty) {
  //         selectedDriver.value =
  //             availableDrivers.firstWhereOrNull((d) => d.id == driverId);
  //       }
  //       deliveryStatus.value = ParcelDeliveryStatus.driverSelected;
  //     },
  //
  //     // ── Request cancelled ──────────────────────────────────────────────────
  //     onRequestCancelled: (data) {
  //       debugPrint('[ParcelController] 🚫 parcel:request:cancelled → $data');
  //       deliveryStatus.value = ParcelDeliveryStatus.cancelled;
  //     },
  //
  //     // ── Offers update (counter / accepted / rejected) ──────────────────────
  //     onOffersUpdate: (data) {
  //       debugPrint('[ParcelController] 💰 parcel:offers:update → $data');
  //       final driverId = data['driverId']?.toString() ?? '';
  //       final price    = (data['price'] as num?)?.toDouble();
  //       final type     = data['type']?.toString() ?? '';
  //
  //       if (driverId.isEmpty) {
  //         debugPrint('[ParcelController] ❌ driverId empty — ignoring');
  //         return;
  //       }
  //
  //       DriverModel buildDriver() => DriverModel(
  //         id:            driverId,
  //         name:          (data['driverName']?.toString().isNotEmpty == true)
  //             ? data['driverName'].toString()
  //             : 'Nearby Driver',
  //         vehicleModel:  data['vehicleModel']?.toString()  ?? 'Delivery Vehicle',
  //         vehicleNumber: data['vehicleNumber']?.toString() ?? '—',
  //         rating:        (data['rating']     as num?)?.toDouble() ?? 4.5,
  //         totalRides:    (data['totalRides'] as num?)?.toInt()    ?? 0,
  //         photoUrl:      data['photoUrl']?.toString() ?? '',
  //         location:      currentLocation.value,
  //         eta:           (data['eta'] as num?)?.toInt() ?? 5,
  //         isPlatinum:    data['isPlatinum'] == true,
  //       );
  //
  //       if (type == 'accepted') {
  //         final acceptedPrice = price ?? fare.value;
  //         _upsertDriver(buildDriver());
  //         driverCounterOffers[driverId] = acceptedPrice;
  //         searchingState.value = SearchingState.found;
  //         deliveryStatus.value = ParcelDeliveryStatus.driverFound;
  //         availableDrivers.refresh();
  //         driverCounterOffers.refresh();
  //         Get.snackbar(
  //           '🚗 Driver Accepted',
  //           '${data['driverName'] ?? 'Driver'} accepted — ₹${acceptedPrice.toStringAsFixed(0)}',
  //           snackPosition: SnackPosition.TOP,
  //           backgroundColor: Colors.green.shade600,
  //           colorText: Colors.white,
  //           duration: const Duration(seconds: 3),
  //           margin: const EdgeInsets.all(12),
  //           borderRadius: 12,
  //         );
  //         return;
  //       }
  //
  //       if (type == 'counter') {
  //         if (price == null) return;
  //         _upsertDriver(buildDriver());
  //         driverCounterOffers[driverId] = price;
  //         searchingState.value = SearchingState.found;
  //         deliveryStatus.value = ParcelDeliveryStatus.driverFound;
  //         availableDrivers.refresh();
  //         driverCounterOffers.refresh();
  //         Get.snackbar(
  //           'Counter Offer',
  //           '${data['driverName'] ?? 'Driver'} offered ₹${price.toStringAsFixed(0)}',
  //           snackPosition: SnackPosition.TOP,
  //           backgroundColor: Colors.orange.shade600,
  //           colorText: Colors.white,
  //           duration: const Duration(seconds: 3),
  //           margin: const EdgeInsets.all(12),
  //           borderRadius: 12,
  //         );
  //         return;
  //       }
  //
  //       if (type == 'rejected') {
  //         availableDrivers.removeWhere((d) => d.id == driverId);
  //         driverCounterOffers.remove(driverId);
  //         availableDrivers.refresh();
  //         Get.snackbar('Offer Rejected', 'Driver rejected your offer',
  //             snackPosition: SnackPosition.BOTTOM);
  //         return;
  //       }
  //
  //       debugPrint('[ParcelController] ⚠️ unknown type: $type');
  //     },
  //
  //     // ── Offer accepted ─────────────────────────────────────────────────────
  //     onOfferAccepted: (data) {
  //       debugPrint('[ParcelController] 🤝 parcel:offer:accepted → $data');
  //       final driverId = data['driverId']?.toString() ?? '';
  //       if (driverId.isNotEmpty) {
  //         selectedDriver.value =
  //             availableDrivers.firstWhereOrNull((d) => d.id == driverId);
  //       }
  //       deliveryStatus.value = ParcelDeliveryStatus.driverSelected;
  //     },
  //
  //     // ── Live location ──────────────────────────────────────────────────────
  //     onLocationUpdated: (data) {
  //       final lat = (data['lat'] as num?)?.toDouble();
  //       final lng = (data['lng'] as num?)?.toDouble();
  //       if (lat != null && lng != null) {
  //         final latLng = LatLng(lat, lng);
  //         driverLiveLocation.value = latLng;
  //         _updateDriverMarker(latLng);
  //       }
  //     },
  //
  //     // ── Picked up ──────────────────────────────────────────────────────────
  //     onPickedUp: (data) {
  //       debugPrint('[ParcelController] 📦 parcel:picked_up → $data');
  //       deliveryStatus.value = ParcelDeliveryStatus.pickedUp;
  //       Get.snackbar('Parcel Picked Up', 'Your parcel is with the driver.',
  //           snackPosition: SnackPosition.TOP);
  //     },
  //
  //     // ── In transit ─────────────────────────────────────────────────────────
  //     onInTransit: (data) {
  //       debugPrint('[ParcelController] 🚚 parcel:in_transit → $data');
  //       deliveryStatus.value = ParcelDeliveryStatus.inTransit;
  //       Get.snackbar('On The Way!', 'Your parcel is heading to destination.',
  //           snackPosition: SnackPosition.TOP);
  //     },
  //
  //     // ── Delivered ──────────────────────────────────────────────────────────
  //     onDelivered: (data) {
  //       debugPrint('[ParcelController] ✅ parcel:delivered → $data');
  //       deliveryStatus.value = ParcelDeliveryStatus.delivered;
  //       Get.snackbar('Delivered!', 'Your parcel has been delivered successfully.',
  //           snackPosition: SnackPosition.TOP,
  //           duration: const Duration(seconds: 5));
  //     },
  //
  //     // ── Error ──────────────────────────────────────────────────────────────
  //     onError: (data) {
  //       debugPrint('[ParcelController] ❌ parcel:error → $data');
  //       Get.snackbar('Error', data['message']?.toString() ?? 'Socket error',
  //           snackPosition: SnackPosition.BOTTOM);
  //     },
  //   );
  //
  //   debugPrint('[ParcelController] ✅ Parcel callbacks registered');
  // }

  // ───────────────────────────────────────────────────────────────────────────
  // DRIVER HELPERS
  // ───────────────────────────────────────────────────────────────────────────

  void _registerParcelCallbacks() {
    _userSocket.registerParcelCallbacks(
      requestId: parcelRequestId.value,

      // ───────────────── DRIVER OFFER ─────────────────
      onDriverOffer: (data) {
        debugPrint('[ParcelController] 🚖 parcel:driver:offer → $data');

        final driver = _driverFromSocketData(data);

        if (driver == null) return;

        _upsertDriver(driver);

        searchingState.value = SearchingState.found;
        deliveryStatus.value = ParcelDeliveryStatus.driverFound;
      },

      // ───────────────── DRIVER SELECTED ─────────────────
      onDriverSelected: (data) {
        debugPrint('[ParcelController] ✅ parcel:driver:selected → $data');

        final driverId = data['driverId']?.toString() ?? '';

        if (driverId.isNotEmpty) {
          selectedDriver.value = availableDrivers.firstWhereOrNull(
                (d) => d.id == driverId,
          );
        }

        deliveryStatus.value = ParcelDeliveryStatus.driverSelected;
      },

      // ───────────────── REQUEST CANCELLED ─────────────────
      onRequestCancelled: (data) {
        debugPrint(
            '[ParcelController] 🚫 parcel:request:cancelled → $data');

        deliveryStatus.value = ParcelDeliveryStatus.cancelled;

        showAppToast('Request Cancelled,${data['message']?.toString() ??
            'Parcel request cancelled'}');
        // Get.snackbar(
        //   'Request Cancelled',
        //   data['message']?.toString() ??
        //       'Parcel request cancelled',
        //   snackPosition: SnackPosition.TOP,
        // );
      },

      // ───────────────── OFFERS UPDATE ─────────────────
      onOffersUpdate: (data) {
        debugPrint(
            '[ParcelController] 💰 parcel:offers:update → $data');

        final driverId = data['driverId']?.toString() ?? '';
        final type = data['type']?.toString() ?? '';
        final price = (data['price'] as num?)?.toDouble();

        if (driverId.isEmpty) return;

        DriverModel buildDriver() => DriverModel(
          id: driverId,
          name: data['driverName']?.toString() ??
              'Nearby Driver',
          vehicleModel:
          data['vehicleModel']?.toString() ??
              'Delivery Vehicle',
          vehicleNumber:
          data['vehicleNumber']?.toString() ?? '—',
          rating:
          (data['rating'] as num?)?.toDouble() ??
              4.5,
          totalRides:
          (data['totalRides'] as num?)?.toInt() ??
              0,
          photoUrl:
          data['photoUrl']?.toString() ?? '',
          location: currentLocation.value,
          eta: (data['eta'] as num?)?.toInt() ?? 5,
          isPlatinum: data['isPlatinum'] == true, vehicleType: 'economy',
        );

        // ACCEPTED
        if (type == 'accepted') {
          final acceptedPrice = price ?? fare.value;

          _upsertDriver(buildDriver());

          driverCounterOffers[driverId] = acceptedPrice;

          availableDrivers.refresh();
          driverCounterOffers.refresh();

          searchingState.value = SearchingState.found;
          deliveryStatus.value =
              ParcelDeliveryStatus.driverFound;

          showAppToast('🚗 Driver Accepted,${data['driverName'] ?? 'Driver'} accepted ₹${acceptedPrice.toStringAsFixed(0)}');
          // Get.snackbar(
          //   '🚗 Driver Accepted',
          //   '${data['driverName'] ?? 'Driver'} accepted ₹${acceptedPrice.toStringAsFixed(0)}',
          //   snackPosition: SnackPosition.TOP,
          //   backgroundColor: Colors.green.shade600,
          //   colorText: Colors.white,
          //   duration: const Duration(seconds: 3),
          //   margin: const EdgeInsets.all(12),
          //   borderRadius: 12,
          // );

          return;
        }

        // COUNTER
        if (type == 'counter') {
          if (price == null) return;

          _upsertDriver(buildDriver());

          driverCounterOffers[driverId] = price;

          availableDrivers.refresh();
          driverCounterOffers.refresh();

          searchingState.value = SearchingState.found;
          deliveryStatus.value =
              ParcelDeliveryStatus.driverFound;

          showAppToast('💰 Counter Offer,${data['driverName'] ?? 'Driver'} offered ₹${price.toStringAsFixed(0)}');
          // Get.snackbar(
          //   '💰 Counter Offer',
          //   '${data['driverName'] ?? 'Driver'} offered ₹${price.toStringAsFixed(0)}',
          //   snackPosition: SnackPosition.TOP,
          //   backgroundColor: Colors.orange.shade600,
          //   colorText: Colors.white,
          //   duration: const Duration(seconds: 4),
          //   margin: const EdgeInsets.all(12),
          //   borderRadius: 12,
          // );

          return;
        }

        // REJECTED
        if (type == 'rejected') {
          availableDrivers.removeWhere(
                (d) => d.id == driverId,
          );

          driverCounterOffers.remove(driverId);

          availableDrivers.refresh();

          showAppToast('Offer Rejected,Driver rejected your offer');
          // Get.snackbar(
          //   'Offer Rejected',
          //   'Driver rejected your offer',
          //   snackPosition: SnackPosition.BOTTOM,
          // );

          return;
        }
      },

      // ───────────────── OFFER ACCEPTED ─────────────────
      onOfferAccepted: (data) {
        debugPrint(
            '[ParcelController] 🤝 parcel:offer:accepted → $data');

        final driverId = data['driverId']?.toString() ?? '';

        if (driverId.isNotEmpty) {
          selectedDriver.value = availableDrivers
              .firstWhereOrNull(
                (d) => d.id == driverId,
          );
        }

        deliveryStatus.value =
            ParcelDeliveryStatus.driverSelected;
      },

      // ───────────────── LOCATION UPDATED ─────────────────
      onLocationUpdated: (data) {
        final lat = (data['lat'] as num?)?.toDouble();
        final lng = (data['lng'] as num?)?.toDouble();

        if (lat != null && lng != null) {
          final latLng = LatLng(lat, lng);

          driverLiveLocation.value = latLng;

          _updateDriverMarker(latLng);
        }
      },

      // ───────────────── PICKED UP ─────────────────
      onPickedUp: (data) {
        debugPrint('[ParcelController] 📦 picked_up → $data');

        deliveryStatus.value =
            ParcelDeliveryStatus.pickedUp;

        showAppToast('Parcel Picked Up,Your parcel is now with the driver');
        // Get.snackbar(
        //   'Parcel Picked Up',
        //   'Your parcel is now with the driver',
        //   snackPosition: SnackPosition.TOP,
        // );
      },

      // ───────────────── IN TRANSIT ─────────────────
      onInTransit: (data) {
        debugPrint(
            '[ParcelController] 🚚 in_transit → $data');

        deliveryStatus.value =
            ParcelDeliveryStatus.inTransit;

        showAppToast('On The Way,Your parcel is heading to destination');
        // Get.snackbar(
        //   'On The Way',
        //   'Your parcel is heading to destination',
        //   snackPosition: SnackPosition.TOP,
        // );
      },

      // ───────────────── DELIVERED ─────────────────
      onDelivered: (data) {
        debugPrint('[ParcelController] ✅ delivered → $data');

        deliveryStatus.value =
            ParcelDeliveryStatus.delivered;

        showAppToast('Delivered Successfully,Your parcel has been delivered');
        // Get.snackbar(
        //   'Delivered Successfully',
        //   'Your parcel has been delivered',
        //   snackPosition: SnackPosition.TOP,
        //   duration: const Duration(seconds: 5),
        // );

        // OPTIONAL COMPLETION SCREEN
        Get.off(
              () => ParcelCompletionScreen(
            driverName:
            selectedDriver.value?.name ?? 'Driver',
            driverPhoto:
            selectedDriver.value?.photoUrl ?? '',
            fare: getDriverDisplayPrice(
              selectedDriver.value?.id ?? '',
            ).toStringAsFixed(0),
            pickup:
            order.value.pickup?.address ?? '',
            drop:
            order.value.dropoff?.address ?? '',
          ),
          transition: Transition.upToDown,
          duration: const Duration(milliseconds: 400),
        );
      },

      // ───────────────── ERROR ─────────────────
      onError: (data) {
        debugPrint('[ParcelController] ❌ error → $data');

        showAppToast('Error,${data['message']?.toString() ??
            'Socket error'}');
        // Get.snackbar(
        //   'Error',
        //   data['message']?.toString() ??
        //       'Socket error',
        //   snackPosition: SnackPosition.BOTTOM,
        // );
      },

      // ───────────────── NEW : PARCEL CONFIRMED ─────────────────
      onParcelConfirmed: (data) {
        debugPrint(
            '[ParcelController] 🎉 parcel:confirmed → $data');

        final pid = data['parcelId']?.toString() ?? '';

        if (pid.isNotEmpty) {
          parcelId.value = pid;
        }

        searchingState.value = SearchingState.found;

        deliveryStatus.value =
            ParcelDeliveryStatus.driverSelected;

        // SET DRIVER
        final driverId = data['driverId']?.toString() ?? '';

        if (driverId.isNotEmpty) {
          selectedDriver.value =
              availableDrivers.firstWhereOrNull(
                    (d) => d.id == driverId,
              );

        }
        _registerParcelCallbacks();

        showAppToast('Driver Confirmed,Driver assigned successfully');
        // Get.snackbar(
        //   'Driver Confirmed',
        //   'Driver assigned successfully',
        //   snackPosition: SnackPosition.TOP,
        //   backgroundColor: Colors.green,
        //   colorText: Colors.white,
        // );

        // NAVIGATE OTP SCREEN
        Get.to(
              () => ParcelOtpScreen(
            confirmed: ParcelConfirmedData.fromSocket({
              ...data,
              'driverName':
              selectedDriver.value?.name ??
                  data['driverName'] ??
                  'Driver',
              'driverPhoto':
              selectedDriver.value?.photoUrl ??
                  '',
              'vehicleModel':
              selectedDriver.value?.vehicleModel ??
                  '',
              'vehicleNumber':
              selectedDriver.value?.vehicleNumber ??
                  '',
              'rating':
              selectedDriver.value?.rating ??
                  4.8,
              'eta':
              selectedDriver.value?.eta ?? 5,
            }),
          ),
          transition: Transition.rightToLeft,
          duration: const Duration(milliseconds: 300),
        );
      },

      // ───────────────── NEW : DRIVER ARRIVED ─────────────────
      onDriverArrived: (data) {
        debugPrint(
            '[ParcelController] 📍 driver:arrived → $data');

        showAppToast('🚗 Driver Arrived,Your driver reached pickup location');
        // Get.snackbar(
        //   '🚗 Driver Arrived',
        //   'Your driver reached pickup location',
        //   snackPosition: SnackPosition.TOP,
        //   backgroundColor: const Color(0xFFFF9800),
        //   colorText: Colors.white,
        //   duration: const Duration(seconds: 5),
        //   margin: const EdgeInsets.all(12),
        //   borderRadius: 12,
        //   icon: const Icon(
        //     Icons.location_on,
        //     color: Colors.white,
        //   ),
        // );
      },
    );

    debugPrint(
        '[ParcelController] ✅ Parcel callbacks registered');
  }
  void _upsertDriver(DriverModel driver) {
    final idx = availableDrivers.indexWhere((d) => d.id == driver.id);
    if (idx == -1) {
      availableDrivers.add(driver);
    } else {
      availableDrivers[idx] = driver;
    }
    availableDrivers.refresh();
  }

  DriverModel? _driverFromSocketData(Map<String, dynamic> data) {
    try {
      final loc = data['location'] as Map?;
      return DriverModel(
        id:            data['driverId']?.toString()      ?? '',
        name:          data['driverName']?.toString()    ?? 'Driver',
        vehicleModel:  data['vehicleModel']?.toString()  ?? '',
        vehicleNumber: data['vehicleNumber']?.toString() ?? '',
        rating:        (data['rating']     as num?)?.toDouble() ?? 4.5,
        totalRides:    (data['totalRides'] as num?)?.toInt()    ?? 0,
        photoUrl:      data['photoUrl']?.toString() ?? '',
        location: LatLng(
          (loc?['lat'] as num?)?.toDouble() ?? currentLocation.value.latitude,
          (loc?['lng'] as num?)?.toDouble() ?? currentLocation.value.longitude,
        ),
        eta:        (data['eta'] as num?)?.toInt() ?? 5,
        isPlatinum: data['isPlatinum'] == true, vehicleType: '',
      );
    } catch (e) {
      debugPrint('[ParcelController] ❌ Failed to parse driver: $e');
      return null;
    }
  }

  double getDriverDisplayPrice(String driverId) =>
      driverCounterOffers[driverId] ?? fare.value;

  bool driverHasCounter(String driverId) =>
      driverCounterOffers.containsKey(driverId) &&
          driverCounterOffers[driverId] != fare.value;

  // ───────────────────────────────────────────────────────────────────────────
  // LOCATION
  // ───────────────────────────────────────────────────────────────────────────

  Future<void> _initLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) return;
      }
      if (perm == LocationPermission.deniedForever) return;
      final pos    = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final latLng = LatLng(pos.latitude, pos.longitude);
      currentLocation.value = latLng;
      mapCenter.value       = latLng;
      await _resolveAddress(latLng);
    } catch (e) {
      debugPrint('[ParcelController] ❌ Location error: $e');
    }
  }

  Future<void> goToCurrentLocation() async {
    await _initLocation();
    mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
          CameraPosition(target: currentLocation.value, zoom: 15)),
    );
  }

  void onMapCameraMove(CameraPosition pos) {
    mapCenter.value        = pos.target;
    mapPinnedAddress.value = 'Locating...';
    _addressDebounce?.cancel();
    _addressDebounce = Timer(
      const Duration(milliseconds: 600),
          () => _resolveAddress(pos.target),
    );
  }

  Future<void> _resolveAddress(LatLng latLng) async {
    isResolvingAddress.value = true;
    try {
      final placemarks =
      await placemarkFromCoordinates(latLng.latitude, latLng.longitude);
      if (placemarks.isNotEmpty) {
        final p     = placemarks.first;
        final parts = [p.name, p.subLocality, p.locality]
            .where((s) => s != null && s.isNotEmpty)
            .toList();
        mapPinnedAddress.value = parts.join(', ');
      }
    } catch (_) {
      mapPinnedAddress.value = 'Unknown location';
    } finally {
      isResolvingAddress.value = false;
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // ORDER SETTERS
  // ───────────────────────────────────────────────────────────────────────────

  Future<void> confirmPickupFromMap() async {
    final address = mapPinnedAddress.value;
    order.value.pickup = ParcelLocation(
      address:      address,
      shortAddress: address.split(',').take(2).join(','),
      latLng:       mapCenter.value,
    );
    pickupAddress.value = address;
    order.refresh();
  }

  Future<void> confirmDropoffFromMap() async {
    final address = mapPinnedAddress.value;
    order.value.dropoff = ParcelLocation(
      address:      address,
      shortAddress: address.split(',').take(2).join(','),
      latLng:       mapCenter.value,
    );
    dropoffAddress.value = address;
    order.refresh();
    await _buildPolyline();
  }

  Future<ParcelLocation?> searchAndSelectLocation(String query) async {
    try {
      final locations = await locationFromAddress(query);
      if (locations.isEmpty) return null;
      final loc        = locations.first;
      final latLng     = LatLng(loc.latitude, loc.longitude);
      final placemarks =
      await placemarkFromCoordinates(loc.latitude, loc.longitude);
      String address = query;
      if (placemarks.isNotEmpty) {
        final p     = placemarks.first;
        final parts = [p.name, p.subLocality, p.locality, p.administrativeArea]
            .where((s) => s != null && s.isNotEmpty)
            .toList();
        address = parts.join(', ');
      }
      return ParcelLocation(
        address:      address,
        shortAddress: address.split(',').take(2).join(','),
        latLng:       latLng,
      );
    } catch (e) {
      debugPrint('[ParcelController] ❌ searchAndSelectLocation error: $e');
      return null;
    }
  }

  // Add this to ParcelController
  void declineDriver(String driverId) {
    if (parcelRequestId.value.isEmpty) return;
    _userSocket.parcelEmitDeclineDriver(
      requestId: parcelRequestId.value,
      driverId:  driverId,
    );
    // Remove from local list so the card disappears
    availableDrivers.removeWhere((d) => d.id == driverId);
    driverCounterOffers.remove(driverId);
    availableDrivers.refresh();
  }

  void setPickup(ParcelLocation loc) {
    order.value.pickup  = loc;
    pickupAddress.value = loc.address;
    order.refresh();
  }

  void setDropoff(ParcelLocation loc) {
    order.value.dropoff  = loc;
    dropoffAddress.value = loc.address;
    order.refresh();
    _buildPolyline();
  }

  void setSenderReceiver(SenderReceiverDetails details) {
    order.value.senderReceiver = details;
    order.refresh();
  }

  void setSchedule({bool now = true, DateTime? time}) {
    isNow.value               = now;
    scheduledTime.value       = time;
    order.value.isNow         = now;
    order.value.scheduledTime = time;
    order.refresh();
  }

  void setParcelType(String type)  => parcelType.value  = type;
  void setParcelWeight(double w)   => parcelWeight.value = w;
  void setVehicleType(String type) => vehicleType.value  = type;

  void setComment(String c) {
    comment.value       = c;
    order.value.comment = c;
  }

  void increaseFare() { fare.value += 10; order.value.fare = fare.value; }
  void decreaseFare() {
    if (fare.value >= 10) { fare.value -= 10; order.value.fare = fare.value; }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // MAP / POLYLINE
  // ───────────────────────────────────────────────────────────────────────────

  Future<void> _buildPolyline() async {
    final pickup  = order.value.pickup;
    final dropoff = order.value.dropoff;
    if (pickup == null || dropoff == null) return;

    final points = _createSmoothCurve(pickup.latLng, dropoff.latLng);

    polylines.value = {
      Polyline(
        polylineId: const PolylineId('curve_route'),
        points:    points,
        color:     Colors.blue.shade700,
        width:     6,
        startCap:  Cap.roundCap,
        endCap:    Cap.roundCap,
        jointType: JointType.round,
      ),
    };

    markers.value = {
      Marker(
        markerId: const MarkerId('pickup'),
        position: pickup.latLng,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      ),
      Marker(
        markerId: const MarkerId('dropoff'),
        position: dropoff.latLng,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ),
    };

    _fitCamera(pickup.latLng, dropoff.latLng);
  }

  List<LatLng> _createSmoothCurve(LatLng start, LatLng end) {
    final List<LatLng> points = [];
    final midLat = (start.latitude  + end.latitude)  / 2;
    final midLng = (start.longitude + end.longitude) / 2;
    final dx     = end.latitude  - start.latitude;
    final dy     = end.longitude - start.longitude;
    final length = sqrt(dx * dx + dy * dy);
    if (length == 0) return [start, end];
    final normX       = -dy / length;
    final normY       =  dx / length;
    final curveFactor = min(max(length * 0.15, 0.005), 0.03);
    final controlPoint = LatLng(
      midLat + normX * curveFactor,
      midLng + normY * curveFactor,
    );
    for (double t = 0; t <= 1; t += 0.02) {
      final lat = pow(1 - t, 2) * start.latitude
          + 2 * (1 - t) * t * controlPoint.latitude
          + pow(t, 2) * end.latitude;
      final lng = pow(1 - t, 2) * start.longitude
          + 2 * (1 - t) * t * controlPoint.longitude
          + pow(t, 2) * end.longitude;
      points.add(LatLng(lat.toDouble(), lng.toDouble()));
    }
    return points;
  }

  void _fitCamera(LatLng start, LatLng end) {
    mapController?.animateCamera(CameraUpdate.newLatLngBounds(
      LatLngBounds(
        southwest: LatLng(min(start.latitude, end.latitude),
            min(start.longitude, end.longitude)),
        northeast: LatLng(max(start.latitude, end.latitude),
            max(start.longitude, end.longitude)),
      ),
      80,
    ));
  }

  void _updateDriverMarker(LatLng driverLatLng) {
    final rest = markers.where((m) => m.markerId.value != 'driver').toSet();
    rest.add(Marker(
      markerId:   const MarkerId('driver'),
      position:   driverLatLng,
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      infoWindow: InfoWindow(title: selectedDriver.value?.name ?? 'Driver'),
    ));
    markers.assignAll(rest);
  }

  // ───────────────────────────────────────────────────────────────────────────
  // MAIN FLOW
  // ───────────────────────────────────────────────────────────────────────────

  Future<void> findDriver() async {
    debugPrint('[ParcelController] 🔍 findDriver()');
    searchingState.value = SearchingState.searching;
    deliveryStatus.value = ParcelDeliveryStatus.searching;
    await _submitParcelRequest();
  }

  Future<void> _submitParcelRequest() async {
    if (order.value.pickup == null || order.value.dropoff == null) {
      submissionError.value = 'Pickup and drop-off locations are required.';
      searchingState.value  = SearchingState.idle;
      deliveryStatus.value  = ParcelDeliveryStatus.idle;
      return;
    }

    isSubmitting.value    = true;
    submissionError.value = '';

    final userId = AppConfig.pref.getString("user_id").toString();

    final payload = ParcelRequestPayload(
      pickupAddress: order.value.pickup!.address,
      pickupLat:     order.value.pickup!.latLng.latitude,
      pickupLng:     order.value.pickup!.latLng.longitude,
      dropAddress:   order.value.dropoff!.address,
      dropLat:       order.value.dropoff!.latLng.latitude,
      dropLng:       order.value.dropoff!.latLng.longitude,
      parcelType:    parcelType.value,
      weight:        parcelWeight.value,
      description:   comment.value.isEmpty ? 'No description' : comment.value,
      vehicleType:   vehicleType.value,
      customerPrice: fare.value,
      isScheduled:   !isNow.value,
      scheduledFor:  isNow.value ? null : scheduledTime.value,
    );

    debugPrint('[API] 📤 POST /api/v1/parcel/requests — customerId: $userId');

    final response = await ParcelApiService.createParcelRequest(
      customerId: userId,
      payload:    payload,
    );

    isSubmitting.value = false;

    if (response.success) {
      final requestId = response.requestId?.isNotEmpty == true
          ? response.requestId!
          : (response.data?['data']?['request']?['requestId'] as String? ?? '');

      parcelRequestId.value = requestId;
      deliveryStatus.value  = ParcelDeliveryStatus.requested;

      if (parcelRequestId.value.isEmpty) {
        submissionError.value = 'Missing request ID from server.';
        searchingState.value  = SearchingState.idle;
        deliveryStatus.value  = ParcelDeliveryStatus.idle;
        return;
      }

      debugPrint('[ParcelController] ✅ requestId: ${parcelRequestId.value}');

      // Re-register callbacks now that we have the real requestId
      _registerParcelCallbacks();
      _emitOfferCreate();
    } else {
      submissionError.value = response.error ?? 'Something went wrong.';
      searchingState.value  = SearchingState.idle;
      deliveryStatus.value  = ParcelDeliveryStatus.idle;
      showAppToast(response.error ?? 'Failed to submit parcel request.');
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // EMIT ACTIONS
  // ───────────────────────────────────────────────────────────────────────────

  void _emitOfferCreate() {
    if (parcelRequestId.value.isEmpty) return;
    debugPrint('[ParcelController] 📡 parcel:offer:create → ${parcelRequestId.value}');
    _userSocket.parcelEmitOfferCreate(parcelRequestId.value, fare.value);
  }

  void selectDriver(DriverModel driver) {
    selectedDriver.value = driver;
    if (parcelRequestId.value.isNotEmpty) {
      _userSocket.parcelEmitSelectDriver(
        requestId: parcelRequestId.value,
        driverId:  driver.id,
      );
    }
    deliveryStatus.value = ParcelDeliveryStatus.driverSelected;
  }

  void counterOffer(double newPrice) {
    if (parcelRequestId.value.isEmpty) return;
    fare.value = newPrice;
    _userSocket.parcelEmitCounterOffer(
      requestId: parcelRequestId.value,
      price:     newPrice,
    );
  }

  void acceptOffer() {
    if (parcelRequestId.value.isEmpty) return;
    _userSocket.parcelEmitAcceptOffer(parcelRequestId.value);
  }

  void sendLocationUpdate({required double lat, required double lng}) {
    if (parcelRequestId.value.isEmpty) return;
    _userSocket.parcelEmitLocationUpdate(
      requestId: parcelRequestId.value,
      parcelId: parcelId.value,
      lat:       lat,
      lng:       lng,
    );
  }

  void markPickedUp() {
    if (_activeId.isEmpty) return;
    _userSocket.parcelEmitPickup(_activeId);
    deliveryStatus.value = ParcelDeliveryStatus.pickedUp;
  }

  void markInTransit() {
    if (_activeId.isEmpty) return;
    _userSocket.parcelEmitInTransit(_activeId);
    deliveryStatus.value = ParcelDeliveryStatus.inTransit;
  }

  void markDelivered() {
    if (_activeId.isEmpty) return;
    _userSocket.parcelEmitDelivered(_activeId);
    deliveryStatus.value = ParcelDeliveryStatus.delivered;
  }

  void cancelSearch({String reason = 'Changed mind'}) {
    if (parcelRequestId.value.isNotEmpty) {
      _userSocket.parcelEmitConfirmBeforeCancelRequest(
        requestId: parcelRequestId.value,
        reason:    reason,
      );
    }
    searchingState.value = SearchingState.cancelled;
    deliveryStatus.value = ParcelDeliveryStatus.cancelled;
    availableDrivers.clear();
    selectedDriver.value = null;
    driverCounterOffers.clear();
  }

  void cancelOrder({String reason = 'Changed mind'}) {
    cancelSearch(reason: reason);
    order.value              = ParcelOrder();
    pickupAddress.value      = '';
    dropoffAddress.value     = '';
    fare.value               = 0;
    comment.value            = '';
    parcelRequestId.value    = '';
    parcelId.value           = '';
    polylines.clear();
    markers.clear();
    polylinePoints.clear();
    driverLiveLocation.value = null;
    deliveryStatus.value     = ParcelDeliveryStatus.idle;
    searchingState.value     = SearchingState.idle;
    driverCounterOffers.clear();
    _userSocket.clearParcelCallbacks();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // HELPERS
  // ───────────────────────────────────────────────────────────────────────────

  String get _activeId =>
      parcelId.value.isNotEmpty ? parcelId.value : parcelRequestId.value;

  String get customerId => AppConfig.pref.getString("user_id").toString();

  bool get hasPickup  => order.value.pickup  != null;
  bool get hasDropoff => order.value.dropoff != null;
  bool get hasRoute   => hasPickup && hasDropoff;
  bool get hasContact =>
      order.value.senderReceiver != null &&
          order.value.senderReceiver!.senderName.isNotEmpty;
}
