import 'package:onpick/driver/model/ride/driver_dashboard_model.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

class DriverDashboardService {


  // ── New stats endpoint with date filter ───────────────────────────────────
  static Future<DriverStatsModel> fetchStats({
    required String startDate,
    required String endDate,
  }) async {
    final driverId = AppConfig.pref.getString("user_id");
    final response = await AppConfig.get(
      ApiServices.driverdetails,
      "/api/v1/driver/stats/$driverId",
      query: {
        // ← was queryParameters, now query
        "startDate": startDate,
        "endDate": endDate,
      },
    );
    final data = AppConfig.handleResponse(response);
    return DriverStatsModel.fromJson(data['data']);
  }

  static Future<void> updateStatus(String driverId, bool isOnline) async {
    await AppConfig.put(
      ApiServices.driverdetails,
      "/api/v1/drivers/$driverId",
      body: {"operational_status": isOnline ? "active" : "inactive"},
    );
  }
}

// ── Existing model (operational status) ──────────────────────────────────────
class DriverDashboardModel {
  final String operationalStatus;
  final int totalTrips;
  final double totalEarnings;
  final double averageRating;
  final double totalRatings;

  DriverDashboardModel({
    required this.operationalStatus,
    required this.totalTrips,
    required this.totalEarnings,
    required this.averageRating,
    required this.totalRatings,
  });

  factory DriverDashboardModel.fromJson(Map<String, dynamic> json) {
    return DriverDashboardModel(
      operationalStatus: json['operational_status'] ?? 'inactive',
      totalTrips: json['total_trips'] ?? 0,
      totalEarnings: double.tryParse(json['total_earnings'].toString()) ?? 0.0,
      averageRating: double.tryParse(json['average_rating'].toString()) ?? 0.0,
      totalRatings: double.tryParse(json['total_ratings'].toString()) ?? 0.0,
    );
  }
}

// ── New stats model ───────────────────────────────────────────────────────────
class DriverStatsModel {
  final double averageRating;
  final int totalRatings;
  final int totalTrips;
  final double totalEarnings;

  DriverStatsModel({
    required this.averageRating,
    required this.totalRatings,
    required this.totalTrips,
    required this.totalEarnings,
  });

  factory DriverStatsModel.fromJson(Map<String, dynamic> json) {
    return DriverStatsModel(
      averageRating: double.tryParse(json['average_rating'].toString()) ?? 0.0,
      totalRatings: int.tryParse(json['total_ratings'].toString()) ?? 0,
      totalTrips: int.tryParse(json['total_trips'].toString()) ?? 0,
      totalEarnings: double.tryParse(json['total_earnings'].toString()) ?? 0.0,
    );
  }
}
