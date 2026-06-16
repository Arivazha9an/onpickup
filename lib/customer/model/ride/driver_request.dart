class DriverRequest {
  final String requestId;
  final String driverId;
  final double price;
  final String type;
  final String? driverName;
  final String? avatarUrl;
  final double? rating;

  DriverRequest({
    required this.requestId,
    required this.driverId,
    required this.price,
    required this.type,
    this.driverName,
    this.avatarUrl,
    this.rating,
  });

  factory DriverRequest.fromMap(Map<String, dynamic> map) {
    return DriverRequest(
      requestId: map['requestId']?.toString() ?? '',
      driverId: map['driverId']?.toString() ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      type: map['type']?.toString() ?? 'accepted',
      driverName: map['driverName']?.toString(),
      avatarUrl: map['avatarUrl']?.toString(),
      rating: (map['rating'] as num?)?.toDouble(),
    );
  }
}
