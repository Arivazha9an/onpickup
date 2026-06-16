//
//
// import 'dart:math' as math;
// import 'package:cached_network_image/cached_network_image.dart';
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:get/get.dart';
// import 'package:onpick/const/colors.dart';
// import 'package:onpick/customer/controller/ride/controller/profile_controller.dart';
// import 'package:onpick/customer/controller/ride/controller/profile_update.dart';
// import 'package:onpick/driver/controller/ride/driver_dashboard_controller.dart';
// import 'package:onpick/driver/controller/ride/driver_rideQeue_controller.dart';
// import 'package:onpick/driver/view/Ride/NotificationsScreen.dart';
// import 'package:onpick/driver/view/Ride/WalletScreen.dart';
// import 'package:onpick/driver/view/Ride/incoming_list.dart';
// import 'package:onpick/shared/sockets/driver_sockets.dart';
// import '../../../customer/view/ProfileMainScreen.dart';
// import '../../../customer/view/Ride_Booking/RideHistoryScreen.dart';
// import 'drawer.dart';
//
// // ── Bottom Nav Items Definition ──────────────────────────────────────────────
// class _DriverNavItem {
//   final IconData icon;
//   final String label;
//   const _DriverNavItem(this.icon, this.label);
// }
//
// const _navItems = [
//   _DriverNavItem(Icons.home_rounded, 'Home'),
//   _DriverNavItem(Icons.route_rounded, 'Rides'),
//   _DriverNavItem(Icons.account_balance_wallet_rounded, 'Wallet'),
//   _DriverNavItem(Icons.person_outline_rounded, 'Profile'),
// ];
//
// // ─────────────────────────────────────────────────────────────────────────────
// // Shimmer / Skeleton primitives  (unchanged)
// // ─────────────────────────────────────────────────────────────────────────────
//
// class _SkeletonBox extends StatefulWidget {
//   final double width;
//   final double height;
//   final BorderRadiusGeometry borderRadius;
//   final bool isCircle;
//
//   const _SkeletonBox({
//     this.width = double.infinity,
//     required this.height,
//     this.borderRadius = const BorderRadius.all(Radius.circular(8)),
//     this.isCircle = false,
//   });
//
//   const _SkeletonBox.circle({required double size})
//       : width = size,
//         height = size,
//         borderRadius = const BorderRadius.all(Radius.circular(999)),
//         isCircle = true;
//
//   @override
//   State<_SkeletonBox> createState() => _SkeletonBoxState();
// }
//
// class _SkeletonBoxState extends State<_SkeletonBox>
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
//     final isDark = Theme.of(context).brightness == Brightness.dark;
//     final baseColor = isDark ? const Color(0xFF2A2A2A) : const Color(0xFFE0E0E0);
//     final shineColor = isDark ? const Color(0xFF3D3D3D) : const Color(0xFFF5F5F5);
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
//             colors: [baseColor, shineColor, baseColor],
//             transform: _SlideGradientTransform(_anim.value),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// class _SlideGradientTransform extends GradientTransform {
//   final double slidePercent;
//   const _SlideGradientTransform(this.slidePercent);
//
//   @override
//   Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
//       Matrix4.translationValues(bounds.width * slidePercent, 0, 0);
// }
//
// // ── Skeleton sections (same as before) ──────────────────────────────────────
//
// class _SkeletonHeader extends StatelessWidget {
//   const _SkeletonHeader();
//   @override
//   Widget build(BuildContext context) {
//     return Row(
//       children: [
//         const _SkeletonBox.circle(size: 58),
//         const SizedBox(width: 12),
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: const [
//               _SkeletonBox(width: 80, height: 11, borderRadius: BorderRadius.all(Radius.circular(6))),
//               SizedBox(height: 8),
//               _SkeletonBox(width: 140, height: 18, borderRadius: BorderRadius.all(Radius.circular(6))),
//             ],
//           ),
//         ),
//         const SizedBox(width: 10),
//         const _SkeletonBox.circle(size: 46),
//         const SizedBox(width: 10),
//         const _SkeletonBox.circle(size: 46),
//       ],
//     );
//   }
// }
//
// class _SkeletonOnlineCard extends StatelessWidget {
//   const _SkeletonOnlineCard();
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(26),
//         color: Theme.of(context).cardColor,
//         border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.5)),
//       ),
//       child: Row(
//         children: [
//           const _SkeletonBox.circle(size: 12),
//           const SizedBox(width: 14),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: const [
//                 _SkeletonBox(width: 50, height: 11, borderRadius: BorderRadius.all(Radius.circular(6))),
//                 SizedBox(height: 8),
//                 _SkeletonBox(width: 130, height: 18, borderRadius: BorderRadius.all(Radius.circular(6))),
//                 SizedBox(height: 6),
//                 _SkeletonBox(width: 180, height: 11, borderRadius: BorderRadius.all(Radius.circular(6))),
//               ],
//             ),
//           ),
//           const SizedBox(width: 12),
//           _SkeletonBox(width: 62, height: 34, borderRadius: const BorderRadius.all(Radius.circular(17))),
//         ],
//       ),
//     );
//   }
// }
//
// class _SkeletonServiceGrid extends StatelessWidget {
//   const _SkeletonServiceGrid();
//   @override
//   Widget build(BuildContext context) {
//     return GridView.builder(
//       shrinkWrap: true,
//       physics: const NeverScrollableScrollPhysics(),
//       gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//         crossAxisCount: 2, crossAxisSpacing: 14, mainAxisSpacing: 14, childAspectRatio: 1.35,
//       ),
//       itemCount: 4,
//       itemBuilder: (_, __) => Container(
//         padding: const EdgeInsets.all(16),
//         decoration: BoxDecoration(
//           borderRadius: BorderRadius.circular(22),
//           color: Theme.of(context).cardColor,
//           border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.5)),
//         ),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: const [
//             _SkeletonBox(width: 40, height: 40, borderRadius: BorderRadius.all(Radius.circular(12))),
//             Spacer(),
//             _SkeletonBox(width: 60, height: 14, borderRadius: BorderRadius.all(Radius.circular(6))),
//             SizedBox(height: 6),
//             _SkeletonBox(width: 24, height: 3, borderRadius: BorderRadius.all(Radius.circular(4))),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _SkeletonStatsCard extends StatelessWidget {
//   const _SkeletonStatsCard();
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(26),
//         color: Theme.of(context).cardColor,
//         border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.5)),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               const _SkeletonBox(width: 110, height: 16, borderRadius: BorderRadius.all(Radius.circular(6))),
//               Row(
//                 children: List.generate(3, (i) => Padding(
//                   padding: const EdgeInsets.only(left: 6),
//                   child: _SkeletonBox(width: 46, height: 24, borderRadius: const BorderRadius.all(Radius.circular(20))),
//                 )),
//               ),
//             ],
//           ),
//           const SizedBox(height: 24),
//           Row(
//             mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//             children: [
//               _skeletonStatItem(),
//               Container(width: 1, height: 50, color: Theme.of(context).dividerColor.withOpacity(0.3)),
//               _skeletonStatItem(),
//               Container(width: 1, height: 50, color: Theme.of(context).dividerColor.withOpacity(0.3)),
//               _skeletonStatItem(),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _skeletonStatItem() => Column(
//     children: const [
//       _SkeletonBox.circle(size: 52),
//       SizedBox(height: 10),
//       _SkeletonBox(width: 50, height: 18, borderRadius: BorderRadius.all(Radius.circular(6))),
//       SizedBox(height: 4),
//       _SkeletonBox(width: 36, height: 11, borderRadius: BorderRadius.all(Radius.circular(6))),
//     ],
//   );
// }
//
// class _SkeletonMotivationalBanner extends StatelessWidget {
//   const _SkeletonMotivationalBanner();
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(18),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(22),
//         color: Theme.of(context).cardColor,
//         border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.3)),
//       ),
//       child: Row(
//         children: [
//           const _SkeletonBox(width: 50, height: 50, borderRadius: BorderRadius.all(Radius.circular(14))),
//           const SizedBox(width: 14),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: const [
//                 _SkeletonBox(width: 90, height: 14, borderRadius: BorderRadius.all(Radius.circular(6))),
//                 SizedBox(height: 8),
//                 _SkeletonBox(width: double.infinity, height: 11, borderRadius: BorderRadius.all(Radius.circular(6))),
//                 SizedBox(height: 5),
//                 _SkeletonBox(width: 160, height: 11, borderRadius: BorderRadius.all(Radius.circular(6))),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _DashboardSkeleton extends StatelessWidget {
//   const _DashboardSkeleton();
//   @override
//   Widget build(BuildContext context) {
//     return SingleChildScrollView(
//       physics: const NeverScrollableScrollPhysics(),
//       padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 40),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: const [
//           _SkeletonHeader(),
//           SizedBox(height: 28),
//           _SkeletonOnlineCard(),
//           SizedBox(height: 28),
//           _SkeletonBox(width: 130, height: 20, borderRadius: BorderRadius.all(Radius.circular(6))),
//           SizedBox(height: 16),
//           _SkeletonServiceGrid(),
//           SizedBox(height: 28),
//           _SkeletonStatsCard(),
//           SizedBox(height: 28),
//           _SkeletonMotivationalBanner(),
//           SizedBox(height: 100),
//         ],
//       ),
//     );
//   }
// }
//
//
// class DriverDashboardScreen extends StatefulWidget {
//   const DriverDashboardScreen({super.key});
//
//   @override
//   State<DriverDashboardScreen> createState() => _DriverDashboardScreenState();
// }
//
// class _DriverDashboardScreenState extends State<DriverDashboardScreen>
//     with TickerProviderStateMixin {
//   final DriverDashboardController c = Get.put(DriverDashboardController());
//   final ProfileController profileC = Get.put(ProfileController());
//   final DriverRideQueueController queueController =
//   Get.isRegistered<DriverRideQueueController>()
//       ? Get.find<DriverRideQueueController>()
//       : Get.put(DriverRideQueueController(), permanent: true);
//   final driverService = DriverSocketService();
//   final UpdateProfileController updateProfileController =
//   Get.put(UpdateProfileController());
//
//   // ── Bottom Nav ──────────────────────────────────────────────────────────
//   final RxInt _selectedNavIndex = 0.obs;
//
//   // ── Animation Controllers ───────────────────────────────────────────────
//   late AnimationController _pulseController;
//   late Animation<double> _scaleAnimation;
//   late AnimationController _fabRippleController;
//   late Animation<double> _fabRippleAnim;
//   late AnimationController _pageEntryController;
//   late Animation<double> _pageEntryAnim;
//   late AnimationController _onlineToggleController;
//   late Animation<double> _onlineGlowAnim;
//
//   // ── Refresh state ───────────────────────────────────────────────────────
//   final RxBool _isPageLoading = true.obs;
//   final RxBool _isRefreshing = false.obs;
//   final RxBool _isStatsRefreshing = false.obs;
//
//   @override
//   void initState() {
//     super.initState();
//
//     _pulseController = AnimationController(
//       vsync: this, duration: const Duration(milliseconds: 900),
//     );
//     _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
//       CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
//     );
//
//     _fabRippleController = AnimationController(
//       vsync: this, duration: const Duration(milliseconds: 1400),
//     );
//     _fabRippleAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
//       CurvedAnimation(parent: _fabRippleController, curve: Curves.easeOut),
//     );
//
//     _pageEntryController = AnimationController(
//       vsync: this, duration: const Duration(milliseconds: 900),
//     );
//     _pageEntryAnim = CurvedAnimation(
//       parent: _pageEntryController, curve: Curves.easeOutCubic,
//     );
//
//     _onlineToggleController = AnimationController(
//       vsync: this, duration: const Duration(milliseconds: 1200),
//     )..repeat(reverse: true);
//     _onlineGlowAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
//       CurvedAnimation(parent: _onlineToggleController, curve: Curves.easeInOut),
//     );
//
//     _waitForData();
//   }
//
//   // ── Initial load wait ───────────────────────────────────────────────────
//   Future<void> _waitForData() async {
//     for (var i = 0; i < 80; i++) {
//       await Future.delayed(const Duration(milliseconds: 100));
//       final profileReady = profileC.profile.value != null;
//       final statsReady = !c.statsLoading.value;
//       if (profileReady && statsReady) break;
//     }
//     _isPageLoading.value = false;
//     _pageEntryController.forward();
//   }
//
//   // ── Full dashboard refresh (pull-to-refresh + auto) ─────────────────────
//   Future<void> _refreshDashboard() async {
//     if (_isRefreshing.value) return;
//     _isRefreshing.value = true;
//     try {
//       await Future.wait([
//         profileC.fetchProfile(),
//         c.fetchStats(c.activeFilter.value),
//       ] as Iterable<Future>);
//     } catch (_) {
//     } finally {
//       _isRefreshing.value = false;
//     }
//   }
//
//   // ── Stats-only refresh (performance card button) ────────────────────────
//   Future<void> _refreshStats() async {
//     if (_isStatsRefreshing.value) return;
//     _isStatsRefreshing.value = true;
//     try {
//       await c.fetchStats(c.activeFilter.value);
//     } catch (_) {
//     } finally {
//       _isStatsRefreshing.value = false;
//     }
//   }
//
//   @override
//   void dispose() {
//     _pulseController.dispose();
//     _fabRippleController.dispose();
//     _pageEntryController.dispose();
//     _onlineToggleController.dispose();
//     super.dispose();
//   }
//
//   // ── Page switcher ─────────────────────────────────────────────────────────
//   Widget _getPage(int index) {
//     switch (index) {
//       case 0: return _buildHomeContent();
//       case 1: return RideHistoryScreen();
//       case 2: return WalletScreen();
//       case 3: return ProfileMainScreen();
//       default: return _buildHomeContent();
//     }
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // BUILD
//   // ─────────────────────────────────────────────────────────────────────────
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final w = MediaQuery.of(context).size.width;
//     final bot = MediaQuery.of(context).padding.bottom;
//
//     return Scaffold(
//       drawer: AppDrawer(),
//       backgroundColor: theme.scaffoldBackgroundColor,
//       floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
//
//       // ── FAB ──────────────────────────────────────────────────────────────
//       floatingActionButton: Obx(() {
//         if (_isPageLoading.value) return const SizedBox();
//         if (_selectedNavIndex.value != 0) return const SizedBox();
//
//         final isOnline = c.isOnline.value;
//         final rideCount = queueController.rideQueue.length;
//
//         if (!isOnline || rideCount == 0) {
//           _pulseController.stop();
//           _pulseController.value = 1.0;
//           _fabRippleController.stop();
//           _fabRippleController.value = 0;
//           return const SizedBox();
//         }
//
//         if (!_pulseController.isAnimating) {
//           _pulseController.repeat(reverse: true);
//           _fabRippleController.repeat();
//         }
//
//         return Padding(
//           padding: EdgeInsets.only(bottom: bot + 70),
//           child: Stack(
//             alignment: Alignment.center,
//             children: [
//               AnimatedBuilder(
//                 animation: _fabRippleAnim,
//                 builder: (_, __) => Opacity(
//                   opacity: (1 - _fabRippleAnim.value).clamp(0.0, 1.0),
//                   child: Container(
//                     width: w * 0.92 + _fabRippleAnim.value * 28,
//                     height: 58 + _fabRippleAnim.value * 28,
//                     decoration: BoxDecoration(
//                       borderRadius: BorderRadius.circular(50),
//                       border: Border.all(
//                           color: kPrimaryColor.withOpacity(0.5), width: 2),
//                     ),
//                   ),
//                 ),
//               ),
//               ScaleTransition(
//                 scale: _scaleAnimation,
//                 child: GestureDetector(
//                   onTap: () => Get.to(() => const IncomingRideList()),
//                   child: Container(
//                     width: w * 0.92,
//                     padding: const EdgeInsets.symmetric(
//                         vertical: 16, horizontal: 20),
//                     decoration: BoxDecoration(
//                       borderRadius: BorderRadius.circular(50),
//                       gradient: LinearGradient(
//                         colors: [
//                           kPrimaryColor.withOpacity(0.9),
//                           kPrimaryColor
//                         ],
//                       ),
//                       boxShadow: [
//                         BoxShadow(
//                           color: kPrimaryColor.withOpacity(0.35),
//                           blurRadius: 28,
//                           offset: const Offset(0, 10),
//                         ),
//                       ],
//                     ),
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         const Icon(Icons.local_taxi,
//                             color: Colors.white, size: 22),
//                         const SizedBox(width: 10),
//                         const Text(
//                           "New Ride Requests",
//                           style: TextStyle(
//                               color: Colors.white,
//                               fontSize: 16,
//                               fontWeight: FontWeight.w700),
//                         ),
//                         const SizedBox(width: 12),
//                         _AnimatedBadge(count: rideCount),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         );
//       }),
//
//       // ── BODY ─────────────────────────────────────────────────────────────
//       body: Obx(() {
//         if (_isPageLoading.value) return const _DashboardSkeleton();
//
//         return FadeTransition(
//           opacity: _pageEntryAnim,
//           child: SlideTransition(
//             position: Tween<Offset>(
//               begin: const Offset(0, 0.04),
//               end: Offset.zero,
//             ).animate(_pageEntryAnim),
//             child: Obx(() => _getPage(_selectedNavIndex.value)),
//           ),
//         );
//       }),
//
//       // ── BOTTOM NAVIGATION BAR ─────────────────────────────────────────────
//       bottomNavigationBar: _buildBottomNav(bot, theme),
//     );
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // BOTTOM NAV
//   // ─────────────────────────────────────────────────────────────────────────
//
//   Widget _buildBottomNav(double bot, ThemeData theme) {
//     final isDark = theme.brightness == Brightness.dark;
//
//     return Padding(
//       padding: EdgeInsets.only(bottom: bot + 14),
//       child: Container(
//         margin: const EdgeInsets.symmetric(horizontal: 20),
//         decoration: BoxDecoration(
//           color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
//           borderRadius: BorderRadius.circular(28),
//           border: Border.all(
//             color: isDark
//                 ? Colors.white.withOpacity(0.06)
//                 : Colors.black.withOpacity(0.06),
//           ),
//           boxShadow: [
//             BoxShadow(
//               color: isDark
//                   ? Colors.black.withOpacity(0.5)
//                   : Colors.black.withOpacity(0.08),
//               blurRadius: 24,
//               offset: const Offset(0, 8),
//             ),
//           ],
//         ),
//         child: ClipRRect(
//           borderRadius: BorderRadius.circular(28),
//           child: Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
//             child: Obx(() => Row(
//               children: List.generate(
//                 _navItems.length,
//                     (i) => _buildNavItem(i, isDark, theme),
//               ),
//             )),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildNavItem(int index, bool isDark, ThemeData theme) {
//     final active = _selectedNavIndex.value == index;
//     final item = _navItems[index];
//
//     return Expanded(
//       child: GestureDetector(
//         onTap: () {
//           HapticFeedback.selectionClick();
//           _selectedNavIndex.value = index;
//         },
//         behavior: HitTestBehavior.opaque,
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 380),
//           curve: Curves.fastOutSlowIn,
//           padding: const EdgeInsets.symmetric(vertical: 4),
//           decoration: BoxDecoration(
//             color: active
//                 ? (isDark
//                 ? Colors.white.withOpacity(0.08)
//                 : Colors.black.withOpacity(0.05))
//                 : Colors.transparent,
//             borderRadius: BorderRadius.circular(20),
//           ),
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.center,
//             children: [
//               TweenAnimationBuilder<double>(
//                 tween: Tween(begin: 1.0, end: active ? 1.18 : 1.0),
//                 duration: const Duration(milliseconds: 400),
//                 curve: Curves.elasticOut,
//                 builder: (context, scale, child) =>
//                     Transform.scale(scale: scale, child: child),
//                 child: Icon(
//                   item.icon,
//                   size: 22,
//                   color: active
//                       ? (isDark ? Colors.white : Colors.black)
//                       : (isDark
//                       ? Colors.white.withOpacity(0.4)
//                       : Colors.black.withOpacity(0.35)),
//                 ),
//               ),
//               const SizedBox(height: 3),
//               AnimatedDefaultTextStyle(
//                 duration: const Duration(milliseconds: 280),
//                 curve: Curves.easeOut,
//                 style: theme.textTheme.labelSmall!.copyWith(
//                   fontWeight: active ? FontWeight.w700 : FontWeight.w400,
//                   letterSpacing: active ? 0.1 : 0,
//                   color: active
//                       ? (isDark ? Colors.white : Colors.black)
//                       : (isDark
//                       ? Colors.white.withOpacity(0.4)
//                       : Colors.black.withOpacity(0.35)),
//                 ),
//                 child: Text(item.label, textAlign: TextAlign.center),
//               ),
//               const SizedBox(height: 3),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // HOME CONTENT (Tab 0) — with pull-to-refresh
//   // ─────────────────────────────────────────────────────────────────────────
//
//   Widget _buildHomeContent() {
//     final theme = Theme.of(context);
//
//     return RefreshIndicator(
//       onRefresh: _refreshDashboard,
//       color: kPrimaryColor,
//       backgroundColor: theme.cardColor,
//       strokeWidth: 2.5,
//       displacement: 60,
//       child: SingleChildScrollView(
//         // physics must allow overscroll so RefreshIndicator triggers
//         physics: const AlwaysScrollableScrollPhysics(),
//         padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 40),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             _buildHeader(theme, context),
//             const SizedBox(height: 28),
//             _buildOnlineCard(theme),
//             const SizedBox(height: 28),
//             Obx(() {
//               final isOnline = c.isOnline.value;
//               return AnimatedSwitcher(
//                 duration: const Duration(milliseconds: 300),
//                 transitionBuilder: (child, anim) => FadeTransition(
//                   opacity: anim,
//                   child: SlideTransition(
//                     position: Tween<Offset>(
//                       begin: const Offset(0, 0.2),
//                       end: Offset.zero,
//                     ).animate(anim),
//                     child: child,
//                   ),
//                 ),
//                 child: isOnline
//                     ? Padding(
//                   key: const ValueKey("search_btn"),
//                   padding: const EdgeInsets.only(bottom: 8),
//                   child: _buildSearchButton(
//                     onTap: () => Get.to(() => IncomingRideList()),
//                     text: "Search Nearby Rides",
//                   ),
//                 )
//                     : const SizedBox(key: ValueKey("empty")),
//               );
//             }),
//             const SizedBox(height: 18),
//             Text(
//               "Your Services",
//               style: theme.textTheme.titleLarge?.copyWith(
//                 fontSize: 20,
//                 fontWeight: FontWeight.w800,
//               ),
//             ),
//             const SizedBox(height: 16),
//             _buildServiceGrid(theme),
//             const SizedBox(height: 28),
//             _buildStatsCard(theme),
//             const SizedBox(height: 28),
//             _buildMotivationalBanner(theme),
//             const SizedBox(height: 100),
//           ],
//         ),
//       ),
//     );
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // Existing helper methods
//   // ─────────────────────────────────────────────────────────────────────────
//
//   Widget _buildSearchButton({
//     VoidCallback? onTap,
//     Color color = kPrimaryColor,
//     String text = "Search Ride",
//   }) {
//     return SizedBox(
//       width: double.infinity,
//       height: 52,
//       child: ElevatedButton(
//         onPressed: onTap ?? () {},
//         style: ElevatedButton.styleFrom(
//           backgroundColor: color,
//           disabledBackgroundColor: color,
//           elevation: 0,
//           shape: RoundedRectangleBorder(
//               borderRadius: BorderRadius.circular(14)),
//         ),
//         child: Row(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.search, color: Colors.black),
//             Text(
//               text,
//               style: const TextStyle(
//                   fontSize: 16,
//                   fontWeight: FontWeight.w600,
//                   color: Colors.black),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildHeader(ThemeData theme, BuildContext context) {
//     final t1 = theme.colorScheme.onSurface;
//     final t2 = theme.colorScheme.onSurface.withOpacity(0.5);
//     final card = theme.cardColor;
//
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Expanded(
//           child: Row(
//             children: [
//               Builder(
//                 builder: (ctx) => GestureDetector(
//                   onTap: () => Scaffold.of(ctx).openDrawer(),
//                   child: Container(
//                     padding: const EdgeInsets.all(3),
//                     decoration: BoxDecoration(
//                       shape: BoxShape.circle,
//                       gradient: LinearGradient(
//                         colors: [
//                           kPrimaryColor.withOpacity(0.6),
//                           kPrimaryColor
//                         ],
//                       ),
//                     ),
//                     child: Obx(() {
//                       final imageUrl =
//                           updateProfileController.profilePhotoUrl.value;
//                       if (imageUrl.isEmpty) {
//                         return CircleAvatar(
//                           radius: 22,
//                           backgroundColor: card,
//                           child: Icon(Icons.person, color: t2, size: 26),
//                         );
//                       }
//                       return CachedNetworkImage(
//                         imageUrl: imageUrl,
//                         imageBuilder: (context, imageProvider) => CircleAvatar(
//                             radius: 22, backgroundImage: imageProvider),
//                         placeholder: (context, url) => CircleAvatar(
//                           radius: 22,
//                           backgroundColor: card,
//                           child: CircularProgressIndicator(
//                               strokeWidth: 2, color: kPrimaryColor),
//                         ),
//                         errorWidget: (context, url, error) => CircleAvatar(
//                           radius: 22,
//                           backgroundColor: card,
//                           child: Icon(Icons.person, color: t2, size: 24),
//                         ),
//                       );
//                     }),
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Text(greeting(),
//                         style: theme.textTheme.bodySmall
//                             ?.copyWith(color: t2)),
//                     Obx(() {
//                       final profile = profileC.profile.value;
//                       if (profile == null) return const SizedBox.shrink();
//                       return Text(
//                         profile.name,
//                         style: TextStyle(
//                             fontSize: 22,
//                             fontWeight: FontWeight.w700,
//                             color: t1),
//                         maxLines: 1,
//                         overflow: TextOverflow.ellipsis,
//                       );
//                     }),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),
//         Row(
//           children: [
//             _GlassIconButton(
//                 icon: Icons.account_balance_wallet_rounded,
//                 onTap: () => Get.to(() => WalletScreen())),
//             const SizedBox(width: 10),
//             _GlassIconButton(
//                 icon: Icons.notifications_none_rounded,
//                 onTap: () => Get.to(() => NotificationsScreen()),
//                 showDot: true),
//           ],
//         ),
//       ],
//     );
//   }
//
//   String greeting() {
//     final h = DateTime.now().hour;
//     if (h < 12) return "Good Morning ☀️";
//     if (h < 17) return "Good Afternoon 🌤️";
//     return "Good Evening 🌙";
//   }
//
//   Widget _buildOnlineCard(ThemeData theme) {
//     return Obx(() {
//       final isOnline = c.isOnline.value;
//       return AnimatedBuilder(
//         animation: _onlineGlowAnim,
//         builder: (_, child) => Container(
//           width: double.infinity,
//           padding: const EdgeInsets.all(20),
//           decoration: BoxDecoration(
//             borderRadius: BorderRadius.circular(26),
//             color: theme.cardColor,
//             boxShadow: [
//               BoxShadow(
//                 color: isOnline
//                     ? Colors.green
//                     .withOpacity(0.18 * _onlineGlowAnim.value)
//                     : theme.shadowColor.withOpacity(0.1),
//                 blurRadius: 30,
//                 offset: const Offset(0, 10),
//               ),
//             ],
//             border: Border.all(
//               color: isOnline
//                   ? Colors.green
//                   .withOpacity(0.3 * _onlineGlowAnim.value)
//                   : theme.dividerColor.withOpacity(0.5),
//               width: 1.5,
//             ),
//           ),
//           child: child,
//         ),
//         child: Row(
//           children: [
//             AnimatedContainer(
//               duration: const Duration(milliseconds: 400),
//               width: 12,
//               height: 12,
//               decoration: BoxDecoration(
//                 shape: BoxShape.circle,
//                 color:
//                 isOnline ? Colors.greenAccent : Colors.red.shade400,
//                 boxShadow: [
//                   BoxShadow(
//                       color: (isOnline ? Colors.green : Colors.red)
//                           .withOpacity(0.5),
//                       blurRadius: 8)
//                 ],
//               ),
//             ),
//             const SizedBox(width: 14),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text("Status",
//                       style: theme.textTheme.bodySmall
//                           ?.copyWith(color: Colors.grey.shade500)),
//                   const SizedBox(height: 3),
//                   AnimatedSwitcher(
//                     duration: const Duration(milliseconds: 350),
//                     transitionBuilder: (child, anim) => SlideTransition(
//                       position: Tween<Offset>(
//                           begin: const Offset(0, 0.5),
//                           end: Offset.zero)
//                           .animate(CurvedAnimation(
//                           parent: anim, curve: Curves.easeOut)),
//                       child: FadeTransition(
//                           opacity: anim, child: child),
//                     ),
//                     child: Obx(() {
//                       if (c.isLoading.value) {
//                         return Text("Connecting...",
//                             style: theme.textTheme.titleMedium?.copyWith(
//                                 fontWeight: FontWeight.w800,
//                                 fontSize: 18,
//                                 color: Colors.orange));
//                       }
//                       return Text(
//                         c.isOnline.value
//                             ? "You're Online "
//                             : "You're Offline ",
//                         style: theme.textTheme.titleMedium?.copyWith(
//                             fontWeight: FontWeight.w800,
//                             fontSize: 18,
//                             color: Colors.grey),
//                       );
//                     }),
//                   ),
//                   Text(
//                     isOnline
//                         ? "You can receive ride requests"
//                         : "Toggle to start accepting rides",
//                     style: theme.textTheme.bodySmall
//                         ?.copyWith(color: Colors.grey.shade500),
//                   ),
//                 ],
//               ),
//             ),
//             _AnimatedToggle(
//                 value: isOnline,
//                 onChanged: (val) {
//                   if (!c.isLoading.value) c.toggleOnline(val);
//                 }),
//           ],
//         ),
//       );
//     });
//   }
//
//   Widget _buildServiceGrid(ThemeData theme) {
//     final services = [
//       _ServiceDef(Icons.local_taxi, "Ride", kPrimaryColor, c.rideSelected,
//           c.rideEnabled),
//       _ServiceDef(Icons.fastfood_rounded, "Food", Colors.green,
//           c.foodSelected, c.foodEnabled),
//       _ServiceDef(Icons.inventory_2_rounded, "Parcel", Colors.orange,
//           c.parcelSelected, c.parcelEnabled),
//       _ServiceDef(Icons.directions_car_filled, "Rental", Colors.blue,
//           c.rentalSelected, c.rentalEnabled),
//     ];
//
//     return GridView.builder(
//       shrinkWrap: true,
//       physics: const NeverScrollableScrollPhysics(),
//       gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//         crossAxisCount: 2,
//         crossAxisSpacing: 14,
//         mainAxisSpacing: 14,
//         childAspectRatio: 1.35,
//       ),
//       itemCount: services.length,
//       itemBuilder: (_, i) {
//         final s = services[i];
//         return _RichServiceCard(
//           icon: s.icon,
//           title: s.title,
//           color: s.color,
//           selected: s.selected,
//           onTap: () => c.toggleService(s.selected, enabled: s.enabled),
//           theme: theme,
//         );
//       },
//     );
//   }
//
//   // ── Stats card with refresh button ───────────────────────────────────────
//   Widget _buildStatsCard(ThemeData theme) {
//     return Container(
//       padding: const EdgeInsets.all(20),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(26),
//         color: theme.cardColor,
//         boxShadow: [
//           BoxShadow(
//               color: theme.shadowColor.withOpacity(0.12),
//               blurRadius: 28,
//               offset: const Offset(0, 10))
//         ],
//         border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Text(
//                 "Performance",
//                 style: theme.textTheme.titleMedium
//                     ?.copyWith(fontWeight: FontWeight.w800),
//               ),
//               const SizedBox(width: 6),
//
//               // ── Refresh icon button ──────────────────────────────────────
//               Obx(() => GestureDetector(
//                 onTap: _refreshStats,
//                 child: AnimatedRotation(
//                   turns: _isStatsRefreshing.value ? 1.0 : 0.0,
//                   duration: const Duration(milliseconds: 600),
//                   child: Icon(
//                     Icons.refresh_rounded,
//                     size: 18,
//                     color: _isStatsRefreshing.value
//                         ? kPrimaryColor
//                         : Colors.grey.shade400,
//                   ),
//                 ),
//               )),
//
//               const SizedBox(width: 4),
//               Expanded(
//                 child: Obx(() => SingleChildScrollView(
//                   scrollDirection: Axis.horizontal,
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.end,
//                     children: ['today', 'week', 'month'].map((f) {
//                       final active = c.activeFilter.value == f;
//                       final label = f == 'today'
//                           ? 'Today'
//                           : f == 'week'
//                           ? 'Week'
//                           : 'Month';
//                       return GestureDetector(
//                         onTap: () => c.fetchStats(f),
//                         child: AnimatedContainer(
//                           duration: const Duration(milliseconds: 180),
//                           margin: const EdgeInsets.only(left: 6),
//                           padding: const EdgeInsets.symmetric(
//                               horizontal: 10, vertical: 4),
//                           decoration: BoxDecoration(
//                             color: active
//                                 ? kPrimaryColor.withOpacity(0.15)
//                                 : Colors.transparent,
//                             borderRadius: BorderRadius.circular(20),
//                             border: Border.all(
//                                 color: active
//                                     ? kPrimaryColor.withOpacity(0.5)
//                                     : theme.dividerColor),
//                           ),
//                           child: Text(
//                             label,
//                             style: TextStyle(
//                                 color: active
//                                     ? kPrimaryColor
//                                     : Colors.grey.shade500,
//                                 fontSize: 11,
//                                 fontWeight: active
//                                     ? FontWeight.w700
//                                     : FontWeight.w400),
//                           ),
//                         ),
//                       );
//                     }).toList(),
//                   ),
//                 )),
//               ),
//             ],
//           ),
//           const SizedBox(height: 20),
//           Obx(() {
//             if (c.statsLoading.value || _isStatsRefreshing.value) {
//               return Padding(
//                 padding: const EdgeInsets.symmetric(vertical: 10),
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                   children: [
//                     _inlineStatSkeleton(),
//                     Container(
//                         width: 1,
//                         height: 50,
//                         color: theme.dividerColor.withOpacity(0.3)),
//                     _inlineStatSkeleton(),
//                     Container(
//                         width: 1,
//                         height: 50,
//                         color: theme.dividerColor.withOpacity(0.3)),
//                     _inlineStatSkeleton(),
//                   ],
//                 ),
//               );
//             }
//             return Row(
//               children: [
//                 Expanded(
//                     child: _StatItem(
//                         icon: CupertinoIcons.money_dollar,
//                         value:
//                         "\$${c.statEarnings.value.toStringAsFixed(0)}",
//                         label: "Earned",
//                         color: kPrimaryColor,
//                         theme: theme)),
//                 _StatDivider(),
//                 Expanded(
//                     child: _StatItem(
//                         icon: Icons.route_rounded,
//                         value: "${c.statTrips.value}",
//                         label: "Trips",
//                         color: Colors.blue,
//                         theme: theme)),
//                 _StatDivider(),
//                 Expanded(
//                     child: _StatItem(
//                         icon: Icons.star_rounded,
//                         value: c.statRating.value.toStringAsFixed(1),
//                         label: "Rating",
//                         color: Colors.amber,
//                         theme: theme)),
//               ],
//             );
//           }),
//         ],
//       ),
//     );
//   }
//
//   Widget _inlineStatSkeleton() => Column(
//     children: const [
//       _SkeletonBox.circle(size: 52),
//       SizedBox(height: 10),
//       _SkeletonBox(
//           width: 50,
//           height: 18,
//           borderRadius:
//           BorderRadius.all(Radius.circular(6))),
//       SizedBox(height: 4),
//       _SkeletonBox(
//           width: 36,
//           height: 11,
//           borderRadius:
//           BorderRadius.all(Radius.circular(6))),
//     ],
//   );
//
//   Widget _buildMotivationalBanner(ThemeData theme) {
//     return Container(
//       padding: const EdgeInsets.all(18),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(22),
//         gradient: LinearGradient(
//           colors: [
//             kPrimaryColor.withOpacity(0.15),
//             kPrimaryColor.withOpacity(0.05)
//           ],
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//         ),
//         border: Border.all(color: kPrimaryColor.withOpacity(0.2)),
//       ),
//       child: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(12),
//             decoration: BoxDecoration(
//                 color: kPrimaryColor.withOpacity(0.15),
//                 borderRadius: BorderRadius.circular(14)),
//             child: Icon(Icons.emoji_events_rounded,
//                 color: kPrimaryColor, size: 26),
//           ),
//           const SizedBox(width: 14),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   "Keep it up! 🚀",
//                   style: theme.textTheme.titleSmall?.copyWith(
//                       fontWeight: FontWeight.w800, color: kPrimaryColor),
//                 ),
//                 const SizedBox(height: 3),
//                 Text(
//                   "Complete 5 more trips to unlock bonus earnings today.",
//                   style: theme.textTheme.bodySmall?.copyWith(
//                       color: Colors.grey.shade500, height: 1.4),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
// class _ServiceDef {
//   final IconData icon;
//   final String title;
//   final Color color;
//   final RxBool selected;
//   final bool enabled;
//   _ServiceDef(this.icon, this.title, this.color, this.selected, this.enabled);
// }
//
// class _GlassIconButton extends StatefulWidget {
//   final IconData icon;
//   final VoidCallback onTap;
//   final bool showDot;
//   const _GlassIconButton({required this.icon, required this.onTap, this.showDot = false});
//   @override
//   State<_GlassIconButton> createState() => _GlassIconButtonState();
// }
//
// class _GlassIconButtonState extends State<_GlassIconButton> with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;
//   late Animation<double> _scale;
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 100), lowerBound: 0.9, upperBound: 1.0)..value = 1.0;
//     _scale = _ctrl;
//   }
//
//   @override
//   void dispose() { _ctrl.dispose(); super.dispose(); }
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     return GestureDetector(
//       onTapDown: (_) => _ctrl.reverse(),
//       onTapUp: (_) { _ctrl.forward(); widget.onTap(); },
//       onTapCancel: () => _ctrl.forward(),
//       child: ScaleTransition(
//         scale: _scale,
//         child: Stack(
//           children: [
//             Container(
//               height: 46, width: 46,
//               decoration: BoxDecoration(
//                 color: theme.cardColor, shape: BoxShape.circle,
//                 border: Border.all(color: theme.dividerColor),
//                 boxShadow: [BoxShadow(color: theme.shadowColor.withOpacity(0.08), blurRadius: 10)],
//               ),
//               child: Icon(widget.icon, color: theme.iconTheme.color, size: 22),
//             ),
//             if (widget.showDot)
//               Positioned(top: 4, right: 4, child: Container(width: 9, height: 9, decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle))),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _AnimatedBadge extends StatefulWidget {
//   final int count;
//   const _AnimatedBadge({required this.count});
//   @override
//   State<_AnimatedBadge> createState() => _AnimatedBadgeState();
// }
//
// class _AnimatedBadgeState extends State<_AnimatedBadge> with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;
//   late Animation<double> _bounce;
//   int _prevCount = 0;
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
//     _bounce = Tween<double>(begin: 1.0, end: 1.4).animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
//     _prevCount = widget.count;
//   }
//
//   @override
//   void didUpdateWidget(_AnimatedBadge old) {
//     super.didUpdateWidget(old);
//     if (widget.count != _prevCount) { _ctrl.forward(from: 0); _prevCount = widget.count; }
//   }
//
//   @override
//   void dispose() { _ctrl.dispose(); super.dispose(); }
//
//   @override
//   Widget build(BuildContext context) {
//     return ScaleTransition(
//       scale: _bounce,
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//         decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(0.3), width: 1)),
//         child: Text("${widget.count}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
//       ),
//     );
//   }
// }
//
// class _AnimatedToggle extends StatefulWidget {
//   final bool value;
//   final ValueChanged<bool> onChanged;
//   const _AnimatedToggle({required this.value, required this.onChanged});
//   @override
//   State<_AnimatedToggle> createState() => _AnimatedToggleState();
// }
//
// class _AnimatedToggleState extends State<_AnimatedToggle> with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;
//   late Animation<double> _thumb;
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 250));
//     _thumb = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
//     if (widget.value) _ctrl.value = 1.0;
//   }
//
//   @override
//   void didUpdateWidget(_AnimatedToggle old) {
//     super.didUpdateWidget(old);
//     if (widget.value != old.value) { widget.value ? _ctrl.forward() : _ctrl.reverse(); }
//   }
//
//   @override
//   void dispose() { _ctrl.dispose(); super.dispose(); }
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: () => widget.onChanged(!widget.value),
//       child: AnimatedBuilder(
//         animation: _thumb,
//         builder: (_, __) {
//           final t = _thumb.value;
//           return Container(
//             width: 62, height: 34,
//             decoration: BoxDecoration(
//               borderRadius: BorderRadius.circular(17),
//               color: Color.lerp(Colors.grey.shade700, Colors.green, t),
//               boxShadow: [BoxShadow(color: Color.lerp(Colors.transparent, Colors.green, t)!.withOpacity(0.4), blurRadius: 10)],
//             ),
//             child: Stack(
//               children: [
//                 AnimatedPositioned(
//                   duration: const Duration(milliseconds: 250),
//                   curve: Curves.easeInOut,
//                   left: widget.value ? 31 : 3, top: 3,
//                   child: Container(
//                     width: 28, height: 28,
//                     decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
//                     child: Icon(
//                       widget.value ? Icons.power_settings_new_rounded : Icons.power_off_outlined,
//                       size: 16, color: widget.value ? Colors.green : Colors.grey.shade500,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           );
//         },
//       ),
//     );
//   }
// }
//
// class _StatItem extends StatelessWidget {
//   final IconData icon;
//   final String value;
//   final String label;
//   final Color color;
//   final ThemeData theme;
//
//   const _StatItem({required this.icon, required this.value, required this.label, required this.color, required this.theme});
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         Container(height: 52, width: 52, decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.12)), child: Icon(icon, color: color, size: 22)),
//         const SizedBox(height: 10),
//         Text(value, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
//         const SizedBox(height: 2),
//         Text(label, style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey.shade500)),
//       ],
//     );
//   }
// }
//
// class _StatDivider extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) =>
//       Container(height: 50, width: 1, color: Theme.of(context).dividerColor.withOpacity(0.4));
// }
//
// class _RichServiceCard extends StatefulWidget {
//   final IconData icon;
//   final String title;
//   final Color color;
//   final RxBool selected;
//   final VoidCallback onTap;
//   final ThemeData theme;
//
//   const _RichServiceCard({required this.icon, required this.title, required this.color, required this.selected, required this.onTap, required this.theme});
//
//   @override
//   State<_RichServiceCard> createState() => _RichServiceCardState();
// }
//
// class _RichServiceCardState extends State<_RichServiceCard> with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;
//   late Animation<double> _scale;
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 110), lowerBound: 0.93, upperBound: 1.0)..value = 1.0;
//     _scale = _ctrl;
//   }
//
//   @override
//   void dispose() { _ctrl.dispose(); super.dispose(); }
//
//   @override
//   Widget build(BuildContext context) {
//     return Obx(() {
//       final isSelected = widget.selected.value;
//       return GestureDetector(
//         onTapDown: (_) => _ctrl.reverse(),
//         onTapUp: (_) { _ctrl.forward(); widget.onTap(); },
//         onTapCancel: () => _ctrl.forward(),
//         child: ScaleTransition(
//           scale: _scale,
//           child: AnimatedContainer(
//             duration: const Duration(milliseconds: 280),
//             curve: Curves.easeInOut,
//             padding: const EdgeInsets.all(16),
//             decoration: BoxDecoration(
//               borderRadius: BorderRadius.circular(22),
//               gradient: isSelected ? LinearGradient(colors: [widget.color.withOpacity(0.25), widget.color.withOpacity(0.12)], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
//               color: isSelected ? null : widget.theme.cardColor,
//               border: Border.all(color: isSelected ? widget.color.withOpacity(0.5) : widget.theme.dividerColor.withOpacity(0.5), width: 1.5),
//               boxShadow: [BoxShadow(color: isSelected ? widget.color.withOpacity(0.25) : widget.theme.shadowColor.withOpacity(0.08), blurRadius: isSelected ? 20 : 10, offset: const Offset(0, 6))],
//             ),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 AnimatedContainer(
//                   duration: const Duration(milliseconds: 280),
//                   padding: const EdgeInsets.all(8),
//                   decoration: BoxDecoration(
//                     color: isSelected ? widget.color.withOpacity(0.2) : widget.theme.scaffoldBackgroundColor,
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   child: Icon(widget.icon, size: 24, color: isSelected ? widget.color : widget.theme.iconTheme.color),
//                 ),
//                 const Spacer(),
//                 Text(widget.title, style: TextStyle(color: isSelected ? widget.color : widget.theme.textTheme.titleMedium?.color, fontWeight: FontWeight.w700, fontSize: 14)),
//                 const SizedBox(height: 2),
//                 AnimatedContainer(
//                   duration: const Duration(milliseconds: 300),
//                   width: isSelected ? 24 : 0, height: 3,
//                   decoration: BoxDecoration(color: widget.color, borderRadius: BorderRadius.circular(4)),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       );
//     });
//   }
// }
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/customer/controller/ride/controller/profile_controller.dart';
import 'package:onpick/customer/controller/ride/controller/profile_update.dart';
import 'package:onpick/customer/view/ProfileMainScreen.dart';
import 'package:onpick/customer/view/Ride_Booking/RideHistoryScreen.dart';
import 'package:onpick/driver/controller/ride/driver_dashboard_controller.dart';
import 'package:onpick/driver/controller/ride/driver_rideQeue_controller.dart';
import 'package:onpick/driver/view/Ride/WalletScreen.dart';
import 'package:onpick/driver/view/Ride/incoming_list.dart';
import 'package:onpick/shared/sockets/driver_sockets.dart';

import '../widgets/commonWidget.dart';
import '../widgets/driverBottomNavBar.dart';
import '../widgets/skeleton_widgets.dart';
import 'drawer.dart';
import 'driverHomeTab.dart';

class DriverDashboardScreen extends StatefulWidget {
  const DriverDashboardScreen({super.key});

  @override
  State<DriverDashboardScreen> createState() =>
      _DriverDashboardScreenState();
}

class _DriverDashboardScreenState extends State<DriverDashboardScreen>
    with TickerProviderStateMixin {
  // ── Controllers ────────────────────────────────────────────────────────────
  final DriverDashboardController c = Get.put(DriverDashboardController());
  final ProfileController profileC = Get.put(ProfileController());
  final DriverRideQueueController queueController =
  Get.isRegistered<DriverRideQueueController>()
      ? Get.find<DriverRideQueueController>()
      : Get.put(DriverRideQueueController(), permanent: true);
  final driverService = DriverSocketService();
  final UpdateProfileController updateProfileController =
  Get.put(UpdateProfileController());

  // ── Bottom Nav ─────────────────────────────────────────────────────────────
  final RxInt _selectedNavIndex = 0.obs;

  // ── FAB Animations ──────────────────────────────────────────────────────────
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;
  late AnimationController _fabRippleController;
  late Animation<double> _fabRippleAnim;

  // ── Page Entry Animation ───────────────────────────────────────────────────
  late AnimationController _pageEntryController;
  late Animation<double> _pageEntryAnim;

  // ── Loading state ──────────────────────────────────────────────────────────
  final RxBool _isPageLoading = true.obs;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _fabRippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _fabRippleAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fabRippleController, curve: Curves.easeOut),
    );

    _pageEntryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _pageEntryAnim = CurvedAnimation(
      parent: _pageEntryController,
      curve: Curves.easeOutCubic,
    );

    _waitForData();
  }

  // ── Wait for initial data ──────────────────────────────────────────────────
  Future<void> _waitForData() async {
    for (var i = 0; i < 80; i++) {
      await Future.delayed(const Duration(milliseconds: 100));
      final profileReady = profileC.profile.value != null;
      final statsReady = !c.statsLoading.value;
      if (profileReady && statsReady) break;
    }
    _isPageLoading.value = false;
    _pageEntryController.forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _fabRippleController.dispose();
    _pageEntryController.dispose();
    super.dispose();
  }

  // ── Page Switcher ─────────────────────────────────────────────────────────
  Widget _getPage(int index) {
    switch (index) {
      case 0:
        return const DriverHomeTab();
      case 1:
        return RideHistoryScreen();
      case 2:
        return WalletScreen();
      case 3:
        return ProfileMainScreen();
      default:
        return const DriverHomeTab();
    }
  }

  // ── Derive FAB label from queue contents ───────────────────────────────────
  String _fabLabel(List<Map<String, dynamic>> queue) {
    final hasRides = queue.any((r) => r['type'] != 'parcel');
    final hasParcels = queue.any((r) => r['type'] == 'parcel');
    if (hasRides && hasParcels) return "New Requests";
    if (hasParcels) return "New Parcel Requests";
    return "New Ride Requests";
  }

  // ── Derive FAB icon from queue contents ────────────────────────────────────
  IconData _fabIcon(List<Map<String, dynamic>> queue) {
    final hasRides = queue.any((r) => r['type'] != 'parcel');
    if (hasRides) return Icons.local_taxi;
    return Icons.inventory_2_rounded;
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final w = MediaQuery.of(context).size.width;
    final bot = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      drawer: AppDrawer(),
      backgroundColor: theme.scaffoldBackgroundColor,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,

      // ── FAB ──────────────────────────────────────────────────────────────
      floatingActionButton: Obx(() {
        if (_isPageLoading.value) return const SizedBox();
        if (_selectedNavIndex.value != 0) return const SizedBox();

        final isOnline = c.isOnline.value;
        final queue = queueController.rideQueue;
        final rideCount = queue.length;

        if (!isOnline || rideCount == 0) {
          _pulseController.stop();
          _pulseController.value = 1.0;
          _fabRippleController.stop();
          _fabRippleController.value = 0;
          return const SizedBox();
        }

        if (!_pulseController.isAnimating) {
          _pulseController.repeat(reverse: true);
          _fabRippleController.repeat();
        }

        final fabLabel = _fabLabel(queue);
        final fabIcon = _fabIcon(queue);

        return Padding(
          padding: EdgeInsets.only(bottom: bot + 70),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Ripple ring
              AnimatedBuilder(
                animation: _fabRippleAnim,
                builder: (_, __) => Opacity(
                  opacity: (1 - _fabRippleAnim.value).clamp(0.0, 1.0),
                  child: Container(
                    width: w * 0.92 + _fabRippleAnim.value * 28,
                    height: 58 + _fabRippleAnim.value * 28,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(50),
                      border: Border.all(
                          color: kPrimaryColor.withOpacity(0.5), width: 2),
                    ),
                  ),
                ),
              ),
              // FAB button
              ScaleTransition(
                scale: _scaleAnimation,
                child: GestureDetector(
                  onTap: () => Get.to(() => const IncomingRideList()),
                  child: Container(
                    width: w * 0.92,
                    padding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(50),
                      gradient: LinearGradient(
                        colors: [
                          kPrimaryColor.withOpacity(0.9),
                          kPrimaryColor
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: kPrimaryColor.withOpacity(0.35),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(fabIcon, color: Colors.white, size: 22),
                        const SizedBox(width: 10),
                        Text(
                          fabLabel,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 12),
                        AnimatedBadge(count: rideCount),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }),

      // ── BODY ─────────────────────────────────────────────────────────────
      body: Obx(() {
        if (_isPageLoading.value) return const DashboardSkeleton();

        return FadeTransition(
          opacity: _pageEntryAnim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.04),
              end: Offset.zero,
            ).animate(_pageEntryAnim),
            child: Obx(() => _getPage(_selectedNavIndex.value)),
          ),
        );
      }),

      // ── BOTTOM NAVIGATION BAR ─────────────────────────────────────────────
      bottomNavigationBar: DriverBottomNavBar(
        selectedIndex: _selectedNavIndex,
        onTabChanged: (index) => _selectedNavIndex.value = index,
      ),
    );
  }
}