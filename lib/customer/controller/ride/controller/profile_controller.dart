import 'package:get/get.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/utils/toast.dart';

class ProfileModel {
  final String userId;
  final String name;
  final String? profileImage;
  final String vehicleName;
  final String vehicleNumber;

  ProfileModel({
    required this.userId,
    required this.name,
    this.profileImage,
    required this.vehicleName,
    required this.vehicleNumber,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      userId: json["user_id"] ?? "",
      name: json["full_name"] ?? "",
      profileImage: json["profile_image_file_id"],
      vehicleName: json["vehicle"]?["vehicle_name"] ?? "",
      vehicleNumber: json["vehicle"]?["vehicle_number"] ?? "",
    );
  }
}

class ProfileController extends GetxController {
  RxBool isLoading = false.obs;
  Rx<ProfileModel?> profile = Rx<ProfileModel?>(null);

  Future<void> fetchProfile() async {
    try {
      isLoading.value = true;

      final userId = AppConfig.pref.getString("user_id");

      final res = await AppConfig.get(
        ApiServices.auth,
        "/api/v1/users/profile/$userId",
      );

      profile.value = ProfileModel.fromJson(res.data["data"]);
    } catch (e) {
      showAppToast('Error,Failed to load profile');
      // Get.snackbar("Error", "Failed to load profile");
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onInit() {
    fetchProfile();
    super.onInit();
  }
}
