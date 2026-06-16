import 'package:get/get.dart';
import 'package:onpick/driver/model/ride/tripDetail_model.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

import '../../../utils/toast.dart';

class TripDetailsController extends GetxController {
  RxBool isLoading = false.obs;
  Rx<TripDetailsModel?> trip = Rx<TripDetailsModel?>(null);

  Future<void> fetchTripDetails(String rideId) async {
    try {
      isLoading.value = true;

      final res = await AppConfig.get(ApiServices.auth, "/api/v1/ride/$rideId");

      trip.value = TripDetailsModel.fromJson(res.data['data']);
    } catch (e) {
      showAppToast('Error,${e.toString()}');
      // Get.snackbar("Error", "Failed to load trip details");
    } finally {
      isLoading.value = false;
    }
  }
}
