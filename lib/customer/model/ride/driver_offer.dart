class DriverOffer {
  final String driverId;
  final String driverName;
  final String vehicleType;
  final double offeredFare;
  final double rating;
  final int totalRides;
  final String eta;
  final String? avatarUrl;

  DriverOffer({
    required this.driverId,
    required this.driverName,
    required this.vehicleType,
    required this.offeredFare,
    required this.rating,
    required this.totalRides,
    required this.eta,
    this.avatarUrl,
  });

  factory DriverOffer.fromMap(Map<String, dynamic> map) {
    return DriverOffer(
      driverId: map['driverId']?.toString() ?? '',
      driverName: map['driverName']?.toString() ?? 'Driver',
      vehicleType: map['vehicleType']?.toString() ?? '',
      offeredFare:
          (map['offeredFare'] as num?)?.toDouble() ??
          (map['price'] as num?)?.toDouble() ??
          0.0,
      rating: (map['rating'] as num?)?.toDouble() ?? 4.5,
      totalRides: (map['totalRides'] as num?)?.toInt() ?? 0,
      eta: map['eta']?.toString() ?? '5 min',
      avatarUrl: map['avatarUrl']?.toString(),
    );
  }
}
