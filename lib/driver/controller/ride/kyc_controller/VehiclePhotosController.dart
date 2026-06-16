import 'dart:io';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:onpick/driver/view/kyc/AddVehicleScreen.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/utils/toast.dart';

class Vehiclephotoscontroller extends GetxController {
  // ===== STATE =====
  final frontUploaded = false.obs;
  final backUploaded = false.obs;
  final interiorUploaded = false.obs;
  final numberPlateUploaded = false.obs;

  final front = "".obs;
  final back = "".obs;
  final interior = "".obs;
  final numberPlate = "".obs;

  final frontFile = "".obs;
  final backFile = "".obs;
  final interiorFile = "".obs;
  final numberPlateFile = "".obs;


  static const String FRONT = "FRONT";
  static const String BACK = "BACK";
  static const String INTERIOR = "INTERIOR";
  static const String NUMBER_PLATE = "NUMBER_PLATE";


  final isUploading = false.obs;
  final isSubmittingKyc = false.obs;
  RxString uploadingType = "".obs;


  final Map<String, String> uploadedFileIds = {};
  final allowedExtensions = ["jpg", "jpeg", "png"];

  // ===== COMPUTED =====
  bool get allUploaded =>
      frontUploaded.value && backUploaded.value && interiorUploaded.value && numberPlateUploaded.value;

Future<void> pickDocument(String type) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );

    if (result == null) return;

    try {
      isUploading.value = true;
      uploadingType.value = type;

      final file = File(result.files.single.path!);
      final ext = result.files.single.extension!;
      final mime = _getMimeType(ext);

      // 1️⃣ PRESIGN
      final presign = await AppConfig.post(
        ApiServices.presign,
        "/api/v1/files/presign",
        body: {
          "purpose": "vehicle",
          "content_type": mime,
          "original_name": result.files.single.name,
        },
      );

      final data = AppConfig.handleResponse(presign)["data"];
      final String fileId = data["file_id"];
      final String uploadUrl = data["upload_url"];

      // 2️⃣ UPLOAD
      await Dio().put(
        uploadUrl,
        data: file.openRead(),
        options: Options(
          headers: {
            "Content-Type": mime,
            "Content-Length": await file.length(),
          },
        ),
      );

      // 3️⃣ CONFIRM
      await AppConfig.post(
        ApiServices.presign,
        "/api/v1/files/$fileId/confirm",
        body: {"checksum_sha256": "dummy"},
      );

      uploadedFileIds[type] = fileId;

      if (type == FRONT) {
        frontUploaded.value = true;
        front.value = result.files.single.name;
        frontFile.value = file.path;
      }

      if (type == BACK) {
        backUploaded.value = true;
        back.value = result.files.single.name;
        backFile.value = file.path;
      }

      if (type == INTERIOR) {
        interiorUploaded.value = true;
        interior.value = result.files.single.name;
        interiorFile.value = file.path;
      }

      if (type == NUMBER_PLATE) {
        numberPlateUploaded.value = true;
        numberPlate.value = result.files.single.name;
        numberPlateFile.value = file.path;
      }
    } finally {
      isUploading.value = false;
      uploadingType.value = "";
    }
  }

  // ===== SUBMIT =====
 Future<void> submitVehiclePhotos() async {
    if (!allUploaded || isSubmittingKyc.value) return;

    final frontId = uploadedFileIds[FRONT];
    final backId = uploadedFileIds[BACK];
    final interiorId = uploadedFileIds[INTERIOR];
    final numberPlateId = uploadedFileIds[NUMBER_PLATE];

    if (frontId == null || backId == null || interiorId == null || numberPlateId == null) {

    showAppToast('Please upload all vehicle photos');
      // Get.snackbar("Error", "Please upload all vehicle photos");
      return;
    }

    Get.to(
      () => AddVehicleScreen(
        frontImageId: frontId,
        backImageId: backId,
        interiorImageId: interiorId,
        numberPlateImageId: numberPlateId,
      ),
    );
  }


  String _getMimeType(String ext) {
    switch (ext.toLowerCase()) {
      case "png":
        return "image/png";
      case "jpg":
      case "jpeg":
        return "image/jpeg";
      default:
        return "application/octet-stream";
    }
  }
}
