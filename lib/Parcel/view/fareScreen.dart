// lib/screens/parcel/s7_fare_screen.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/Parcel/view/searchScreen.dart';
import 'package:onpick/utils/toast.dart';

import '../../const/colors.dart';
import '../../const/themes.dart';
import '../controller/parcelController.dart';


class FareScreen extends StatefulWidget {
  const FareScreen({super.key});

  @override
  State<FareScreen> createState() => _FareScreenState();
}

class _FareScreenState extends State<FareScreen> {
  final ctrl = Get.find<ParcelController>();
  final _commentCtrl = TextEditingController();
  bool _showCommentSheet = false;

  @override
  void initState() {
    super.initState();
    // Set a suggested base fare
    if (ctrl.fare.value == 0) ctrl.fare.value = 150;
    _commentCtrl.text = ctrl.comment.value;
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  void _showComment() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CommentSheet(
        initial: ctrl.comment.value,
        onDone: (text) {
          ctrl.setComment(text);
          setState(() {});
        },
      ),
    );
  }

  void _onFindDriver() {
    /// COMMENT REQUIRED VALIDATION
    if (ctrl.comment.value.trim().isEmpty) {
      showAppToast('Comments Required,Please add parcel description/comments');
      // Get.snackbar(
      //   'Comments Required',
      //   'Please add parcel description/comments',
      //   snackPosition: SnackPosition.BOTTOM,
      //   backgroundColor: Colors.red,
      //   colorText: Colors.white,
      //   margin: const EdgeInsets.all(16),
      //   borderRadius: 12,
      //   duration: const Duration(seconds: 3),
      // );
      _showComment();
      return;
    }
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    debugPrint('[FareScreen] 🚀 "Find a driver" button tapped');
    debugPrint('[FareScreen] fare       → ${ctrl.fare.value}');
    debugPrint('[FareScreen] comment    → "${ctrl.comment.value}"');
    debugPrint('[FareScreen] isNow      → ${ctrl.isNow.value}');
    debugPrint('[FareScreen] scheduled  → ${ctrl.scheduledTime.value}');
    debugPrint('[FareScreen] pickup     → ${ctrl.order.value.pickup?.shortAddress}');
    debugPrint('[FareScreen] dropoff    → ${ctrl.order.value.dropoff?.shortAddress}');
    debugPrint('[FareScreen] Calling ctrl.findDriver()...');
    debugPrint('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');

    ctrl.findDriver();

    debugPrint('[FareScreen] ✅ ctrl.findDriver() returned — navigating to SearchingScreen');

    Get.to(() => const SearchingScreen());
  }

  @override
  Widget build(BuildContext context) {
    final sh = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: kParcelBackground,
      body: Column(
        children: [
          // Map
          SizedBox(
            height: sh * 0.40,
            child: Stack(
              children: [
                Obx(() => GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: ctrl.order.value.pickup?.latLng ??
                        ctrl.currentLocation.value,
                    zoom: 11,
                  ),
                  markers: ctrl.markers,
                  polylines: ctrl.polylines,
                  myLocationEnabled: false,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                  compassEnabled: false,
                )),

                // Top bar
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Get.back(),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: const Icon(Icons.arrow_back,
                                  color: kParcelText1, size: 20),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Obx(() => _MiniRow(
                                      dot: kPrimaryColor,
                                      text: ctrl.order.value.pickup
                                          ?.shortAddress ??
                                          '')),
                                  const SizedBox(height: 2),
                                  Obx(() => _MiniRow(
                                      dot: kDropRed,
                                      text: ctrl.order.value.dropoff
                                          ?.shortAddress ??
                                          '')),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Fare panel
          Expanded(
            child: Container(
              color: Colors.white,
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  const Text(
                    'Parcel delivery',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: kParcelText1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Offer your fare',
                    style: TextStyle(color: kParcelText2, fontSize: 13),
                  ),
                  const SizedBox(height: 20),

                  // Fare adjuster
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: kParcelBackground,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Decrease
                        _FareButton(
                          label: '−10',
                          onTap: ctrl.decreaseFare,
                        ),
                        // Fare display
                        Obx(() => Column(
                          children: [
                            Text(
                              '₹${ctrl.fare.value.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                color: kParcelText1,
                              ),
                            ),
                            const Text(
                              'Tap to offer',
                              style: TextStyle(
                                  color: kParcelText2, fontSize: 11),
                            ),
                          ],
                        )),
                        // Increase
                        _FareButton(
                          label: '+10',
                          onTap: ctrl.increaseFare,
                          isIncrease: true,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // "Good fare" indicator
                  Obx(() {
                    final f = ctrl.fare.value;
                    final isGood = f >= 120;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: isGood
                              ? kParcelPrimary.withOpacity(0.1)
                              : kParcelAccent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isGood
                                  ? Icons.thumb_up_outlined
                                  : Icons.thumb_down_outlined,
                              size: 16,
                              color: isGood ? kParcelPrimary : kParcelAccent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isGood
                                  ? 'Good fare. Your request gets priority'
                                  : 'Low fare. Raise for faster matching',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isGood
                                    ? kParcelPrimary
                                    : kParcelAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 16),

                  // Date/time & Comments
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        // Schedule
                        _InfoTile(
                          icon: Icons.access_time,
                          label: 'Date and time',
                          value: ctrl.isNow.value
                              ? 'Now'
                              : _formatDateTime(
                              ctrl.scheduledTime.value),
                          onTap: () => Get.back(),
                        ),
                        const Divider(height: 1, color: kParcelDivider),
                        // Comment
                        _InfoTile(
                          icon: Icons.chat_bubble_outline,
                          label: 'Comments *',
                          value: ctrl.comment.value.isEmpty
                              ? 'Add parcel description (Required)'
                              : ctrl.comment.value,
                          onTap: _showComment,
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Find a driver button
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                        20,
                        0,
                        20,
                        MediaQuery.of(context).padding.bottom + 16),
                    child: Row(
                      children: [
                        // Cash icon
                        Container(
                          width: 48,
                          height: 54,
                          decoration: BoxDecoration(
                            color: kParcelBackground,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.payments_outlined,
                              color: kPrimaryColor, size: 24),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: SizedBox(
                            height: 54,
                            child: ElevatedButton(
                              onPressed: _onFindDriver,   // ← updated
                              style: ElevatedButton.styleFrom(
                                backgroundColor: kPrimaryColor,
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(14)),
                                elevation: 0,
                              ),
                              child: const Text(
                                'Find a driver',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return 'Now';
    return '${dt.day} ${_months[dt.month - 1]} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
}

class _FareButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool isIncrease;

  const _FareButton({
    required this.label,
    required this.onTap,
    this.isIncrease = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        height: 56,
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 6,
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isIncrease ? kParcelPrimary : kParcelError,
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: kParcelText2, size: 22),
      title: Text(label,
          style: const TextStyle(
              fontSize: 11, color: kParcelText2, fontWeight: FontWeight.w500)),
      subtitle: Text(
        value,
        style: const TextStyle(
            fontSize: 13,
            color: kParcelText1,
            fontWeight: FontWeight.w600),
      ),
      trailing:
      const Icon(Icons.chevron_right, color: kParcelText2, size: 20),
      onTap: onTap,
    );
  }
}

class _MiniRow extends StatelessWidget {
  final Color dot;
  final String text;

  const _MiniRow({required this.dot, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: kParcelText1),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

// Comment bottom sheet
class _CommentSheet extends StatefulWidget {
  final String initial;
  final ValueChanged<String> onDone;

  const _CommentSheet({required this.initial, required this.onDone});

  @override
  State<_CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends State<_CommentSheet> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Comments',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: kParcelText1),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.close, color: kParcelText2),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _ctrl,
            autofocus: true,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'For example: a small box, about 1kg',
              hintStyle: const TextStyle(color: kParcelText2, fontSize: 13),
              filled: true,
              fillColor: kParcelBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                const BorderSide(color: kPrimaryColor, width: 1.5),
              ),
            ),
            style: const TextStyle(fontSize: 14, color: kParcelText1),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                widget.onDone(_ctrl.text);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryColor,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: const Text('Done',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}