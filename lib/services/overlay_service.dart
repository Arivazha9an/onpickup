import 'package:flutter_overlay_window/flutter_overlay_window.dart';

class OverlayService {
  static bool _overlayAlive = false;

  /// Request permission once
  static Future<void> requestPermission() async {
    await FlutterOverlayWindow.requestPermission();
  }

  /// 🔥 ALWAYS call this for a new ride
  static Future<void> showRideRequest(Map<String, dynamic> ride) async {
    // 1️⃣ Always start a NEW overlay
    await FlutterOverlayWindow.showOverlay(
      height: 180,
      width: 180,
      alignment: OverlayAlignment.centerLeft,
      flag: OverlayFlag.focusPointer,
      enableDrag: true,
    );

    _overlayAlive = true;

    // 2️⃣ Let overlay Flutter engine boot
    await Future.delayed(const Duration(milliseconds: 500));

    // 3️⃣ Expand overlay
    await FlutterOverlayWindow.resizeOverlay(300, 220, true);

    // 4️⃣ Wait a bit before sending data
    await Future.delayed(const Duration(milliseconds: 200));

    // 5️⃣ Send ride data
    FlutterOverlayWindow.shareData(ride);
  }

  static Stream<dynamic> get overlayStream =>
      FlutterOverlayWindow.overlayListener;

  /// Close overlay completely
  static Future<void> close() async {
    if (_overlayAlive) {
      await FlutterOverlayWindow.closeOverlay();
      _overlayAlive = false;
    }
  }
}
