// upload_documents_screen.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/controller/ride/kyc_controller/UploadDocumentsController.dart';
import 'package:onpick/driver/view/kyc/VehiclePhotosScreen.dart';
import 'package:onpick/utils/InternetChecker.dart';

class UploadDocumentsScreen extends StatelessWidget {
  UploadDocumentsScreen({super.key});

  final UploadDocumentsController c = Get.put(UploadDocumentsController());

  @override
  Widget build(BuildContext context) {
    final h       = MediaQuery.of(context).size.height;
    final w       = MediaQuery.of(context).size.width;
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withValues(alpha: 0.5);

    return ConnectivityChecker.checkInternetManagerWidget(
      Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: bg,
          centerTitle: true,
          iconTheme: IconThemeData(color: t1),
          title: Text(
            "Upload Documents",
            style: TextStyle(
              color: t1,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: Obx(() {
          bool loading(String type) => c.uploadingType.value == type;

          return Padding(
            padding: EdgeInsets.symmetric(horizontal: w * 0.05),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: h * 0.02),

                  Text(
                    "Step 1 of 3",
                    style: TextStyle(
                      color: t1.withValues(alpha: 0.6),
                      fontSize: 14,
                    ),
                  ),

                  SizedBox(height: h * 0.015),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(30),
                    child: LinearProgressIndicator(
                      value: 0.33,
                      minHeight: 8,
                      color: kPrimaryColor,
                      backgroundColor: t1.withValues(alpha: 0.08),
                    ),
                  ),

                  SizedBox(height: h * 0.02),

                  Text(
                    "Please upload clear and valid documents.",
                    style: TextStyle(
                      color: t1.withValues(alpha: 0.6),
                      fontSize: 14,
                    ),
                  ),

                  SizedBox(height: h * 0.03),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Overall Progress",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: t1,
                        ),
                      ),
                      Text(
                        "${c.completed.value} of 6 completed",
                        style: TextStyle(color: t1.withValues(alpha: 0.6)),
                      ),
                    ],
                  ),

                  SizedBox(height: h * 0.015),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: c.completed.value / 6,
                      minHeight: 6,
                      color: kPrimaryColor,
                      backgroundColor: t1.withValues(alpha: 0.08),
                    ),
                  ),

                  SizedBox(height: h * 0.03),

                  // ── Document tiles ────────────────────────
                  _docTile(
                    context: context, // ✅
                    icon: Icons.badge,
                    title: "Driver's License front",
                    uploaded: c.dlFrontUploaded.value,
                    isLoading: loading("DLFront"),
                    onTap: () => c.pickDocument("DLFront"),
                  ),

                  _docTile(
                    context: context, // ✅
                    icon: Icons.badge,
                    title: "Driver's License back",
                    uploaded: c.dlBackUploaded.value,
                    isLoading: loading("DLBack"),
                    onTap: () => c.pickDocument("DLBack"),
                  ),

                  _docTile(
                    context: context, // ✅
                    icon: Icons.description,
                    title: "Registration Certificate (RC)",
                    uploaded: c.rcUploaded.value,
                    isLoading: loading("RC"),
                    onTap: () => c.pickDocument("RC"),
                  ),

                  _docTile(
                    context: context, // ✅
                    icon: Icons.credit_card,
                    title: c.selectedIdType.value == "PASSPORT"
                        ? "Passport"
                        : "National ID",
                    uploaded: c.idUploaded.value,
                    isLoading: loading(c.selectedIdType.value),
                    onTap: () => c.pickDocument(c.selectedIdType.value),
                  ),

                  _docTile(
                    context: context, // ✅
                    icon: Icons.camera_alt,
                    title: "Selfie",
                    uploaded: c.selfieUploaded.value,
                    isLoading: loading("SELFIE"),
                    onTap: () => c.pickSelfie(),
                  ),

                  _docTile(
                    context: context, // ✅
                    icon: Icons.verified_user,
                    title: "Vehicle Insurance",
                    uploaded: c.insuranceUploaded.value,
                    isLoading: loading("INS"),
                    onTap: () => c.pickDocument("INS"),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton(
                      onPressed:
                      (c.completed.value == 6 && !c.isSubmittingKyc.value)
                          ? () => c.submitKycDocuments()
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryColor,
                        disabledBackgroundColor:
                        Colors.grey.withValues(alpha: 0.3),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: c.isSubmittingKyc.value
                          ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                          : const Text(
                        "Submit for Verification",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  SizedBox(height: h * 0.03),
                ],
              ),
            ),
          );
        }),
      ),
          () {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (BuildContext context) => UploadDocumentsScreen(),
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════
  // DOC TILE
  // ═══════════════════════════════════════════════════
  Widget _docTile({
    required BuildContext context, // ✅ Added
    required IconData icon,
    required String title,
    required bool uploaded,
    required bool isLoading,
    VoidCallback? onTap,
  }) {
    final theme   = Theme.of(context);
    final colors  = theme.colorScheme;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = colors.onSurface;
    final t2      = colors.onSurface.withValues(alpha: 0.6);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isLoading
              ? colors.primary.withValues(alpha: 0.5)
              : uploaded
              ? Colors.green.withValues(alpha: 0.3)
              : divider,
          width: isLoading ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          /// ── Left icon box ───────────────────────────
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            height: 46,
            width: 46,
            decoration: BoxDecoration(
              color: isLoading
                  ? colors.primary.withValues(alpha: 0.15)
                  : uploaded
                  ? Colors.green.withValues(alpha: 0.1)
                  : colors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: isLoading
                ? Padding(
              padding: const EdgeInsets.all(11),
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: colors.primary,
              ),
            )
                : Icon(
              uploaded ? Icons.check_circle_rounded : icon,
              color: uploaded ? Colors.green : colors.primary,
              size: 24,
            ),
          ),

          const SizedBox(width: 15),

          /// ── Title + status ──────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: t1,
                  ),
                ),
                const SizedBox(height: 5),

                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.3),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: Row(
                    key: ValueKey(
                      isLoading ? 'loading' : uploaded ? 'done' : 'pending',
                    ),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isLoading) ...[
                        SizedBox(
                          width: 10,
                          height: 10,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            color: colors.primary,
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        isLoading
                            ? "Uploading..."
                            : uploaded
                            ? "Uploaded successfully"
                            : "Tap to upload",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                          isLoading ? FontWeight.w500 : FontWeight.w400,
                          color: isLoading
                              ? colors.primary
                              : uploaded
                              ? Colors.green
                              : t2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          /// ── Right action button ─────────────────────
          GestureDetector(
            onTap: isLoading ? null : onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isLoading
                    ? colors.primary.withValues(alpha: 0.08)
                    : uploaded
                    ? Colors.green.withValues(alpha: 0.12)
                    : card.withValues(alpha: 0.5),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isLoading
                      ? colors.primary.withValues(alpha: 0.3)
                      : uploaded
                      ? Colors.green.withValues(alpha: 0.3)
                      : divider,
                ),
              ),
              child: isLoading
                  ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.primary,
                ),
              )
                  : Icon(
                uploaded ? Icons.check_rounded : Icons.upload_rounded,
                color: uploaded ? Colors.green : t2,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════
  // ID TYPE CHIP
  // ═══════════════════════════════════════════════════
  Widget _darkChip(String label, String value) {
    return Obx(() {
      final selected = c.selectedIdType.value == value;
      return ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        selectedColor: kPrimaryColor,
        backgroundColor: const Color(0xFF1C1E21),
        labelStyle:
        TextStyle(color: selected ? Colors.white : Colors.white70),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
          side: BorderSide(
            color: selected
                ? kPrimaryColor
                : Colors.white.withValues(alpha: 0.1),
          ),
        ),
        onSelected: (_) => c.selectedIdType.value = value,
      );
    });
  }
}