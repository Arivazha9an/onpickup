// import 'dart:isolate';
// import 'package:flutter_foreground_task/flutter_foreground_task.dart';
// import 'package:onpickup_driver/services/driver_socket_service.dart';

// @pragma('vm:entry-point')
// void startCallback() {
//  FlutterForegroundTask.setTaskHandler(DriverForegroundHandler());
// }

// class DriverForegroundHandler extends ForegroundTaskHandler {
//   @override
//   void onStart(DateTime timestamp, SendPort? sendPort) async {
//     print("🚀 Foreground Service: Started");
//     // You might need to re-init some minimal config here
//     // since this is a new Isolate.
//   }

//   @override
//   void onRepeatEvent(DateTime timestamp, SendPort? sendPort) async {
//     // This repeats based on the interval you set (e.g., 5 seconds)
//     // Here is where you'd trigger the location update logic
//     // DriverSocketService().updateLocationManual();
//   }

//   @override
//   void onDestroy(DateTime timestamp, SendPort? sendPort) async {
//     print("🛑 Foreground Service: Destroyed");
//   }
// }
