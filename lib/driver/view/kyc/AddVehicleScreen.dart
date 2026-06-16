import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/controller/ride/kyc_controller/addVehicle_controller.dart';
import 'package:onpick/utils/InternetChecker.dart';

/// DARK THEME COLORS
const Color _bg = Color(0xFF0F1012);
const Color _card = Color(0xFF1C1E21);
const Color _input = Color(0xFF222428);
const Color _divider = Color(0xFF2A2D32);
const Color _t1 = Color(0xFFE8EAED);
const Color _t2 = Color(0xFF8E9199);

class AddVehicleScreen extends StatelessWidget {
  final String frontImageId;
  final String backImageId; 
  final String interiorImageId;
  final String numberPlateImageId;

  AddVehicleScreen({
    super.key,
    required this.frontImageId,
    required this.backImageId,
    required this.interiorImageId,
    required this.numberPlateImageId,
  });

  final VehicleController c = Get.put(VehicleController());

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return SafeArea(
      child: ConnectivityChecker.checkInternetManagerWidget(
         Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            automaticallyImplyLeading: true,
            backgroundColor: bg,
            title:   Text(
              "Add Vehicle",
              style: TextStyle(
                color: t1,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Container(
                  width: w,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: divider),
                  ),

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// VEHICLE CATEGORY
                       Text(
                        "Vehicle Category",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: t1,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Obx(
                        () => DropdownButtonFormField<String>(
                          isExpanded: true,
                          dropdownColor: card,
                          value: c.selectedCategory.value.isEmpty
                              ? null
                              : c.selectedCategory.value,
                          items:
                              const [
                                "Economy",
                                "Comfort",
                                "SUV",
                                "Premium",
                                "Bike",
                              ].map((e) {
                                return DropdownMenuItem(

                                  value: e,
                                  child: Text(
                                    e,
                                    style:  TextStyle(color: t1),
                                  ),
                                );
                              }).toList(),

                          onChanged: (value) {
                            if (value != null) c.onCategorySelected(value);
                          },

                          decoration: _inputDecoration(
                            hint: "Select vehicle category",
                            icon: Icons.directions_car_outlined, context: context,
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      /// SEAT COUNT
                       Text(
                        "Seat Count",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: t1,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Obx(
                        () => DropdownButtonFormField<int>(
                          dropdownColor: card,
                          isExpanded: true,
                          value: c.selectedSeatCount.value == 0
                              ? null
                              : c.selectedSeatCount.value,

                          items: List.generate(c.maxSeatsAllowed.value, (index) {
                            final seat = index + 1;
                            return DropdownMenuItem<int>(
                              value: seat,
                              child: Text(
                                "$seat seats",
                                style:  TextStyle(color: t1),
                              ),
                            );
                          }),

                          onChanged: c.selectedCategory.value.isEmpty
                              ? null
                              : (value) {
                                  if (value != null) {
                                    c.selectedSeatCount.value = value;
                                  }
                                },

                          decoration: _inputDecoration(
                            hint:
                                "Passenger seats (Max ${c.maxSeatsAllowed.value})",
                            icon: Icons.event_seat_outlined, context: context,
                          ),
                        ),
                      ),

                      const SizedBox(height: 6),

                       Row(
                        children: [
                          Icon(Icons.info_outline, size: 13, color: t2),
                          SizedBox(width: 6),
                          Text(
                            "Passenger seats only (driver excluded)",
                            style: TextStyle(fontSize: 12, color: t2),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      /// VEHICLE NUMBER
                      _buildField(
                        context: context,
                        label: "Vehicle Number",
                        hint: "1234 AB / PP 1234",
                        controller: c.vehicleNumberController,
                        icon: Icons.confirmation_number_outlined,
                      ),

                      /// VEHICLE MODEL
                      _buildField(
                        context: context,
                        label: "Vehicle Model",
                        hint: "Swift / XUV / Activa",
                        controller: c.vehicleModelController,
                        icon: Icons.car_repair_outlined,
                      ),

                      /// PRICE INFO
                      // Obx(() {
                      //   if (c.selectedCategory.value.isEmpty) {
                      //     return const SizedBox();
                      //   }
                      //
                      //   return Container(
                      //     margin: const EdgeInsets.only(bottom: 16),
                      //     padding: const EdgeInsets.all(14),
                      //     decoration: BoxDecoration(
                      //       color: const Color(0xFF222428),
                      //       borderRadius: BorderRadius.circular(12),
                      //     ),
                      //
                      //     child: Row(
                      //       children: [
                      //         const Icon(
                      //           Icons.attach_money,
                      //           size: 18,
                      //           color: kPrimaryColor,
                      //         ),
                      //         const SizedBox(width: 8),
                      //         Text(
                      //           "Estimated Price: \$${c.pricePerKm.value.toStringAsFixed(0)} / KM",
                      //           style: const TextStyle(
                      //             fontSize: 14,
                      //             fontWeight: FontWeight.w600,
                      //             color: _t1,
                      //           ),
                      //         ),
                      //       ],
                      //     ),
                      //   );
                      // }),

                      /// VEHICLE MAKE
                      _buildField(
                        context: context,
                        label: "Vehicle Make",
                        hint: "Maruti / Honda / Hyundai",
                        controller: c.vehicleMakeController,
                        icon: Icons.factory_outlined,
                      ),

                      /// VEHICLE YEAR
                      _buildField(
                        context: context,
                        label: "Vehicle Year",
                        hint: "2022",
                        controller: c.vehicleYearController,
                        keyboardType: TextInputType.number,
                        icon: Icons.calendar_today_outlined,
                      ),

                      /// VEHICLE COLOR
                      _buildField(
                        label: "Vehicle Color",
                        hint: "White / Black",
                        controller: c.vehicleColorController,
                        icon: Icons.color_lens_outlined, context: context,
                      ),

                      const SizedBox(height: 30),
                    ],
                  ),
                ),

                SizedBox(height: h * 0.05),
              ],
            ),
          ),

          /// SAVE BUTTON
          bottomNavigationBar: SafeArea(
            child: GestureDetector(
              onTap: () => c.saveVehicle(
                frontImageId,
                backImageId,
                interiorImageId,
                numberPlateImageId,
              ),
              child: Container(
                margin: const EdgeInsets.all(18),
                height: 56,
                decoration: BoxDecoration(
                  color: kPrimaryColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Center(
                  child: Text(
                    "Save Vehicle",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),() {
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (BuildContext context) => this));
      }));
  }

  /// COMMON INPUT FIELD
  Widget _buildField({
    required BuildContext context,
    required String label,
    required String hint,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    required IconData icon,
  }) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style:  TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: t1,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style:  TextStyle(color: t1),
          decoration: _inputDecoration(hint: hint, icon: icon, context: context),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  static InputDecoration _inputDecoration({
    required BuildContext context,
    required String hint,
    required IconData icon,

  }) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return InputDecoration(
      hintText: hint,
      hintStyle:  TextStyle(color: t2),
      prefixIcon: Icon(icon, color: t2),
      filled: true,
      fillColor: bg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }
}
