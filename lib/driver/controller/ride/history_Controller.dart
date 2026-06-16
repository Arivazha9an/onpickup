import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:onpick/driver/model/ride/rideHistory_model.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

import '../../../utils/toast.dart';

class RideHistoryController extends GetxController {
  RxBool isLoading = false.obs;
  RxList<RideHistoryModel> allRides = <RideHistoryModel>[].obs;
  RxString selectedStatus = "All".obs;

  Future<void> fetchRideHistory() async {
    try {
      isLoading.value = true;
      String customerId = AppConfig.pref.getString("user_id")!;

      final res = await AppConfig.get(
        ApiServices.auth,
        "/api/v1/rides/customer/$customerId",
      );

      allRides.value = (res.data['data'] as List)
          .map((e) => RideHistoryModel.fromJson(e))
          .toList();
    } catch (e) {
      showAppToast('Error,${e.toString()}');
      // Get.snackbar("Error", "Failed to load ride history");
    } finally {
      isLoading.value = false;
    }
  }

  List<RideHistoryModel> get filteredRides {
    if (selectedStatus.value == "All") return allRides;
    return allRides
        .where(
          (r) => r.status.toLowerCase() == selectedStatus.value.toLowerCase(),
        )
        .toList();
  }

  /// TODAY / YESTERDAY / DATE grouping
  Map<String, List<RideHistoryModel>> get groupedRides {
    final Map<String, List<RideHistoryModel>> map = {};
    final now = DateTime.now();

    for (var ride in filteredRides) {
      String key;
      final diff = now.difference(ride.createdAt).inDays;

      if (diff == 0) {
        key = "TODAY";
      } else if (diff == 1) {
        key = "YESTERDAY";
      } else {
        key = DateFormat("MMMM dd, yyyy").format(ride.createdAt);
      }

      map.putIfAbsent(key, () => []);
      map[key]!.add(ride);
    }

    return map;
  }
}
