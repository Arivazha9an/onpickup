// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:onpick/network/app_config.dart';
// import 'package:onpick/shared/sockets/app_socketservice.dart';

// class AppLifecycleService extends GetxService with WidgetsBindingObserver {
//   final isInBackground = false.obs;

//   @override
//   void onInit() {
//     super.onInit();
//     WidgetsBinding.instance.addObserver(this);
//   }

//   @override
//   void didChangeAppLifecycleState(AppLifecycleState state) {
//     switch (state) {
//       case AppLifecycleState.paused:
//       case AppLifecycleState.inactive:
//         isInBackground.value = true;
//         print("📴 App went to background");
//         break;

//       case AppLifecycleState.resumed:
//         isInBackground.value = false;
//         print("🟢 App resumed — checking socket...");
//         _reconnectIfNeeded(); // 🔥 KEY FIX
//         break;

//       default:
//         break;
//     }
//   }

//   void _reconnectIfNeeded() {
//     final socket = DriverSocketService();
//     final userId = ApiConfig.pref.getString("user_id");

//     if (userId == null || userId.isEmpty) return;

//     if (socket.socket == null || !socket.socket!.connected) {
//       print("🔌 Socket dead — reconnecting...");
//       socket.connect(
//         userId,
//       ); // This re-registers all listeners inside connect()
//     } else {
//       print("✅ Socket still alive");
//     }
//   }

//   @override
//   void onClose() {
//     WidgetsBinding.instance.removeObserver(this);
//     super.onClose();
//   }
// }
