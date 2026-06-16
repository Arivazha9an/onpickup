class WalletTransaction {
  final String id;
  final double amount;
  final String type;
  final DateTime createdAt;

  WalletTransaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.createdAt,
  });

  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      id: json['id'],
      amount: double.tryParse(json['amount'].toString()) ?? 0.0,
      type: json['type'], // credit / debit
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}
