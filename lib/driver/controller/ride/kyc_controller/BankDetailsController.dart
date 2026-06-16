import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:onpick/driver/model/ride/profile/bank_Model.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

import '../../../../utils/toast.dart';
class BankDetailsController extends GetxController {
  final formKey = GlobalKey<FormState>();

  final name = TextEditingController();
  final account = TextEditingController();
  final bankName = TextEditingController();
  final branchName = TextEditingController();
  final swiftCode = TextEditingController();
  final isLoading = false.obs;
  final accountType = TextEditingController();
  final paymentMethod = TextEditingController();

  RxBool isValid = false.obs;

  /// AUTO-UPPERCASE SWIFT / BIC
  void onSwiftChanged(String v) {
    swiftCode.text = v.toUpperCase();
    swiftCode.selection = TextSelection.fromPosition(
      TextPosition(offset: swiftCode.text.length),
    );
  }

  Future<void> saveBankDetails() async {
    if (!formKey.currentState!.validate()) return;

    final bankModel = BankModel(
      accountHolderName: name.text.trim(),
      accountNumber: account.text.trim(),
      bankName: bankName.text.trim(),
      branchName: branchName.text.trim(),
      accountType: accountType.text.trim(),
      bankCode: swiftCode.text.trim(),
      paymentMethod: paymentMethod.text.trim(),
    );

    try {
      isLoading.value = true;

      String? driverId = AppConfig.pref.getString("user_id");

      final res = await AppConfig.post(
        ApiServices.driverdetails,
        "api/v1/bankdetails/$driverId",
        body: bankModel.toJson(),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        showAppToast("Bank details saved successfully",type: ToastType.success);
        // Fluttertoast.showToast(
        //   msg: "Bank details saved successfully",
        //   backgroundColor: Colors.green,
        //   textColor: Colors.white,
        // );
      }
    } catch (e) {
      showAppToast("Failed to save bank details",type: ToastType.error);
      // Fluttertoast.showToast(msg: "Failed to save bank details");
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    name.dispose();
    account.dispose();
    bankName.dispose();
    branchName.dispose();
    swiftCode.dispose();
    accountType.dispose();
    paymentMethod.dispose();
    super.onClose();
  }
}
