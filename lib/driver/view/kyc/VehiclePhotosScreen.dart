import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/controller/ride/kyc_controller/VehiclePhotosController.dart';
import 'package:onpick/utils/InternetChecker.dart';

class VehiclePhotosScreen extends StatelessWidget {
  VehiclePhotosScreen({super.key});

  final Vehiclephotoscontroller c = Get.put(Vehiclephotoscontroller());

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final h = MediaQuery.of(context).size.height;
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
return ConnectivityChecker.checkInternetManagerWidget(
   Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          elevation: 0,
          centerTitle: true,
          iconTheme:  IconThemeData(color: t1),
          title:  Text(
            "Vehicle Photos",
            style: TextStyle(fontWeight: FontWeight.w600, color: t1),
          ),
        ),
        body: Padding(
          padding: EdgeInsets.symmetric(horizontal: w * 0.05),
          child: Column(
            children: [
              /// INFO CARD
              Container(
                margin: const EdgeInsets.only(top: 14, bottom: 15),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: bg.withOpacity(0.05),
                      blurRadius: 1)
                  ],
                  border: Border.all(color: t1.withOpacity(0.08)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: t1.withOpacity(0.7),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "Upload clear photos in good lighting. "
                        "Ensure the vehicle is clean and all details are visible.",
                        style: TextStyle(
                          fontSize: 13,
                          color: t1.withOpacity(0.6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              _photoTile(
                context: context,
                title: "Front of Vehicle",
                helper: "Show full front view",
                uploaded: c.frontUploaded,
                file: c.front,
                image: c.frontFile,
                type: Vehiclephotoscontroller.FRONT,
              ),

              _photoTile(
                context: context,
                title: "Rear of Vehicle",
                helper: "Show back view clearly",
                uploaded: c.backUploaded,
                file: c.back,
                image: c.backFile,
                type: Vehiclephotoscontroller.BACK,
              ),

              _photoTile(
                context: context,
                title: "Interior View",
                helper: "Show seats and dashboard",
                uploaded: c.interiorUploaded,
                file: c.interior,
                image: c.interiorFile,
                type: Vehiclephotoscontroller.INTERIOR,
              ),

              _photoTile(
                context: context,
                title: "Number Plate",
                helper: "Plate must be clearly readable",
                uploaded: c.numberPlateUploaded,
                file: c.numberPlate,
                image: c.numberPlateFile,
                type: Vehiclephotoscontroller.NUMBER_PLATE,
              ),

              const Spacer(),

              /// SUBMIT BUTTON
              Obx(
                () => SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: c.allUploaded ? c.submitVehiclePhotos : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kPrimaryColor,
                      disabledBackgroundColor: Colors.grey.withOpacity(0.3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      "Submit Photos",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(height: h * 0.03),
            ],
          ),
        ),
      ),() {
  Navigator.pushReplacement(context,
      MaterialPageRoute(builder: (BuildContext context) => VehiclePhotosScreen()));
});

  }

  /// PHOTO TILE
  Widget _photoTile({
    required BuildContext context,
    required String title,
    required String helper,
    required RxBool uploaded,
    required RxString file,
    required RxString image,
    required String type,
  }) {
    return Obx(() {
      final isUploaded = uploaded.value;
      final isUploadingThis =
          c.isUploading.value && c.uploadingType.value == type;

      final theme = Theme.of(context);
      final bg = theme.scaffoldBackgroundColor;
      final card = theme.cardColor;
      final divider = theme.dividerColor;
      final t1 = theme.colorScheme.onSurface;
      final t2 = theme.colorScheme.onSurface.withOpacity(0.6);

      return Container(
        margin: const EdgeInsets.only(bottom: 18),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: card, // ✅ dynamic background
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: divider.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            /// TEXT
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: t1, // ✅ dynamic text
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    helper,
                    style: TextStyle(
                      fontSize: 12,
                      color: t2, // ✅ secondary text
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isUploaded ? file.value : "Tap to upload photo",
                    style: TextStyle(
                      fontSize: 12,
                      color: isUploaded
                          ? Colors.green
                          : theme.colorScheme.primary, // ✅ theme primary
                    ),
                  ),
                ],
              ),
            ),

            /// IMAGE / LOADER
            GestureDetector(
              onTap: isUploadingThis ? null : () => c.pickDocument(type),
              child: Container(
                height: 72,
                width: 72,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant
                      .withOpacity(0.5), // ✅ adaptive bg
                  borderRadius: BorderRadius.circular(16),
                  image: isUploaded && image.value.isNotEmpty
                      ? DecorationImage(
                    image: FileImage(File(image.value)),
                    fit: BoxFit.cover,
                  )
                      : null,
                ),
                child: isUploadingThis
                    ? Center(
                  child: SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.primary, // ✅ themed loader
                    ),
                  ),
                )
                    : (!isUploaded
                    ? Icon(
                  Icons.camera_alt_outlined,
                  color: theme.colorScheme.primary, // ✅ themed icon
                  size: 28,
                )
                    : null),
              ),
            ),
          ],
        ),
      );
    });
  }
}
