import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'package:geocoding/geocoding.dart';

class LocationController extends GetxController {
  RxString pickupAddress = "".obs;
  Rx<LatLng?> pickupLatLng = Rx<LatLng?>(null);

  RxString dropAddress = "".obs;
  Rx<LatLng?> dropLatLng = Rx<LatLng?>(null);

  @override
  void onInit() {
    super.onInit();
    // Only auto-fetch if pickup not already set by caller
    if (pickupLatLng.value == null) {
      setCurrentLocation();
    }
  }

  void setPickup(String address, LatLng latLng) {
    pickupAddress.value = address;
    pickupLatLng.value = latLng;
  }

  void setDrop(String address, LatLng latLng) {
    dropAddress.value = address;
    dropLatLng.value = latLng;
  }

  Future<void> setCurrentLocation() async {
    try {
      pickupAddress.value = "Fetching current location...";
      Position pos = await Geolocator.getCurrentPosition();
      List<Placemark> placemarks = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );
      final address = "${placemarks.first.name}, ${placemarks.first.locality}";
      setPickup(address, LatLng(pos.latitude, pos.longitude));
    } catch (e) {
      pickupAddress.value = "Select pickup location";
    }
  }

  void clear() {
    pickupAddress.value = "";
    pickupLatLng.value = null;
    dropAddress.value = "";
    dropLatLng.value = null;
  }
}
