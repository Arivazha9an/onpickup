import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

class RideHistoryController extends GetxController {
  RxBool isLoading = false.obs;
  RxList<RideHistoryModel> allRides = <RideHistoryModel>[].obs;
  RxString selectedStatus = "All".obs;

  /// Prevent re-fetching if already loaded
  bool _fetched = false;

  Future<void> fetchRideHistory(String driverId) async {
    if (_fetched) return;
    try {
      isLoading.value = true;

      final res = await AppConfig.get(
        ApiServices.auth,
        "/api/v1/ride/rides/driver/$driverId/history",
      );

      allRides.value = (res.data['data'] as List)
          .map((e) => RideHistoryModel.fromJson(e))
          .toList();

      _fetched = true;
    } catch (e) {
      Get.snackbar("Error", "Failed to load ride history");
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

  /// Groups rides by TODAY / YESTERDAY / formatted date
  Map<String, List<RideHistoryModel>> get groupedRides {
    final Map<String, List<RideHistoryModel>> map = {};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (final ride in filteredRides) {
      final rideDate = DateTime(
        ride.createdAt.year,
        ride.createdAt.month,
        ride.createdAt.day,
      );
      final diff = today.difference(rideDate).inDays;

      String key;
      if (diff == 0) {
        key = "TODAY";
      } else if (diff == 1) {
        key = "YESTERDAY";
      } else {
        key = DateFormat("MMMM dd, yyyy").format(ride.createdAt);
      }

      map.putIfAbsent(key, () => []).add(ride);
    }

    return map;
  }

  /// Available statuses for the filter sheet
  static const List<String> filterOptions = [
    "All",
    "completed",
    "cancelled",
    "driver_arrived",
    "accepted",
  ];
}

class RideHistoryModel {
  final String rideId;
  final String status;
  final double fare;
  final String paymentMethod;
  final String paymentStatus;
  final String pickupAddress;
  final String destinationAddress;
  final DateTime createdAt;
  final DateTime? completedAt;
  final DateTime? startedAt;
  final DateTime? driverArrivedAt;
  final String vehicleType;

  RideHistoryModel({
    required this.rideId,
    required this.status,
    required this.fare,
    required this.paymentMethod,
    required this.paymentStatus,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.createdAt,
    this.completedAt,
    this.startedAt,
    this.driverArrivedAt,
    required this.vehicleType,
  });

  factory RideHistoryModel.fromJson(Map<String, dynamic> json) {
    return RideHistoryModel(
      rideId: json['rideId'] ?? '',
      status: json['status'] ?? '',
      fare: (json['fare'] ?? 0).toDouble(),
      paymentMethod: json['paymentMethod'] ?? '',
      paymentStatus: json['paymentStatus'] ?? '',
      pickupAddress: json['pickup']?['address'] ?? '',
      destinationAddress: json['destination']?['address'] ?? '',
      createdAt: DateTime.parse(json['createdAt']),
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'])
          : null,
      startedAt: json['startedAt'] != null
          ? DateTime.parse(json['startedAt'])
          : null,
      driverArrivedAt: json['driverArrivedAt'] != null
          ? DateTime.parse(json['driverArrivedAt'])
          : null,
      vehicleType: json['vehicleType'] ?? '',
    );
  }

  /// Ride duration in minutes (completedAt - startedAt), or null if unavailable
  int? get rideDurationMinutes {
    if (completedAt != null && startedAt != null) {
      return completedAt!.difference(startedAt!).inMinutes;
    }
    return null;
  }

  /// Human-readable status label
  String get statusLabel {
    switch (status) {
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      case 'accepted':
        return 'Accepted';
      case 'driver_arrived':
        return 'Driver Arrived';
      case 'started':
        return 'In Progress';
      default:
        return status[0].toUpperCase() + status.substring(1);
    }
  }
}
