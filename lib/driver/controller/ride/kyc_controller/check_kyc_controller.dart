import 'package:get/get.dart';
import 'package:dio/dio.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/utils/toast.dart';

class CheckKycController extends GetxController {
  Future<Map<String, dynamic>?> checkKyc() async {
    try {
      final res = await AppConfig.get(
        ApiServices.auth,
        "/api/v1/users/me",
      );

      return res.data["data"];
    } on DioException catch (e) {
      showAppToast('Error, ${e.response?.data?["message"] ?? 'Failed to check kyc'} ');

      return null;
    }
  }
}
