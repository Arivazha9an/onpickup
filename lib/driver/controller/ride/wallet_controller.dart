import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/driver/model/ride/AllFeature/wallet_model.dart';
import 'package:onpick/driver/model/ride/AllFeature/wallet_transaction_model.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

import '../../../utils/toast.dart';

class WalletService {
  Future<WalletModel> getWallet(String driverId) async {
    final res = await AppConfig.get(
      ApiServices.wallet,
      '/api/v1/payments/wallet/$driverId',
    );

    final data = AppConfig.handleResponse(res);
    return WalletModel.fromJson(data);
  }

  Future<List<WalletTransaction>> getTransactions(String driverId) async {
    final res = await AppConfig.get(
      ApiServices.wallet,
      '/api/v1/payments/wallet/$driverId/transactions',
    );

    final data = AppConfig.handleResponse(res);
    final List list = data['data'];

    return list.map((e) => WalletTransaction.fromJson(e)).toList();
  }
Future<void> withdraw(String driverId, double amount) async {
    final res = await AppConfig.post(
      ApiServices.wallet,
      "/api/v1/payments/payouts/$driverId",
      body: {"amount": amount},
    );

    AppConfig.handleResponse(res);
  }

}

class WalletController extends GetxController {
  final WalletService service = WalletService();

  Rxn<WalletModel> wallet = Rxn<WalletModel>();
  RxList<WalletTransaction> transactions = <WalletTransaction>[].obs;
  RxBool isLoading = false.obs;

  Future<void> fetchWallet() async {
    try {
      final driverId = AppConfig.pref.getString("user_id");

      if (driverId == null) {
        debugPrint("❌ Driver ID is null");
        return;
      }

      isLoading.value = true;

      final walletRes = await service.getWallet(driverId);
      final txRes = await service.getTransactions(driverId);

      wallet.value = walletRes;
      transactions.assignAll(txRes);
    } catch (e) {
      debugPrint("💰 Wallet Error: $e");
    } finally {
      isLoading.value = false;
    }
  }
  Future<void> withdraw(double amount) async {
    try {
      final driverId = AppConfig.pref.getString("user_id");
      if (driverId == null) return;

      await service.withdraw(driverId, amount);

      // refresh wallet
      await fetchWallet();

      Get.back();
      // Get.snackbar("Success", "Withdrawal request sent");
      showAppToast('Success,Withdrawal request sent');
    } catch (e) {
      showAppToast('Error,${e.toString()}');
      // Get.snackbar("Error", e.toString());
    }
  }
}