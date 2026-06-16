import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:onpick/customer/controller/ride/controller/profile_controller.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

import '../../../../utils/toast.dart';

class UpdateProfileController extends GetxController {
  RxBool isLoading = false.obs;
  RxBool isUploadingPhoto = false.obs;
  final profileController = Get.isRegistered<ProfileController>()
      ? Get.find<ProfileController>()
      : Get.put(ProfileController(), permanent: true);
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final genderController = TextEditingController();
  final dateOfBirthController = TextEditingController();

  final Rx<File?> pickedImage = Rx<File?>(null);
  final RxString profilePhotoUrl = ''.obs;
  String? _uploadedFileId;

  @override
  void onInit() {
    super.onInit();
    _loadAndPrefill();
  }

  // ── Prefill from /api/v1/users/me ─────────────────────────────────────────
  Future<void> _loadAndPrefill() async {
    try {
      final res = await AppConfig.get(ApiServices.auth, '/api/v1/users/me');
      final result = AppConfig.handleResponse(res);
      final profile = result['data']['profile'];
      debugPrint('PROFILE: $result');
      debugPrint('accesstoken: ${AppConfig.pref.getString('access_token')}');

      if (profile != null) {
        firstNameController.text = profile['full_name'] ?? '';
        // lastNameController.text = profile['last_name'] ?? '';
        dateOfBirthController.text = profile['dob'] ?? '';

        const validGenders = ['Male', 'Female', 'Other'];
        final g = profile['gender'] as String? ?? '';
        genderController.text = validGenders.contains(g) ? g : '';

        final photoFileId = profile['profile_image_file_id'] as String?;
        print('photoFileId: $photoFileId');
        if (photoFileId != null && photoFileId.isNotEmpty) {
          await loadProfilePhotoUrl(photoFileId);
        }
      }
    } catch (e) {
      debugPrint('PREFILL error: $e');
    }
  }

  Future<void> loadProfilePhotoUrl(String fileId) async {
    try {
      final res = await AppConfig.get(
        ApiServices.auth,
        '/api/v1/files/$fileId',
      );
      final result = AppConfig.handleResponse(res);
      print('result: $result');
      profilePhotoUrl.value = result['data']['url'] ?? '';
      debugPrint('PROFILE PHOTO URL: ${profilePhotoUrl.value}');
    } catch (e) {
      debugPrint('LOAD PHOTO URL error: $e');
    }
  }

  // ── Pick image ─────────────────────────────────────────────────────────────
  Future<void> pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: source, imageQuality: 80);
    if (image == null) return;

    pickedImage.value = File(image.path);
  }

  // ── S3 upload — same 3-step pattern as UploadDocumentsController ──────────
  Future<String?> _uploadPhoto(File imageFile) async {
    try {
      isUploadingPhoto.value = true;

      final fileName = imageFile.path.split('/').last;
      final extension = fileName.split('.').last.toLowerCase();
      final mimeType = _getMimeType(extension);

      // ── Step 1: Presign ───────────────────────────────────────────────────
      final presignResponse = await AppConfig.post(
        ApiServices.presign,
        '/api/v1/files/presign',
        body: {
          'purpose': 'profile',
          'content_type': mimeType,
          'original_name': fileName,
        },
      );

      final presignResult = AppConfig.handleResponse(presignResponse);
      final String fileId = presignResult['data']['file_id'];
      final String uploadUrl = presignResult['data']['upload_url'];

      // debugPrint('PRESIGN success — file_id: $fileId');

      // ── Step 2: PUT to S3 ─────────────────────────────────────────────────
      final uploadDio = Dio();
      final uploadRes = await uploadDio.put(
        uploadUrl,
        data: imageFile.openRead(),
        options: Options(
          headers: {
            'Content-Type': mimeType,
            'Content-Length': await imageFile.length(),
          },
        ),
        onSendProgress: (sent, total) {
          final pct = (sent / total * 100).toStringAsFixed(1);
          // debugPrint('PHOTO upload progress: $pct%');
        },
      );

      // debugPrint('S3 PUT status: ${uploadRes.statusCode}');

      if (uploadRes.statusCode != 200 && uploadRes.statusCode != 204) {
        throw 'S3 upload failed';
      }

      // ── Step 3: Confirm ───────────────────────────────────────────────────
      final confirmResponse = await AppConfig.post(
        ApiServices.presign,
        '/api/v1/files/$fileId/confirm',
        body: {'checksum_sha256': 'dummychecksum'},
      );

      final confirmResult = AppConfig.handleResponse(confirmResponse);

      if (confirmResult['status'] != 'success') {
        throw 'Confirm failed';
      }

      // debugPrint('PHOTO confirmed — file_id: $fileId');
      return fileId;
    } catch (e) {
      // debugPrint('UPLOAD PHOTO error: $e');
      showAppToast("Upload Failed", type: ToastType.error);
      // Get.snackbar(
      //   'Upload Failed',
      //   'Please try again',
      //   snackPosition: SnackPosition.BOTTOM,
      // );
      return null;
    } finally {
      isUploadingPhoto.value = false;
    }
  }

  // ── Save profile ───────────────────────────────────────────────────────────
  Future<void> updateProfile(String userId) async {
    try {
      isLoading.value = true;

      // Upload photo first if a new one was picked
      if (pickedImage.value != null) {
        final fileId = await _uploadPhoto(pickedImage.value!);
        if (fileId == null) {
          isLoading.value = false;
          return;
        }
        _uploadedFileId = fileId;
      }

      final body = {
        'profile': {
          'full_name': firstNameController.text.trim(),
          // 'last_name': lastNameController.text.trim(),
          'gender': genderController.text.trim(),
          'dob': dateOfBirthController.text.trim(),
          if (_uploadedFileId != null) 'profile_image_file_id': _uploadedFileId,
        },
      };

      final res = await AppConfig.patch(
        ApiServices.auth,
        '/api/v1/users/me/profile',
        body: body,
      );

      // debugPrint('UPDATE PROFILE response: ${res.statusCode} ${res.data}');

      final result = AppConfig.handleResponse(res);

      if (result['status'] == 'success') {
        showAppToast("Update Success", type: ToastType.success);
        await profileController.fetchProfile();

        // ✅ Photo URL கூட refresh பண்ணு
        if (_uploadedFileId != null) {
          await loadProfilePhotoUrl(_uploadedFileId!);
        }

        Navigator.of(Get.context!).pop();
      } else {
        throw result['message'] ?? 'Profile update failed';
      }
    } catch (e) {
      // debugPrint('UPDATE PROFILE error: $e');
      showAppToast("Update Failed", type: ToastType.error);
      // Get.snackbar(
      //   'Error',
      //   'Failed to update profile: $e',
      //   snackPosition: SnackPosition.BOTTOM,
      // );
    } finally {
      isLoading.value = false;
    }
  }

  String _getMimeType(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default:
        return 'image/jpeg';
    }
  }

  @override
  void onClose() {
    firstNameController.dispose();
    lastNameController.dispose();
    genderController.dispose();
    dateOfBirthController.dispose();
    super.onClose();
  }
}
