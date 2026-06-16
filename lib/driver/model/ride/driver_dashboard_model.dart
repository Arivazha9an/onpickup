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
