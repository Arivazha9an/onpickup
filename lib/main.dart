// import 'dart:async';
// import 'dart:io';
// import 'dart:math' as math;
// import 'package:firebase_core/firebase_core.dart';
// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_easyloading/flutter_easyloading.dart';
// import 'package:get/get.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:google_maps_flutter/google_maps_flutter.dart';
// import 'package:loading_animation_widget/loading_animation_widget.dart';
// import 'package:onpick/const/colors.dart';
// import 'package:onpick/customer/view/Ride_Booking/ride_searching/ride_tracking_screen.dart';
// import 'package:onpick/customer/view/homescreen.dart';
// import 'package:onpick/driver/view/Ride/DriverDashboardScreen.dart';
// import 'package:onpick/driver/view/kyc/verification_page.dart';
// import 'package:onpick/network/api_services.dart';
// import 'package:onpick/network/app_config.dart';
// import 'package:onpick/firebase_options.dart';
// import 'package:onpick/shared/auth/view/login.dart';
// import 'package:onpick/shared/auth/view/splashScreen.dart';
// import 'package:onpick/shared/screens/setup_profilescreen.dart';
// import 'package:onpick/shared/sockets/driver_sockets.dart';
// import 'package:onpick/shared/sockets/user_sockets.dart';
// import 'package:onpick/shared/theme/ThemeNotifier.dart';
// import 'package:onpick/utils/FCM.dart';
// import 'package:onpick/widgets/role_switcher.dart';
// import 'package:overlay_support/overlay_support.dart';
// import 'const/themes.dart';
// import 'customer/bottombarController.dart';
// import 'package:provider/provider.dart';
//
// import 'driver/view/kyc/kycVerificationPage.dart';
// const String kUserTypeKey = 'user_type';
// const String kUserTypeCustomer = 'customer';
// const String kUserTypeDriver = 'driver';
//
// String? _lastUserSocketUserId;
// String? _lastDriverSocketUserId;
//
// bool _driverSocketConnecting = false;
// bool _userSocketConnecting = false;
//
// void main() async {
//   HttpOverrides.global = _DevHttpOverrides();
//   WidgetsFlutterBinding.ensureInitialized();
//
//
//   await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
//
//   SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
//
//   await ApiConfig.init();
//   await initFCM();
//   // await NotificationService.init();
//   Get.put(RoleSwitcherController(), permanent: true);
//   Get.put(BottomNavController(), permanent: true);
//   FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
//   configLoading(ApiConfig.pref.getString(kUserTypeKey));
//   // Get.put(ThemeController());
//   Get.put(ThemeController(), permanent: true);
//   runApp(ChangeNotifierProvider(create: (_) => ThemeNotifier(),
//   child: const RootApp()));
// }
//
// class RootApp extends StatelessWidget {
//   const RootApp({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return GetBuilder<ThemeController>(
//       builder: (themeC) => OverlaySupport(
//         child: GetMaterialApp(
//           debugShowCheckedModeBanner: false,
//           title: 'OnPick',
//           theme: lightTheme,
//           darkTheme: darkTheme,
//           themeMode: themeC.themeMode,
//           builder: (context, child) {
//             child = DefaultTextStyle(
//               style: const TextStyle(fontFamily: 'Geist'),
//               child: child!,
//             );
//             return EasyLoading.init()(context, child);
//           },
//           home: const SplashScreen(), // ✅
//         ),
//       ),
//     );
//   }
// }
//
// Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
//   await Firebase.initializeApp();
//   print("🔙 BACKGROUND MESSAGE: ${message.messageId}");
// }
//
// class AppShell extends StatefulWidget {
//   const AppShell({super.key});
//
//   @override
//   State<AppShell> createState() => _AppShellState();
// }
//
// class _AppShellState extends State<AppShell> {
//   @override
//   void initState() {
//     super.initState();
//     _bootIfNeeded();
//   }
//
//   void _bootIfNeeded() {
//     final String? userType = ApiConfig.pref.getString(kUserTypeKey);
//     final String userId = ApiConfig.pref.getString('user_id') ?? '';
//     final bool isLoggedIn =
//         (ApiConfig.pref.getString('access_token') ?? '').isNotEmpty;
//
//     if (!isLoggedIn || userId.isEmpty) return;
//
//     final ctrl = RoleSwitcherController.to;
//     if (ctrl.role.value != (userType ?? kUserTypeCustomer)) {
//       ctrl.role.value = userType ?? kUserTypeCustomer;
//     }
//
//     if (userType == kUserTypeDriver) {
//       // Get.put(AppLifecycleService(), permanent: true);
//       _initDriverSocket(userId);
//     } else if (userType == kUserTypeCustomer) {
//       _initUserSocket(userId);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Obx(() {
//       final role = RoleSwitcherController.to.role.value;
//       return role == kUserTypeDriver
//           ? const DriverStartupRouter()
//           : const CustomerStartupRouter();
//     });
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // SOCKET HELPERS
// // ─────────────────────────────────────────────────────────────────────────────
//
// void _initUserSocket(String userId, {bool forceReconnect = false}) {
//   if (!forceReconnect && _lastUserSocketUserId == userId) return;
//   if (_userSocketConnecting && !forceReconnect) return;
//   _userSocketConnecting = true;
//   _lastUserSocketUserId = userId;
//   _attachUserRecoveryCallback(userId, forceReconnect: forceReconnect);
//   _userSocketConnecting = false;
// }
//
// void _attachUserRecoveryCallback(String userId, {bool forceReconnect = false}) {
//   UserSocketService().onRecoveryNavigate = (rideData) {
//     void navigate() {
//       if (Get.currentRoute == '/RideTrackingScreen') return;
//       Get.to(
//         () => RideTrackingScreen(
//           rideId: rideData['rideId'] ?? '',
//           driverId: rideData['driverId'] ?? '',
//           driverName: rideData['driverName'] ?? 'Driver',
//           avatarUrl: rideData['avatarUrl'],
//           otp: rideData['rideOtp'] ?? '',
//           initialRideStatus: rideData['initialRideStatus'],
//           pickupLatLng: LatLng(
//             (rideData['pickupLat'] as num?)?.toDouble() ?? 0.0,
//             (rideData['pickupLng'] as num?)?.toDouble() ?? 0.0,
//           ),
//           destinationLatLng: LatLng(
//             (rideData['destLat'] as num?)?.toDouble() ?? 0.0,
//             (rideData['destLng'] as num?)?.toDouble() ?? 0.0,
//           ),
//           pickupAddress: rideData['pickupAddress'] ?? '',
//           destinationAddress: rideData['destAddress'] ?? '',
//           offeredFare: (rideData['offeredFare'] as num?)?.toDouble() ?? 0.0,
//         ),
//         transition: Transition.fadeIn,
//       );
//     }
//
//     if (Get.context != null) {
//       navigate();
//     } else {
//       Timer.periodic(const Duration(milliseconds: 100), (t) {
//         if (Get.context != null) {
//           t.cancel();
//           navigate();
//         }
//       });
//     }
//   };
//   UserSocketService().connect(userId, forceReconnect: forceReconnect);
// }
//
// void _initDriverSocket(String userId, {bool forceReconnect = false}) async {
//   if (!forceReconnect && _lastDriverSocketUserId == userId) return;
//   if (_driverSocketConnecting && !forceReconnect) return; // ← add this guard
//   _driverSocketConnecting = true;
//   _lastDriverSocketUserId = userId;
//   DriverSocketService().connect(userId, forceReconnect: forceReconnect);
//   _driverSocketConnecting = false;
// }
//
// void configLoading(String? userType) {
//   if (userType == kUserTypeDriver) {
//     EasyLoading.instance
//       ..displayDuration = const Duration(milliseconds: 2000)
//       ..indicatorWidget = LoadingAnimationWidget.staggeredDotsWave(
//         color: kPrimaryColor,
//         size: 50,
//       )
//       ..loadingStyle = EasyLoadingStyle.custom
//       ..maskType = EasyLoadingMaskType.black
//       ..backgroundColor = Colors.white
//       ..indicatorColor = kPrimaryColor
//       ..textColor = kPrimaryColor
//       // ignore: deprecated_member_use
//       ..maskColor = Colors.black.withOpacity(0.5)
//       ..userInteractions = false
//       ..dismissOnTap = false
//       ..boxShadow = [];
//   } else {
//     EasyLoading.instance
//       ..displayDuration = const Duration(milliseconds: 2000)
//       ..loadingStyle = EasyLoadingStyle.custom
//       ..maskType = EasyLoadingMaskType.custom
//       ..backgroundColor = Colors.transparent
//       ..indicatorColor = Colors.transparent
//       ..textColor = Colors.transparent
//       ..maskColor = Colors.black.withOpacity(0.6)
//       ..userInteractions = false
//       ..dismissOnTap = false
//       ..boxShadow = []
//       ..contentPadding = const EdgeInsets.all(0);
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // THEME
// // ─────────────────────────────────────────────────────────────────────────────
// ThemeData buildDarkTheme({bool isDriver = false}) {
//   const bg = Color(0xFF111315);
//   const card = Color(0xFF1C1F24);
//   const border = Color(0xFF2A2E35);
//
//   final soraText = GoogleFonts.soraTextTheme(
//     const TextTheme(
//       titleLarge: TextStyle(
//         fontWeight: FontWeight.w700,
//         color: Color(0xFFE4E6EB),
//       ),
//       bodyLarge: TextStyle(
//         fontWeight: FontWeight.w500,
//         color: Color(0xFFD0D2D6),
//       ),
//       bodyMedium: TextStyle(
//         fontWeight: FontWeight.w400,
//         color: Color(0xFFA8ADB4),
//       ),
//     ),
//   );
//
//   return ThemeData(
//     brightness: Brightness.dark,
//     useMaterial3: true,
//     textTheme: soraText,
//     scaffoldBackgroundColor: bg,
//     canvasColor: bg,
//     cardColor: card,
//     dividerColor: border,
//     colorScheme: const ColorScheme.dark(
//       primary: Color(0xFF3B82F6),
//       secondary: Color(0xFF3B82F6),
//       surface: card,
//       background: bg,
//     ),
//     appBarTheme: AppBarTheme(
//       backgroundColor: bg,
//       elevation: 0,
//       centerTitle: true,
//       surfaceTintColor: Colors.transparent,
//       titleTextStyle: GoogleFonts.sora(
//         fontSize: 18,
//         fontWeight: FontWeight.w600,
//         color: const Color(0xFFE4E6EB),
//       ),
//     ),
//     dialogTheme: DialogThemeData(
//       titleTextStyle: GoogleFonts.sora(
//         fontSize: 18,
//         fontWeight: FontWeight.w600,
//         color: const Color(0xFFE4E6EB),
//       ),
//       contentTextStyle: GoogleFonts.sora(
//         fontSize: 14,
//         fontWeight: FontWeight.w400,
//         color: const Color(0xFFA8ADB4),
//       ),
//     ),
//     inputDecorationTheme: InputDecorationTheme(
//       filled: true,
//       fillColor: card,
//       hintStyle: GoogleFonts.sora(
//         color: const Color(0xFF8A8F98),
//         fontWeight: FontWeight.w400,
//       ),
//     ),
//     bottomSheetTheme: const BottomSheetThemeData(
//       backgroundColor: card,
//       surfaceTintColor: Colors.transparent,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
//       ),
//     ),
//     cardTheme: CardThemeData(
//       color: card,
//       elevation: 0,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(18),
//         side: const BorderSide(color: border, width: 1),
//       ),
//     ),
//     iconTheme: const IconThemeData(color: Color(0xFFB0B3B8)),
//     switchTheme: isDriver
//         ? SwitchThemeData(
//             thumbColor: WidgetStateProperty.all(Colors.white),
//             trackColor: WidgetStateProperty.resolveWith(
//               (s) => s.contains(WidgetState.selected)
//                   ? const Color(0xFF3B82F6)
//                   : border,
//             ),
//           )
//         : null,
//   );
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // APP USER TYPE
// // ─────────────────────────────────────────────────────────────────────────────
// class AppUserType {
//   static String? get current => ApiConfig.pref.getString(kUserTypeKey);
//
//   static bool get isDriver => current == kUserTypeDriver;
//
//   static bool get isCustomer => current == kUserTypeCustomer;
//
//   static Future<void> set(String type) =>
//       ApiConfig.pref.setString(kUserTypeKey, type);
//
//   static Future<void> clear() => ApiConfig.pref.remove(kUserTypeKey);
//
//   static void _disconnectCurrent() {
//     final oldRole = current;
//     if (oldRole == kUserTypeCustomer) {
//       UserSocketService().disconnect();
//       _lastUserSocketUserId = null; // allow re-init after switch
//     } else if (oldRole == kUserTypeDriver) {
//       DriverSocketService().goOffline();
//       DriverSocketService().disconnect();
//       _lastDriverSocketUserId = null; // allow re-init after switch
//     }
//   }
//
//   static Future<void> switchTo(String newRole) async {
//     if (current == newRole) return;
//
//     _disconnectCurrent();
//     await set(newRole);
//     configLoading(newRole);
//
//     final String uid = ApiConfig.pref.getString('user_id') ?? '';
//     if (uid.isNotEmpty) {
//       if (newRole == kUserTypeDriver) {
//         // if (!Get.isRegistered<AppLifecycleService>()) {
//         //   Get.put(AppLifecycleService(), permanent: true);
//         // }
//         // ✅ FIX: await so the socket is connected before the UI swaps
//         DriverSocketService().connect(uid, forceReconnect: true);
//       } else {
//         await UserSocketService().connect(uid, forceReconnect: true);
//       }
//     }
//
//     RoleSwitcherController.to.role.value = newRole;
//   }
//
//   // static Future<void> setOnLogin(String type) async {
//   //   await set(type);
//   //   configLoading(type);
//   //
//   //   final String uid = ApiConfig.pref.getString('user_id') ?? '';
//   //   if (uid.isNotEmpty) {
//   //     if (type == kUserTypeDriver) {
//   //       // if (!Get.isRegistered<AppLifecycleService>()) {
//   //       //   Get.put(AppLifecycleService(), permanent: true);
//   //       // }
//   //       _initDriverSocket(uid);
//   //     } else {
//   //       _initUserSocket(uid);
//   //     }
//   //   }
//   //
//   //   Get.until((route) => route.isFirst);
//   //   RoleSwitcherController.to.role.value = type;
//   // }
//   static Future<void> setOnLogin(String type) async {
//     await set(type);
//     configLoading(type);
//
//     final String uid = ApiConfig.pref.getString('user_id') ?? '';
//     if (uid.isNotEmpty) {
//       if (type == kUserTypeDriver) {
//         _initDriverSocket(uid);
//       } else {
//         _initUserSocket(uid);
//       }
//     }
//
//     // Set role BEFORE navigating so AppShell's Obx renders the right router
//     RoleSwitcherController.to.role.value = type;
//
//     // Navigate to AppShell (the root) — Obx will pick Driver or Customer
//     Get.offAll(() => const AppShell());
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // HTTP OVERRIDES
// // ─────────────────────────────────────────────────────────────────────────────
// class _DevHttpOverrides extends HttpOverrides {
//   @override
//   HttpClient createHttpClient(SecurityContext? context) {
//     return super.createHttpClient(context)
//       ..badCertificateCallback =
//           (X509Certificate cert, String host, int port) => true;
//   }
// }
//
// // ═════════════════════════════════════════════════════════════════════════════
// // SHARED SHIMMER PRIMITIVE
// // ═════════════════════════════════════════════════════════════════════════════
//
// // ═══════════════════════════════════════════════════════════════
// // THEME-AWARE SHIMMER
// // ═══════════════════════════════════════════════════════════════
// class _Shimmer extends StatefulWidget {
//   final double width;
//   final double height;
//   final BorderRadiusGeometry borderRadius;
//   final bool isCircle;
//
//   const _Shimmer({
//     this.width = double.infinity,
//     required this.height,
//     this.borderRadius = const BorderRadius.all(Radius.circular(8)),
//     this.isCircle = false,
//   });
//
//   const _Shimmer.circle({required double size})
//       : width = size,
//         height = size,
//         borderRadius = const BorderRadius.all(Radius.circular(999)),
//         isCircle = true;
//
//   @override
//   State<_Shimmer> createState() => _ShimmerState();
// }
//
// class _ShimmerState extends State<_Shimmer>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;
//   late Animation<double> _anim;
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1400),
//     )..repeat();
//     _anim = Tween<double>(begin: -1.5, end: 2.5).animate(
//       CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
//     );
//   }
//
//   @override
//   void dispose() {
//     _ctrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     // ✅ Theme-aware colors
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//
//     final Color base  = isDark ? const Color(0xFF1E2125) : const Color(0xFFE8E8E8);
//     final Color shine = isDark ? const Color(0xFF2C3038) : const Color(0xFFF5F5F5);
//
//     return AnimatedBuilder(
//       animation: _anim,
//       builder: (_, __) => Container(
//         width: widget.width,
//         height: widget.height,
//         decoration: BoxDecoration(
//           borderRadius: widget.isCircle ? null : widget.borderRadius,
//           shape: widget.isCircle ? BoxShape.circle : BoxShape.rectangle,
//           gradient: LinearGradient(
//             begin: Alignment.centerLeft,
//             end: Alignment.centerRight,
//             stops: const [0.0, 0.5, 1.0],
//             colors: [base, shine, base],
//             transform: _SlideTransform(_anim.value),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// class _SlideTransform extends GradientTransform {
//   final double slide;
//
//   const _SlideTransform(this.slide);
//
//   @override
//   Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
//       Matrix4.translationValues(bounds.width * slide, 0, 0);
// }
//
// // ═════════════════════════════════════════════════════════════════════════════
// // CUSTOMER STARTUP SKELETON
// // ═════════════════════════════════════════════════════════════════════════════
//
// const Color _hBg = Color(0xFF0F1012);
// const Color _hSheet = Color(0xFF161719);
// const Color _hCard = Color(0xFF1C1E21);
// const Color _hDivider = Color(0xFF2A2D32);
//
// // ═══════════════════════════════════════════════════════════════
// // CUSTOMER SKELETON — theme-aware
// // ═══════════════════════════════════════════════════════════════
// class _CustomerSkeleton extends StatelessWidget {
//   const _CustomerSkeleton();
//
//   @override
//   Widget build(BuildContext context) {
//     final top     = MediaQuery.of(context).padding.top;
//     final bot     = MediaQuery.of(context).padding.bottom;
//     final isDark  = Theme.of(context).brightness == Brightness.dark;
//
//     // ✅ Theme-aware skeleton colors
//     final bg      = isDark ? const Color(0xFF0F1012)  : const Color(0xFFF5F6FA);
//     final sheet   = isDark ? const Color(0xFF161719)  : const Color(0xFFFFFFFF);
//     final card    = isDark ? const Color(0xFF1C1E21)  : const Color(0xFFFFFFFF);
//     final divider = isDark ? const Color(0xFF2A2D32)  : const Color(0xFFE5E7EB);
//
//     return Scaffold(
//       backgroundColor: bg,
//       bottomNavigationBar: Container(
//         padding: EdgeInsets.fromLTRB(0, 8, 0, bot + 12),
//         decoration: BoxDecoration(
//           color: sheet,
//           border: Border(top: BorderSide(color: divider)),
//         ),
//         child: Row(
//           mainAxisAlignment: MainAxisAlignment.spaceAround,
//           children: List.generate(
//             4,
//                 (_) => Column(
//               mainAxisSize: MainAxisSize.min,
//               children: const [
//                 _Shimmer.circle(size: 24),
//                 SizedBox(height: 6),
//                 _Shimmer(
//                   width: 40,
//                   height: 11,
//                   borderRadius: BorderRadius.all(Radius.circular(6)),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//       body: Column(
//         children: [
//           SizedBox(height: top + 12),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//             decoration: BoxDecoration(
//               color: sheet,
//               border: Border(bottom: BorderSide(color: divider)),
//             ),
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//               children: [
//                 Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Row(children: const [
//                       _Shimmer.circle(size: 24),
//                       SizedBox(width: 8),
//                       _Shimmer(
//                         width: 52,
//                         height: 18,
//                         borderRadius: BorderRadius.all(Radius.circular(6)),
//                       ),
//                     ]),
//                     const SizedBox(height: 8),
//                     const _Shimmer(
//                       width: 50,
//                       height: 3,
//                       borderRadius: BorderRadius.all(Radius.circular(2)),
//                     ),
//                   ],
//                 ),
//                 ...List.generate(3, (_) => const _Shimmer.circle(size: 24)),
//               ],
//             ),
//           ),
//           Expanded(
//             child: ListView(
//               padding: const EdgeInsets.all(16),
//               physics: const NeverScrollableScrollPhysics(),
//               children: [
//                 const _Shimmer(
//                   height: 56,
//                   borderRadius: BorderRadius.all(Radius.circular(28)),
//                 ),
//                 const SizedBox(height: 20),
//                 Row(children: const [
//                   _Shimmer(
//                     width: 28,
//                     height: 28,
//                     borderRadius: BorderRadius.all(Radius.circular(8)),
//                   ),
//                   SizedBox(width: 10),
//                   _Shimmer(
//                     width: 60,
//                     height: 13,
//                     borderRadius: BorderRadius.all(Radius.circular(6)),
//                   ),
//                 ]),
//                 const SizedBox(height: 10),
//                 // ✅ card color passed via Container
//                 Container(
//                   decoration: BoxDecoration(
//                     color: sheet,
//                     borderRadius: BorderRadius.circular(16),
//                     border: Border.all(color: divider),
//                   ),
//                   child: Column(
//                     children: List.generate(3, (i) {
//                       final isLast = i == 2;
//                       return Column(
//                         children: [
//                           Padding(
//                             padding: const EdgeInsets.symmetric(
//                                 horizontal: 14, vertical: 13),
//                             child: Row(
//                               children: [
//                                 const _Shimmer(
//                                   width: 36,
//                                   height: 36,
//                                   borderRadius:
//                                   BorderRadius.all(Radius.circular(10)),
//                                 ),
//                                 const SizedBox(width: 12),
//                                 Expanded(
//                                   child: Column(
//                                     crossAxisAlignment:
//                                     CrossAxisAlignment.start,
//                                     children: const [
//                                       _Shimmer(
//                                         width: 140,
//                                         height: 13,
//                                         borderRadius: BorderRadius.all(
//                                             Radius.circular(6)),
//                                       ),
//                                       SizedBox(height: 6),
//                                       _Shimmer(
//                                         width: 100,
//                                         height: 11,
//                                         borderRadius: BorderRadius.all(
//                                             Radius.circular(6)),
//                                       ),
//                                     ],
//                                   ),
//                                 ),
//                               ],
//                             ),
//                           ),
//                           if (!isLast)
//                             Divider(
//                               color: divider,
//                               height: 1,
//                               indent: 62,
//                               endIndent: 14,
//                             ),
//                         ],
//                       );
//                     }),
//                   ),
//                 ),
//                 const SizedBox(height: 30),
//                 const _Shimmer(
//                   width: 120,
//                   height: 20,
//                   borderRadius: BorderRadius.all(Radius.circular(6)),
//                 ),
//                 const SizedBox(height: 16),
//                 GridView.count(
//                   crossAxisCount: 3,
//                   shrinkWrap: true,
//                   physics: const NeverScrollableScrollPhysics(),
//                   mainAxisSpacing: 20,
//                   crossAxisSpacing: 20,
//                   childAspectRatio: 1.1,
//                   children: List.generate(
//                     4,
//                         (_) => Container(
//                       decoration: BoxDecoration(
//                         color: card,
//                         borderRadius: BorderRadius.circular(20),
//                         border: Border.all(color: divider),
//                       ),
//                       child: Column(
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         children: const [
//                           _Shimmer.circle(size: 38),
//                           SizedBox(height: 10),
//                           _Shimmer(
//                             width: 48,
//                             height: 13,
//                             borderRadius:
//                             BorderRadius.all(Radius.circular(6)),
//                           ),
//                           SizedBox(height: 5),
//                           _Shimmer(
//                             width: 64,
//                             height: 11,
//                             borderRadius:
//                             BorderRadius.all(Radius.circular(6)),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// // ═══════════════════════════════════════════════════════════════
// // DRIVER SKELETON — theme-aware
// // ═══════════════════════════════════════════════════════════════
// class _DriverSkeleton extends StatelessWidget {
//   const _DriverSkeleton();
//
//   @override
//   Widget build(BuildContext context) {
//     final top    = MediaQuery.of(context).padding.top;
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//
//     // ✅ Theme-aware skeleton colors
//     final bg      = isDark ? const Color(0xFF111315)  : const Color(0xFFF5F6FA);
//     final card    = isDark ? const Color(0xFF1C1F24)  : const Color(0xFFFFFFFF);
//     final border  = isDark ? const Color(0xFF2A2E35)  : const Color(0xFFE5E7EB);
//
//     return Scaffold(
//       backgroundColor: bg,
//       body: SingleChildScrollView(
//         physics: const NeverScrollableScrollPhysics(),
//         padding: EdgeInsets.fromLTRB(18, top + 11, 18, 40),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Row(
//               children: [
//                 const _Shimmer.circle(size: 58),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: const [
//                       _Shimmer(
//                         width: 80, height: 11,
//                         borderRadius: BorderRadius.all(Radius.circular(6)),
//                       ),
//                       SizedBox(height: 8),
//                       _Shimmer(
//                         width: 140, height: 18,
//                         borderRadius: BorderRadius.all(Radius.circular(6)),
//                       ),
//                     ],
//                   ),
//                 ),
//                 const _Shimmer.circle(size: 46),
//                 const SizedBox(width: 10),
//                 const _Shimmer.circle(size: 46),
//               ],
//             ),
//             const SizedBox(height: 28),
//             Container(
//               width: double.infinity,
//               padding: const EdgeInsets.all(20),
//               decoration: BoxDecoration(
//                 color: card,
//                 borderRadius: BorderRadius.circular(26),
//                 border: Border.all(color: border.withOpacity(0.5)),
//               ),
//               child: Row(
//                 children: [
//                   const _Shimmer.circle(size: 12),
//                   const SizedBox(width: 14),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: const [
//                         _Shimmer(width: 50, height: 11,
//                             borderRadius: BorderRadius.all(Radius.circular(6))),
//                         SizedBox(height: 8),
//                         _Shimmer(width: 130, height: 18,
//                             borderRadius: BorderRadius.all(Radius.circular(6))),
//                         SizedBox(height: 6),
//                         _Shimmer(width: 180, height: 11,
//                             borderRadius: BorderRadius.all(Radius.circular(6))),
//                       ],
//                     ),
//                   ),
//                   const SizedBox(width: 12),
//                   const _Shimmer(
//                     width: 62, height: 34,
//                     borderRadius: BorderRadius.all(Radius.circular(17)),
//                   ),
//                 ],
//               ),
//             ),
//             const SizedBox(height: 28),
//             const _Shimmer(width: 130, height: 20,
//                 borderRadius: BorderRadius.all(Radius.circular(6))),
//             const SizedBox(height: 16),
//             GridView.count(
//               crossAxisCount: 2,
//               shrinkWrap: true,
//               physics: const NeverScrollableScrollPhysics(),
//               crossAxisSpacing: 14,
//               mainAxisSpacing: 14,
//               childAspectRatio: 1.35,
//               children: List.generate(
//                 4,
//                     (_) => Container(
//                   padding: const EdgeInsets.all(16),
//                   decoration: BoxDecoration(
//                     color: card,
//                     borderRadius: BorderRadius.circular(22),
//                     border: Border.all(color: border.withOpacity(0.5)),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: const [
//                       _Shimmer(width: 40, height: 40,
//                           borderRadius: BorderRadius.all(Radius.circular(12))),
//                       Spacer(),
//                       _Shimmer(width: 60, height: 14,
//                           borderRadius: BorderRadius.all(Radius.circular(6))),
//                       SizedBox(height: 6),
//                       _Shimmer(width: 24, height: 3,
//                           borderRadius: BorderRadius.all(Radius.circular(4))),
//                     ],
//                   ),
//                 ),
//               ),
//             ),
//             const SizedBox(height: 28),
//             Container(
//               padding: const EdgeInsets.all(20),
//               decoration: BoxDecoration(
//                 color: card,
//                 borderRadius: BorderRadius.circular(26),
//                 border: Border.all(color: border.withOpacity(0.5)),
//               ),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       const _Shimmer(width: 110, height: 16,
//                           borderRadius: BorderRadius.all(Radius.circular(6))),
//                       Row(
//                         children: List.generate(
//                           3,
//                               (i) => Padding(
//                             padding: const EdgeInsets.only(left: 6),
//                             child: _Shimmer(width: 46, height: 24,
//                                 borderRadius: const BorderRadius.all(
//                                     Radius.circular(20))),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 24),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                     children: [
//                       _statSkeleton(),
//                       Container(width: 1, height: 50,
//                           color: border.withOpacity(0.4)),
//                       _statSkeleton(),
//                       Container(width: 1, height: 50,
//                           color: border.withOpacity(0.4)),
//                       _statSkeleton(),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//             const SizedBox(height: 28),
//             Container(
//               padding: const EdgeInsets.all(18),
//               decoration: BoxDecoration(
//                 color: card,
//                 borderRadius: BorderRadius.circular(22),
//                 border: Border.all(color: border.withOpacity(0.3)),
//               ),
//               child: Row(
//                 children: [
//                   const _Shimmer(width: 50, height: 50,
//                       borderRadius: BorderRadius.all(Radius.circular(14))),
//                   const SizedBox(width: 14),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: const [
//                         _Shimmer(width: 90, height: 14,
//                             borderRadius: BorderRadius.all(Radius.circular(6))),
//                         SizedBox(height: 8),
//                         _Shimmer(height: 11,
//                             borderRadius: BorderRadius.all(Radius.circular(6))),
//                         SizedBox(height: 5),
//                         _Shimmer(width: 160, height: 11,
//                             borderRadius: BorderRadius.all(Radius.circular(6))),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _statSkeleton() {
//     return Column(
//       children: const [
//         _Shimmer.circle(size: 52),
//         SizedBox(height: 10),
//         _Shimmer(width: 50, height: 18,
//             borderRadius: BorderRadius.all(Radius.circular(6))),
//         SizedBox(height: 4),
//         _Shimmer(width: 36, height: 11,
//             borderRadius: BorderRadius.all(Radius.circular(6))),
//       ],
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // CUSTOMER ROUTER
// // ─────────────────────────────────────────────────────────────────────────────
// class CustomerStartupRouter extends StatefulWidget {
//   const CustomerStartupRouter({super.key});
//
//   @override
//   State<CustomerStartupRouter> createState() => _CustomerStartupRouterState();
// }
//
// class _CustomerStartupRouterState extends State<CustomerStartupRouter> {
//   Widget? _target;
//
//   @override
//   void initState() {
//     super.initState();
//     _checkProfile();
//   }
//
//   // In _CustomerStartupRouterState._checkProfile():
//   Future<void> _checkProfile() async {
//     final token = ApiConfig.pref.getString('access_token') ?? '';
//     if (token.isEmpty) {
//       if (mounted) setState(() => _target = LoginScreen());
//       return;
//     }
//     try {
//       final res = await ApiConfig.get(ApiServices.auth, '/api/v1/users/me');
//       final profile = res.data['data']['profile'];
//       if (!mounted) return;
//       setState(
//         () => _target = profile == null
//             ? const SetupProfileScreen()
//             : const HomeScreen(),
//       );
//     } catch (_) {
//       if (mounted) setState(() => _target = LoginScreen());
//     }
//   }
//
//   // Future<void> _checkProfile() async {
//   //   try {
//   //     final res = await ApiConfig.get(ApiServices.auth, '/api/v1/users/me');
//   //     final profile = res.data['data']['profile'];
//   //     if (!mounted) return;
//   //     setState(
//   //       () => _target = profile == null
//   //           ? const SetupProfileScreen()
//   //           : const HomeScreen(),
//   //     );
//   //   } catch (_) {
//   //     if (mounted) setState(() => _target = LoginScreen());
//   //   }
//   // }
//
//   @override
//   Widget build(BuildContext context) => _target ?? const _CustomerSkeleton();
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // DRIVER ROUTER
// // ─────────────────────────────────────────────────────────────────────────────
// class DriverStartupRouter extends StatefulWidget {
//   const DriverStartupRouter({super.key});
//
//   @override
//   State<DriverStartupRouter> createState() => _DriverStartupRouterState();
// }
//
// class _DriverStartupRouterState extends State<DriverStartupRouter> {
//   Widget? _target;
//
//   @override
//   void initState() {
//     super.initState();
//     _checkProfile();
//   }
//
//   // Future<void> _checkProfile() async {
//   //   try {
//   //     final res = await ApiConfig.get(ApiServices.auth, '/api/v1/users/me');
//   //     final userData = res.data['data'];
//   //     debugPrint('userData: $userData');
//   //     final profile = userData['profile'];
//   //     final steps = userData['onboarding_status']['driver']['steps'] as List;
//   //     debugPrint('steps: $steps');
//   //     bool _step(String key) =>
//   //         steps.firstWhere(
//   //           (e) => e['key'] == key,
//   //           orElse: () => {'completed': false},
//   //         )['completed'] ??
//   //         false;
//   //
//   //     final profileDone = profile != null && _step('profile');
//   //     final kycDone = _step('kyc_documents_uploaded');
//   //     final vehicleDone = _step('vehicle_registered');
//   //
//   //     if (!mounted) return;
//   //
//   //     setState(() {
//   //       if (!profileDone) {
//   //         _target = const SetupProfileScreen();
//   //       } else if (!kycDone || !vehicleDone) {
//   //         _target = DriverVerificationGateScreen(
//   //           profileDone: profileDone,
//   //           kycDone: kycDone,
//   //           vehicleDone: vehicleDone,
//   //         );
//   //       } else {
//   //         _target = const DriverDashboardScreen();
//   //       }
//   //     });
//   //   } catch (_) {
//   //     if (mounted) setState(() => _target = LoginScreen());
//   //   }
//   // }
//
//   Future<void> _checkProfile() async {
//     try {
//       final res = await ApiConfig.get(ApiServices.auth, '/api/v1/users/me');
//       final userData = res.data['data'];
//
//       final profile = userData['profile'];
//       final steps = userData['onboarding_status']['driver']['steps'] as List;
//
//       bool _step(String key) =>
//           steps.firstWhere(
//                 (e) => e['key'] == key,
//             orElse: () => {'completed': false},
//           )['completed'] ??
//               false;
//
//       final profileDone = profile != null && _step('profile');
//       final kycDone = _step('kyc_documents_uploaded');
//       final vehicleDone = _step('vehicle_registered');
//
//       // ✅ NEW STATES
//       final kycApproved = _step('kyc_approved');
//       final vehicleVerified = _step('vehicle_verified');
//
//       if (!mounted) return;
//
//       setState(() {
//         if (!profileDone) {
//           _target = const SetupProfileScreen();
//         }
//         else if (!kycDone || !vehicleDone) {
//           // ❌ Upload not completed
//           _target = DriverVerificationGateScreen(
//             profileDone: profileDone,
//             kycDone: kycDone,
//             vehicleDone: vehicleDone,
//           );
//         }
//         else if (!kycApproved || !vehicleVerified) {
//           // ✅ Uploaded but waiting for approval
//           _target = const KycPendingScreen();
//         }
//         else {
//           // ✅ Fully verified
//           _target = const DriverDashboardScreen();
//         }
//       });
//     } catch (e) {
//       if (mounted) {
//         setState(() => _target = LoginScreen());
//       }
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) => _target ?? const _DriverSkeleton();
// }
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:onpick/const/appRoutes.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/customer/view/Ride_Booking/ride_searching/ride_tracking_screen.dart';
import 'package:onpick/customer/view/homescreen.dart' hide kPrimaryColor;
import 'package:onpick/driver/view/Ride/DriverDashboardScreen.dart';
import 'package:onpick/driver/view/kyc/verification_page.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/firebase_options.dart';
import 'package:onpick/shared/auth/view/login.dart';
import 'package:onpick/shared/auth/view/splashScreen.dart';
import 'package:onpick/shared/screens/setup_profilescreen.dart';
import 'package:onpick/shared/sockets/driver_sockets.dart';
import 'package:onpick/shared/sockets/user_sockets.dart';
import 'package:onpick/shared/theme/ThemeNotifier.dart';
import 'package:onpick/utils/FCM.dart';
import 'package:onpick/widgets/role_switcher.dart';
import 'package:overlay_support/overlay_support.dart';

// ── Parcel Service Screens ──────────────────────────────────────────────────


import 'unUsedCodes/DriverOffer.dart';
import 'unUsedCodes/HomePage.dart' hide HomeScreen;
import 'Parcel/controller/parcelController.dart';
import 'unUsedCodes/model.dart';
import 'unUsedCodes/parcelCancel.dart';
import 'unUsedCodes/parcelDriverRequest.dart';
import 'unUsedCodes/parcelFarw.dart';
import 'unUsedCodes/parcelLocationSelect.dart';
import 'unUsedCodes/parcelRouteSelect.dart';
import 'unUsedCodes/parcelSchedule.dart';
import 'unUsedCodes/parceltypeSelect.dart';
import 'unUsedCodes/vehicleselect.dart';
import 'const/themes.dart';
import 'customer/bottombarController.dart';
import 'driver/view/kyc/kycVerificationPage.dart';




const String kUserTypeKey = 'user_type';
const String kUserTypeCustomer = 'customer';
const String kUserTypeDriver = 'driver';

String? _lastUserSocketUserId;
String? _lastDriverSocketUserId;

bool _driverSocketConnecting = false;
bool _userSocketConnecting = false;


// ─── Dev HTTP override (remove in production) ────────────────────────────────
// class _DevHttpOverrides extends HttpOverrides {
//   @override
//   HttpClient createHttpClient(SecurityContext? context) =>
//       super.createHttpClient(context)
//         ..badCertificateCallback = (_, __, ___) => true;
// }

void main() async {
  HttpOverrides.global = _DevHttpOverrides();
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await AppConfig.init();
  await initFCM();

  // ── Permanent GetX controllers ────────────────────────────────────────────
  Get.put(RoleSwitcherController(), permanent: true);
  Get.put(BottomNavController(),    permanent: true);
  Get.put(ParcelController(),       permanent: true); // ← parcel state
  Get.put(ThemeController(),        permanent: true);

  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  configLoading(AppConfig.pref.getString(kUserTypeKey));

  runApp(const RootApp());
}

// ─────────────────────────────────────────────────────────────────────────────
// ROOT APP
// ─────────────────────────────────────────────────────────────────────────────

// class RootApp extends StatelessWidget {
//   const RootApp({super.key});
//
//   @override
//   Widget build(BuildContext context) {
//     return GetBuilder<ThemeController>(
//       builder: (themeC) => OverlaySupport(
//         child: GetMaterialApp(
//           debugShowCheckedModeBanner: false,
//           title: 'OnPick',
//           theme: AppTheme.light(),
//           darkTheme: AppTheme.dark(),
//           themeMode: themeC.themeMode,
//           builder: (context, child) {
//             child = DefaultTextStyle(
//               style: const TextStyle(fontFamily: 'Geist'),
//               child: child!,
//             );
//             return EasyLoading.init()(context, child);
//           },
//           home: const SplashScreen(),
//           initialRoute: '/',
//           // onGenerateRoute: _generateRoute,
//         ),
//       ),
//     );
//   }
// }
class RootApp extends StatelessWidget {
  const RootApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ThemeController>(
      builder: (themeC) => OverlaySupport(
        child: GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'OnPick',

          // ✅ Theme applied globally
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeC.themeMode,

          // ❌ Removed DefaultTextStyle (not needed)

          builder: EasyLoading.init(),

          home: const SplashScreen(),
          initialRoute: '/',
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ROUTER — All parcel routes added
// ─────────────────────────────────────────────────────────────────────────────

// Route<dynamic> _generateRoute(RouteSettings settings) {
//   switch (settings.name) {
//   // ── Parcel flow ──────────────────────────────────────────────────────────
//     case ParcelRoutes.vehicleSelect:
//       return _slide(const ParcelVehicleSelectScreen());
//
//     case ParcelRoutes.parcelType:
//       return _slide(const ParcelTypeScreen());
//
//     case ParcelRoutes.routeSelect:
//       return _slide(const ParcelRouteSelectScreen());
//
//     case ParcelRoutes.locationSelect:
//       final args = settings.arguments as ParcelLocationArgs?;
//       return _slide(ParcelLocationSelectScreen(args: args));
//
//     case ParcelRoutes.schedule:
//       return _slide(const ParcelScheduleScreen());
//
//     case ParcelRoutes.fare:
//       return _slide(const ParcelFareScreen());
//
//     case ParcelRoutes.driverRequest:
//       return _slide(const ParcelDriverRequestScreen());
//
//     case ParcelRoutes.driverOffers:
//       // return _slide(const ParcelDriverOffersScreen());
//
//     case ParcelRoutes.cancelReason:
//       return _slide(const ParcelCancelReasonScreen());
//
//   // ── Default ──────────────────────────────────────────────────────────────
//     default:
//       return MaterialPageRoute(builder: (_) => const AppShell());
//   }
// }

PageRouteBuilder _slide(Widget page) => PageRouteBuilder(
  pageBuilder: (_, a, __) => page,
  transitionsBuilder: (_, anim, __, child) => SlideTransition(
    position: Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
    child: child,
  ),
  transitionDuration: const Duration(milliseconds: 320),
);

// ─────────────────────────────────────────────────────────────────────────────
// FIREBASE BACKGROUND
// ─────────────────────────────────────────────────────────────────────────────

Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("🔙 BACKGROUND MESSAGE: ${message.messageId}");
}

// ─────────────────────────────────────────────────────────────────────────────
// APP SHELL
// ─────────────────────────────────────────────────────────────────────────────

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  void initState() {
    super.initState();
    _bootIfNeeded();
  }

  void _bootIfNeeded() {
    final String? userType = AppConfig.pref.getString(kUserTypeKey);
    final String userId = AppConfig.pref.getString('user_id') ?? '';
    final bool isLoggedIn =
        (AppConfig.pref.getString('access_token') ?? '').isNotEmpty;

    if (!isLoggedIn || userId.isEmpty) return;

    final ctrl = RoleSwitcherController.to;
    if (ctrl.role.value != (userType ?? kUserTypeCustomer)) {
      ctrl.role.value = userType ?? kUserTypeCustomer;
    }

    if (userType == kUserTypeDriver) {
      _initDriverSocket(userId);
    } else if (userType == kUserTypeCustomer) {
      _initUserSocket(userId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final role = RoleSwitcherController.to.role.value;
      return role == kUserTypeDriver
          ? const DriverStartupRouter()
          : const CustomerStartupRouter();
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SOCKET HELPERS
// ─────────────────────────────────────────────────────────────────────────────

void _initUserSocket(String userId, {bool forceReconnect = false}) {
  if (!forceReconnect && _lastUserSocketUserId == userId) return;
  if (_userSocketConnecting && !forceReconnect) return;
  _userSocketConnecting = true;
  _lastUserSocketUserId = userId;
  _attachUserRecoveryCallback(userId, forceReconnect: forceReconnect);
  _userSocketConnecting = false;
}

void _attachUserRecoveryCallback(String userId,
    {bool forceReconnect = false}) {
  UserSocketService().onRecoveryNavigate = (rideData) {
    void navigate() {
      if (Get.currentRoute == '/RideTrackingScreen') return;
      Get.to(
            () => RideTrackingScreen(
          rideId: rideData['rideId'] ?? '',
          driverId: rideData['driverId'] ?? '',
          driverName: rideData['driverName'] ?? 'Driver',
          avatarUrl: rideData['avatarUrl'],
          otp: rideData['rideOtp'] ?? '',
          initialRideStatus: rideData['initialRideStatus'],
          pickupLatLng: LatLng(
            (rideData['pickupLat'] as num?)?.toDouble() ?? 0.0,
            (rideData['pickupLng'] as num?)?.toDouble() ?? 0.0,
          ),
          destinationLatLng: LatLng(
            (rideData['destLat'] as num?)?.toDouble() ?? 0.0,
            (rideData['destLng'] as num?)?.toDouble() ?? 0.0,
          ),
          pickupAddress: rideData['pickupAddress'] ?? '',
          destinationAddress: rideData['destAddress'] ?? '',
          offeredFare:
          (rideData['offeredFare'] as num?)?.toDouble() ?? 0.0,
        ),
        transition: Transition.fadeIn,
      );
    }

    if (Get.context != null) {
      navigate();
    } else {
      Timer.periodic(const Duration(milliseconds: 100), (t) {
        if (Get.context != null) {
          t.cancel();
          navigate();
        }
      });
    }
  };
  UserSocketService().connect(userId, forceReconnect: forceReconnect);
}

void _initDriverSocket(String userId, {bool forceReconnect = false}) async {
  if (!forceReconnect && _lastDriverSocketUserId == userId) return;
  if (_driverSocketConnecting && !forceReconnect) return;
  _driverSocketConnecting = true;
  _lastDriverSocketUserId = userId;
  DriverSocketService().connect(userId, forceReconnect: forceReconnect);
  _driverSocketConnecting = false;
}

// ─────────────────────────────────────────────────────────────────────────────
// LOADING CONFIG
// ─────────────────────────────────────────────────────────────────────────────

void configLoading(String? userType) {
  if (userType == kUserTypeDriver) {
    EasyLoading.instance
      ..displayDuration = const Duration(milliseconds: 2000)
      ..indicatorWidget = LoadingAnimationWidget.staggeredDotsWave(
        color: kPrimaryColor,
        size: 50,
      )
      ..loadingStyle = EasyLoadingStyle.custom
      ..maskType = EasyLoadingMaskType.black
      ..backgroundColor = Colors.white
      ..indicatorColor = kPrimaryColor
      ..textColor = kPrimaryColor
    // ignore: deprecated_member_use
      ..maskColor = Colors.black.withOpacity(0.5)
      ..userInteractions = false
      ..dismissOnTap = false
      ..boxShadow = [];
  } else {
    EasyLoading.instance
      ..displayDuration = const Duration(milliseconds: 2000)
      ..loadingStyle = EasyLoadingStyle.custom
      ..maskType = EasyLoadingMaskType.custom
      ..backgroundColor = Colors.transparent
      ..indicatorColor = Colors.transparent
      ..textColor = Colors.transparent
      ..maskColor = Colors.black.withOpacity(0.6)
      ..userInteractions = false
      ..dismissOnTap = false
      ..boxShadow = []
      ..contentPadding = const EdgeInsets.all(0);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// THEME
// ─────────────────────────────────────────────────────────────────────────────

ThemeData buildDarkTheme({bool isDriver = false}) {
  const bg = Color(0xFF111315);
  const card = Color(0xFF1C1F24);
  const border = Color(0xFF2A2E35);

  final soraText = GoogleFonts.soraTextTheme(
    const TextTheme(
      titleLarge: TextStyle(
        fontWeight: FontWeight.w700,
        color: Color(0xFFE4E6EB),
      ),
      bodyLarge: TextStyle(
        fontWeight: FontWeight.w500,
        color: Color(0xFFD0D2D6),
      ),
      bodyMedium: TextStyle(
        fontWeight: FontWeight.w400,
        color: Color(0xFFA8ADB4),
      ),
    ),
  );

  return ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    textTheme: soraText,
    scaffoldBackgroundColor: bg,
    canvasColor: bg,
    cardColor: card,
    dividerColor: border,
    colorScheme: const ColorScheme.dark(
      primary: Color(0xFF3B82F6),
      secondary: Color(0xFF3B82F6),
      surface: card,
      background: bg,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      elevation: 0,
      centerTitle: true,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: GoogleFonts.sora(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: const Color(0xFFE4E6EB),
      ),
    ),
    dialogTheme: DialogThemeData(
      titleTextStyle: GoogleFonts.sora(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: const Color(0xFFE4E6EB),
      ),
      contentTextStyle: GoogleFonts.sora(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: const Color(0xFFA8ADB4),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      hintStyle: GoogleFonts.sora(
        color: const Color(0xFF8A8F98),
        fontWeight: FontWeight.w400,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    cardTheme: CardThemeData(
      color: card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: border, width: 1),
      ),
    ),
    iconTheme: const IconThemeData(color: Color(0xFFB0B3B8)),
    switchTheme: isDriver
        ? SwitchThemeData(
      thumbColor: WidgetStateProperty.all(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
            ? const Color(0xFF3B82F6)
            : border,
      ),
    )
        : null,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// APP USER TYPE
// ─────────────────────────────────────────────────────────────────────────────

class AppUserType {
  static String? get current => AppConfig.pref.getString(kUserTypeKey);
  static bool get isDriver => current == kUserTypeDriver;
  static bool get isCustomer => current == kUserTypeCustomer;

  static Future<void> set(String type) =>
      AppConfig.pref.setString(kUserTypeKey, type);

  static Future<void> clear() => AppConfig.pref.remove(kUserTypeKey);

  static void _disconnectCurrent() {
    final oldRole = current;
    if (oldRole == kUserTypeCustomer) {
      UserSocketService().disconnect();
      _lastUserSocketUserId = null;
    } else if (oldRole == kUserTypeDriver) {
      DriverSocketService().goOffline();
      DriverSocketService().disconnect();
      _lastDriverSocketUserId = null;
    }
  }

  static Future<void> switchTo(String newRole) async {
    if (current == newRole) return;
    _disconnectCurrent();
    await set(newRole);
    configLoading(newRole);

    final String uid = AppConfig.pref.getString('user_id') ?? '';
    if (uid.isNotEmpty) {
      if (newRole == kUserTypeDriver) {
        DriverSocketService().connect(uid, forceReconnect: true);
      } else {
        await UserSocketService().connect(uid, forceReconnect: true);
      }
    }
    RoleSwitcherController.to.role.value = newRole;
  }

  static Future<void> setOnLogin(String type) async {
    await set(type);
    configLoading(type);

    final String uid = AppConfig.pref.getString('user_id') ?? '';
    if (uid.isNotEmpty) {
      if (type == kUserTypeDriver) {
        _initDriverSocket(uid);
      } else {
        _initUserSocket(uid);
      }
    }
    RoleSwitcherController.to.role.value = type;
    Get.offAll(() => const AppShell());
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// HTTP OVERRIDES
// ─────────────────────────────────────────────────────────────────────────────

class _DevHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// SHIMMER PRIMITIVE (shared)
// ═════════════════════════════════════════════════════════════════════════════

class _Shimmer extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadiusGeometry borderRadius;
  final bool isCircle;

  const _Shimmer({
    this.width = double.infinity,
    required this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.isCircle = false,
  });

  const _Shimmer.circle({required double size})
      : width = size,
        height = size,
        borderRadius = const BorderRadius.all(Radius.circular(999)),
        isCircle = true;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _anim = Tween<double>(begin: -1.5, end: 2.5).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color base =
    isDark ? const Color(0xFF1E2125) : const Color(0xFFE8E8E8);
    final Color shine =
    isDark ? const Color(0xFF2C3038) : const Color(0xFFF5F5F5);

    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: widget.isCircle ? null : widget.borderRadius,
          shape: widget.isCircle ? BoxShape.circle : BoxShape.rectangle,
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            stops: const [0.0, 0.5, 1.0],
            colors: [base, shine, base],
            transform: _SlideTransform(_anim.value),
          ),
        ),
      ),
    );
  }
}

class _SlideTransform extends GradientTransform {
  final double slide;
  const _SlideTransform(this.slide);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * slide, 0, 0);
}

// ═════════════════════════════════════════════════════════════════════════════
// CUSTOMER SKELETON
// ═════════════════════════════════════════════════════════════════════════════

class _CustomerSkeleton extends StatelessWidget {
  const _CustomerSkeleton();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final bot = MediaQuery.of(context).padding.bottom;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark ? const Color(0xFF0F1012) : const Color(0xFFF5F6FA);
    final sheet = isDark ? const Color(0xFF161719) : const Color(0xFFFFFFFF);
    final card = isDark ? const Color(0xFF1C1E21) : const Color(0xFFFFFFFF);
    final divider =
    isDark ? const Color(0xFF2A2D32) : const Color(0xFFE5E7EB);

    return Scaffold(
      backgroundColor: bg,
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(0, 8, 0, bot + 12),
        decoration: BoxDecoration(
          color: sheet,
          border: Border(top: BorderSide(color: divider)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(
            4,
                (_) => Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                _Shimmer.circle(size: 24),
                SizedBox(height: 6),
                _Shimmer(
                  width: 40,
                  height: 11,
                  borderRadius: BorderRadius.all(Radius.circular(6)),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          SizedBox(height: top + 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: sheet,
              border: Border(bottom: BorderSide(color: divider)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(children: const [
                      _Shimmer.circle(size: 24),
                      SizedBox(width: 8),
                      _Shimmer(
                        width: 52,
                        height: 18,
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    const _Shimmer(
                      width: 50,
                      height: 3,
                      borderRadius: BorderRadius.all(Radius.circular(2)),
                    ),
                  ],
                ),
                ...List.generate(3, (_) => const _Shimmer.circle(size: 24)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              physics: const NeverScrollableScrollPhysics(),
              children: [
                const _Shimmer(
                  height: 56,
                  borderRadius: BorderRadius.all(Radius.circular(28)),
                ),
                const SizedBox(height: 20),
                Row(children: const [
                  _Shimmer(
                    width: 28,
                    height: 28,
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  SizedBox(width: 10),
                  _Shimmer(
                    width: 60,
                    height: 13,
                    borderRadius: BorderRadius.all(Radius.circular(6)),
                  ),
                ]),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: sheet,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: divider),
                  ),
                  child: Column(
                    children: List.generate(3, (i) {
                      final isLast = i == 2;
                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 13),
                            child: Row(
                              children: [
                                const _Shimmer(
                                  width: 36,
                                  height: 36,
                                  borderRadius:
                                  BorderRadius.all(Radius.circular(10)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: const [
                                      _Shimmer(
                                        width: 140,
                                        height: 13,
                                        borderRadius: BorderRadius.all(
                                            Radius.circular(6)),
                                      ),
                                      SizedBox(height: 6),
                                      _Shimmer(
                                        width: 100,
                                        height: 11,
                                        borderRadius: BorderRadius.all(
                                            Radius.circular(6)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!isLast)
                            Divider(
                              color: divider,
                              height: 1,
                              indent: 62,
                              endIndent: 14,
                            ),
                        ],
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 30),
                const _Shimmer(
                  width: 120,
                  height: 20,
                  borderRadius: BorderRadius.all(Radius.circular(6)),
                ),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 20,
                  crossAxisSpacing: 20,
                  childAspectRatio: 1.1,
                  children: List.generate(
                    4,
                        (_) => Container(
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: divider),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          _Shimmer.circle(size: 38),
                          SizedBox(height: 10),
                          _Shimmer(
                            width: 48,
                            height: 13,
                            borderRadius:
                            BorderRadius.all(Radius.circular(6)),
                          ),
                          SizedBox(height: 5),
                          _Shimmer(
                            width: 64,
                            height: 11,
                            borderRadius:
                            BorderRadius.all(Radius.circular(6)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// DRIVER SKELETON
// ═════════════════════════════════════════════════════════════════════════════

class _DriverSkeleton extends StatelessWidget {
  const _DriverSkeleton();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bg = isDark ? const Color(0xFF111315) : const Color(0xFFF5F6FA);
    final card = isDark ? const Color(0xFF1C1F24) : const Color(0xFFFFFFFF);
    final border =
    isDark ? const Color(0xFF2A2E35) : const Color(0xFFE5E7EB);

    return Scaffold(
      backgroundColor: bg,
      body: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18, top + 11, 18, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _Shimmer.circle(size: 58),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      _Shimmer(
                        width: 80,
                        height: 11,
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                      SizedBox(height: 8),
                      _Shimmer(
                        width: 140,
                        height: 18,
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                    ],
                  ),
                ),
                const _Shimmer.circle(size: 46),
                const SizedBox(width: 10),
                const _Shimmer.circle(size: 46),
              ],
            ),
            const SizedBox(height: 28),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: border.withOpacity(0.5)),
              ),
              child: Row(
                children: [
                  const _Shimmer.circle(size: 12),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        _Shimmer(
                          width: 50,
                          height: 11,
                          borderRadius: BorderRadius.all(Radius.circular(6)),
                        ),
                        SizedBox(height: 8),
                        _Shimmer(
                          width: 130,
                          height: 18,
                          borderRadius: BorderRadius.all(Radius.circular(6)),
                        ),
                        SizedBox(height: 6),
                        _Shimmer(
                          width: 180,
                          height: 11,
                          borderRadius: BorderRadius.all(Radius.circular(6)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const _Shimmer(
                    width: 62,
                    height: 34,
                    borderRadius: BorderRadius.all(Radius.circular(17)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            const _Shimmer(
              width: 130,
              height: 20,
              borderRadius: BorderRadius.all(Radius.circular(6)),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.35,
              children: List.generate(
                4,
                    (_) => Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: card,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: border.withOpacity(0.5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      _Shimmer(
                        width: 40,
                        height: 40,
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                      Spacer(),
                      _Shimmer(
                        width: 60,
                        height: 14,
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                      SizedBox(height: 6),
                      _Shimmer(
                        width: 24,
                        height: 3,
                        borderRadius: BorderRadius.all(Radius.circular(4)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: border.withOpacity(0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const _Shimmer(
                        width: 110,
                        height: 16,
                        borderRadius: BorderRadius.all(Radius.circular(6)),
                      ),
                      Row(
                        children: List.generate(
                          3,
                              (i) => Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: _Shimmer(
                              width: 46,
                              height: 24,
                              borderRadius:
                              const BorderRadius.all(Radius.circular(20)),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _statSkeleton(),
                      Container(
                          width: 1,
                          height: 50,
                          color: border.withOpacity(0.4)),
                      _statSkeleton(),
                      Container(
                          width: 1,
                          height: 50,
                          color: border.withOpacity(0.4)),
                      _statSkeleton(),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: border.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const _Shimmer(
                    width: 50,
                    height: 50,
                    borderRadius: BorderRadius.all(Radius.circular(14)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        _Shimmer(
                          width: 90,
                          height: 14,
                          borderRadius: BorderRadius.all(Radius.circular(6)),
                        ),
                        SizedBox(height: 8),
                        _Shimmer(
                          height: 11,
                          borderRadius: BorderRadius.all(Radius.circular(6)),
                        ),
                        SizedBox(height: 5),
                        _Shimmer(
                          width: 160,
                          height: 11,
                          borderRadius: BorderRadius.all(Radius.circular(6)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statSkeleton() {
    return Column(
      children: const [
        _Shimmer.circle(size: 52),
        SizedBox(height: 10),
        _Shimmer(
          width: 50,
          height: 18,
          borderRadius: BorderRadius.all(Radius.circular(6)),
        ),
        SizedBox(height: 4),
        _Shimmer(
          width: 36,
          height: 11,
          borderRadius: BorderRadius.all(Radius.circular(6)),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CUSTOMER ROUTER
// ─────────────────────────────────────────────────────────────────────────────

class CustomerStartupRouter extends StatefulWidget {
  const CustomerStartupRouter({super.key});

  @override
  State<CustomerStartupRouter> createState() => _CustomerStartupRouterState();
}

class _CustomerStartupRouterState extends State<CustomerStartupRouter> {
  Widget? _target;

  @override
  void initState() {
    super.initState();
    _checkProfile();
  }

  Future<void> _checkProfile() async {
    final token = AppConfig.pref.getString('access_token') ?? '';
    if (token.isEmpty) {
      if (mounted) setState(() => _target = LoginScreen());
      return;
    }
    try {
      final res = await AppConfig.get(ApiServices.auth, '/api/v1/users/me');
      final profile = res.data['data']['profile'];
      if (!mounted) return;
      setState(
            () => _target = profile == null
            ? const SetupProfileScreen()
            : const HomeScreen(),
      );
    } catch (_) {
      if (mounted) setState(() => _target = LoginScreen());
    }
  }

  @override
  Widget build(BuildContext context) => _target ?? const _CustomerSkeleton();
}

// ─────────────────────────────────────────────────────────────────────────────
// DRIVER ROUTER
// ─────────────────────────────────────────────────────────────────────────────

class DriverStartupRouter extends StatefulWidget {
  const DriverStartupRouter({super.key});

  @override
  State<DriverStartupRouter> createState() => _DriverStartupRouterState();
}

class _DriverStartupRouterState extends State<DriverStartupRouter> {
  Widget? _target;

  @override
  void initState() {
    super.initState();
    _checkProfile();
  }

  Future<void> _checkProfile() async {
    try {
      final res = await AppConfig.get(ApiServices.auth, '/api/v1/users/me');
      final userData = res.data['data'];

      final profile = userData['profile'];
      final steps =
      userData['onboarding_status']['driver']['steps'] as List;

      bool step(String key) =>
          steps.firstWhere(
                (e) => e['key'] == key,
            orElse: () => {'completed': false},
          )['completed'] ??
              false;

      final profileDone = profile != null && step('profile');
      final kycDone = step('kyc_documents_uploaded');
      final vehicleDone = step('vehicle_registered');
      final kycApproved = step('kyc_approved');
      final vehicleVerified = step('vehicle_verified');

      if (!mounted) return;

      setState(() {
        if (!profileDone) {
          _target = const SetupProfileScreen();
        } else if (!kycDone || !vehicleDone) {
          _target = DriverVerificationGateScreen(
            profileDone: profileDone,
            kycDone: kycDone,
            vehicleDone: vehicleDone,
          );
        } else if (!kycApproved || !vehicleVerified) {
          _target = const KycPendingScreen();
        } else {
          _target = const DriverDashboardScreen();
        }
      });
    } catch (e) {
      if (mounted) setState(() => _target = LoginScreen());
    }
  }

  @override
  Widget build(BuildContext context) => _target ?? const _DriverSkeleton();
}