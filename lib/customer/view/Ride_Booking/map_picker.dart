import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:onpick/customer/controller/ride/controller/whare_to_controller.dart';
  
class MapPickScreen extends StatefulWidget {
  final bool isPickup;
  const MapPickScreen({super.key, required this.isPickup});

  @override
  State<MapPickScreen> createState() => _MapPickScreenState();
}

class _MapPickScreenState extends State<MapPickScreen> {
  final LocationController c = Get.find<LocationController>();

  LatLng selectedLatLng = const LatLng(12.9716, 77.5946);
  String address = "Fetching address...";

  Future<void> _updateAddress(LatLng latLng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latLng.latitude,
        latLng.longitude,
      );

      final place = placemarks.first;
      address = "${place.name}, ${place.subLocality}, ${place.locality}";
      setState(() {});
    } catch (e) {
      address = "Selected location";
    }
  }

  @override
  void initState() {
    super.initState();
    _updateAddress(selectedLatLng);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: selectedLatLng,
              zoom: 15,
            ),
            onCameraMove: (pos) {
              selectedLatLng = pos.target;
            },
            onCameraIdle: () {
              _updateAddress(selectedLatLng);
            },
          ),

          /// CENTER PIN
          const Center(
            child: Icon(Icons.location_pin, size: 48, color: Colors.red),
          ),

          /// ADDRESS PREVIEW
          Positioned(
            top: 60,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                address,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),

          /// CONFIRM
          Positioned(
            bottom: 30,
            left: 16,
            right: 16,
            child: ElevatedButton(
              onPressed: () {
                if (widget.isPickup) {
                  c.setPickup(address, selectedLatLng);
                } else {
                  c.setDrop(address, selectedLatLng);
                }
                Get.back();
               
              },
              child: const Text("Confirm Location"),
            ),
          ),
        ],
      ),
    );
  }
}