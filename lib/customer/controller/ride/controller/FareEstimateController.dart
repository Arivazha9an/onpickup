import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

class BookingSummaryController extends GetxController {
  // Text Controllers
  final pickupController = TextEditingController();
  final dropoffController = TextEditingController();

  // Editing toggles
  var isPickupEditing = false.obs;
  var isDropoffEditing = false.obs;
  var isPickupDateEditing = false.obs;
  var isDropoffDateEditing = false.obs;

  // Location vars
  final RxBool isLoadingLocation = false.obs;
  final RxString pickupAddress = ''.obs;

  // Dates
  final Rx<DateTime> pickupDateTime = DateTime.now().obs;
  final Rx<DateTime?> dropoffDateTime = Rx<DateTime?>(null);

  // Fare values (static as required)
  final double baseFare = 150.00;
  final double taxes = 25.50;
  final double insurance = 30.00;

  @override
  void onInit() {
    super.onInit();
    pickupDateTime.value = DateTime.now();
    autoFetchLocation();
  }

  Future<void> autoFetchLocation() async {
    try {
      isLoadingLocation.value = true;

      bool enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        pickupAddress.value = "Location Disabled";
        pickupController.text = pickupAddress.value;
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        pickupAddress.value = "Permission Denied";
        pickupController.text = pickupAddress.value;
        return;
      }

      Position pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      List<Placemark> places = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );

      if (places.isNotEmpty) {
        Placemark p = places.first;
        String addr =
            "${p.street ?? ''}, ${p.locality ?? ''}, ${p.country ?? ''}"
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim();

        pickupAddress.value = addr;
        pickupController.text = addr;
      }
    } catch (e) {
      pickupAddress.value = "Unable to fetch location";
      pickupController.text = pickupAddress.value;
    } finally {
      isLoadingLocation.value = false;
    }
  }

  Future<void> pickDateTime(BuildContext ctx, bool isPickup) async {
    DateTime initial = isPickup
        ? pickupDateTime.value
        : dropoffDateTime.value ?? pickupDateTime.value;

    DateTime? date = await showDatePicker(
      context: ctx,
      initialDate: initial,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null) return;

    TimeOfDay? time = await showTimePicker(
      context: ctx,
      initialTime: TimeOfDay.now(),
    );

    if (time == null) return;

    final dt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    if (isPickup) {
      pickupDateTime.value = dt;
    } else {
      dropoffDateTime.value = dt;
    }
  }

  double get totalFare => baseFare + taxes + insurance;

  String get totalDuration {
    if (dropoffDateTime.value == null) return "--";
    final diff = dropoffDateTime.value!.difference(pickupDateTime.value);
    if (diff.inDays > 0) return "${diff.inDays} Days";
    return "${diff.inHours} Hours";
  }
}

class FareEstimationController extends GetxController {
  // Approximate conversion rate (you might want to fetch this from an API for real-time rates)
  static const double INR_TO_USD = 1; // 1 INR = 0.012 USD (approximate)

  static Future<Map<String, dynamic>> getFareEstimate({
    required LatLng pickupLatLng,
    required LatLng destinationLatLng,
  }) async {
    try {
      // ── Calculate estimated distance (km) and time (min) ──
      final distanceMeters = Geolocator.distanceBetween(
        pickupLatLng.latitude,
        pickupLatLng.longitude,
        destinationLatLng.latitude,
        destinationLatLng.longitude,
      );
      final estimatedDistance = (distanceMeters / 1000).round(); // km
      final estimatedTime = ((distanceMeters / 1000) / 0.4)
          .round(); // min at ~24km/h avg

      final body = {
        "pickupLat": pickupLatLng.latitude,
        "pickupLng": pickupLatLng.longitude,
        "destinationLat": destinationLatLng.latitude,
        "destinationLng": destinationLatLng.longitude,
        "estimatedTime": estimatedTime,
        "estimatedDistance": estimatedDistance,
      };

      print("Fare Estimate Request Body: ${jsonEncode(body)}");

      final response = await AppConfig.post(
        ApiServices.baseUrl,
        "/api/v1/ride/requests/estimate",
        body: body,
      );

      print("Fare Estimate Response Status: ${response.statusCode}");
      print("Fare Estimate Response Body: $response");

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {"success": true, "data": response.data};
      } else {
        return {
          "success": false,
          "message": "Failed to get fare estimate: ${response.data}",
        };
      }
    } catch (e) {
      print("Error getting fare estimate: $e");
      return {"success": false, "message": "Error: $e"};
    }
  }

  // Helper function to convert INR to USD
  static double convertToUSD(num inrAmount) {
    return (inrAmount * INR_TO_USD);
  }

  // Helper function to format currency
  static String formatUSD(num inrAmount) {
    final usd = convertToUSD(inrAmount);
    return "\$${usd.toStringAsFixed(2)}";
  }

  static Future<Map<String, dynamic>> bookRide({
    required String vehicleType,
    required List<double> pickupCoordinates,
    required String pickupAddress,
    required List<double> destinationCoordinates,
    required String destinationAddress,
    String paymentMethod = 'cash',
    List<Map<String, dynamic>> waypoints = const [],
    bool isScheduled = false,
    String? customerNotes,
    required double fare,
  }) async {
    try {
      final userId = AppConfig.pref.getString("user_id");

      // ── Calculate estimated distance (km) and time (min) ──
      // pickupCoordinates = [lng, lat], so index 1 = lat, 0 = lng
      final distanceMeters = Geolocator.distanceBetween(
        pickupCoordinates[1], // pickup lat
        pickupCoordinates[0], // pickup lng
        destinationCoordinates[1], // dest lat
        destinationCoordinates[0], // dest lng
      );
      final estimatedDistance = (distanceMeters / 1000).round(); // km
      final estimatedTime = ((distanceMeters / 1000) / 0.4).round(); // min

      final requestBody = {
        "customerId": userId,
        "vehicleType": vehicleType.toLowerCase(),
        "pickup": {
          "address": pickupAddress,
          "location": {
            "type": "Point",
            "coordinates": [pickupCoordinates[0], pickupCoordinates[1]],
          },
        },
        "destination": {
          "address": destinationAddress,
          "location": {
            "type": "Point",
            "coordinates": [
              destinationCoordinates[0],
              destinationCoordinates[1],
            ],
          },
        },
        "customerOfferedFare": fare.toInt(),
        "paymentMethod": paymentMethod,
        "estimatedTime": estimatedTime,
        "estimatedDistance": estimatedDistance,
      };

      if (customerNotes != null && customerNotes.isNotEmpty) {
        requestBody["customerNotes"] = customerNotes;
      }

      print("Book Ride Request Body: ${jsonEncode(requestBody)}");

      final response = await AppConfig.post(
        ApiServices.baseUrl,
        "/api/v1/ride/requests",
        body: requestBody,
      );

      print('Status Code: ${response.statusCode}');
      print('Response Data: ${response.data}');

      final responseData = response.data;

      // ✅ SUCCESS
      if (response.statusCode == 200 || response.statusCode == 201) {
        return responseData;
      }

      // ❌ ERROR → Show exact backend message
      throw Exception(
        responseData != null && responseData['message'] != null
            ? responseData['message']
            : "Something went wrong",
      );
    } catch (e) {
      print('Error booking ride: $e');
      throw Exception(e.toString().replaceAll("Exception: ", ""));
    }
  }
}
