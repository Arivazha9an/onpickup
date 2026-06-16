class WalletModel {
  final String id;
  final String driverId;
  final double balance;

  WalletModel({
    required this.id,
    required this.driverId,
    required this.balance,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    return WalletModel(
      id: data['id'],
      driverId: data['driver_id'],
      balance: double.tryParse(data['balance'].toString()) ?? 0.0,
    );
  }
}
