import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/customer/controller/ride/controller/FareEstimateController.dart';
import 'package:onpick/customer/view/Ride_Booking/riderSearchingScreen.dart';


class FareBreakdownBottomSheet extends StatefulWidget {
  final Map<String, dynamic> selectedRide;
  final LatLng pickupLatLng;
  final LatLng destinationLatLng; // [longitude, latitude]
  final String pickupAddress;
  final String destinationAddress;
  final String paymentMethod;

  final String? customerNotes; // Optional notes

  const FareBreakdownBottomSheet({
    super.key,
    required this.selectedRide,
    required this.pickupLatLng,
    required this.destinationLatLng,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.paymentMethod,

    this.customerNotes,
  });

  @override
  State<FareBreakdownBottomSheet> createState() =>
      _FareBreakdownBottomSheetState();
}

class _FareBreakdownBottomSheetState extends State<FareBreakdownBottomSheet> {
  bool _isBooking = false;

  final FareEstimationController controller = Get.put(FareEstimationController());

  Future<void> _handleBookRide() async {
    if (_isBooking) return;

    setState(() {
      _isBooking = true;
    });

    try {
      /// 🔍 DEBUG: Request payload
      debugPrint("🚕 BOOK RIDE API HIT");
      debugPrint("Vehicle Type: ${widget.selectedRide['type']}");
      debugPrint("Pickup Address: ${widget.pickupAddress}");
      debugPrint(
          "Pickup Coordinates: ${widget.pickupLatLng.latitude}, ${widget.pickupLatLng.longitude}");
      debugPrint("Destination Address: ${widget.destinationAddress}");
      debugPrint(
          "Destination Coordinates: ${widget.destinationLatLng.latitude}, ${widget.destinationLatLng.longitude}");
      debugPrint("Payment Method: ${widget.paymentMethod}");
      debugPrint("Customer Notes: ${widget.customerNotes}");

      final response = await FareEstimationController.bookRide(
        vehicleType: widget.selectedRide['type'],
        pickupCoordinates: [
          widget.pickupLatLng.latitude,
          widget.pickupLatLng.longitude,
        ],
        pickupAddress: widget.pickupAddress,
        destinationCoordinates: [
          widget.destinationLatLng.latitude,
          widget.destinationLatLng.longitude,
        ],
        destinationAddress: widget.destinationAddress,
        paymentMethod: widget.paymentMethod,
        customerNotes: widget.customerNotes,
        fare: widget.selectedRide['estimatedFare']['finalFare'](),
      );

      /// ✅ DEBUG: Success response
      debugPrint("✅ BOOK RIDE SUCCESS RESPONSE:");
      debugPrint(response.toString());

      if (mounted) {
        Get.back(); // close bottom sheet

        Get.snackbar(
          'Success',
          'Ride booked successfully!',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );

        // ⏳ Go to searching rider page
        Get.off(() =>  SearchingRiderScreen(
          pickupLatLng: widget.pickupLatLng,
          destinationLatLng: widget.destinationLatLng,
          pickupAddress: widget.pickupAddress,
          destinationAddress: widget.destinationAddress,
          selectedRide: widget.selectedRide["type"],
        ));
      }
    } catch (e, stackTrace) {
      /// ❌ DEBUG: Error
      debugPrint("❌ BOOK RIDE FAILED");
      debugPrint("Error: $e");
      debugPrint("StackTrace: $stackTrace");

      if (mounted) {
        Get.snackbar(
          'Booking Failed',
          e.toString().replaceAll('Exception: ', ''),
          backgroundColor: Colors.red,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isBooking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final breakdown = widget.selectedRide['breakdown'];
    final estimatedFare = widget.selectedRide['estimatedFare'];
    final screenWidth = MediaQuery.of(context).size.width;

    // Convert breakdown values to USD
    final baseFareUSD = (breakdown['baseFare'] * 0.012);
    final distanceFareUSD = (breakdown['distanceFare'] * 0.012);
    final timeFareUSD = (breakdown['timeFare'] * 0.012);
    final taxesUSD = (breakdown['taxes'] * 0.012);
    final totalUSD = (estimatedFare['finalFare'] * 0.012);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      height: 50,
                      width: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.grey.shade100,
                        image: DecorationImage(
                          image: AssetImage(widget.selectedRide['image']),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.selectedRide['title'],
                            style: TextStyle(
                              fontSize: screenWidth * 0.05,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            widget.selectedRide['seats'],
                            style: TextStyle(
                              fontSize: screenWidth * 0.035,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Surge indicator
                    if (widget.selectedRide['surgeMultiplier'] > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${widget.selectedRide['surgeMultiplier']}x Surge',
                          style: TextStyle(
                            color: Colors.orange.shade900,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 20),
                const SizedBox(height: 10),

                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.orange.shade200,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: Colors.orange.shade700,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Final fare may increase depending on traffic conditions.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.orange.shade900,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Trip details
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildTripDetail(
                        Icons.straighten,
                        'Distance',
                        widget.selectedRide['distance'],
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        color: Colors.grey.shade300,
                      ),
                      _buildTripDetail(
                        Icons.access_time,
                        'Duration',
                        widget.selectedRide['duration'],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Fare Breakdown Header
                Text(
                  'Fare Breakdown',
                  style: TextStyle(
                    fontSize: screenWidth * 0.045,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                // Breakdown items
                _buildBreakdownItem('Base Fare', baseFareUSD),
                _buildBreakdownItem('Distance Fare', distanceFareUSD),
                _buildBreakdownItem('Time Fare', timeFareUSD),
                _buildBreakdownItem('Taxes & Fees', taxesUSD),

                const Divider(height: 24, thickness: 1),

                // Total
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Fare',
                      style: TextStyle(
                        fontSize: screenWidth * 0.045,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '\$${totalUSD.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: screenWidth * 0.05,
                        fontWeight: FontWeight.bold,
                        color: kPrimaryColor,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Price range
                Center(
                  child: Text(
                    'Estimated range: ${widget.selectedRide['priceRange']}',
                    style: TextStyle(
                      fontSize: screenWidth * 0.035,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Book Now button with loading state
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimaryColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      disabledBackgroundColor: kPrimaryColor.withOpacity(0.6),
                    ),
                    onPressed: _isBooking ? null : _handleBookRide,
                    child: _isBooking
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                        AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                        : const Text(
                      'Book Now',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTripDetail(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: kPrimaryColor, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildBreakdownItem(String label, double amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
          Text(
            '\$${amount.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}