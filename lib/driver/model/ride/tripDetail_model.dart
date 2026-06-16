class TripDetailsModel {
  final String rideId;
  final String pickupAddress;
  final String dropAddress;
  final double pickupLat;
  final double pickupLng;
  final double dropLat;
  final double dropLng;

  final double baseFare;
  final double distanceFare;
  final double timeFare;
  final double taxes;
  final double finalFare;

  final double estimatedDistance;
  final int estimatedDuration;

  final String status;
  final String paymentMethod;
  final DateTime createdAt;

  TripDetailsModel({
    required this.rideId,
    required this.pickupAddress,
    required this.dropAddress,
    required this.pickupLat,
    required this.pickupLng,
    required this.dropLat,
    required this.dropLng,
    required this.baseFare,
    required this.distanceFare,
    required this.timeFare,
    required this.taxes,
    required this.finalFare,
    required this.estimatedDistance,
    required this.estimatedDuration,
    required this.status,
    required this.paymentMethod,
    required this.createdAt,
  });

  factory TripDetailsModel.fromJson(Map<String, dynamic> json) {
    return TripDetailsModel(
      rideId: json['rideId'],
      pickupAddress: json['pickup']['address'],
      dropAddress: json['destination']['address'],
      pickupLng: json['pickup']['location']['coordinates'][0],
      pickupLat: json['pickup']['location']['coordinates'][1],
      dropLng: json['destination']['location']['coordinates'][0],
      dropLat: json['destination']['location']['coordinates'][1],
      baseFare: (json['fare']['baseFare'] as num).toDouble(),
      distanceFare: (json['fare']['distanceFare'] as num).toDouble(),
      timeFare: (json['fare']['timeFare'] as num).toDouble(),
      taxes: (json['fare']['taxes'] as num).toDouble(),
      finalFare: (json['fare']['finalFare'] as num).toDouble(),
      estimatedDistance: (json['estimatedDistance'] as num).toDouble(),
      estimatedDuration: json['estimatedDuration'],
      status: json['status'],
      paymentMethod: json['paymentMethod'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}
