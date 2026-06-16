import 'dart:convert';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

class OverlayService {
  /// Request overlay permission (call once)
  static Future<bool> requestPermission() async {
    return await FlutterOverlayWindow.isPermissionGranted() ||
        (await FlutterOverlayWindow.requestPermission() ?? false);
  }

  /// Show ride request overlay
  static Future<void> showRideRequest(Map<String, dynamic> rideData) async {
    final hasPermission = await requestPermission();
    if (!hasPermission) return;

    /// Send ride data to overlay isolate
    await FlutterOverlayWindow.showOverlay(
      enableDrag: false,
      overlayTitle: "New Ride Request",
      overlayContent: jsonEncode(rideData),
      flag: OverlayFlag.defaultFlag,
      visibility: NotificationVisibility.visibilityPublic,
      positionGravity: PositionGravity.auto,
      height: 300,
      width: 350,
    );
  }

  /// Close overlay
  static Future<void> close() async {
    await FlutterOverlayWindow.closeOverlay();
  }

  /// Listen overlay click events in main app
  static Stream<dynamic> get overlayStream =>
      FlutterOverlayWindow.overlayListener;
}
