class BankModel {
  final String accountHolderName;
  final String accountNumber;
  final String bankName;
  final String branchName;
  final String accountType;
  final String bankCode;
  final String paymentMethod;
 

  BankModel({
    required this.accountHolderName,
    required this.accountNumber,
    required this.bankName,
    required this.branchName,
    required this.accountType,
    required this.bankCode,
    required this.paymentMethod,
   
  });

  Map<String, dynamic> toJson() {
    return {     
        "accountHolderName": accountHolderName,
        "accountNumber": accountNumber,
        "bankName": bankName,
        "branchName": branchName,
        "accountType": accountType,
        "bankCode": bankCode,
        "paymentMethod": paymentMethod,
      
    };
  }
}
