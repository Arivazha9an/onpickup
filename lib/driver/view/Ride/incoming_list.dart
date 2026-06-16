// import 'dart:math';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:onpick/const/colors.dart';
// import 'package:onpick/driver/controller/ride/driver_rideQeue_controller.dart';
// import 'package:onpick/driver/view/Ride/IncomingRequestScreen.dart';
// import 'package:onpick/driver/view/Ride/all_ride_request.dart';
//
// class IncomingRideList extends StatefulWidget {
//   const IncomingRideList({super.key});
//
//   @override
//   State<IncomingRideList> createState() => _IncomingRideListState();
// }
//
// class _IncomingRideListState extends State<IncomingRideList>
//     with TickerProviderStateMixin {
//   final DriverRideQueueController controller = Get.put(
//     DriverRideQueueController(),
//   );
//
//   late AnimationController _radarController;
//   late AnimationController _waveController;
//   late AnimationController _entryController;
//   late AnimationController _centerPulseController;
//   late AnimationController _scanLineController;
//
//   late Animation<double> _entryFade;
//   late Animation<Offset> _entrySlide;
//   late Animation<double> _centerPulse;
//
//   final Map<String, RadarBlip> _cachedBlips = {};
//   final Set<String> _knownIds = {};
//
//   @override
//   void initState() {
//     super.initState();
//
//     _radarController = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 6),
//     )..repeat();
//
//     _waveController = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 2),
//     )..repeat();
//
//     _entryController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 700),
//     );
//     _entryFade = CurvedAnimation(
//       parent: _entryController,
//       curve: Curves.easeOut,
//     );
//     _entrySlide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
//         .animate(
//           CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic),
//         );
//     _entryController.forward();
//
//     _centerPulseController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1000),
//     )..repeat(reverse: true);
//     _centerPulse = Tween<double>(begin: 0.92, end: 1.08).animate(
//       CurvedAnimation(parent: _centerPulseController, curve: Curves.easeInOut),
//     );
//
//     _scanLineController = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 3),
//     )..repeat();
//   }
//
//   @override
//   void dispose() {
//     _radarController.dispose();
//     _waveController.dispose();
//     _entryController.dispose();
//     _centerPulseController.dispose();
//     _scanLineController.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//
//     return Scaffold(
//       backgroundColor: theme.scaffoldBackgroundColor,
//       extendBodyBehindAppBar: true,
//       appBar: _buildAppBar(theme),
//       body: FadeTransition(
//         opacity: _entryFade,
//         child: SlideTransition(
//           position: _entrySlide,
//           child: Obx(() {
//             final rides = controller.rideQueue;
//             return _buildBody(context, rides, theme);
//           }),
//         ),
//       ),
//     );
//   }
//
//   PreferredSizeWidget _buildAppBar(ThemeData theme) {
//     return AppBar(
//       title: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           _PulsingDot(color: kPrimaryColor),
//           const SizedBox(width: 8),
//           const Text(
//             "Live Radar",
//             style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
//           ),
//         ],
//       ),
//       centerTitle: true,
//       elevation: 0,
//       backgroundColor: Colors.transparent,
//       leading: GestureDetector(
//         onTap: () => Get.back(),
//         child: Container(
//           margin: const EdgeInsets.all(10),
//           decoration: BoxDecoration(
//             color: theme.cardColor,
//             shape: BoxShape.circle,
//             border: Border.all(color: theme.dividerColor),
//           ),
//           child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildBody(
//     BuildContext context,
//     List<Map<String, dynamic>> rides,
//     ThemeData theme,
//   ) {
//     final size = MediaQuery.of(context).size;
//     final radarSize = min(size.width, size.height * 0.72);
//     final center = radarSize / 2;
//     final blips = _generateBlips(rides, size);
//
//     for (final b in blips) {
//       _knownIds.add(b.id);
//     }
//
//     return Column(
//       children: [
//         Expanded(
//           child: Stack(
//             alignment: Alignment.center,
//             children: [
//               _RadarBackground(theme: theme),
//               _RadarGrid(radarSize: radarSize),
//               SizedBox(
//                 width: radarSize,
//                 height: radarSize,
//                 child: Stack(
//                   alignment: Alignment.center,
//                   children: [
//                     _ConcentricRings(radarSize: radarSize, theme: theme),
//                     _WaveRings(
//                       waveController: _waveController,
//                       radarSize: radarSize,
//                     ),
//                     _RadarSweep(
//                       radarController: _radarController,
//                       radarSize: radarSize,
//                     ),
//                     _ScanLine(
//                       scanController: _scanLineController,
//                       radarSize: radarSize,
//                     ),
//                     ...blips.map((blip) {
//                       final x = cos(blip.angle) * blip.distance;
//                       final y = sin(blip.angle) * blip.distance;
//                       return Positioned(
//                         left: center + x - 30,
//                         top: center + y - 30,
//                         child: _BlipNode(
//                           blip: blip,
//                           waveController: _waveController,
//                           onTap: () => _openRide(blip.ride),
//                         ),
//                       );
//                     }).toList(),
//                     _CenterNode(
//                       pulseController: _centerPulse,
//                       radarSize: radarSize,
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),
//         _BottomStatusPanel(rides: rides, theme: theme, onRideTap: _openRide),
//       ],
//     );
//   }
//
//   void _openRide(Map<String, dynamic> ride) {
//     Get.to(
//       () => IncomingRequestScreen(requestData: ride),
//       transition: Transition.rightToLeft,
//       duration: const Duration(milliseconds: 250),
//     );
//   }
//
//   List<RadarBlip> _generateBlips(List<Map<String, dynamic>> rides, Size size) {
//     final maxDistance = (size.width * 0.88) / 2 - 52;
//
//     return rides.map((ride) {
//       final id = ride['requestId']?.toString() ?? ride.hashCode.toString();
//       if (_cachedBlips.containsKey(id)) return _cachedBlips[id]!;
//
//       final random = Random(id.hashCode);
//       final blip = RadarBlip(
//         id: id,
//         angle: random.nextDouble() * 2 * pi,
//         distance: 90 + random.nextDouble() * (maxDistance - 90),
//         ride: ride,
//       );
//       _cachedBlips[id] = blip;
//       return blip;
//     }).toList();
//   }
// }
//
// // ── Radar Background ──────────────────────────────────────────────────────
// class _RadarBackground extends StatelessWidget {
//   final ThemeData theme;
//   const _RadarBackground({required this.theme});
//
//   @override
//   Widget build(BuildContext context) {
//     final isDark = theme.brightness == Brightness.dark;
//     return Positioned.fill(
//       child: Container(
//         decoration: BoxDecoration(
//           gradient: RadialGradient(
//             colors: isDark
//                 ? [const Color(0xFF0D1117), const Color(0xFF070A0E)]
//                 : [
//                     theme.scaffoldBackgroundColor,
//                     theme.scaffoldBackgroundColor.withOpacity(0.92),
//                   ],
//             radius: 1.2,
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ── Radar Grid ────────────────────────────────────────────────────────────
// class _RadarGrid extends StatelessWidget {
//   final double radarSize;
//   const _RadarGrid({required this.radarSize});
//
//   @override
//   Widget build(BuildContext context) {
//     return CustomPaint(
//       size: Size(radarSize, radarSize),
//       painter: _GridPainter(),
//     );
//   }
// }
//
// class _GridPainter extends CustomPainter {
//   @override
//   void paint(Canvas canvas, Size size) {
//     final paint = Paint()
//       ..color = Colors.white.withOpacity(0.04)
//       ..strokeWidth = 1;
//     for (int i = 0; i < 8; i++) {
//       final y = size.height / 8 * i;
//       canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
//     }
//     for (int i = 0; i < 8; i++) {
//       final x = size.width / 8 * i;
//       canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
//     }
//   }
//
//   @override
//   bool shouldRepaint(covariant CustomPainter old) => false;
// }
//
// // ── Concentric Rings ───────────────────────────────────────────────────────
// class _ConcentricRings extends StatelessWidget {
//   final double radarSize;
//   final ThemeData theme;
//   const _ConcentricRings({required this.radarSize, required this.theme});
//
//   @override
//   Widget build(BuildContext context) {
//     return Stack(
//       alignment: Alignment.center,
//       children: [1.0, 0.72, 0.44].map((factor) {
//         return Container(
//           width: radarSize * factor,
//           height: radarSize * factor,
//           decoration: BoxDecoration(
//             shape: BoxShape.circle,
//             border: Border.all(color: kPrimaryColor.withOpacity(0.1), width: 1),
//           ),
//         );
//       }).toList(),
//     );
//   }
// }
//
// // ── Wave Rings ─────────────────────────────────────────────────────────────
// class _WaveRings extends StatelessWidget {
//   final AnimationController waveController;
//   final double radarSize;
//   const _WaveRings({required this.waveController, required this.radarSize});
//
//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: waveController,
//       builder: (_, __) => Stack(
//         alignment: Alignment.center,
//         children: List.generate(3, (i) {
//           final progress = (waveController.value + i * 0.33) % 1.0;
//           final size = radarSize * (0.22 + progress * 0.72);
//           final opacity = (1 - progress).clamp(0.0, 0.5);
//           return Container(
//             width: size,
//             height: size,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               border: Border.all(
//                 color: kPrimaryColor.withOpacity(opacity * 0.5),
//                 width: 1.5,
//               ),
//             ),
//           );
//         }),
//       ),
//     );
//   }
// }
//
// // ── Radar Sweep ────────────────────────────────────────────────────────────
// class _RadarSweep extends StatelessWidget {
//   final AnimationController radarController;
//   final double radarSize;
//   const _RadarSweep({required this.radarController, required this.radarSize});
//
//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: radarController,
//       builder: (_, __) => Transform.rotate(
//         angle: radarController.value * 2 * pi,
//         child: Container(
//           width: radarSize,
//           height: radarSize,
//           decoration: BoxDecoration(
//             shape: BoxShape.circle,
//             gradient: SweepGradient(
//               colors: [
//                 kPrimaryColor.withOpacity(0.0),
//                 kPrimaryColor.withOpacity(0.03),
//                 kPrimaryColor.withOpacity(0.12),
//                 kPrimaryColor.withOpacity(0.22),
//               ],
//               stops: const [0.0, 0.45, 0.78, 1.0],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ── Scan Line ──────────────────────────────────────────────────────────────
// class _ScanLine extends StatelessWidget {
//   final AnimationController scanController;
//   final double radarSize;
//   const _ScanLine({required this.scanController, required this.radarSize});
//
//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: scanController,
//       builder: (_, __) {
//         final t = scanController.value;
//         final y = -radarSize / 2 + t * radarSize;
//         return Positioned(
//           top: radarSize / 2 + y,
//           child: Opacity(
//             opacity: (sin(t * pi)).clamp(0.0, 1.0) * 0.12,
//             child: Container(
//               width: radarSize,
//               height: 1.5,
//               color: kPrimaryColor,
//             ),
//           ),
//         );
//       },
//     );
//   }
// }
//
// // ── Center Node ────────────────────────────────────────────────────────────
// class _CenterNode extends StatelessWidget {
//   final Animation<double> pulseController;
//   final double radarSize;
//   const _CenterNode({required this.pulseController, required this.radarSize});
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     return AnimatedBuilder(
//       animation: pulseController,
//       builder: (_, child) =>
//           Transform.scale(scale: pulseController.value, child: child),
//       child: Container(
//         height: radarSize * 0.17,
//         width: radarSize * 0.17,
//         decoration: BoxDecoration(
//           shape: BoxShape.circle,
//           color: theme.cardColor,
//           border: Border.all(color: kPrimaryColor.withOpacity(0.5), width: 2),
//           boxShadow: [
//             BoxShadow(
//               color: kPrimaryColor.withOpacity(0.3),
//               blurRadius: 32,
//               spreadRadius: 4,
//             ),
//             BoxShadow(
//               color: kPrimaryColor.withOpacity(0.1),
//               blurRadius: 60,
//               spreadRadius: 10,
//             ),
//           ],
//         ),
//         child: Icon(
//           Icons.local_taxi_rounded,
//           color: kPrimaryColor,
//           size: radarSize * 0.078,
//         ),
//       ),
//     );
//   }
// }
//
// // ── Blip Node ──────────────────────────────────────────────────────────────
// class _BlipNode extends StatefulWidget {
//   final RadarBlip blip;
//   final AnimationController waveController;
//   final VoidCallback onTap;
//   const _BlipNode({
//     required this.blip,
//     required this.waveController,
//     required this.onTap,
//   });
//
//   @override
//   State<_BlipNode> createState() => _BlipNodeState();
// }
//
// class _BlipNodeState extends State<_BlipNode>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _entryCtrl;
//   late Animation<double> _entryScale;
//   bool _pressed = false;
//
//   @override
//   void initState() {
//     super.initState();
//     _entryCtrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 500),
//     );
//     _entryScale = Tween<double>(
//       begin: 0.0,
//       end: 1.0,
//     ).animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.elasticOut));
//     _entryCtrl.forward();
//   }
//
//   @override
//   void dispose() {
//     _entryCtrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     // ── Fixed: correct fare key ──
//     final fare =
//         widget.blip.ride['customerOfferedFare']?.toString() ??
//         widget.blip.ride['offeredFare']?.toString() ??
//         '';
//
//     return ScaleTransition(
//       scale: _entryScale,
//       child: GestureDetector(
//         onTapDown: (_) => setState(() => _pressed = true),
//         onTapUp: (_) {
//           setState(() => _pressed = false);
//           widget.onTap();
//         },
//         onTapCancel: () => setState(() => _pressed = false),
//         child: AnimatedScale(
//           scale: _pressed ? 0.88 : 1.0,
//           duration: const Duration(milliseconds: 80),
//           child: SizedBox(
//             width: 60,
//             height: 60,
//             child: Stack(
//               alignment: Alignment.center,
//               children: [
//                 AnimatedBuilder(
//                   animation: widget.waveController,
//                   builder: (_, __) {
//                     final p = widget.waveController.value;
//                     final scale = 0.7 + p * 1.5;
//                     final opacity = (1 - p).clamp(0.0, 1.0) * 0.35;
//                     return Transform.scale(
//                       scale: scale,
//                       child: Container(
//                         width: 38,
//                         height: 38,
//                         decoration: BoxDecoration(
//                           shape: BoxShape.circle,
//                           color: kPrimaryColor.withOpacity(opacity),
//                         ),
//                       ),
//                     );
//                   },
//                 ),
//                 Positioned(
//                   top: 0,
//                   child: Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 6,
//                       vertical: 2,
//                     ),
//                     decoration: BoxDecoration(
//                       color: kPrimaryColor,
//                       borderRadius: BorderRadius.circular(8),
//                       boxShadow: [
//                         BoxShadow(
//                           color: kPrimaryColor.withOpacity(0.5),
//                           blurRadius: 8,
//                         ),
//                       ],
//                     ),
//                     child: Text(
//                       fare.isNotEmpty ? "\$$fare" : "Ride",
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 9,
//                         fontWeight: FontWeight.w800,
//                       ),
//                     ),
//                   ),
//                 ),
//                 Container(
//                   width: 16,
//                   height: 16,
//                   decoration: BoxDecoration(
//                     color: kPrimaryColor,
//                     shape: BoxShape.circle,
//                     boxShadow: [
//                       BoxShadow(
//                         color: kPrimaryColor.withOpacity(0.5),
//                         blurRadius: 10,
//                       ),
//                     ],
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ── Pulsing Dot ────────────────────────────────────────────────────────────
// class _PulsingDot extends StatefulWidget {
//   final Color color;
//   const _PulsingDot({required this.color});
//
//   @override
//   State<_PulsingDot> createState() => _PulsingDotState();
// }
//
// class _PulsingDotState extends State<_PulsingDot>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 800),
//     )..repeat(reverse: true);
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
//     return FadeTransition(
//       opacity: Tween<double>(begin: 0.4, end: 1.0).animate(_ctrl),
//       child: Container(
//         width: 8,
//         height: 8,
//         decoration: BoxDecoration(
//           shape: BoxShape.circle,
//           color: widget.color,
//           boxShadow: [
//             BoxShadow(color: widget.color.withOpacity(0.6), blurRadius: 8),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// // ── Bottom Status Panel ────────────────────────────────────────────────────
// class _BottomStatusPanel extends StatelessWidget {
//   final List<Map<String, dynamic>> rides;
//   final ThemeData theme;
//   final Function(Map<String, dynamic>) onRideTap;
//
//   const _BottomStatusPanel({
//     required this.rides,
//     required this.theme,
//     required this.onRideTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       decoration: BoxDecoration(
//         color: theme.cardColor,
//         borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
//         border: Border.all(color: theme.dividerColor.withOpacity(0.4)),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.15),
//             blurRadius: 24,
//             offset: const Offset(0, -6),
//           ),
//         ],
//       ),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           // Drag handle
//           Padding(
//             padding: const EdgeInsets.only(top: 10),
//             child: Container(
//               width: 40,
//               height: 4,
//               decoration: BoxDecoration(
//                 color: theme.dividerColor,
//                 borderRadius: BorderRadius.circular(10),
//               ),
//             ),
//           ),
//
//           // ── Title row ─────────────────────────────────────────────
//           Padding(
//             padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
//             child: Row(
//               children: [
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       AnimatedSwitcher(
//                         duration: const Duration(milliseconds: 400),
//                         child: Text(
//                           rides.isEmpty
//                               ? "Searching for rides…"
//                               : "${rides.length} ride${rides.length > 1 ? 's' : ''} nearby",
//                           key: ValueKey(rides.length),
//                           style: theme.textTheme.titleMedium?.copyWith(
//                             fontWeight: FontWeight.w800,
//                             fontSize: 17,
//                           ),
//                         ),
//                       ),
//                       const SizedBox(height: 3),
//                       Text(
//                         "Stay online to receive more requests",
//                         style: theme.textTheme.bodySmall?.copyWith(
//                           color: Colors.grey.shade500,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 if (rides.isNotEmpty)
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 12,
//                       vertical: 6,
//                     ),
//                     decoration: BoxDecoration(
//                       color: kPrimaryColor.withOpacity(0.12),
//                       borderRadius: BorderRadius.circular(20),
//                       border: Border.all(color: kPrimaryColor.withOpacity(0.3)),
//                     ),
//                     child: Text(
//                       "${rides.length} active",
//                       style: TextStyle(
//                         color: kPrimaryColor,
//                         fontWeight: FontWeight.w700,
//                         fontSize: 12,
//                       ),
//                     ),
//                   ),
//               ],
//             ),
//           ),
//
//           // ── Horizontal ride cards ──────────────────────────────────
//           if (rides.isNotEmpty) ...[
//             const SizedBox(height: 6),
//             SizedBox(
//               height: 90,
//               child: ListView.separated(
//                 scrollDirection: Axis.horizontal,
//                 padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
//                 itemCount: rides.length,
//                 separatorBuilder: (_, __) => const SizedBox(width: 10),
//                 itemBuilder: (_, i) => _RideCard(
//                   ride: rides[i],
//                   theme: theme,
//                   onTap: () => onRideTap(rides[i]),
//                 ),
//               ),
//             ),
//           ],
//
//           // ── View All Button ────────────────────────────────────────
//           if (rides.isNotEmpty) ...[
//             const SizedBox(height: 10),
//             Padding(
//               padding: const EdgeInsets.symmetric(horizontal: 16),
//               child: GestureDetector(
//                 onTap: () => Get.to(
//                   () => AllRideRequestsScreen(rides: rides),
//                   transition: Transition.downToUp,
//                   duration: const Duration(milliseconds: 300),
//                 ),
//                 child: Container(
//                   width: double.infinity,
//                   padding: const EdgeInsets.symmetric(vertical: 12),
//                   decoration: BoxDecoration(
//                     color: kPrimaryColor.withOpacity(0.08),
//                     borderRadius: BorderRadius.circular(14),
//                     border: Border.all(
//                       color: kPrimaryColor.withOpacity(0.35),
//                       width: 1.5,
//                     ),
//                   ),
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Icon(Icons.list_rounded, color: kPrimaryColor, size: 18),
//                       const SizedBox(width: 8),
//                       Text(
//                         "View all ${rides.length} requests",
//                         style: TextStyle(
//                           color: kPrimaryColor,
//                           fontWeight: FontWeight.w700,
//                           fontSize: 14,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ),
//           ],
//
//           const SizedBox(height: 20),
//         ],
//       ),
//     );
//   }
// }
//
// // ── Ride Card (horizontal scroll) ─────────────────────────────────────────
// class _RideCard extends StatefulWidget {
//   final Map<String, dynamic> ride;
//   final ThemeData theme;
//   final VoidCallback onTap;
//   const _RideCard({
//     required this.ride,
//     required this.theme,
//     required this.onTap,
//   });
//
//   @override
//   State<_RideCard> createState() => _RideCardState();
// }
//
// class _RideCardState extends State<_RideCard>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 100),
//       lowerBound: 0.94,
//       upperBound: 1.0,
//     )..value = 1.0;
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
//     final ride = widget.ride;
//
//     // ── Fixed: correct fare key ──
//     final fare =
//         ride['customerOfferedFare']?.toString() ??
//         ride['offeredFare']?.toString() ??
//         '--';
//     final pickup = ride['pickup']?['address'] ?? 'Pickup';
//     final drop = ride['drop']?['address'] ?? 'Drop';
//
//     return GestureDetector(
//       onTapDown: (_) => _ctrl.reverse(),
//       onTapUp: (_) {
//         _ctrl.forward();
//         widget.onTap();
//       },
//       onTapCancel: () => _ctrl.forward(),
//       child: ScaleTransition(
//         scale: _ctrl,
//         child: Container(
//           width: 220,
//           padding: const EdgeInsets.all(12),
//           decoration: BoxDecoration(
//             color: widget.theme.scaffoldBackgroundColor,
//             borderRadius: BorderRadius.circular(16),
//             border: Border.all(
//               color: widget.theme.dividerColor.withOpacity(0.6),
//             ),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.06),
//                 blurRadius: 10,
//                 offset: const Offset(0, 4),
//               ),
//             ],
//           ),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: [
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Text(
//                     "\$$fare",
//                     style: TextStyle(
//                       color: kPrimaryColor,
//                       fontWeight: FontWeight.w900,
//                       fontSize: 15,
//                     ),
//                   ),
//                   Container(
//                     padding: const EdgeInsets.all(4),
//                     decoration: BoxDecoration(
//                       color: kPrimaryColor.withOpacity(0.12),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Icon(
//                       Icons.arrow_forward_rounded,
//                       size: 14,
//                       color: kPrimaryColor,
//                     ),
//                   ),
//                 ],
//               ),
//               Row(
//                 children: [
//                   Column(
//                     children: [
//                       Container(
//                         width: 6,
//                         height: 6,
//                         decoration: const BoxDecoration(
//                           color: Colors.green,
//                           shape: BoxShape.circle,
//                         ),
//                       ),
//                       Container(
//                         width: 1,
//                         height: 14,
//                         color: Colors.grey.shade400,
//                       ),
//                       Container(
//                         width: 6,
//                         height: 6,
//                         decoration: const BoxDecoration(
//                           color: Colors.red,
//                           shape: BoxShape.circle,
//                         ),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(width: 8),
//                   Expanded(
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text(
//                           pickup,
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                           style: widget.theme.textTheme.bodySmall?.copyWith(
//                             fontWeight: FontWeight.w600,
//                             fontSize: 10,
//                           ),
//                         ),
//                         const SizedBox(height: 6),
//                         Text(
//                           drop,
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                           style: widget.theme.textTheme.bodySmall?.copyWith(
//                             fontSize: 10,
//                             color: Colors.grey.shade500,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// // ── Data class ─────────────────────────────────────────────────────────────
// class RadarBlip {
//   final String id;
//   final double angle;
//   final double distance;
//   final Map<String, dynamic> ride;
//
//   RadarBlip({
//     required this.id,
//     required this.angle,
//     required this.distance,
//     required this.ride,
//   });
// }
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/controller/ride/driver_rideQeue_controller.dart';
import 'package:onpick/driver/view/Ride/IncomingRequestScreen.dart';
import 'package:onpick/driver/view/Ride/all_ride_request.dart';

class IncomingRideList extends StatefulWidget {
  const IncomingRideList({super.key});

  @override
  State<IncomingRideList> createState() => _IncomingRideListState();
}

class _IncomingRideListState extends State<IncomingRideList>
    with TickerProviderStateMixin {
  final DriverRideQueueController controller = Get.put(
    DriverRideQueueController(),
  );

  late AnimationController _radarController;
  late AnimationController _waveController;
  late AnimationController _entryController;
  late AnimationController _centerPulseController;
  late AnimationController _scanLineController;

  late Animation<double> _entryFade;
  late Animation<Offset> _entrySlide;
  late Animation<double> _centerPulse;

  final Map<String, RadarBlip> _cachedBlips = {};
  final Set<String> _knownIds = {};

  @override
  void initState() {
    super.initState();

    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _entryFade = CurvedAnimation(parent: _entryController, curve: Curves.easeOut);
    _entrySlide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic));
    _entryController.forward();

    _centerPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _centerPulse = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _centerPulseController, curve: Curves.easeInOut),
    );

    _scanLineController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _radarController.dispose();
    _waveController.dispose();
    _entryController.dispose();
    _centerPulseController.dispose();
    _scanLineController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(theme),
      body: FadeTransition(
        opacity: _entryFade,
        child: SlideTransition(
          position: _entrySlide,
          child: Obx(() {
            final rides = controller.rideQueue;
            return _buildBody(context, rides, theme);
          }),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(ThemeData theme) {
    return AppBar(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PulsingDot(color: kPrimaryColor),
          const SizedBox(width: 8),
          const Text(
            'Live Radar',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
        ],
      ),
      centerTitle: true,
      elevation: 0,
      backgroundColor: Colors.transparent,
      leading: GestureDetector(
        onTap: () => Get.back(),
        child: Container(
          margin: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.cardColor,
            shape: BoxShape.circle,
            border: Border.all(color: theme.dividerColor),
          ),
          child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
        ),
      ),
    );
  }

  Widget _buildBody(
      BuildContext context,
      List<Map<String, dynamic>> rides,
      ThemeData theme,
      ) {
    final size = MediaQuery.of(context).size;
    final radarSize = min(size.width, size.height * 0.72);
    final center = radarSize / 2;
    final blips = _generateBlips(rides, size);

    for (final b in blips) {
      _knownIds.add(b.id);
    }

    return Column(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              _RadarBackground(theme: theme),
              _RadarGrid(radarSize: radarSize),
              SizedBox(
                width: radarSize,
                height: radarSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    _ConcentricRings(radarSize: radarSize, theme: theme),
                    _WaveRings(waveController: _waveController, radarSize: radarSize),
                    _RadarSweep(radarController: _radarController, radarSize: radarSize),
                    _ScanLine(scanController: _scanLineController, radarSize: radarSize),
                    ...blips.map((blip) {
                      final x = cos(blip.angle) * blip.distance;
                      final y = sin(blip.angle) * blip.distance;
                      return Positioned(
                        left: center + x - 30,
                        top: center + y - 30,
                        child: _BlipNode(
                          blip: blip,
                          waveController: _waveController,
                          onTap: () => _openRequest(blip.ride),
                        ),
                      );
                    }).toList(),
                    _CenterNode(pulseController: _centerPulse, radarSize: radarSize),
                  ],
                ),
              ),
            ],
          ),
        ),
        _BottomStatusPanel(rides: rides, theme: theme, onRideTap: _openRequest),
      ],
    );
  }

  void _openRequest(Map<String, dynamic> ride) {
    Get.to(
          () => IncomingRequestScreen(requestData: ride),
      transition: Transition.rightToLeft,
      duration: const Duration(milliseconds: 250),
    );
  }

  List<RadarBlip> _generateBlips(List<Map<String, dynamic>> rides, Size size) {
    final maxDistance = (size.width * 0.88) / 2 - 52;

    return rides.map((ride) {
      final id = ride['requestId']?.toString() ?? ride.hashCode.toString();
      if (_cachedBlips.containsKey(id)) {
        // Update ride data in case it changed (e.g., price negotiation)
        return RadarBlip(
          id: _cachedBlips[id]!.id,
          angle: _cachedBlips[id]!.angle,
          distance: _cachedBlips[id]!.distance,
          ride: ride,
        );
      }

      final random = Random(id.hashCode);
      final blip = RadarBlip(
        id: id,
        angle: random.nextDouble() * 2 * pi,
        distance: 90 + random.nextDouble() * (maxDistance - 90),
        ride: ride,
      );
      _cachedBlips[id] = blip;
      return blip;
    }).toList();
  }
}

// ── Radar Background ──────────────────────────────────────────────────────────
class _RadarBackground extends StatelessWidget {
  final ThemeData theme;
  const _RadarBackground({required this.theme});

  @override
  Widget build(BuildContext context) {
    final isDark = theme.brightness == Brightness.dark;
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            colors: isDark
                ? [const Color(0xFF0D1117), const Color(0xFF070A0E)]
                : [
              theme.scaffoldBackgroundColor,
              theme.scaffoldBackgroundColor.withOpacity(0.92),
            ],
            radius: 1.2,
          ),
        ),
      ),
    );
  }
}

// ── Radar Grid ────────────────────────────────────────────────────────────────
class _RadarGrid extends StatelessWidget {
  final double radarSize;
  const _RadarGrid({required this.radarSize});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(radarSize, radarSize),
      painter: _GridPainter(),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..strokeWidth = 1;
    for (int i = 0; i < 8; i++) {
      final y = size.height / 8 * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    for (int i = 0; i < 8; i++) {
      final x = size.width / 8 * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

// ── Concentric Rings ──────────────────────────────────────────────────────────
class _ConcentricRings extends StatelessWidget {
  final double radarSize;
  final ThemeData theme;
  const _ConcentricRings({required this.radarSize, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [1.0, 0.72, 0.44].map((factor) {
        return Container(
          width: radarSize * factor,
          height: radarSize * factor,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: kPrimaryColor.withOpacity(0.1), width: 1),
          ),
        );
      }).toList(),
    );
  }
}

// ── Wave Rings ────────────────────────────────────────────────────────────────
class _WaveRings extends StatelessWidget {
  final AnimationController waveController;
  final double radarSize;
  const _WaveRings({required this.waveController, required this.radarSize});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: waveController,
      builder: (_, __) => Stack(
        alignment: Alignment.center,
        children: List.generate(3, (i) {
          final progress = (waveController.value + i * 0.33) % 1.0;
          final size = radarSize * (0.22 + progress * 0.72);
          final opacity = (1 - progress).clamp(0.0, 0.5);
          return Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: kPrimaryColor.withOpacity(opacity * 0.5),
                width: 1.5,
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ── Radar Sweep ───────────────────────────────────────────────────────────────
class _RadarSweep extends StatelessWidget {
  final AnimationController radarController;
  final double radarSize;
  const _RadarSweep({required this.radarController, required this.radarSize});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: radarController,
      builder: (_, __) => Transform.rotate(
        angle: radarController.value * 2 * pi,
        child: Container(
          width: radarSize,
          height: radarSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(
              colors: [
                kPrimaryColor.withOpacity(0.0),
                kPrimaryColor.withOpacity(0.03),
                kPrimaryColor.withOpacity(0.12),
                kPrimaryColor.withOpacity(0.22),
              ],
              stops: const [0.0, 0.45, 0.78, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Scan Line ─────────────────────────────────────────────────────────────────
class _ScanLine extends StatelessWidget {
  final AnimationController scanController;
  final double radarSize;
  const _ScanLine({required this.scanController, required this.radarSize});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: scanController,
      builder: (_, __) {
        final t = scanController.value;
        final y = -radarSize / 2 + t * radarSize;
        return Positioned(
          top: radarSize / 2 + y,
          child: Opacity(
            opacity: (sin(t * pi)).clamp(0.0, 1.0) * 0.12,
            child: Container(width: radarSize, height: 1.5, color: kPrimaryColor),
          ),
        );
      },
    );
  }
}

// ── Center Node ───────────────────────────────────────────────────────────────
class _CenterNode extends StatelessWidget {
  final Animation<double> pulseController;
  final double radarSize;
  const _CenterNode({required this.pulseController, required this.radarSize});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: pulseController,
      builder: (_, child) => Transform.scale(scale: pulseController.value, child: child),
      child: Container(
        height: radarSize * 0.17,
        width: radarSize * 0.17,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.cardColor,
          border: Border.all(color: kPrimaryColor.withOpacity(0.5), width: 2),
          boxShadow: [
            BoxShadow(color: kPrimaryColor.withOpacity(0.3), blurRadius: 32, spreadRadius: 4),
            BoxShadow(color: kPrimaryColor.withOpacity(0.1), blurRadius: 60, spreadRadius: 10),
          ],
        ),
        child: Icon(Icons.local_taxi_rounded, color: kPrimaryColor, size: radarSize * 0.078),
      ),
    );
  }
}

// ── Blip Node  (ride=🚗 amber | parcel=📦 orange) ─────────────────────────────
class _BlipNode extends StatefulWidget {
  final RadarBlip blip;
  final AnimationController waveController;
  final VoidCallback onTap;
  const _BlipNode({required this.blip, required this.waveController, required this.onTap});

  @override
  State<_BlipNode> createState() => _BlipNodeState();
}

class _BlipNodeState extends State<_BlipNode> with SingleTickerProviderStateMixin {
  late AnimationController _entryCtrl;
  late Animation<double> _entryScale;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _entryScale = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.elasticOut));
    _entryCtrl.forward();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isParcel = widget.blip.ride['type'] == 'parcel';

    // Color: parcel = orange, ride = kPrimaryColor
    final blipColor = isParcel ? Colors.orange.shade600 : kPrimaryColor;

    final label = isParcel
        ? '₹${widget.blip.ride['basePrice'] ?? '--'}'
        : '₹${widget.blip.ride['customerOfferedFare'] ?? widget.blip.ride['offeredFare'] ?? '--'}';

    final icon = isParcel ? Icons.inventory_2_rounded : Icons.local_taxi_rounded;

    return ScaleTransition(
      scale: _entryScale,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.88 : 1.0,
          duration: const Duration(milliseconds: 80),
          child: SizedBox(
            width: 64,
            height: 64,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Wave ring
                AnimatedBuilder(
                  animation: widget.waveController,
                  builder: (_, __) {
                    final p = widget.waveController.value;
                    final scale = 0.7 + p * 1.5;
                    final opacity = (1 - p).clamp(0.0, 1.0) * 0.35;
                    return Transform.scale(
                      scale: scale,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: blipColor.withOpacity(opacity),
                        ),
                      ),
                    );
                  },
                ),
                // Price badge
                Positioned(
                  top: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: blipColor,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [BoxShadow(color: blipColor.withOpacity(0.5), blurRadius: 8)],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, color: Colors.white, size: 8),
                        const SizedBox(width: 3),
                        Text(
                          label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Center dot
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: blipColor,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: blipColor.withOpacity(0.5), blurRadius: 10)],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Pulsing Dot ───────────────────────────────────────────────────────────────
class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.4, end: 1.0).animate(_ctrl),
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color,
          boxShadow: [BoxShadow(color: widget.color.withOpacity(0.6), blurRadius: 8)],
        ),
      ),
    );
  }
}

// ── Bottom Status Panel ───────────────────────────────────────────────────────
class _BottomStatusPanel extends StatelessWidget {
  final List<Map<String, dynamic>> rides;
  final ThemeData theme;
  final Function(Map<String, dynamic>) onRideTap;

  const _BottomStatusPanel({
    required this.rides,
    required this.theme,
    required this.onRideTap,
  });

  @override
  Widget build(BuildContext context) {
    final rideCount = rides.where((r) => r['type'] != 'parcel').length;
    final parcelCount = rides.where((r) => r['type'] == 'parcel').length;

    String statusText;
    if (rides.isEmpty) {
      statusText = 'Searching for requests…';
    } else if (parcelCount > 0 && rideCount > 0) {
      statusText = '$rideCount ride${rideCount > 1 ? 's' : ''} · $parcelCount parcel${parcelCount > 1 ? 's' : ''} nearby';
    } else if (parcelCount > 0) {
      statusText = '$parcelCount parcel request${parcelCount > 1 ? 's' : ''} nearby';
    } else {
      statusText = '$rideCount ride${rideCount > 1 ? 's' : ''} nearby';
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: theme.dividerColor.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 24, offset: const Offset(0, -6)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: theme.dividerColor, borderRadius: BorderRadius.circular(10)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        child: Text(
                          statusText,
                          key: ValueKey(statusText),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Stay online to receive more requests',
                        style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                ),
                // Legend badges
                if (rides.isNotEmpty)
                  Row(
                    children: [
                      if (rideCount > 0)
                        _LegendBadge(
                          icon: Icons.local_taxi_rounded,
                          label: '$rideCount',
                          color: kPrimaryColor,
                        ),
                      if (rideCount > 0 && parcelCount > 0) const SizedBox(width: 6),
                      if (parcelCount > 0)
                        _LegendBadge(
                          icon: Icons.inventory_2_rounded,
                          label: '$parcelCount',
                          color: Colors.orange.shade600,
                        ),
                    ],
                  ),
              ],
            ),
          ),

          // Horizontal cards
          if (rides.isNotEmpty) ...[
            const SizedBox(height: 6),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                itemCount: rides.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, i) => _RequestCard(
                  ride: rides[i],
                  theme: theme,
                  onTap: () => onRideTap(rides[i]),
                ),
              ),
            ),
          ],

          // View All button
          if (rides.isNotEmpty) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: () => Get.to(
                      () => AllRideRequestsScreen(rides: rides),
                  transition: Transition.downToUp,
                  duration: const Duration(milliseconds: 300),
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: kPrimaryColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kPrimaryColor.withOpacity(0.35), width: 1.5),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.list_rounded, color: kPrimaryColor, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'View all ${rides.length} requests',
                        style: TextStyle(color: kPrimaryColor, fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _LegendBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _LegendBadge({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
        ],
      ),
    );
  }
}

// ── Request Card (ride or parcel) ─────────────────────────────────────────────
class _RequestCard extends StatefulWidget {
  final Map<String, dynamic> ride;
  final ThemeData theme;
  final VoidCallback onTap;
  const _RequestCard({required this.ride, required this.theme, required this.onTap});

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.94,
      upperBound: 1.0,
    )..value = 1.0;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ride = widget.ride;
    final isParcel = ride['type'] == 'parcel';
    final accentColor = isParcel ? Colors.orange.shade600 : kPrimaryColor;

    final fare = isParcel
        ? '₹${ride['basePrice'] ?? '--'}'
        : '₹${ride['customerOfferedFare'] ?? ride['offeredFare'] ?? '--'}';

    final pickup = ride['pickup']?['address'] ?? (isParcel ? 'Pickup' : 'Pickup');
    final drop = ride['drop']?['address'] ?? (isParcel ? 'Delivery' : 'Drop');

    return GestureDetector(
      onTapDown: (_) => _ctrl.reverse(),
      onTapUp: (_) {
        _ctrl.forward();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.forward(),
      child: ScaleTransition(
        scale: _ctrl,
        child: Container(
          width: 220,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: widget.theme.scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isParcel
                  ? Colors.orange.shade200.withOpacity(0.6)
                  : widget.theme.dividerColor.withOpacity(0.6),
              width: isParcel ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        isParcel ? Icons.inventory_2_rounded : Icons.local_taxi_rounded,
                        size: 13,
                        color: accentColor,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        fare,
                        style: TextStyle(color: accentColor, fontWeight: FontWeight.w900, fontSize: 15),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isParcel ? 'Parcel' : 'Ride',
                      style: TextStyle(color: accentColor, fontSize: 9, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Column(
                    children: [
                      Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)),
                      Container(width: 1, height: 14, color: Colors.grey.shade400),
                      Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pickup,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: widget.theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600, fontSize: 10),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          drop,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: widget.theme.textTheme.bodySmall?.copyWith(fontSize: 10, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Data class ────────────────────────────────────────────────────────────────
class RadarBlip {
  final String id;
  final double angle;
  final double distance;
  final Map<String, dynamic> ride;

  RadarBlip({required this.id, required this.angle, required this.distance, required this.ride});
}
