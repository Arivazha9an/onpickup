// lib/screens/parcel/s4_route_confirm_screen.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/Parcel/view/senderReceiverScreen.dart';

import '../../const/colors.dart';
import '../../const/themes.dart';
import '../controller/parcelController.dart';


class RouteConfirmScreen extends StatelessWidget {
  const RouteConfirmScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ParcelController>();
    final sh = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: kParcelBackground,
      body: Column(
        children: [
          // ── Map with Polyline (top 55%) ──────────────────────
          SizedBox(
            height: sh * 0.55,
            child: Stack(
              children: [
                Obx(() => GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: ctrl.order.value.pickup?.latLng ??
                        ctrl.currentLocation.value,
                    zoom: 12,
                  ),
                  onMapCreated: (c) {
                    ctrl.mapController = c;
                  },
                  markers: ctrl.markers,
                  polylines: ctrl.polylines,
                  myLocationEnabled: false,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                  compassEnabled: false,
                )),

                // Top bar overlay
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Get.back(),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: const Icon(Icons.arrow_back,
                                color: kParcelText1, size: 20),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Obx(() => _LocationChip(
                                      dot: kPrimaryColor,
                                      text: ctrl.order.value.pickup
                                          ?.shortAddress ??
                                          'Pickup',
                                    )),
                                    const SizedBox(height: 4),
                                    Obx(() => _LocationChip(
                                      dot: kDropRed,
                                      text: ctrl.order.value.dropoff
                                          ?.shortAddress ??
                                          'Dropoff',
                                    )),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Bottom Info Panel ────────────────────────────────
          Expanded(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Parcel delivery',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: kParcelText1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Review your route before continuing',
                    style: TextStyle(color: kParcelText2, fontSize: 13),
                  ),
                  const SizedBox(height: 20),

                  // Route addresses
                  Obx(() => _RouteItem(
                    dot: kPrimaryColor,
                    label: 'From',
                    address:
                    ctrl.order.value.pickup?.address ?? 'Not set',
                  )),
                  const Padding(
                    padding: EdgeInsets.only(left: 16),
                    child: SizedBox(
                      height: 16,
                      child: VerticalDivider(
                          color: kParcelDivider, thickness: 1.5),
                    ),
                  ),
                  Obx(() => _RouteItem(
                    dot: kDropRed,
                    label: 'To',
                    address:
                    ctrl.order.value.dropoff?.address ?? 'Not set',
                  )),

                  const Spacer(),

                  // Continue button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: () =>
                          Get.to(() => const SenderReceiverScreen()),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryColor,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Continue',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward,
                              color: Colors.white, size: 18),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: MediaQuery.of(context).padding.bottom),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationChip extends StatelessWidget {
  final Color dot;
  final String text;

  const _LocationChip({required this.dot, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 180,
          child: Text(
            text,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: kParcelText1),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _RouteItem extends StatelessWidget {
  final Color dot;
  final String label;
  final String address;

  const _RouteItem(
      {required this.dot, required this.label, required this.address});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 10,
          height: 10,
          margin: const EdgeInsets.only(top: 3),
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontSize: 11,
                      color: kParcelText2,
                      fontWeight: FontWeight.w500)),
              Text(
                address,
                style: const TextStyle(
                    fontSize: 13,
                    color: kParcelText1,
                    fontWeight: FontWeight.w600),
                maxLines: 2,
              ),
            ],
          ),
        ),
      ],
    );
  }
}