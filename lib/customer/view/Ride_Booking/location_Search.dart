import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/customer/controller/ride/controller/whare_to_controller.dart';
import 'package:onpick/customer/view/Ride_Booking/map_picker.dart';
import 'package:onpick/services/places_services.dart';

class LocationSearchScreen extends StatefulWidget {
  final bool isPickup;
  const LocationSearchScreen({super.key, required this.isPickup});

  @override
  State<LocationSearchScreen> createState() => _LocationSearchScreenState();
}

class _LocationSearchScreenState extends State<LocationSearchScreen> {
  final LocationController c = Get.find();
  final TextEditingController searchController = TextEditingController();

  List suggestions = [];
  bool isLoading = false;

  void searchPlaces(String value) async {
    if (value.isEmpty) {
      setState(() => suggestions = []);
      return;
    }

    setState(() => isLoading = true);
    suggestions = await PlacesService.getSuggestions(value);
    setState(() => isLoading = false);
  }

  Future<void> selectPlace(String placeId, String description) async {
    final details = await PlacesService.getPlaceDetails(placeId);
    final location = details["geometry"]["location"];

    final latLng = LatLng(location["lat"], location["lng"]);

    if (widget.isPickup) {
      c.setPickup(description, latLng);
    } else {
      c.setDrop(description, latLng);
    }

    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isPickup ? "Pickup location" : "Drop location"),
      ),
      body: Column(
        children: [
          /// SEARCH FIELD
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: searchController,
              onChanged: searchPlaces,
              decoration: const InputDecoration(
                hintText: "Search location",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),

          /// SELECT ON MAP
          ListTile(
            leading: const Icon(Icons.map),
            title: const Text("Select on map"),
            onTap: () => Get.to(() => MapPickScreen(isPickup: widget.isPickup)),
          ),

          const Divider(),

          /// SUGGESTIONS
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: suggestions.length,
                    itemBuilder: (context, index) {
                      final item = suggestions[index];
                      return ListTile(
                        leading: const Icon(Icons.location_on),
                        title: Text(item["description"]),
                        onTap: () =>
                            selectPlace(item["place_id"], item["description"]),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
