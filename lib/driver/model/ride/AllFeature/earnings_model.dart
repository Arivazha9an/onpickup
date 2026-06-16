class EarningsResponse {
  final double total;
  final double tripTotal;
  final double orderTotal;
  final double parcelTotal;
  final double rentTotal;
  final List<DayEarning> days;

  EarningsResponse({
    required this.total,
    required this.tripTotal,
    required this.orderTotal,
    required this.parcelTotal,
    required this.rentTotal,
    required this.days,
  });

 factory EarningsResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};
    final byType = data['byType'] ?? {};

    return EarningsResponse(
      total: (data['total'] ?? 0).toDouble(),
      tripTotal: (byType['trip'] ?? 0).toDouble(),
      orderTotal: (byType['order'] ?? 0).toDouble(),
      parcelTotal: (byType['parcel'] ?? 0).toDouble(),
      rentTotal: (byType['rent'] ?? 0).toDouble(),
      days: (data['days'] as List? ?? [])
          .map((e) => DayEarning.fromJson(e))
          .toList(),
    );
  }

}

class DayEarning {
  final DateTime date;
  final double total;
  final double trip;
  final double order;
  final double parcel;
  final double rent;

  DayEarning({
    required this.date,
    required this.total,
    required this.trip,
    required this.order,
    required this.parcel,
    required this.rent,
  });

  factory DayEarning.fromJson(Map<String, dynamic> json) {
    final byType = json['byType'] ?? {};

    return DayEarning(
      date: DateTime.parse(json['date']),
      total: (json['total'] ?? 0).toDouble(),
      trip: (byType['trip'] ?? 0).toDouble(),
      order: (byType['order'] ?? 0).toDouble(),
      parcel: (byType['parcel'] ?? 0).toDouble(),
      rent: (byType['rent'] ?? 0).toDouble(),
    );
  }
}
