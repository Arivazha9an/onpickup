import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/controller/ride/tripDetail_controller.dart';

class TripDetailsScreen extends StatelessWidget {
  final String rideId;
  TripDetailsScreen({super.key, required this.rideId});

  final TripDetailsController controller = Get.put(TripDetailsController());

  @override
  Widget build(BuildContext context) {
    controller.fetchTripDetails(rideId);

    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Get.back(),
        ),
        centerTitle: true,
        title: const Text(
          "Trip Details",
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ),

      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final trip = controller.trip.value;
        if (trip == null) {
          return const Center(child: Text("No trip data"));
        }

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: w * 0.05),
          child: Column(
            children: [
              // MAP
              SizedBox(
                height: h * 0.28,
                width: w,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: LatLng(trip.pickupLat, trip.pickupLng),
                      zoom: 15,
                    ),
                    markers: {
                      Marker(
                        markerId: const MarkerId("pickup"),
                        position: LatLng(trip.pickupLat, trip.pickupLng),
                      ),
                      Marker(
                        markerId: const MarkerId("drop"),
                        position: LatLng(trip.dropLat, trip.dropLng),
                      ),
                    },
                    zoomControlsEnabled: false,
                  ),
                ),
              ),

              SizedBox(height: h * 0.02),

              Text(
                "\$${trip.finalFare.toStringAsFixed(0)}",
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),

              Text(
                "Completed on ${trip.createdAt}",
                style: const TextStyle(color: Colors.grey),
              ),

              SizedBox(height: h * 0.025),

              // PICKUP & DROP
              _infoCard(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _address("Pickup", trip.pickupAddress, kPrimaryColor),
                    const SizedBox(height: 16),
                    _address("Drop", trip.dropAddress, Colors.red),
                    const SizedBox(height: 16),
                    tripRow("Trip Duration", "${trip.estimatedDuration} min"),
                    tripRow("Distance", "${trip.estimatedDistance} km"),
                  ],
                ),
              ),

              SizedBox(height: h * 0.02),

              // FARE BREAKDOWN
              _infoCard(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Fare Breakdown",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    tripRow("Base Fare", "\$${trip.baseFare}"),
                    tripRow("Distance Fare", "\$${trip.distanceFare}"),
                    tripRow("Time Fare", "\$${trip.timeFare}"),
                    tripRow("Taxes", "\$${trip.taxes}"),
                    const Divider(),
                    tripRow("Total", "\$${trip.finalFare}", isBold: true),
                  ],
                ),
              ),

              SizedBox(height: h * 0.02),

              _infoCard(tripRow("Payment", trip.paymentMethod.toUpperCase())),

              SizedBox(height: h * 0.04),
            ],
          ),
        );
      }),
    );
  }

  Widget _infoCard(Widget child) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)],
    ),
    child: child,
  );

  Widget _address(String label, String text, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(height: 6),
      Text(text, style: const TextStyle(fontSize: 16)),
    ],
  );

  Widget tripRow(String title, String value, {bool isBold = false}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(title),
      Text(
        value,
        style: TextStyle(
          fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
        ),
      ),
    ],
  );
}
