import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:onpick/driver/view/kyc/VehiclePhotosScreen.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/utils/toast.dart';

class UploadDocumentsController extends GetxController {
  RxBool dlFrontUploaded = false.obs;
  RxBool dlBackUploaded = false.obs;
  RxBool rcUploaded = false.obs;
  RxBool idUploaded = false.obs;
  RxBool insuranceUploaded = false.obs;
  RxBool selfieUploaded = false.obs;

  RxString uploadingType = "".obs;
  RxBool isSubmittingKyc = false.obs;

  RxBool isUploading = false.obs;
  RxInt completed = 0.obs;
  RxString selectedIdType = "NATIONAL_ID".obs;

  final allowedExtensions = ["pdf", "jpg", "jpeg", "png"];
  final Map<String, String> uploadedFileIds = {};

  Future<void> pickSelfie() async {
    final picker = ImagePicker();

    final image = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 80,
    );

    if (image == null) return;

    await _uploadFile(
      filePath: image.path,
      fileName: "selfie.jpg",
      type: "SELFIE",
      extension: "jpg",
    );
  }

  Future<void> _uploadFile({
    required String filePath,
    required String fileName,
    required String type,
    required String extension,
  }) async {
    final mimeType = _getMimeType(extension);

    try {
      isUploading.value = true;
      uploadingType.value = type;

      final presignResponse = await AppConfig.post(
        ApiServices.presign,
        "/api/v1/files/presign",
        body: {
          "purpose": "kyc",
          "content_type": mimeType,
          "original_name": fileName,
        },
      );

      final presignResult = AppConfig.handleResponse(presignResponse);
      final fileId = presignResult["data"]["file_id"];
      final uploadUrl = presignResult["data"]["upload_url"];

      final uploadDio = Dio();
      await uploadDio.put(
        uploadUrl,
        data: File(filePath).openRead(),
        options: Options(
          headers: {
            "Content-Type": mimeType,
            "Content-Length": await File(filePath).length(),
          },
        ),
      );

      await AppConfig.post(
        ApiServices.presign,
        "/api/v1/files/$fileId/confirm",
        body: {"checksum_sha256 ": "dummychecksum"},
      );

      uploadedFileIds[type] = fileId;
      _markUploaded(type);
    } catch (e) {
      if (kDebugMode) {
        print("Upload Error: $e");
      }
      Get.snackbar("Upload Failed", "Please try again");
    } finally {
      isUploading.value = false;
      uploadingType.value = "";
    }
  }

  Future<void> pickDocument(String type) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: allowedExtensions,
    );

    if (result == null || result.files.single.path == null) {
      return;
    }

    final file = result.files.single;
    final filePath = file.path!;
    final mimeType = _getMimeType(file.extension);

    try {
      isUploading.value = true;
      uploadingType.value = type;

      final presignResponse = await AppConfig.post(
        ApiServices.presign,
        "/api/v1/files/presign",
        body: {
          "purpose": "kyc",
          "content_type": mimeType,
          "original_name": file.name,
        },
      );

      final presignResult = AppConfig.handleResponse(presignResponse);
      final fileId = presignResult["data"]["file_id"];
      final uploadUrl = presignResult["data"]["upload_url"];

      final uploadDio = Dio();

      final uploadRes = await uploadDio.put(
        uploadUrl,
        data: File(filePath).openRead(),
        options: Options(
          headers: {
            "Content-Type": mimeType,
            "Content-Length": await File(filePath).length(),
          },
        ),
        onSendProgress: (sent, total) {
          if (kDebugMode) {
            final percent = (sent / total * 100).toStringAsFixed(2);
            print("Upload progress: $percent%");
          }
        },
      );

      if (uploadRes.statusCode != 200 && uploadRes.statusCode != 204) {
        throw "Upload failed";
      }

      final confirmResponse = await AppConfig.post(
        ApiServices.presign,
        "/api/v1/files/$fileId/confirm",
        body: {"checksum_sha256 ": "dummychecksum"},
      );

      final confirmResult = AppConfig.handleResponse(confirmResponse);

      if (confirmResult["status"] == "success") {
        uploadedFileIds[type] = fileId;
        _markUploaded(type);
      } else {
        throw "Confirm failed";
      }
    } catch (e) {
      if (kDebugMode) {
        print("Upload Error: $e");
      }
      Get.snackbar("Upload Failed", "Please try again");
    } finally {
      isUploading.value = false;
      uploadingType.value = "";
    }
  }

  void _markUploaded(String type) {
    if (type == "DLFront") dlFrontUploaded.value = true;
    if (type == "DLBack") dlBackUploaded.value = true;
    if (type == "RC") rcUploaded.value = true;
    if (type == "INS") insuranceUploaded.value = true;

    if (type == "NATIONAL_ID" || type == "PASSPORT") {
      idUploaded.value = true;
    }

    if (type == "SELFIE") {
      selfieUploaded.value = true;
    }

    updateProgress();
  }

  void updateProgress() {
    completed.value = [
      dlFrontUploaded.value,
      dlBackUploaded.value,
      rcUploaded.value,
      idUploaded.value,
      insuranceUploaded.value,
      selfieUploaded.value,
    ].where((e) => e).length;
  }

  Future<void> submitKycDocuments() async {
    if (isSubmittingKyc.value) return;

    try {
      isSubmittingKyc.value = true;

      final payload = [
        {
          "role": "driver",
          "document_type": "DLFront",
          "file_id": uploadedFileIds["DLFront"],
        },
        {
          "role": "driver",
          "document_type": "DLBack",
          "file_id": uploadedFileIds["DLBack"],
        },
        {
          "role": "driver",
          "document_type": "RC",
          "file_id": uploadedFileIds["RC"],
        },
        {
          "role": "driver",
          "document_type": "NATIONAL_ID",
          "file_id": uploadedFileIds["NATIONAL_ID"],
        },
        {
          "role": "driver",
          "document_type": "SELFIE",
          "file_id": uploadedFileIds["SELFIE"],
        },
        {
          "role": "driver",
          "document_type": "INS",
          "file_id": uploadedFileIds["INS"],
        },
      ];

      final response = await AppConfig.post(
        ApiServices.profilecomplete,
        "/api/v1/users/me/kyc/documents",
        body: {"documents": payload},
      );

      final result = AppConfig.handleResponse(response);

      if (result["status"] == "success") {
        showAppToast("Documents submitted for verification");
        showAppToast("${result['status']}");
        // Get.snackbar("Success", "Documents submitted for verification");
        Get.to(VehiclePhotosScreen());
      } else {
        throw "KYC submission failed";
      }
    } catch (e) {
      if (kDebugMode) {
        print("KYC Error: $e");
      }
      showAppToast("Failed to submit documents");
      // Get.snackbar("Error", "Failed to submit documents);

      // Get.snackbar("Error", "Failed to submit documents");
    } finally {
      isSubmittingKyc.value = false;
    }
  }

  String _getMimeType(String? ext) {
    switch (ext?.toLowerCase()) {
      case "png":
        return "image/png";
      case "jpg":
      case "jpeg":
        return "image/jpeg";
      case "pdf":
        return "application/pdf";
      default:
        return "application/octet-stream";
    }
  }
}