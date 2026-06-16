class RideHistoryModel {
  final String rideId;
  final String pickupAddress;
  final String dropAddress;
  final double finalFare;
  final String status;
  final DateTime createdAt;

  RideHistoryModel({
    required this.rideId,
    required this.pickupAddress,
    required this.dropAddress,
    required this.finalFare,
    required this.status,
    required this.createdAt,
  });

  factory RideHistoryModel.fromJson(Map<String, dynamic> json) {
    return RideHistoryModel(
      rideId: json['rideId'],
      pickupAddress: json['pickup']['address'],
      dropAddress: json['destination']['address'],
      finalFare: (json['fare']['finalFare'] as num).toDouble(),
      status: json['status'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}
