import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/driver/model/ride/onboarding/add_vehicle_model.dart';
import 'package:onpick/driver/view/Ride/DriverDashboardScreen.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/utils/toast.dart';
class VehicleController extends GetxController {
  // Existing controllers
  final vehicleTypeController = TextEditingController();
  final vehicleNumberController = TextEditingController();
  final vehicleModelController = TextEditingController();
  final vehicleMakeController = TextEditingController();
  final vehicleYearController = TextEditingController();
  final vehicleColorController = TextEditingController();

  

  // NEW
  final seatCountController = TextEditingController();

  RxInt selectedSeatCount = 0.obs;

  Rx<DateTime?> insuranceExpiry = Rx<DateTime?>(null);
  RxBool isLoading = false.obs;

  // Category + pricing
  RxString selectedCategory = "".obs;
  RxInt maxSeatsAllowed = 4.obs;
  RxDouble pricePerKm = 0.0.obs;

  /// Rules
  final Map<String, int> seatLimits = {
    "Economy": 4,
    "Comfort": 4,
    "SUV": 6,
    "Minivan": 10,
    "Premium": 4,
    "Bike": 1,
  };

  final Map<String, double> priceMap = {
    "Economy": 10,
    "Comfort": 12,
    "SUV": 18,
    "Minivan": 25,
    "Premium": 30,
    "Bike": 6,
  };

  /// Called from UI dropdown
  void onCategorySelected(String category) {
    selectedCategory.value = category;
    vehicleTypeController.text = category;

    maxSeatsAllowed.value = seatLimits[category]!;
    pricePerKm.value = priceMap[category]!;

    // Default seat selection
    selectedSeatCount.value = category == "Bike" ? 1 : 0;
  }

  Future<void> saveVehicle(
    String front,
    String back,
    String interior,
    String numberPlate,
  ) async {
    // if (insuranceExpiry.value == null) {
    //   Get.snackbar("Error", "Select insurance expiry date");
    //   return;
    // }

   final yearText = vehicleYearController.text.trim();

    if (yearText.isEmpty) {
      showAppToast("Error, Please enter vehicle year");
      return;
    }

    final year = int.tryParse(yearText);
    final currentYear = DateTime.now().year;

    if (year == null) {
      showAppToast("Error, Invalid year format");
      return;
    }

    if (year > currentYear) {
      showAppToast("Error ,Vehicle year cannot be in future");
      return;
    }

    if (year < 1980) {
      showAppToast('Error,Enter a valid vehicle year');
      return;
    }

    final seats = selectedSeatCount.value;

    if (seats <= 0) {
      showAppToast('Error,Select seat count');
      return;
    }

    final model = VehicleModel(
      vehicleType: selectedCategory.value.toString().toLowerCase(),
      vehicleNumber: vehicleNumberController.text.trim(),
      vehicleModel: vehicleModelController.text.trim(),
      vehicleMake: vehicleMakeController.text.trim(),
      vehicleYear: year,
      vehicleColor: vehicleColorController.text.trim(),
      // insuranceExpiry: insuranceExpiry.value!
      //     .toIso8601String()
      //     .split('T')
      //     .first,
      frontimage: front,
      backimage: back,
      interiorimage: interior,
      numberPlateImage: numberPlate,
      noOfSeats: seats.toString(),     
    );

    try {
      isLoading.value = true;

      String? driverId = AppConfig.pref.getString("user_id");

      final res = await AppConfig.post(
        ApiServices.driverdetails,
        "/api/v1/driver/vehicles/",
        body: model.toJson(),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        // showaToast("Vehicle added successfully");
        showAppToast("Vehicle added successfully",type: ToastType.success);
       // Get.offAll(() => SetupProfileScreen());

       final response= await AppConfig.post(ApiServices.driverdetails, "/api/v1/auth/signup/driver", body: {"email": AppConfig.pref.getString("email"), "phone": AppConfig.pref.getString("phone")},
        );
         final data = response.data;
         if (data["status"] == "success") {
          // showToast(data["message"] ?? "Successfully added vehicle");
          showAppToast(data["message"] ?? "Successfully added vehicle",type: ToastType.success);
          Get.offAll(DriverDashboardScreen());
          
        }
       
      
      }
    } catch (e) {
      debugPrint("❌ Add Vehicle Error: $e");
      showAppToast("Failed to add vehicle",type: ToastType.success);
      // showToast("Failed to add vehicle");
    } finally {
      isLoading.value = false;
    }
  }

  void pickInsuranceDate(BuildContext context) async {
    final DateTime now = DateTime.now();

    // Minimum selectable date = 1 month ahead
    final DateTime minDate = DateTime(now.year, now.month + 1, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: minDate,
      firstDate: minDate,
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      insuranceExpiry.value = picked;
    }
  }

  @override
  void onClose() {
    vehicleTypeController.dispose();
    vehicleNumberController.dispose();
    vehicleModelController.dispose();
    vehicleMakeController.dispose();
    vehicleYearController.dispose();
    vehicleColorController.dispose();
    seatCountController.dispose();
    super.onClose();
  }
}
