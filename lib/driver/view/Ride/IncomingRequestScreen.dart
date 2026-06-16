// import 'dart:async';
// import 'dart:math' as math;
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:get/get.dart';
// import 'package:google_maps_flutter/google_maps_flutter.dart';
// import 'package:flutter_polyline_points/flutter_polyline_points.dart';
// import 'package:onpick/const/colors.dart';
// import 'package:onpick/driver/controller/ride/driver_rideQeue_controller.dart';
// import 'package:onpick/shared/sockets/driver_sockets.dart';

// class IncomingRequestScreen extends StatefulWidget {
//   final Map requestData;
//   const IncomingRequestScreen({super.key, required this.requestData});

//   @override
//   State<IncomingRequestScreen> createState() => _IncomingRequestScreenState();
// }

// class _IncomingRequestScreenState extends State<IncomingRequestScreen>
//     with TickerProviderStateMixin {
//   // ── Business logic (unchanged) ────────────────────────────────────────────
//   late LatLng pickupLatLng;
//   late LatLng dropLatLng;
//   late int selectedFare;
//   late int secondsLeft;
//   late TextEditingController fareController;

//   Timer? timer;
//   GoogleMapController? mapController;
//   final driverSocket = DriverSocketService();
//   List<Polyline> polylines = [];

//   // ── Animation controllers ─────────────────────────────────────────────────
//   late AnimationController _entryController;
//   late AnimationController _timerPulseController;
//   late AnimationController _fareChangeController;
//   late AnimationController _acceptButtonController;
//   late AnimationController _urgencyController;

//   late Animation<Offset> _sheetSlide;
//   late Animation<double> _sheetFade;
//   late Animation<double> _timerPulse;
//   late Animation<double> _fareScale;
//   late Animation<double> _acceptScale;
//   late Animation<Color?> _urgencyColor;

//   // ── State ─────────────────────────────────────────────────────────────────
//   bool _isAccepting = false;
//   bool _isCounterOffer = false;

//   @override
//   void initState() {
//     super.initState();

//     final pickupCoords =
//         widget.requestData["pickup"]["location"]["coordinates"];
//     final dropCoords = widget.requestData["drop"]["location"]["coordinates"];

//     pickupLatLng = LatLng(pickupCoords[1], pickupCoords[0]);
//     dropLatLng = LatLng(dropCoords[1], dropCoords[0]);

//     selectedFare = widget.requestData["offeredFare"];
//     secondsLeft = widget.requestData["expiresIn"];
//     fareController = TextEditingController(text: selectedFare.toString());

//     _initAnimations();
//     startTimer();
//     drawRoute();
//   }

//   void _initAnimations() {
//     // Bottom sheet entry
//     _entryController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 600),
//     );
//     _sheetSlide = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
//         .animate(
//           CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic),
//         );
//     _sheetFade = CurvedAnimation(
//       parent: _entryController,
//       curve: Curves.easeIn,
//     );
//     _entryController.forward();

//     // Timer bar pulse (speeds up when urgent)
//     _timerPulseController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 500),
//     )..repeat(reverse: true);
//     _timerPulse = Tween<double>(begin: 0.95, end: 1.05).animate(
//       CurvedAnimation(parent: _timerPulseController, curve: Curves.easeInOut),
//     );

//     // Fare number scale pop on change
//     _fareChangeController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 350),
//     );
//     _fareScale = Tween<double>(begin: 1.0, end: 1.18).animate(
//       CurvedAnimation(parent: _fareChangeController, curve: Curves.elasticOut),
//     );

//     // Accept button press scale
//     _acceptButtonController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 120),
//       lowerBound: 0.95,
//       upperBound: 1.0,
//     )..value = 1.0;
//     _acceptScale = _acceptButtonController;

//     // Urgency color shift (green → orange → red as time runs out)
//     _urgencyController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 300),
//     );
//     _urgencyColor = ColorTween(
//       begin: kPrimaryColor,
//       end: Colors.redAccent,
//     ).animate(_urgencyController);
//   }

//   // ── Business Logic (unchanged) ────────────────────────────────────────────

//   Future<void> drawRoute() async {
//     PolylinePoints polylinePoints = PolylinePoints(
//       apiKey: 'AIzaSyAn0GbfMmMXqXPPFIg97qdmBzgAvjB1vGo',
//     );
//     PolylineResult result = await polylinePoints.getRouteBetweenCoordinates(
//       request: PolylineRequest(
//         origin: PointLatLng(pickupLatLng.latitude, pickupLatLng.longitude),
//         destination: PointLatLng(dropLatLng.latitude, dropLatLng.longitude),
//         mode: TravelMode.driving,
//       ),
//     );
//     if (result.points.isNotEmpty) {
//       final route = result.points
//           .map((p) => LatLng(p.latitude, p.longitude))
//           .toList();
//       setState(() {
//         polylines = [
//           Polyline(
//             polylineId: const PolylineId("route"),
//             points: route,
//             width: 6,
//             color: kPrimaryColor,
//             jointType: JointType.round,
//             startCap: Cap.roundCap,
//             endCap: Cap.roundCap,
//           ),
//         ];
//       });
//       fitMap();
//     }
//   }

//   void fitMap() {
//     final bounds = LatLngBounds(
//       southwest: LatLng(
//         math.min(pickupLatLng.latitude, dropLatLng.latitude),
//         math.min(pickupLatLng.longitude, dropLatLng.longitude),
//       ),
//       northeast: LatLng(
//         math.max(pickupLatLng.latitude, dropLatLng.latitude),
//         math.max(pickupLatLng.longitude, dropLatLng.longitude),
//       ),
//     );
//     mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 80));
//   }

//   void startTimer() {
//     timer = Timer.periodic(const Duration(seconds: 1), (t) {
//       if (secondsLeft == 0) {
//         t.cancel();
//         if (mounted) Navigator.pop(context);
//       } else {
//         setState(() => secondsLeft--);

//         // Drive urgency animation in final 10 seconds
//         final total = widget.requestData["expiresIn"] as int;
//         final ratio = secondsLeft / total;
//         _urgencyController.value = (1 - ratio).clamp(0.0, 1.0);

//         // Haptic pulse every 3 sec in last 10 sec
//         if (secondsLeft <= 10 && secondsLeft % 3 == 0) {
//           HapticFeedback.lightImpact();
//         }
//       }
//     });
//   }

//   Set<Marker> _markers() => {
//     Marker(
//       markerId: const MarkerId("pickup"),
//       position: pickupLatLng,
//       icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
//     ),
//     Marker(
//       markerId: const MarkerId("drop"),
//       position: dropLatLng,
//       icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
//     ),
//   };

//   void _onFareChanged(int fare) {
//     setState(() {
//       selectedFare = fare;
//       fareController.text = fare.toString();
//       _isCounterOffer = fare != widget.requestData["offeredFare"];
//     });
//     _fareChangeController.forward(from: 0);
//   }

//   // void _handleAccept() async {
//   //   if (_isAccepting) return;
//   //   setState(() => _isAccepting = true);
//   //   HapticFeedback.mediumImpact();

//   //   final requestId = widget.requestData["requestId"];
//   //   final baseFare = widget.requestData["offeredFare"];

//   //   if (selectedFare == baseFare) {
//   //     driverSocket.socket!.emit("ride:offer:accept", {"requestId": requestId});
//   //   } else {
//   //     driverSocket.socket!.emit("ride:offer:counter", {
//   //       "requestId": requestId,
//   //       "price": selectedFare,
//   //     });
//   //   }

//   //   setState(() => _isAccepting = false);
//   // }
//   void _handleAccept() async {
//     if (_isAccepting) return;

//     setState(() => _isAccepting = true);
//     HapticFeedback.mediumImpact();

//     final requestId = widget.requestData["requestId"];
//     final baseFare = widget.requestData["offeredFare"];

//     final queueController = Get.find<DriverRideQueueController>();

//     try {
//       if (selectedFare == baseFare) {
//         driverSocket.socket!.emitWithAck(
//           "ride:offer:accept",
//           {"requestId": requestId},
//           ack: (data) {
//             print("✅ Offer accepted: $data");

//             /// 🔥 remove ride from UI queue
//             queueController.removeRide(requestId);

//             setState(() => _isAccepting = false);
//           },
//         );
//       } else {
//         driverSocket.socket!.emitWithAck(
//           "ride:offer:counter",
//           {"requestId": requestId, "price": selectedFare},
//           ack: (data) {
//             print("💰 Counter offer sent: $data");

//             /// optional: remove if backend accepts counter
//             queueController.removeRide(requestId);

//             setState(() => _isAccepting = false);
//           },
//         );
//       }
//     } catch (e) {
//       print("❌ Accept error: $e");

//       /// remove ride if backend already completed it
//       queueController.removeRide(requestId);

//       setState(() => _isAccepting = false);
//     }
//   }

//   void _handleReject() {
//     driverSocket.socket?.emit("ride:request:reject", {
//       "requestId": widget.requestData["requestId"],
//     });
//     Navigator.pop(context);
//   }

//   @override
//   void dispose() {
//     timer?.cancel();
//     fareController.dispose();
//     _entryController.dispose();
//     _timerPulseController.dispose();
//     _fareChangeController.dispose();
//     _acceptButtonController.dispose();
//     _urgencyController.dispose();
//     super.dispose();
//   }

//   // ── BUILD ─────────────────────────────────────────────────────────────────

//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final baseFare = widget.requestData["offeredFare"] as int;
//     final total = widget.requestData["expiresIn"] as int;
//     final progress = secondsLeft / total;
//     final isUrgent = secondsLeft <= 10;

//     return Scaffold(
//       body: Stack(
//         children: [
//           // ── MAP ────────────────────────────────────────────────────────
//           GoogleMap(
//             initialCameraPosition: CameraPosition(
//               target: pickupLatLng,
//               zoom: 14,
//             ),
//             onMapCreated: (ctrl) {
//               mapController = ctrl;
//               fitMap();
//             },
//             markers: _markers(),
//             polylines: Set<Polyline>.from(polylines),
//             myLocationEnabled: true,
//             zoomControlsEnabled: false,
//             compassEnabled: false,
//           ),

//           // ── GRADIENT OVERLAY ───────────────────────────────────────────
//           Positioned.fill(
//             child: IgnorePointer(
//               child: Container(
//                 decoration: BoxDecoration(
//                   gradient: LinearGradient(
//                     begin: Alignment.topCenter,
//                     end: Alignment.bottomCenter,
//                     stops: const [0.0, 0.45, 1.0],
//                     colors: [
//                       Colors.transparent,
//                       Colors.transparent,
//                       theme.scaffoldBackgroundColor.withOpacity(0.92),
//                     ],
//                   ),
//                 ),
//               ),
//             ),
//           ),

//           // ── BOTTOM SHEET ───────────────────────────────────────────────
//           Align(
//             alignment: Alignment.bottomCenter,
//             child: SlideTransition(
//               position: _sheetSlide,
//               child: FadeTransition(
//                 opacity: _sheetFade,
//                 child: _buildBottomSheet(
//                   theme,
//                   baseFare,
//                   progress,
//                   isUrgent,
//                   total,
//                 ),
//               ),
//             ),
//           ),

//           // ── TOP BACK BUTTON ────────────────────────────────────────────
//           SafeArea(
//             child: Padding(
//               padding: const EdgeInsets.all(14),
//               child: _CircleIconButton(
//                 icon: Icons.close_rounded,
//                 onTap: _handleReject,
//                 theme: theme,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildBottomSheet(
//     ThemeData theme,
//     int baseFare,
//     double progress,
//     bool isUrgent,
//     int total,
//   ) {
//     return Container(
//       padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
//       decoration: BoxDecoration(
//         color: theme.cardColor,
//         borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
//         border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.22),
//             blurRadius: 32,
//             offset: const Offset(0, -8),
//           ),
//         ],
//       ),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           // ── Drag handle ────────────────────────────────────────────────
//           Padding(
//             padding: const EdgeInsets.symmetric(vertical: 10),
//             child: Container(
//               width: 40,
//               height: 4,
//               decoration: BoxDecoration(
//                 color: theme.dividerColor,
//                 borderRadius: BorderRadius.circular(10),
//               ),
//             ),
//           ),

//           // ── Timer row ──────────────────────────────────────────────────
//           _TimerRow(
//             secondsLeft: secondsLeft,
//             progress: progress,
//             isUrgent: isUrgent,
//             urgencyColor: _urgencyColor,
//             pulseAnimation: _timerPulse,
//             theme: theme,
//           ),

//           const SizedBox(height: 14),

//           // ── Fare display ───────────────────────────────────────────────
//           _FareDisplay(
//             selectedFare: selectedFare,
//             isCounterOffer: _isCounterOffer,
//             baseFare: baseFare,
//             scaleAnimation: _fareScale,
//             theme: theme,
//           ),

//           const SizedBox(height: 14),

//           // ── Route card ─────────────────────────────────────────────────
//           _RouteCard(
//             pickup: widget.requestData["pickup"]["address"],
//             drop: widget.requestData["drop"]["address"],
//             distance: widget.requestData["distance"],
//             duration: widget.requestData["duration"],
//             theme: theme,
//           ),

//           const SizedBox(height: 14),

//           // ── Fare editor ────────────────────────────────────────────────
//           _FareEditor(
//             fareController: fareController,
//             theme: theme,
//             onChanged: (val) {
//               final parsed = int.tryParse(val);
//               if (parsed != null) _onFareChanged(parsed);
//             },
//           ),

//           const SizedBox(height: 12),

//           // ── Quick fare chips ───────────────────────────────────────────
//           _QuickFareRow(
//             baseFare: baseFare,
//             selectedFare: selectedFare,
//             onSelect: _onFareChanged,
//             theme: theme,
//           ),

//           const SizedBox(height: 18),

//           // ── Action buttons ─────────────────────────────────────────────
//           _ActionButtons(
//             selectedFare: selectedFare,
//             baseFare: baseFare,
//             isAccepting: _isAccepting,
//             acceptScale: _acceptScale,
//             acceptController: _acceptButtonController,
//             onAccept: _handleAccept,
//             onReject: _handleReject,
//             theme: theme,
//           ),
//         ],
//       ),
//     );
//   }
// }

// // ─────────────────────────────────────────────────────────────────────────────
// // Sub-widgets
// // ─────────────────────────────────────────────────────────────────────────────

// // ── Circle Icon Button ────────────────────────────────────────────────────
// class _CircleIconButton extends StatelessWidget {
//   final IconData icon;
//   final VoidCallback onTap;
//   final ThemeData theme;
//   const _CircleIconButton({
//     required this.icon,
//     required this.onTap,
//     required this.theme,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         width: 42,
//         height: 42,
//         decoration: BoxDecoration(
//           color: theme.cardColor.withOpacity(0.9),
//           shape: BoxShape.circle,
//           border: Border.all(color: theme.dividerColor),
//           boxShadow: [
//             BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 10),
//           ],
//         ),
//         child: Icon(icon, size: 18, color: theme.iconTheme.color),
//       ),
//     );
//   }
// }

// // ── Timer Row ─────────────────────────────────────────────────────────────
// class _TimerRow extends StatelessWidget {
//   final int secondsLeft;
//   final double progress;
//   final bool isUrgent;
//   final Animation<Color?> urgencyColor;
//   final Animation<double> pulseAnimation;
//   final ThemeData theme;

//   const _TimerRow({
//     required this.secondsLeft,
//     required this.progress,
//     required this.isUrgent,
//     required this.urgencyColor,
//     required this.pulseAnimation,
//     required this.theme,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: urgencyColor,
//       builder: (_, __) {
//         final color = urgencyColor.value ?? kPrimaryColor;
//         return Column(
//           children: [
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Row(
//                   children: [
//                     Icon(Icons.timer_rounded, size: 16, color: color),
//                     const SizedBox(width: 6),
//                     Text(
//                       isUrgent ? "Expiring soon!" : "Time to respond",
//                       style: theme.textTheme.bodySmall?.copyWith(
//                         color: color,
//                         fontWeight: isUrgent
//                             ? FontWeight.w700
//                             : FontWeight.w500,
//                       ),
//                     ),
//                   ],
//                 ),
//                 // Countdown badge
//                 AnimatedBuilder(
//                   animation: pulseAnimation,
//                   builder: (_, child) => Transform.scale(
//                     scale: isUrgent ? pulseAnimation.value : 1.0,
//                     child: child,
//                   ),
//                   child: Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 10,
//                       vertical: 4,
//                     ),
//                     decoration: BoxDecoration(
//                       color: color.withOpacity(0.12),
//                       borderRadius: BorderRadius.circular(20),
//                       border: Border.all(color: color.withOpacity(0.4)),
//                     ),
//                     child: Text(
//                       "${secondsLeft}s",
//                       style: TextStyle(
//                         color: color,
//                         fontWeight: FontWeight.w800,
//                         fontSize: 13,
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 8),
//             // Animated progress bar
//             ClipRRect(
//               borderRadius: BorderRadius.circular(8),
//               child: TweenAnimationBuilder<double>(
//                 tween: Tween(begin: 1.0, end: progress),
//                 duration: const Duration(milliseconds: 600),
//                 builder: (_, val, __) => LinearProgressIndicator(
//                   value: val,
//                   minHeight: 7,
//                   backgroundColor: theme.dividerColor.withOpacity(0.25),
//                   valueColor: AlwaysStoppedAnimation<Color>(color),
//                 ),
//               ),
//             ),
//           ],
//         );
//       },
//     );
//   }
// }

// // ── Fare Display ──────────────────────────────────────────────────────────
// class _FareDisplay extends StatelessWidget {
//   final int selectedFare;
//   final bool isCounterOffer;
//   final int baseFare;
//   final Animation<double> scaleAnimation;
//   final ThemeData theme;

//   const _FareDisplay({
//     required this.selectedFare,
//     required this.isCounterOffer,
//     required this.baseFare,
//     required this.scaleAnimation,
//     required this.theme,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.center,
//       crossAxisAlignment: CrossAxisAlignment.end,
//       children: [
//         Column(
//           children: [
//             ScaleTransition(
//               scale: scaleAnimation,
//               child: AnimatedSwitcher(
//                 duration: const Duration(milliseconds: 300),
//                 transitionBuilder: (child, anim) => SlideTransition(
//                   position:
//                       Tween<Offset>(
//                         begin: const Offset(0, 0.4),
//                         end: Offset.zero,
//                       ).animate(
//                         CurvedAnimation(parent: anim, curve: Curves.easeOut),
//                       ),
//                   child: FadeTransition(opacity: anim, child: child),
//                 ),
//                 child: Text(
//                   "\$$selectedFare",
//                   key: ValueKey(selectedFare),
//                   style: theme.textTheme.titleLarge?.copyWith(
//                     fontSize: 38,
//                     fontWeight: FontWeight.w900,
//                     letterSpacing: -1,
//                   ),
//                 ),
//               ),
//             ),
//             if (isCounterOffer)
//               AnimatedOpacity(
//                 opacity: isCounterOffer ? 1.0 : 0.0,
//                 duration: const Duration(milliseconds: 250),
//                 child: Row(
//                   children: [
//                     const Icon(
//                       Icons.reply_rounded,
//                       size: 12,
//                       color: Colors.orange,
//                     ),
//                     const SizedBox(width: 4),
//                     Text(
//                       "Counter offer (base \$$baseFare)",
//                       style: theme.textTheme.bodySmall?.copyWith(
//                         color: Colors.orange,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//           ],
//         ),
//       ],
//     );
//   }
// }

// // ── Route Card ────────────────────────────────────────────────────────────
// class _RouteCard extends StatelessWidget {
//   final String pickup;
//   final String drop;
//   final dynamic distance;
//   final dynamic duration;
//   final ThemeData theme;

//   const _RouteCard({
//     required this.pickup,
//     required this.drop,
//     required this.distance,
//     required this.duration,
//     required this.theme,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: theme.scaffoldBackgroundColor,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: theme.dividerColor.withOpacity(0.6)),
//       ),
//       child: Column(
//         children: [
//           // Pickup row
//           Row(
//             children: [
//               Container(
//                 width: 10,
//                 height: 10,
//                 decoration: BoxDecoration(
//                   color: Colors.green,
//                   shape: BoxShape.circle,
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.green.withOpacity(0.5),
//                       blurRadius: 6,
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Text(
//                   pickup,
//                   maxLines: 1,
//                   overflow: TextOverflow.ellipsis,
//                   style: theme.textTheme.bodyMedium?.copyWith(
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ),
//             ],
//           ),

//           // Connector line + meta
//           Padding(
//             padding: const EdgeInsets.only(left: 4),
//             child: Row(
//               children: [
//                 Column(
//                   children: [
//                     Container(width: 2, height: 8, color: Colors.grey.shade400),
//                     const SizedBox(height: 2),
//                     Container(width: 2, height: 8, color: Colors.grey.shade400),
//                   ],
//                 ),
//                 const SizedBox(width: 16),
//                 if (distance != null || duration != null)
//                   Row(
//                     children: [
//                       if (distance != null) ...[
//                         Icon(
//                           Icons.straighten_rounded,
//                           size: 12,
//                           color: Colors.grey.shade500,
//                         ),
//                         const SizedBox(width: 3),
//                         Text(
//                           "${distance} km",
//                           style: theme.textTheme.bodySmall?.copyWith(
//                             color: Colors.grey.shade500,
//                           ),
//                         ),
//                         const SizedBox(width: 10),
//                       ],
//                       if (duration != null) ...[
//                         Icon(
//                           Icons.access_time_rounded,
//                           size: 12,
//                           color: Colors.grey.shade500,
//                         ),
//                         const SizedBox(width: 3),
//                         Text(
//                           "${duration} min",
//                           style: theme.textTheme.bodySmall?.copyWith(
//                             color: Colors.grey.shade500,
//                           ),
//                         ),
//                       ],
//                     ],
//                   ),
//               ],
//             ),
//           ),

//           // Drop row
//           Row(
//             children: [
//               Container(
//                 width: 10,
//                 height: 10,
//                 decoration: BoxDecoration(
//                   color: Colors.red,
//                   shape: BoxShape.circle,
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.red.withOpacity(0.5),
//                       blurRadius: 6,
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Text(
//                   drop,
//                   maxLines: 1,
//                   overflow: TextOverflow.ellipsis,
//                   style: theme.textTheme.bodyMedium?.copyWith(
//                     color: Colors.grey.shade500,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }

// // ── Fare Editor ───────────────────────────────────────────────────────────
// class _FareEditor extends StatelessWidget {
//   final TextEditingController fareController;
//   final ThemeData theme;
//   final ValueChanged<String> onChanged;

//   const _FareEditor({
//     required this.fareController,
//     required this.theme,
//     required this.onChanged,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       decoration: BoxDecoration(
//         color: theme.scaffoldBackgroundColor,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: kPrimaryColor.withOpacity(0.35), width: 1.5),
//         boxShadow: [
//           BoxShadow(color: kPrimaryColor.withOpacity(0.06), blurRadius: 12),
//         ],
//       ),
//       child: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
//             decoration: BoxDecoration(
//               color: kPrimaryColor.withOpacity(0.1),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(14),
//                 bottomLeft: Radius.circular(14),
//               ),
//             ),
//             child: Text(
//               "\$",
//               style: TextStyle(
//                 color: kPrimaryColor,
//                 fontWeight: FontWeight.w800,
//                 fontSize: 20,
//               ),
//             ),
//           ),
//           Expanded(
//             child: TextField(
//               controller: fareController,
//               keyboardType: TextInputType.number,
//               style: theme.textTheme.titleLarge?.copyWith(
//                 fontSize: 22,
//                 fontWeight: FontWeight.bold,
//               ),
//               decoration: InputDecoration(
//                 border: InputBorder.none,
//                 hintText: "Enter your offer",
//                 hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 15),
//                 contentPadding: const EdgeInsets.symmetric(horizontal: 12),
//               ),
//               onChanged: onChanged,
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.only(right: 12),
//             child: Icon(
//               Icons.edit_rounded,
//               size: 16,
//               color: Colors.grey.shade500,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// // ── Quick Fare Row ─────────────────────────────────────────────────────────
// class _QuickFareRow extends StatelessWidget {
//   final int baseFare;
//   final int selectedFare;
//   final ValueChanged<int> onSelect;
//   final ThemeData theme;

//   const _QuickFareRow({
//     required this.baseFare,
//     required this.selectedFare,
//     required this.onSelect,
//     required this.theme,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final chips = [
//       (baseFare, "Base"),
//       (baseFare + 10, "+10"),
//       (baseFare + 20, "+20"),
//       (baseFare + 50, "+50"),
//       (baseFare + 100, "+100"),
//     ];

//     return SingleChildScrollView(
//       scrollDirection: Axis.horizontal,
//       child: Row(
//         children: chips
//             .map(
//               (c) => _QuickChip(
//                 price: c.$1,
//                 label: c.$2,
//                 isSelected: selectedFare == c.$1,
//                 onTap: () => onSelect(c.$1),
//                 theme: theme,
//               ),
//             )
//             .toList(),
//       ),
//     );
//   }
// }

// class _QuickChip extends StatefulWidget {
//   final int price;
//   final String label;
//   final bool isSelected;
//   final VoidCallback onTap;
//   final ThemeData theme;

//   const _QuickChip({
//     required this.price,
//     required this.label,
//     required this.isSelected,
//     required this.onTap,
//     required this.theme,
//   });

//   @override
//   State<_QuickChip> createState() => _QuickChipState();
// }

// class _QuickChipState extends State<_QuickChip>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;

//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 100),
//       lowerBound: 0.92,
//       upperBound: 1.0,
//     )..value = 1.0;
//   }

//   @override
//   void dispose() {
//     _ctrl.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTapDown: (_) => _ctrl.reverse(),
//       onTapUp: (_) {
//         _ctrl.forward();
//         widget.onTap();
//       },
//       onTapCancel: () => _ctrl.forward(),
//       child: ScaleTransition(
//         scale: _ctrl,
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 250),
//           margin: const EdgeInsets.only(right: 8),
//           padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//           decoration: BoxDecoration(
//             color: widget.isSelected
//                 ? kPrimaryColor
//                 : widget.theme.scaffoldBackgroundColor,
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(
//               color: widget.isSelected
//                   ? kPrimaryColor
//                   : widget.theme.dividerColor,
//             ),
//             boxShadow: widget.isSelected
//                 ? [
//                     BoxShadow(
//                       color: kPrimaryColor.withOpacity(0.35),
//                       blurRadius: 10,
//                       offset: const Offset(0, 4),
//                     ),
//                   ]
//                 : [],
//           ),
//           child: Column(
//             children: [
//               Text(
//                 "\$${widget.price}",
//                 style: TextStyle(
//                   fontWeight: FontWeight.w800,
//                   fontSize: 14,
//                   color: widget.isSelected
//                       ? Colors.white
//                       : widget.theme.textTheme.bodyMedium?.color,
//                 ),
//               ),
//               const SizedBox(height: 2),
//               Text(
//                 widget.label,
//                 style: TextStyle(
//                   fontSize: 9,
//                   color: widget.isSelected
//                       ? Colors.white70
//                       : Colors.grey.shade500,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// // ── Action Buttons ─────────────────────────────────────────────────────────
// class _ActionButtons extends StatelessWidget {
//   final int selectedFare;
//   final int baseFare;
//   final bool isAccepting;
//   final Animation<double> acceptScale;
//   final AnimationController acceptController;
//   final VoidCallback onAccept;
//   final VoidCallback onReject;
//   final ThemeData theme;

//   const _ActionButtons({
//     required this.selectedFare,
//     required this.baseFare,
//     required this.isAccepting,
//     required this.acceptScale,
//     required this.acceptController,
//     required this.onAccept,
//     required this.onReject,
//     required this.theme,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final isCounter = selectedFare != baseFare;

//     return Row(
//       children: [
//         // Reject
//         _RejectButton(onReject: onReject, theme: theme),
//         const SizedBox(width: 12),

//         // Accept / Counter
//         Expanded(
//           flex: 2,
//           child: GestureDetector(
//             onTapDown: isAccepting ? null : (_) => acceptController.reverse(),
//             onTapUp: isAccepting
//                 ? null
//                 : (_) {
//                     acceptController.forward();
//                     onAccept();
//                   },
//             onTapCancel: () => acceptController.forward(),
//             child: ScaleTransition(
//               scale: acceptScale,
//               child: AnimatedContainer(
//                 duration: const Duration(milliseconds: 300),
//                 height: 58,
//                 decoration: BoxDecoration(
//                   gradient: LinearGradient(
//                     colors: isCounter
//                         ? [Colors.orange.shade500, Colors.orange.shade700]
//                         : [kPrimaryColor, kPrimaryColor.withOpacity(0.8)],
//                     begin: Alignment.topLeft,
//                     end: Alignment.bottomRight,
//                   ),
//                   borderRadius: BorderRadius.circular(16),
//                   boxShadow: [
//                     BoxShadow(
//                       color: (isCounter ? Colors.orange : kPrimaryColor)
//                           .withOpacity(0.4),
//                       blurRadius: 16,
//                       offset: const Offset(0, 6),
//                     ),
//                   ],
//                 ),
//                 child: Center(
//                   child: isAccepting
//                       ? const SizedBox(
//                           width: 22,
//                           height: 22,
//                           child: CircularProgressIndicator(
//                             strokeWidth: 2.5,
//                             color: Colors.white,
//                           ),
//                         )
//                       : Row(
//                           mainAxisAlignment: MainAxisAlignment.center,
//                           children: [
//                             Icon(
//                               isCounter
//                                   ? Icons.send_rounded
//                                   : Icons.check_circle_outline_rounded,
//                               color: Colors.white,
//                               size: 20,
//                             ),
//                             const SizedBox(width: 8),
//                             AnimatedSwitcher(
//                               duration: const Duration(milliseconds: 250),
//                               child: Text(
//                                 isCounter
//                                     ? "Send \$$selectedFare"
//                                     : "Accept Ride",
//                                 key: ValueKey("$isCounter-$selectedFare"),
//                                 style: const TextStyle(
//                                   color: Colors.white,
//                                   fontSize: 16,
//                                   fontWeight: FontWeight.w700,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                 ),
//               ),
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }

// class _RejectButton extends StatefulWidget {
//   final VoidCallback onReject;
//   final ThemeData theme;
//   const _RejectButton({required this.onReject, required this.theme});

//   @override
//   State<_RejectButton> createState() => _RejectButtonState();
// }

// class _RejectButtonState extends State<_RejectButton>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;

//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 100),
//       lowerBound: 0.92,
//       upperBound: 1.0,
//     )..value = 1.0;
//   }

//   @override
//   void dispose() {
//     _ctrl.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTapDown: (_) => _ctrl.reverse(),
//       onTapUp: (_) {
//         _ctrl.forward();
//         widget.onReject();
//       },
//       onTapCancel: () => _ctrl.forward(),
//       child: ScaleTransition(
//         scale: _ctrl,
//         child: Container(
//           height: 58,
//           width: 58,
//           decoration: BoxDecoration(
//             color: Colors.red.withOpacity(0.1),
//             borderRadius: BorderRadius.circular(16),
//             border: Border.all(color: Colors.red.withOpacity(0.4)),
//           ),
//           child: const Icon(
//             Icons.close_rounded,
//             color: Colors.redAccent,
//             size: 24,
//           ),
//         ),
//       ),
//     );
//   }
// }


import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/controller/ride/driver_rideQeue_controller.dart';
import 'package:onpick/shared/sockets/driver_sockets.dart';
/// 06.05.2026
// ─────────────────────────────────────────────────────────────────────────────
// Snake Polyline Painter
// ─────────────────────────────────────────────────────────────────────────────

// class _SnakePainter extends CustomPainter {
//   final List<Offset> points;
//   final double progress; // 0.0 → 1.0
//   final Color color;
//   final double pixelRatio;
//
//   _SnakePainter({
//     required this.points,
//     required this.progress,
//     required this.color,
//     required this.pixelRatio,
//   });
//
//   @override
//   void paint(Canvas canvas, Size size) {
//     if (points.length < 2) return;
//
//     final int count = (points.length * progress).ceil().clamp(2, points.length);
//     final visible = points.sublist(0, count);
//
//     // Halo / glow pass
//     final haloPaint = Paint()
//       ..color = color.withOpacity(0.22)
//       ..strokeWidth = 14
//       ..strokeCap = StrokeCap.round
//       ..strokeJoin = StrokeJoin.round
//       ..style = PaintingStyle.stroke;
//
//     // Main line
//     final linePaint = Paint()
//       ..color = color
//       ..strokeWidth = 5.5
//       ..strokeCap = StrokeCap.round
//       ..strokeJoin = StrokeJoin.round
//       ..style = PaintingStyle.stroke;
//
//     final path = Path()..moveTo(visible.first.dx, visible.first.dy);
//     for (int i = 1; i < visible.length; i++) {
//       path.lineTo(visible[i].dx, visible[i].dy);
//     }
//
//     canvas.drawPath(path, haloPaint);
//     canvas.drawPath(path, linePaint);
//
//     // Snake head — only while animating
//     if (progress < 1.0 && visible.length >= 2) {
//       final head = visible.last;
//
//       // Outer pulse ring
//       canvas.drawCircle(
//         head,
//         11,
//         Paint()
//           ..color = color.withOpacity(0.25)
//           ..style = PaintingStyle.fill,
//       );
//
//       // White fill
//       canvas.drawCircle(
//         head,
//         7,
//         Paint()
//           ..color = Colors.white
//           ..style = PaintingStyle.fill,
//       );
//
//       // Colored border
//       canvas.drawCircle(
//         head,
//         7,
//         Paint()
//           ..color = color
//           ..strokeWidth = 2.5
//           ..style = PaintingStyle.stroke,
//       );
//     }
//   }
//
//   @override
//   bool shouldRepaint(_SnakePainter old) =>
//       old.progress != progress || old.points != old.points;
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // Snake Polyline Overlay Widget
// // Converts LatLng → screen Offset each frame and drives _SnakePainter
// // ─────────────────────────────────────────────────────────────────────────────
//
// class _SnakePolylineOverlay extends StatefulWidget {
//   final List<LatLng> points;
//   final GoogleMapController mapController;
//   final Animation<double> progress;
//   final Color color;
//
//   const _SnakePolylineOverlay({
//     required this.points,
//     required this.mapController,
//     required this.progress,
//     required this.color,
//   });
//
//   @override
//   State<_SnakePolylineOverlay> createState() => _SnakePolylineOverlayState();
// }
//
// class _SnakePolylineOverlayState extends State<_SnakePolylineOverlay> {
//   List<Offset> _screenPoints = [];
//   bool _converting = false;
//
//   @override
//   void initState() {
//     super.initState();
//     widget.progress.addListener(_onProgressChanged);
//     _refreshScreenPoints();
//   }
//
//   @override
//   void dispose() {
//     widget.progress.removeListener(_onProgressChanged);
//     super.dispose();
//   }
//
//   void _onProgressChanged() {
//     // Refresh screen points as animation plays — map may have moved
//     if (!_converting) _refreshScreenPoints();
//   }
//
//   Future<void> _refreshScreenPoints() async {
//     if (widget.points.isEmpty) return;
//     _converting = true;
//     try {
//       final ratio = MediaQuery.of(context).devicePixelRatio;
//       final List<Offset> offsets = [];
//       for (final latLng in widget.points) {
//         final sc = await widget.mapController.getScreenCoordinate(latLng);
//         offsets.add(Offset(sc.x / ratio, sc.y / ratio));
//       }
//       if (mounted) {
//         setState(() => _screenPoints = offsets);
//       }
//     } catch (_) {
//       // map controller disposed mid-flight — ignore
//     } finally {
//       _converting = false;
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: widget.progress,
//       builder: (_, __) => CustomPaint(
//         painter: _SnakePainter(
//           points: _screenPoints,
//           progress: widget.progress.value,
//           color: Colors.orangeAccent,
//           pixelRatio: MediaQuery.of(context).devicePixelRatio,
//         ),
//         size: Size.infinite,
//       ),
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // Main Screen
// // ─────────────────────────────────────────────────────────────────────────────
//
// class IncomingRequestScreen extends StatefulWidget {
//   final Map requestData;
//   const IncomingRequestScreen({super.key, required this.requestData});
//
//   @override
//   State<IncomingRequestScreen> createState() => _IncomingRequestScreenState();
// }
//
// class _IncomingRequestScreenState extends State<IncomingRequestScreen>
//     with TickerProviderStateMixin {
//   // ── Data ───────────────────────────────────────────────────────────────────
//   late LatLng pickupLatLng;
//   late LatLng dropLatLng;
//   late int selectedFare;
//   late int secondsLeft;
//   late TextEditingController fareController;
//
//   Timer? timer;
//   GoogleMapController? mapController;
//   final driverSocket = DriverSocketService();
//
//   // Snake route
//   List<LatLng> _routePoints = [];
//   bool _routeReady = false;
//
//   // ── Animation controllers ──────────────────────────────────────────────────
//   late AnimationController _entryController;
//   late AnimationController _timerPulseController;
//   late AnimationController _fareChangeController;
//   late AnimationController _acceptButtonController;
//   late AnimationController _urgencyController;
//
//   // NEW — snake draw controller
//   late AnimationController _snakeController;
//
//   late Animation<Offset> _sheetSlide;
//   late Animation<double> _sheetFade;
//   late Animation<double> _timerPulse;
//   late Animation<double> _fareScale;
//   late Animation<double> _acceptScale;
//   late Animation<Color?> _urgencyColor;
//
//   // NEW — snake draw progress (0 → 1)
//   late Animation<double> _snakeProgress;
//
//   // ── State ──────────────────────────────────────────────────────────────────
//   bool _isAccepting = false;
//   bool _isCounterOffer = false;
//
//   // ─────────────────────────────────────────────────────────────────────────
//   @override
//   void initState() {
//     super.initState();
//
//     final pickupCoords =
//         widget.requestData['pickup']['location']['coordinates'];
//     final dropCoords = widget.requestData['drop']['location']['coordinates'];
//
//     pickupLatLng = LatLng(pickupCoords[1], pickupCoords[0]);
//     dropLatLng = LatLng(dropCoords[1], dropCoords[0]);
//
//     selectedFare = widget.requestData['offeredFare'];
//     secondsLeft = widget.requestData['expiresIn'];
//     fareController = TextEditingController(text: selectedFare.toString());
//
//     _initAnimations();
//     startTimer();
//     drawRoute();
//   }
//
//   void _initAnimations() {
//     // ── Existing animations ────────────────────────────────────────────
//     _entryController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 600),
//     );
//     _sheetSlide = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
//         .animate(
//           CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic),
//         );
//     _sheetFade = CurvedAnimation(
//       parent: _entryController,
//       curve: Curves.easeIn,
//     );
//     _entryController.forward();
//
//     _timerPulseController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 500),
//     )..repeat(reverse: true);
//     _timerPulse = Tween<double>(begin: 0.95, end: 1.05).animate(
//       CurvedAnimation(parent: _timerPulseController, curve: Curves.easeInOut),
//     );
//
//     _fareChangeController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 350),
//     );
//     _fareScale = Tween<double>(begin: 1.0, end: 1.18).animate(
//       CurvedAnimation(parent: _fareChangeController, curve: Curves.elasticOut),
//     );
//
//     _acceptButtonController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 120),
//       lowerBound: 0.95,
//       upperBound: 1.0,
//     )..value = 1.0;
//     _acceptScale = _acceptButtonController;
//
//     _urgencyController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 300),
//     );
//     _urgencyColor = ColorTween(
//       begin: kPrimaryColor,
//       end: Colors.redAccent,
//     ).animate(_urgencyController);
//
//     // ── NEW: Snake draw animation ──────────────────────────────────────
//     // Duration: 1.4 s with a smooth ease-in-out feel
//     _snakeController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 1400),
//     );
//
//     // CurvedAnimation gives the "accelerate then decelerate" snake feel
//     _snakeProgress = CurvedAnimation(
//       parent: _snakeController,
//       curve: Curves.easeInOut,
//     );
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // Route fetching + snake trigger
//   // ─────────────────────────────────────────────────────────────────────────
//
//   Future<void> drawRoute() async {
//     final polylinePoints = PolylinePoints(
//       apiKey: 'AIzaSyAn0GbfMmMXqXPPFIg97qdmBzgAvjB1vGo',
//     );
//
//     final result = await polylinePoints.getRouteBetweenCoordinates(
//       request: PolylineRequest(
//         origin: PointLatLng(pickupLatLng.latitude, pickupLatLng.longitude),
//         destination: PointLatLng(dropLatLng.latitude, dropLatLng.longitude),
//         mode: TravelMode.driving,
//       ),
//     );
//
//     if (result.points.isNotEmpty && mounted) {
//       final route = result.points
//           .map((p) => LatLng(p.latitude, p.longitude))
//           .toList();
//
//       setState(() {
//         _routePoints = route;
//         _routeReady = true;
//       });
//
//       fitMap();
//
//       // ── Wait for camera to settle, THEN fire the snake ────────────────
//       // 400 ms lets animateCamera finish before we start converting LatLng
//       // to screen coordinates (which requires a stable viewport).
//       await Future.delayed(const Duration(milliseconds: 400));
//
//       if (mounted) {
//         _snakeController.forward(from: 0.0);
//       }
//     }
//   }
//
//   void fitMap() {
//     if (mapController == null) return;
//     final bounds = LatLngBounds(
//       southwest: LatLng(
//         math.min(pickupLatLng.latitude, dropLatLng.latitude),
//         math.min(pickupLatLng.longitude, dropLatLng.longitude),
//       ),
//       northeast: LatLng(
//         math.max(pickupLatLng.latitude, dropLatLng.latitude),
//         math.max(pickupLatLng.longitude, dropLatLng.longitude),
//       ),
//     );
//     mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 80));
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // Timer
//   // ─────────────────────────────────────────────────────────────────────────
//
//   void startTimer() {
//     timer = Timer.periodic(const Duration(seconds: 1), (t) {
//       if (secondsLeft == 0) {
//         t.cancel();
//         if (mounted) Navigator.pop(context);
//       } else {
//         setState(() => secondsLeft--);
//
//         final total = widget.requestData['expiresIn'] as int;
//         final ratio = secondsLeft / total;
//         _urgencyController.value = (1 - ratio).clamp(0.0, 1.0);
//
//         if (secondsLeft <= 10 && secondsLeft % 3 == 0) {
//           HapticFeedback.lightImpact();
//         }
//       }
//     });
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // Markers
//   // ─────────────────────────────────────────────────────────────────────────
//
//   Set<Marker> _markers() => {
//     Marker(
//       markerId: const MarkerId('pickup'),
//       position: pickupLatLng,
//       icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
//     ),
//     Marker(
//       markerId: const MarkerId('drop'),
//       position: dropLatLng,
//       icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
//     ),
//   };
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // Fare logic
//   // ─────────────────────────────────────────────────────────────────────────
//
//   void _onFareChanged(int fare) {
//     setState(() {
//       selectedFare = fare;
//       fareController.text = fare.toString();
//       _isCounterOffer = fare != widget.requestData['offeredFare'];
//     });
//     _fareChangeController.forward(from: 0);
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // Accept / Reject
//   // ─────────────────────────────────────────────────────────────────────────
//
//   void _handleAccept() async {
//     if (_isAccepting) return;
//     setState(() => _isAccepting = true);
//     HapticFeedback.mediumImpact();
//
//     final requestId = widget.requestData['requestId'];
//     final baseFare = widget.requestData['offeredFare'];
//     final queueController = Get.find<DriverRideQueueController>();
//
//     try {
//       if (selectedFare == baseFare) {
//         driverSocket.socket!.emitWithAck(
//           'ride:offer:accept',
//           {'requestId': requestId},
//           ack: (data) {
//             print('✅ Offer accepted: $data');
//             queueController.removeRide(requestId);
//             setState(() => _isAccepting = false);
//           },
//         );
//       } else {
//         driverSocket.socket!.emitWithAck(
//           'ride:offer:counter',
//           {'requestId': requestId, 'price': selectedFare},
//           ack: (data) {
//             print('💰 Counter offer sent: $data');
//             queueController.removeRide(requestId);
//             setState(() => _isAccepting = false);
//           },
//         );
//       }
//     } catch (e) {
//       print('❌ Accept error: $e');
//       queueController.removeRide(requestId);
//       setState(() => _isAccepting = false);
//     }
//   }
//
//   void _handleReject() {
//     driverSocket.socket?.emit('ride:request:reject', {
//       'requestId': widget.requestData['requestId'],
//     });
//     Navigator.pop(context);
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // Dispose
//   // ─────────────────────────────────────────────────────────────────────────
//
//   @override
//   void dispose() {
//     timer?.cancel();
//     fareController.dispose();
//     _entryController.dispose();
//     _timerPulseController.dispose();
//     _fareChangeController.dispose();
//     _acceptButtonController.dispose();
//     _urgencyController.dispose();
//     _snakeController.dispose(); // NEW
//     super.dispose();
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // BUILD
//   // ─────────────────────────────────────────────────────────────────────────
//
//   @override
//   Widget build(BuildContext context) {
//     final theme = Theme.of(context);
//     final baseFare = widget.requestData['offeredFare'] as int;
//     final total = widget.requestData['expiresIn'] as int;
//     final progress = secondsLeft / total;
//     final isUrgent = secondsLeft <= 10;
//
//     return Scaffold(
//       body: Stack(
//         children: [
//           // ── MAP ──────────────────────────────────────────────────────────
//           GoogleMap(
//             initialCameraPosition: CameraPosition(
//               target: pickupLatLng,
//               zoom: 14,
//             ),
//             onMapCreated: (ctrl) {
//               mapController = ctrl;
//               fitMap();
//             },
//             markers: _markers(),
//             // No static polylines — we draw the snake ourselves
//             polylines: const {},
//             myLocationEnabled: true,
//             zoomControlsEnabled: false,
//             compassEnabled: false,
//           ),
//
//           // ── SNAKE POLYLINE OVERLAY ────────────────────────────────────────
//           // Rendered above the map, below all UI, pointer-events ignored.
//           if (_routeReady && mapController != null)
//             Positioned.fill(
//               child: IgnorePointer(
//                 child: _SnakePolylineOverlay(
//                   points: _routePoints,
//                   mapController: mapController!,
//                   progress: _snakeProgress,
//                   color: kPrimaryColor,
//                 ),
//               ),
//             ),
//
//           // ── GRADIENT OVERLAY ──────────────────────────────────────────────
//           Positioned.fill(
//             child: IgnorePointer(
//               child: Container(
//                 decoration: BoxDecoration(
//                   gradient: LinearGradient(
//                     begin: Alignment.topCenter,
//                     end: Alignment.bottomCenter,
//                     stops: const [0.0, 0.45, 1.0],
//                     colors: [
//                       Colors.transparent,
//                       Colors.transparent,
//                       theme.scaffoldBackgroundColor.withOpacity(0.92),
//                     ],
//                   ),
//                 ),
//               ),
//             ),
//           ),
//
//           // ── BOTTOM SHEET ──────────────────────────────────────────────────
//           Align(
//             alignment: Alignment.bottomCenter,
//             child: SlideTransition(
//               position: _sheetSlide,
//               child: FadeTransition(
//                 opacity: _sheetFade,
//                 child: _buildBottomSheet(
//                   theme,
//                   baseFare,
//                   progress,
//                   isUrgent,
//                   total,
//                 ),
//               ),
//             ),
//           ),
//
//           // ── TOP BACK BUTTON ───────────────────────────────────────────────
//           SafeArea(
//             child: Padding(
//               padding: const EdgeInsets.all(14),
//               child: _CircleIconButton(
//                 icon: Icons.close_rounded,
//                 onTap: _handleReject,
//                 theme: theme,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // Bottom sheet (unchanged from original)
//   // ─────────────────────────────────────────────────────────────────────────
//
//   Widget _buildBottomSheet(
//     ThemeData theme,
//     int baseFare,
//     double progress,
//     bool isUrgent,
//     int total,
//   ) {
//     return Container(
//       padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
//       decoration: BoxDecoration(
//         color: theme.cardColor,
//         borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
//         border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.22),
//             blurRadius: 32,
//             offset: const Offset(0, -8),
//           ),
//         ],
//       ),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Padding(
//             padding: const EdgeInsets.symmetric(vertical: 10),
//             child: Container(
//               width: 40,
//               height: 4,
//               decoration: BoxDecoration(
//                 color: theme.dividerColor,
//                 borderRadius: BorderRadius.circular(10),
//               ),
//             ),
//           ),
//           _TimerRow(
//             secondsLeft: secondsLeft,
//             progress: progress,
//             isUrgent: isUrgent,
//             urgencyColor: _urgencyColor,
//             pulseAnimation: _timerPulse,
//             theme: theme,
//           ),
//           const SizedBox(height: 14),
//           _FareDisplay(
//             selectedFare: selectedFare,
//             isCounterOffer: _isCounterOffer,
//             baseFare: baseFare,
//             scaleAnimation: _fareScale,
//             theme: theme,
//           ),
//           const SizedBox(height: 14),
//           _RouteCard(
//             pickup: widget.requestData['pickup']['address'],
//             drop: widget.requestData['drop']['address'],
//             distance: widget.requestData['distance'],
//             duration: widget.requestData['duration'],
//             theme: theme,
//           ),
//           const SizedBox(height: 14),
//           _FareEditor(
//             fareController: fareController,
//             theme: theme,
//             onChanged: (val) {
//               final parsed = int.tryParse(val);
//               if (parsed != null) _onFareChanged(parsed);
//             },
//           ),
//           const SizedBox(height: 12),
//           _QuickFareRow(
//             baseFare: baseFare,
//             selectedFare: selectedFare,
//             onSelect: _onFareChanged,
//             theme: theme,
//           ),
//           const SizedBox(height: 18),
//           _ActionButtons(
//             selectedFare: selectedFare,
//             baseFare: baseFare,
//             isAccepting: _isAccepting,
//             acceptScale: _acceptScale,
//             acceptController: _acceptButtonController,
//             onAccept: _handleAccept,
//             onReject: _handleReject,
//             theme: theme,
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // Sub-widgets (unchanged from original)
// // ─────────────────────────────────────────────────────────────────────────────
//
// class _CircleIconButton extends StatelessWidget {
//   final IconData icon;
//   final VoidCallback onTap;
//   final ThemeData theme;
//   const _CircleIconButton({
//     required this.icon,
//     required this.onTap,
//     required this.theme,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         width: 42,
//         height: 42,
//         decoration: BoxDecoration(
//           color: theme.cardColor.withOpacity(0.9),
//           shape: BoxShape.circle,
//           border: Border.all(color: theme.dividerColor),
//           boxShadow: [
//             BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 10),
//           ],
//         ),
//         child: Icon(icon, size: 18, color: theme.iconTheme.color),
//       ),
//     );
//   }
// }
//
// class _TimerRow extends StatelessWidget {
//   final int secondsLeft;
//   final double progress;
//   final bool isUrgent;
//   final Animation<Color?> urgencyColor;
//   final Animation<double> pulseAnimation;
//   final ThemeData theme;
//
//   const _TimerRow({
//     required this.secondsLeft,
//     required this.progress,
//     required this.isUrgent,
//     required this.urgencyColor,
//     required this.pulseAnimation,
//     required this.theme,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: urgencyColor,
//       builder: (_, __) {
//         final color = urgencyColor.value ?? kPrimaryColor;
//         return Column(
//           children: [
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceBetween,
//               children: [
//                 Row(
//                   children: [
//                     Icon(Icons.timer_rounded, size: 16, color: color),
//                     const SizedBox(width: 6),
//                     Text(
//                       isUrgent ? 'Expiring soon!' : 'Time to respond',
//                       style: theme.textTheme.bodySmall?.copyWith(
//                         color: color,
//                         fontWeight: isUrgent
//                             ? FontWeight.w700
//                             : FontWeight.w500,
//                       ),
//                     ),
//                   ],
//                 ),
//                 AnimatedBuilder(
//                   animation: pulseAnimation,
//                   builder: (_, child) => Transform.scale(
//                     scale: isUrgent ? pulseAnimation.value : 1.0,
//                     child: child,
//                   ),
//                   child: Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 10,
//                       vertical: 4,
//                     ),
//                     decoration: BoxDecoration(
//                       color: color.withOpacity(0.12),
//                       borderRadius: BorderRadius.circular(20),
//                       border: Border.all(color: color.withOpacity(0.4)),
//                     ),
//                     child: Text(
//                       '${secondsLeft}s',
//                       style: TextStyle(
//                         color: color,
//                         fontWeight: FontWeight.w800,
//                         fontSize: 13,
//                       ),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//             const SizedBox(height: 8),
//             ClipRRect(
//               borderRadius: BorderRadius.circular(8),
//               child: TweenAnimationBuilder<double>(
//                 tween: Tween(begin: 1.0, end: progress),
//                 duration: const Duration(milliseconds: 600),
//                 builder: (_, val, __) => LinearProgressIndicator(
//                   value: val,
//                   minHeight: 7,
//                   backgroundColor: theme.dividerColor.withOpacity(0.25),
//                   valueColor: AlwaysStoppedAnimation<Color>(color),
//                 ),
//               ),
//             ),
//           ],
//         );
//       },
//     );
//   }
// }
//
// class _FareDisplay extends StatelessWidget {
//   final int selectedFare;
//   final bool isCounterOffer;
//   final int baseFare;
//   final Animation<double> scaleAnimation;
//   final ThemeData theme;
//
//   const _FareDisplay({
//     required this.selectedFare,
//     required this.isCounterOffer,
//     required this.baseFare,
//     required this.scaleAnimation,
//     required this.theme,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Row(
//       mainAxisAlignment: MainAxisAlignment.center,
//       crossAxisAlignment: CrossAxisAlignment.end,
//       children: [
//         Column(
//           children: [
//             ScaleTransition(
//               scale: scaleAnimation,
//               child: AnimatedSwitcher(
//                 duration: const Duration(milliseconds: 300),
//                 transitionBuilder: (child, anim) => SlideTransition(
//                   position:
//                       Tween<Offset>(
//                         begin: const Offset(0, 0.4),
//                         end: Offset.zero,
//                       ).animate(
//                         CurvedAnimation(parent: anim, curve: Curves.easeOut),
//                       ),
//                   child: FadeTransition(opacity: anim, child: child),
//                 ),
//                 child: Text(
//                   '\$$selectedFare',
//                   key: ValueKey(selectedFare),
//                   style: theme.textTheme.titleLarge?.copyWith(
//                     fontSize: 38,
//                     fontWeight: FontWeight.w900,
//                     letterSpacing: -1,
//                   ),
//                 ),
//               ),
//             ),
//             if (isCounterOffer)
//               AnimatedOpacity(
//                 opacity: isCounterOffer ? 1.0 : 0.0,
//                 duration: const Duration(milliseconds: 250),
//                 child: Row(
//                   children: [
//                     const Icon(
//                       Icons.reply_rounded,
//                       size: 12,
//                       color: Colors.orange,
//                     ),
//                     const SizedBox(width: 4),
//                     Text(
//                       'Counter offer (base \$$baseFare)',
//                       style: theme.textTheme.bodySmall?.copyWith(
//                         color: Colors.orange,
//                         fontWeight: FontWeight.w600,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//           ],
//         ),
//       ],
//     );
//   }
// }
//
// class _RouteCard extends StatelessWidget {
//   final String pickup;
//   final String drop;
//   final dynamic distance;
//   final dynamic duration;
//   final ThemeData theme;
//
//   const _RouteCard({
//     required this.pickup,
//     required this.drop,
//     required this.distance,
//     required this.duration,
//     required this.theme,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.all(14),
//       decoration: BoxDecoration(
//         color: theme.scaffoldBackgroundColor,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: theme.dividerColor.withOpacity(0.6)),
//       ),
//       child: Column(
//         children: [
//           Row(
//             children: [
//               Container(
//                 width: 10,
//                 height: 10,
//                 decoration: BoxDecoration(
//                   color: Colors.green,
//                   shape: BoxShape.circle,
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.green.withOpacity(0.5),
//                       blurRadius: 6,
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Text(
//                   pickup,
//                   maxLines: 1,
//                   overflow: TextOverflow.ellipsis,
//                   style: theme.textTheme.bodyMedium?.copyWith(
//                     fontWeight: FontWeight.w600,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//           Padding(
//             padding: const EdgeInsets.only(left: 4),
//             child: Row(
//               children: [
//                 Column(
//                   children: [
//                     Container(width: 2, height: 8, color: Colors.grey.shade400),
//                     const SizedBox(height: 2),
//                     Container(width: 2, height: 8, color: Colors.grey.shade400),
//                   ],
//                 ),
//                 const SizedBox(width: 16),
//                 if (distance != null || duration != null)
//                   Row(
//                     children: [
//                       if (distance != null) ...[
//                         Icon(
//                           Icons.straighten_rounded,
//                           size: 12,
//                           color: Colors.grey.shade500,
//                         ),
//                         const SizedBox(width: 3),
//                         Text(
//                           '$distance km',
//                           style: theme.textTheme.bodySmall?.copyWith(
//                             color: Colors.grey.shade500,
//                           ),
//                         ),
//                         const SizedBox(width: 10),
//                       ],
//                       if (duration != null) ...[
//                         Icon(
//                           Icons.access_time_rounded,
//                           size: 12,
//                           color: Colors.grey.shade500,
//                         ),
//                         const SizedBox(width: 3),
//                         Text(
//                           '$duration min',
//                           style: theme.textTheme.bodySmall?.copyWith(
//                             color: Colors.grey.shade500,
//                           ),
//                         ),
//                       ],
//                     ],
//                   ),
//               ],
//             ),
//           ),
//           Row(
//             children: [
//               Container(
//                 width: 10,
//                 height: 10,
//                 decoration: BoxDecoration(
//                   color: Colors.red,
//                   shape: BoxShape.circle,
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.red.withOpacity(0.5),
//                       blurRadius: 6,
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Expanded(
//                 child: Text(
//                   drop,
//                   maxLines: 1,
//                   overflow: TextOverflow.ellipsis,
//                   style: theme.textTheme.bodyMedium?.copyWith(
//                     color: Colors.grey.shade500,
//                   ),
//                 ),
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _FareEditor extends StatelessWidget {
//   final TextEditingController fareController;
//   final ThemeData theme;
//   final ValueChanged<String> onChanged;
//
//   const _FareEditor({
//     required this.fareController,
//     required this.theme,
//     required this.onChanged,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       decoration: BoxDecoration(
//         color: theme.scaffoldBackgroundColor,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: kPrimaryColor.withOpacity(0.35), width: 1.5),
//         boxShadow: [
//           BoxShadow(color: kPrimaryColor.withOpacity(0.06), blurRadius: 12),
//         ],
//       ),
//       child: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
//             decoration: BoxDecoration(
//               color: kPrimaryColor.withOpacity(0.1),
//               borderRadius: const BorderRadius.only(
//                 topLeft: Radius.circular(14),
//                 bottomLeft: Radius.circular(14),
//               ),
//             ),
//             child: Text(
//               '\$',
//               style: TextStyle(
//                 color: kPrimaryColor,
//                 fontWeight: FontWeight.w800,
//                 fontSize: 20,
//               ),
//             ),
//           ),
//           Expanded(
//             child: TextField(
//               controller: fareController,
//               keyboardType: TextInputType.number,
//               style: theme.textTheme.titleLarge?.copyWith(
//                 fontSize: 22,
//                 fontWeight: FontWeight.bold,
//               ),
//               decoration: InputDecoration(
//                 border: InputBorder.none,
//                 hintText: 'Enter your offer',
//                 hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 15),
//                 contentPadding: const EdgeInsets.symmetric(horizontal: 12),
//               ),
//               onChanged: onChanged,
//             ),
//           ),
//           Padding(
//             padding: const EdgeInsets.only(right: 12),
//             child: Icon(
//               Icons.edit_rounded,
//               size: 16,
//               color: Colors.grey.shade500,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _QuickFareRow extends StatelessWidget {
//   final int baseFare;
//   final int selectedFare;
//   final ValueChanged<int> onSelect;
//   final ThemeData theme;
//
//   const _QuickFareRow({
//     required this.baseFare,
//     required this.selectedFare,
//     required this.onSelect,
//     required this.theme,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final chips = [
//       (baseFare, 'Base'),
//       (baseFare + 10, '+10'),
//       (baseFare + 20, '+20'),
//       (baseFare + 50, '+50'),
//       (baseFare + 100, '+100'),
//     ];
//
//     return SingleChildScrollView(
//       scrollDirection: Axis.horizontal,
//       child: Row(
//         children: chips
//             .map(
//               (c) => _QuickChip(
//                 price: c.$1,
//                 label: c.$2,
//                 isSelected: selectedFare == c.$1,
//                 onTap: () => onSelect(c.$1),
//                 theme: theme,
//               ),
//             )
//             .toList(),
//       ),
//     );
//   }
// }
//
// class _QuickChip extends StatefulWidget {
//   final int price;
//   final String label;
//   final bool isSelected;
//   final VoidCallback onTap;
//   final ThemeData theme;
//
//   const _QuickChip({
//     required this.price,
//     required this.label,
//     required this.isSelected,
//     required this.onTap,
//     required this.theme,
//   });
//
//   @override
//   State<_QuickChip> createState() => _QuickChipState();
// }
//
// class _QuickChipState extends State<_QuickChip>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 100),
//       lowerBound: 0.92,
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
//     return GestureDetector(
//       onTapDown: (_) => _ctrl.reverse(),
//       onTapUp: (_) {
//         _ctrl.forward();
//         widget.onTap();
//       },
//       onTapCancel: () => _ctrl.forward(),
//       child: ScaleTransition(
//         scale: _ctrl,
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 250),
//           margin: const EdgeInsets.only(right: 8),
//           padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//           decoration: BoxDecoration(
//             color: widget.isSelected
//                 ? kPrimaryColor
//                 : widget.theme.scaffoldBackgroundColor,
//             borderRadius: BorderRadius.circular(12),
//             border: Border.all(
//               color: widget.isSelected
//                   ? kPrimaryColor
//                   : widget.theme.dividerColor,
//             ),
//             boxShadow: widget.isSelected
//                 ? [
//                     BoxShadow(
//                       color: kPrimaryColor.withOpacity(0.35),
//                       blurRadius: 10,
//                       offset: const Offset(0, 4),
//                     ),
//                   ]
//                 : [],
//           ),
//           child: Column(
//             children: [
//               Text(
//                 '\$${widget.price}',
//                 style: TextStyle(
//                   fontWeight: FontWeight.w800,
//                   fontSize: 14,
//                   color: widget.isSelected
//                       ? Colors.white
//                       : widget.theme.textTheme.bodyMedium?.color,
//                 ),
//               ),
//               const SizedBox(height: 2),
//               Text(
//                 widget.label,
//                 style: TextStyle(
//                   fontSize: 9,
//                   color: widget.isSelected
//                       ? Colors.white70
//                       : Colors.grey.shade500,
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
//
// class _ActionButtons extends StatelessWidget {
//   final int selectedFare;
//   final int baseFare;
//   final bool isAccepting;
//   final Animation<double> acceptScale;
//   final AnimationController acceptController;
//   final VoidCallback onAccept;
//   final VoidCallback onReject;
//   final ThemeData theme;
//
//   const _ActionButtons({
//     required this.selectedFare,
//     required this.baseFare,
//     required this.isAccepting,
//     required this.acceptScale,
//     required this.acceptController,
//     required this.onAccept,
//     required this.onReject,
//     required this.theme,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final isCounter = selectedFare != baseFare;
//
//     return Row(
//       children: [
//         _RejectButton(onReject: onReject, theme: theme),
//         const SizedBox(width: 12),
//         Expanded(
//           flex: 2,
//           child: GestureDetector(
//             onTapDown: isAccepting ? null : (_) => acceptController.reverse(),
//             onTapUp: isAccepting
//                 ? null
//                 : (_) {
//                     acceptController.forward();
//                     onAccept();
//                   },
//             onTapCancel: () => acceptController.forward(),
//             child: ScaleTransition(
//               scale: acceptScale,
//               child: AnimatedContainer(
//                 duration: const Duration(milliseconds: 300),
//                 height: 58,
//                 decoration: BoxDecoration(
//                   gradient: LinearGradient(
//                     colors: isCounter
//                         ? [Colors.orange.shade500, Colors.orange.shade700]
//                         : [kPrimaryColor, kPrimaryColor.withOpacity(0.8)],
//                     begin: Alignment.topLeft,
//                     end: Alignment.bottomRight,
//                   ),
//                   borderRadius: BorderRadius.circular(16),
//                   boxShadow: [
//                     BoxShadow(
//                       color: (isCounter ? Colors.orange : kPrimaryColor)
//                           .withOpacity(0.4),
//                       blurRadius: 16,
//                       offset: const Offset(0, 6),
//                     ),
//                   ],
//                 ),
//                 child: Center(
//                   child: isAccepting
//                       ? const SizedBox(
//                           width: 22,
//                           height: 22,
//                           child: CircularProgressIndicator(
//                             strokeWidth: 2.5,
//                             color: Colors.white,
//                           ),
//                         )
//                       : Row(
//                           mainAxisAlignment: MainAxisAlignment.center,
//                           children: [
//                             Icon(
//                               isCounter
//                                   ? Icons.send_rounded
//                                   : Icons.check_circle_outline_rounded,
//                               color: Colors.white,
//                               size: 20,
//                             ),
//                             const SizedBox(width: 8),
//                             AnimatedSwitcher(
//                               duration: const Duration(milliseconds: 250),
//                               child: Text(
//                                 isCounter
//                                     ? 'Send \$$selectedFare'
//                                     : 'Accept Ride',
//                                 key: ValueKey('$isCounter-$selectedFare'),
//                                 style: const TextStyle(
//                                   color: Colors.white,
//                                   fontSize: 16,
//                                   fontWeight: FontWeight.w700,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                 ),
//               ),
//             ),
//           ),
//         ),
//       ],
//     );
//   }
// }
//
// class _RejectButton extends StatefulWidget {
//   final VoidCallback onReject;
//   final ThemeData theme;
//   const _RejectButton({required this.onReject, required this.theme});
//
//   @override
//   State<_RejectButton> createState() => _RejectButtonState();
// }
//
// class _RejectButtonState extends State<_RejectButton>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _ctrl;
//
//   @override
//   void initState() {
//     super.initState();
//     _ctrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 100),
//       lowerBound: 0.92,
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
//     return GestureDetector(
//       onTapDown: (_) => _ctrl.reverse(),
//       onTapUp: (_) {
//         _ctrl.forward();
//         widget.onReject();
//       },
//       onTapCancel: () => _ctrl.forward(),
//       child: ScaleTransition(
//         scale: _ctrl,
//         child: Container(
//           height: 58,
//           width: 58,
//           decoration: BoxDecoration(
//             color: Colors.red.withOpacity(0.1),
//             borderRadius: BorderRadius.circular(16),
//             border: Border.all(color: Colors.red.withOpacity(0.4)),
//           ),
//           child: const Icon(
//             Icons.close_rounded,
//             color: Colors.redAccent,
//             size: 24,
//           ),
//         ),
//       ),
//     );
//   }
// }

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/controller/ride/driver_rideQeue_controller.dart';
import 'package:onpick/shared/sockets/driver_sockets.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Snake Polyline Painter (unchanged)
// ─────────────────────────────────────────────────────────────────────────────

class _SnakePainter extends CustomPainter {
  final List<Offset> points;
  final double progress;
  final Color color;
  final double pixelRatio;

  _SnakePainter({
    required this.points,
    required this.progress,
    required this.color,
    required this.pixelRatio,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final int count = (points.length * progress).ceil().clamp(2, points.length);
    final visible = points.sublist(0, count);

    final haloPaint = Paint()
      ..color = color.withOpacity(0.22)
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path()..moveTo(visible.first.dx, visible.first.dy);
    for (int i = 1; i < visible.length; i++) {
      path.lineTo(visible[i].dx, visible[i].dy);
    }

    canvas.drawPath(path, haloPaint);
    canvas.drawPath(path, linePaint);

    if (progress < 1.0 && visible.length >= 2) {
      final head = visible.last;
      canvas.drawCircle(head, 11, Paint()..color = color.withOpacity(0.25)..style = PaintingStyle.fill);
      canvas.drawCircle(head, 7, Paint()..color = Colors.white..style = PaintingStyle.fill);
      canvas.drawCircle(head, 7, Paint()..color = color..strokeWidth = 2.5..style = PaintingStyle.stroke);
    }
  }

  @override
  bool shouldRepaint(_SnakePainter old) => old.progress != progress;
}

class _SnakePolylineOverlay extends StatefulWidget {
  final List<LatLng> points;
  final GoogleMapController mapController;
  final Animation<double> progress;
  final Color color;

  const _SnakePolylineOverlay({
    required this.points,
    required this.mapController,
    required this.progress,
    required this.color,
  });

  @override
  State<_SnakePolylineOverlay> createState() => _SnakePolylineOverlayState();
}

class _SnakePolylineOverlayState extends State<_SnakePolylineOverlay> {
  List<Offset> _screenPoints = [];
  bool _converting = false;

  @override
  void initState() {
    super.initState();
    widget.progress.addListener(_onProgressChanged);
    _refreshScreenPoints();
  }

  @override
  void dispose() {
    widget.progress.removeListener(_onProgressChanged);
    super.dispose();
  }

  void _onProgressChanged() {
    if (!_converting) _refreshScreenPoints();
  }

  Future<void> _refreshScreenPoints() async {
    if (widget.points.isEmpty) return;
    _converting = true;
    try {
      final ratio = MediaQuery.of(context).devicePixelRatio;
      final List<Offset> offsets = [];
      for (final latLng in widget.points) {
        final sc = await widget.mapController.getScreenCoordinate(latLng);
        offsets.add(Offset(sc.x / ratio, sc.y / ratio));
      }
      if (mounted) setState(() => _screenPoints = offsets);
    } catch (_) {
    } finally {
      _converting = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.progress,
      builder: (_, __) => CustomPaint(
        painter: _SnakePainter(
          points: _screenPoints,
          progress: widget.progress.value,
          color: widget.color,
          pixelRatio: MediaQuery.of(context).devicePixelRatio,
        ),
        size: Size.infinite,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Main Screen — auto-branches on ride vs parcel
// ─────────────────────────────────────────────────────────────────────────────

class IncomingRequestScreen extends StatefulWidget {
  final Map requestData;
  const IncomingRequestScreen({super.key, required this.requestData});

  @override
  State<IncomingRequestScreen> createState() => _IncomingRequestScreenState();
}

class _IncomingRequestScreenState extends State<IncomingRequestScreen>
    with TickerProviderStateMixin {

  // ── Helpers ───────────────────────────────────────────────────────────────
  bool get _isParcel => widget.requestData['type'] == 'parcel';

  // ── Data ──────────────────────────────────────────────────────────────────
  LatLng? pickupLatLng;
  LatLng? dropLatLng;
  late int selectedFare;
  late int secondsLeft;
  late TextEditingController fareController;

  Timer? timer;
  GoogleMapController? mapController;
  final driverSocket = DriverSocketService();

  List<LatLng> _routePoints = [];
  bool _routeReady = false;

  // ── Animation controllers ─────────────────────────────────────────────────
  late AnimationController _entryController;
  late AnimationController _timerPulseController;
  late AnimationController _fareChangeController;
  late AnimationController _acceptButtonController;
  late AnimationController _urgencyController;
  late AnimationController _snakeController;

  late Animation<Offset> _sheetSlide;
  late Animation<double> _sheetFade;
  late Animation<double> _timerPulse;
  late Animation<double> _fareScale;
  late Animation<double> _acceptScale;
  late Animation<Color?> _urgencyColor;
  late Animation<double> _snakeProgress;

  // ── Parcel negotiation state ───────────────────────────────────────────────
  bool _isAccepting = false;
  bool _isCounterOffer = false;
  bool _counterSent = false;   // true after driver sends counter, awaiting customer

  // ─────────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();

    // ── Parse fare ───────────────────────────────────────────────────────────
    final fare = _isParcel
        ? (widget.requestData['basePrice'] ?? 0)
        : (widget.requestData['offeredFare'] ?? 0);
    selectedFare = (fare is int) ? fare : (fare as num).toInt();
    fareController = TextEditingController(text: selectedFare.toString());

    secondsLeft = widget.requestData['expiresIn'] ?? 30;

    // ── Parse coordinates only if available ──────────────────────────────────
    _tryParseCoordinates();

    _initAnimations();
    startTimer();

    // Draw route only if we have valid coordinates
    if (pickupLatLng != null && dropLatLng != null) {
      drawRoute();
    }
  }

  void _tryParseCoordinates() {
    try {
      final pickupLoc = widget.requestData['pickup']?['location'];
      final dropLoc = widget.requestData['drop']?['location'];
      if (pickupLoc != null && dropLoc != null) {
        final pc = pickupLoc['coordinates'];
        final dc = dropLoc['coordinates'];
        if (pc != null && dc != null) {
          pickupLatLng = LatLng(pc[1], pc[0]);
          dropLatLng = LatLng(dc[1], dc[0]);
        }
      }
    } catch (_) {}
  }

  void _initAnimations() {
    _entryController = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _sheetSlide = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic));
    _sheetFade = CurvedAnimation(parent: _entryController, curve: Curves.easeIn);
    _entryController.forward();

    _timerPulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500))
      ..repeat(reverse: true);
    _timerPulse = Tween<double>(begin: 0.95, end: 1.05)
        .animate(CurvedAnimation(parent: _timerPulseController, curve: Curves.easeInOut));

    _fareChangeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _fareScale = Tween<double>(begin: 1.0, end: 1.18)
        .animate(CurvedAnimation(parent: _fareChangeController, curve: Curves.elasticOut));

    _acceptButtonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      lowerBound: 0.95,
      upperBound: 1.0,
    )..value = 1.0;
    _acceptScale = _acceptButtonController;

    _urgencyController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _urgencyColor = ColorTween(begin: kPrimaryColor, end: Colors.redAccent).animate(_urgencyController);

    _snakeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    _snakeProgress = CurvedAnimation(parent: _snakeController, curve: Curves.easeInOut);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Route
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> drawRoute() async {
    if (pickupLatLng == null || dropLatLng == null) return;

    final polylinePoints = PolylinePoints(apiKey: 'AIzaSyAn0GbfMmMXqXPPFIg97qdmBzgAvjB1vGo');
    final result = await polylinePoints.getRouteBetweenCoordinates(
      request: PolylineRequest(
        origin: PointLatLng(pickupLatLng!.latitude, pickupLatLng!.longitude),
        destination: PointLatLng(dropLatLng!.latitude, dropLatLng!.longitude),
        mode: TravelMode.driving,
      ),
    );

    if (result.points.isNotEmpty && mounted) {
      final route = result.points.map((p) => LatLng(p.latitude, p.longitude)).toList();
      setState(() {
        _routePoints = route;
        _routeReady = true;
      });
      fitMap();
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) _snakeController.forward(from: 0.0);
    }
  }

  void fitMap() {
    if (mapController == null || pickupLatLng == null || dropLatLng == null) return;
    final bounds = LatLngBounds(
      southwest: LatLng(
        math.min(pickupLatLng!.latitude, dropLatLng!.latitude),
        math.min(pickupLatLng!.longitude, dropLatLng!.longitude),
      ),
      northeast: LatLng(
        math.max(pickupLatLng!.latitude, dropLatLng!.latitude),
        math.max(pickupLatLng!.longitude, dropLatLng!.longitude),
      ),
    );
    mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 80));
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Timer
  // ─────────────────────────────────────────────────────────────────────────

  void startTimer() {
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (secondsLeft == 0) {
        t.cancel();
        if (mounted) Navigator.pop(context);
      } else {
        setState(() => secondsLeft--);
        final total = widget.requestData['expiresIn'] as int? ?? 30;
        final ratio = secondsLeft / total;
        _urgencyController.value = (1 - ratio).clamp(0.0, 1.0);
        if (secondsLeft <= 10 && secondsLeft % 3 == 0) HapticFeedback.lightImpact();
      }
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Markers
  // ─────────────────────────────────────────────────────────────────────────

  Set<Marker> _markers() {
    if (pickupLatLng == null || dropLatLng == null) return {};
    return {
      Marker(
        markerId: const MarkerId('pickup'),
        position: pickupLatLng!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      ),
      Marker(
        markerId: const MarkerId('drop'),
        position: dropLatLng!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ),
    };
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Fare
  // ─────────────────────────────────────────────────────────────────────────

  void _onFareChanged(int fare) {
    setState(() {
      selectedFare = fare;
      fareController.text = fare.toString();
      final baseFare = _isParcel
          ? (widget.requestData['basePrice'] ?? 0)
          : (widget.requestData['offeredFare'] ?? 0);
      _isCounterOffer = fare != baseFare;
    });
    _fareChangeController.forward(from: 0);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // PARCEL ACTIONS
  // ─────────────────────────────────────────────────────────────────────────

  void _handleParcelAccept() async {
    if (_isAccepting) return;
    setState(() => _isAccepting = true);
    HapticFeedback.mediumImpact();

    final requestId = widget.requestData['requestId'];
    final basePrice = widget.requestData['basePrice'] ?? 0;
    final queueController = Get.find<DriverRideQueueController>();

    try {
      if (selectedFare == basePrice || !_isCounterOffer) {
        // Accept base price directly
        driverSocket.socket!.emitWithAck(
          'parcel:offer:accept',
          {'requestId': requestId},
          ack: (data) {
            print('✅ Parcel accepted: $data');
            queueController.removeRide(requestId);
            if (mounted) setState(() => _isAccepting = false);
            Get.back();
          },
        );
      } else {
        // Send counter offer
        driverSocket.parcelCounterOffer(requestId: requestId, price: selectedFare.toDouble());
        setState(() {
          _isAccepting = false;
          _counterSent = true;
        });
        // Show snackbar that counter was sent
        Get.snackbar(
          '💰 Counter Sent',
          'Waiting for customer to respond…',
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.orange.shade600,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.all(12),
          borderRadius: 12,
        );
      }
    } catch (e) {
      print('❌ Parcel accept error: $e');
      setState(() => _isAccepting = false);
    }
  }

  void _handleParcelCancel() {
    final requestId = widget.requestData['requestId'];
    // driverSocket.parcelCancel(requestId: requestId, reason: 'Driver declined');
    Get.find<DriverRideQueueController>().removeRide(requestId);
    Navigator.pop(context);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // RIDE ACTIONS (unchanged)
  // ─────────────────────────────────────────────────────────────────────────

  void _handleRideAccept() async {
    if (_isAccepting) return;
    setState(() => _isAccepting = true);
    HapticFeedback.mediumImpact();

    final requestId = widget.requestData['requestId'];
    final baseFare = widget.requestData['offeredFare'];
    final queueController = Get.find<DriverRideQueueController>();

    try {
      if (selectedFare == baseFare) {
        driverSocket.socket!.emitWithAck(
          'ride:offer:accept',
          {'requestId': requestId},
          ack: (data) {
            print('✅ Ride accepted: $data');
            queueController.removeRide(requestId);
            setState(() => _isAccepting = false);
          },
        );
      } else {
        driverSocket.socket!.emitWithAck(
          'ride:offer:counter',
          {'requestId': requestId, 'price': selectedFare},
          ack: (data) {
            print('💰 Counter offer sent: $data');
            queueController.removeRide(requestId);
            setState(() => _isAccepting = false);
          },
        );
      }
    } catch (e) {
      print('❌ Ride accept error: $e');
      queueController.removeRide(requestId);
      setState(() => _isAccepting = false);
    }
  }

  // void _handleRideReject() {
  //   driverSocket.socket?.emit('ride:request:reject', {'requestId': widget.requestData['requestId']});
  //   driverSocket.socket!.emit('parcel:offer:reject', {'requestId': widget.requestData['requestId'],});
  //   Navigator.pop(context);
  // }
  void _handleRideReject() {
    final requestId = widget.requestData['requestId'];

    if (_isParcel) {
      // Parcel reject
      driverSocket.socket?.emit('parcel:offer:reject', {
        'requestId': requestId,
      });
    } else {
      // Ride reject
      driverSocket.socket?.emit('ride:request:reject', {
        'requestId': requestId,
      });
    }

    Get.find<DriverRideQueueController>().removeRide(requestId);
    Navigator.pop(context);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Dispose
  // ─────────────────────────────────────────────────────────────────────────

  @override
  void dispose() {
    timer?.cancel();
    fareController.dispose();
    _entryController.dispose();
    _timerPulseController.dispose();
    _fareChangeController.dispose();
    _acceptButtonController.dispose();
    _urgencyController.dispose();
    _snakeController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return _isParcel ? _buildParcelScreen() : _buildRideScreen();
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PARCEL SCREEN
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildParcelScreen() {
    final theme = Theme.of(context);
    final total = widget.requestData['expiresIn'] as int? ?? 30;
    final progress = secondsLeft / total;
    final isUrgent = secondsLeft <= 10;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _handleParcelCancel,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ),
                  const Spacer(),
                  // Parcel badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade600.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.orange.shade600.withOpacity(0.4)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.inventory_2_rounded, size: 14, color: Colors.orange.shade600),
                        const SizedBox(width: 6),
                        Text(
                          'Parcel Delivery',
                          style: TextStyle(
                            color: Colors.orange.shade600,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // Timer badge
                  AnimatedBuilder(
                    animation: _urgencyColor,
                    builder: (_, __) {
                      final color = _urgencyColor.value ?? Colors.orange.shade600;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: color.withOpacity(0.4)),
                        ),
                        child: Text(
                          '${secondsLeft}s',
                          style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 14),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // ── Timer bar ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: AnimatedBuilder(
                animation: _urgencyColor,
                builder: (_, __) {
                  final color = _urgencyColor.value ?? Colors.orange.shade600;
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 1.0, end: progress),
                      duration: const Duration(milliseconds: 600),
                      builder: (_, val, __) => LinearProgressIndicator(
                        value: val,
                        minHeight: 5,
                        backgroundColor: theme.dividerColor.withOpacity(0.25),
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  );
                },
              ),
            ),

            // ── Scrollable content ────────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Price display
                    _ParcelPriceCard(
                      basePrice: widget.requestData['basePrice'] ?? 0,
                      selectedFare: selectedFare,
                      isCounter: _isCounterOffer,
                      scaleAnim: _fareScale,
                      theme: theme,
                    ),
                    const SizedBox(height: 16),

                    // Parcel details
                    _ParcelInfoCard(requestData: widget.requestData, theme: theme),
                    const SizedBox(height: 16),

                    // Route (pickup → drop)
                    _ParcelRouteCard(requestData: widget.requestData, theme: theme),
                    const SizedBox(height: 16),

                    // Fare input
                    if (!_counterSent) ...[
                      _FareEditor(
                        fareController: fareController,
                        theme: theme,
                        accentColor: Colors.orange.shade600,
                        onChanged: (val) {
                          final parsed = int.tryParse(val);
                          if (parsed != null) _onFareChanged(parsed);
                        },
                      ),
                      const SizedBox(height: 10),

                      // Quick chips
                      _QuickFareRow(
                        baseFare: widget.requestData['basePrice'] ?? 0,
                        selectedFare: selectedFare,
                        onSelect: _onFareChanged,
                        theme: theme,
                        accentColor: Colors.orange.shade600,
                      ),
                      const SizedBox(height: 18),
                    ],

                    // Waiting for customer response
                    if (_counterSent)
                      _WaitingCounterWidget(theme: theme),

                    if (!_counterSent) const SizedBox(height: 4),
                  ],
                ),
              ),
            ),

            // ── Action buttons (pinned at bottom) ─────────────────────────
            if (!_counterSent)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                child: _ParcelActionButtons(
                  selectedFare: selectedFare,
                  basePrice: widget.requestData['basePrice'] ?? 0,
                  isAccepting: _isAccepting,
                  isCounter: _isCounterOffer,
                  acceptScale: _acceptScale,
                  acceptController: _acceptButtonController,
                  onAccept: _handleParcelAccept,
                  onCancel: _handleParcelCancel,
                  theme: theme,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // RIDE SCREEN (original, preserved exactly)
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildRideScreen() {
    final theme = Theme.of(context);
    final baseFare = widget.requestData['offeredFare'] as int? ?? 0;
    final total = widget.requestData['expiresIn'] as int? ?? 30;
    final progress = secondsLeft / total;
    final isUrgent = secondsLeft <= 10;

    return Scaffold(
      body: Stack(
        children: [
          // MAP
          if (pickupLatLng != null)
            GoogleMap(
              initialCameraPosition: CameraPosition(target: pickupLatLng!, zoom: 14),
              onMapCreated: (ctrl) {
                mapController = ctrl;
                fitMap();
              },
              markers: _markers(),
              polylines: const {},
              myLocationEnabled: true,
              zoomControlsEnabled: false,
              compassEnabled: false,
            ),

          // SNAKE POLYLINE
          if (_routeReady && mapController != null)
            Positioned.fill(
              child: IgnorePointer(
                child: _SnakePolylineOverlay(
                  points: _routePoints,
                  mapController: mapController!,
                  progress: _snakeProgress,
                  color: kPrimaryColor,
                ),
              ),
            ),

          // GRADIENT
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.45, 1.0],
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      theme.scaffoldBackgroundColor.withOpacity(0.92),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // BOTTOM SHEET
          Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: _sheetSlide,
              child: FadeTransition(
                opacity: _sheetFade,
                child: _buildRideBottomSheet(theme, baseFare, progress, isUrgent, total),
              ),
            ),
          ),

          // CLOSE BUTTON
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: _CircleIconButton(icon: Icons.close_rounded, onTap: _handleRideReject, theme: theme),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRideBottomSheet(ThemeData theme, int baseFare, double progress, bool isUrgent, int total) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.22), blurRadius: 32, offset: const Offset(0, -8))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Container(width: 40, height: 4, decoration: BoxDecoration(color: theme.dividerColor, borderRadius: BorderRadius.circular(10))),
          ),
          _TimerRow(
            secondsLeft: secondsLeft,
            progress: progress,
            isUrgent: isUrgent,
            urgencyColor: _urgencyColor,
            pulseAnimation: _timerPulse,
            theme: theme,
          ),
          const SizedBox(height: 14),
          _FareDisplay(
            selectedFare: selectedFare,
            isCounterOffer: _isCounterOffer,
            baseFare: baseFare,
            scaleAnimation: _fareScale,
            theme: theme,
          ),
          const SizedBox(height: 14),
          _RouteCard(
            pickup: widget.requestData['pickup']?['address'] ?? '',
            drop: widget.requestData['drop']?['address'] ?? '',
            distance: widget.requestData['distance'],
            duration: widget.requestData['duration'],
            theme: theme,
          ),
          const SizedBox(height: 14),
          _FareEditor(
            fareController: fareController,
            theme: theme,
            onChanged: (val) {
              final parsed = int.tryParse(val);
              if (parsed != null) _onFareChanged(parsed);
            },
          ),
          const SizedBox(height: 12),
          _QuickFareRow(
            baseFare: baseFare,
            selectedFare: selectedFare,
            onSelect: _onFareChanged,
            theme: theme,
          ),
          const SizedBox(height: 18),
          _ActionButtons(
            selectedFare: selectedFare,
            baseFare: baseFare,
            isAccepting: _isAccepting,
            acceptScale: _acceptScale,
            acceptController: _acceptButtonController,
            onAccept: _handleRideAccept,
            onReject: _handleRideReject,
            theme: theme,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PARCEL-SPECIFIC WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

class _ParcelPriceCard extends StatelessWidget {
  final dynamic basePrice;
  final int selectedFare;
  final bool isCounter;
  final Animation<double> scaleAnim;
  final ThemeData theme;

  const _ParcelPriceCard({
    required this.basePrice,
    required this.selectedFare,
    required this.isCounter,
    required this.scaleAnim,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.orange.shade600.withOpacity(0.12), Colors.orange.shade400.withOpacity(0.06)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orange.shade600.withOpacity(0.3), width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCounter ? 'Your Offer' : 'Base Price',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.orange.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                ScaleTransition(
                  scale: scaleAnim,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(
                      '₹$selectedFare',
                      key: ValueKey(selectedFare),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                        color: Colors.orange.shade700,
                        letterSpacing: -1,
                      ),
                    ),
                  ),
                ),
                if (isCounter)
                  Text(
                    'Base: ₹$basePrice',
                    style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey.shade500),
                  ),
              ],
            ),
          ),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.orange.shade600.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.inventory_2_rounded, color: Colors.orange.shade600, size: 28),
          ),
        ],
      ),
    );
  }
}

class _ParcelInfoCard extends StatelessWidget {
  final Map requestData;
  final ThemeData theme;
  const _ParcelInfoCard({required this.requestData, required this.theme});

  @override
  Widget build(BuildContext context) {
    final weight = requestData['weight'];
    final description = requestData['description'];
    final senderName = requestData['senderName'];
    final receiverName = requestData['receiverName'];

    final hasInfo = weight != null || description != null || senderName != null || receiverName != null;
    if (!hasInfo) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 14, color: Colors.grey.shade500),
              const SizedBox(width: 6),
              Text(
                'Parcel Details',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (description != null)
            _InfoRow(icon: Icons.description_outlined, label: 'Item', value: description.toString(), theme: theme),
          if (weight != null)
            _InfoRow(icon: Icons.scale_outlined, label: 'Weight', value: '$weight kg', theme: theme),
          if (senderName != null)
            _InfoRow(icon: Icons.person_outline_rounded, label: 'Sender', value: senderName.toString(), theme: theme),
          if (receiverName != null)
            _InfoRow(icon: Icons.person_pin_outlined, label: 'Receiver', value: receiverName.toString(), theme: theme),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final ThemeData theme;
  const _InfoRow({required this.icon, required this.label, required this.value, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 15, color: Colors.grey.shade500),
          const SizedBox(width: 8),
          Text('$label: ', style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey.shade500)),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParcelRouteCard extends StatelessWidget {
  final Map requestData;
  final ThemeData theme;
  const _ParcelRouteCard({required this.requestData, required this.theme});

  @override
  Widget build(BuildContext context) {
    final pickup = requestData['pickup']?['address'] ?? 'Pickup location';
    final drop = requestData['drop']?['address'] ?? 'Delivery location';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.5), blurRadius: 6)],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pickup', style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey.shade500, fontSize: 10)),
                    Text(pickup.toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 4, bottom: 4),
            child: Row(
              children: [
                Container(width: 2, height: 24, color: Colors.grey.shade300),
              ],
            ),
          ),
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.orange.shade600,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Colors.orange.withOpacity(0.5), blurRadius: 6)],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Delivery', style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey.shade500, fontSize: 10)),
                    Text(drop.toString(), maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ParcelActionButtons extends StatelessWidget {
  final int selectedFare;
  final dynamic basePrice;
  final bool isAccepting;
  final bool isCounter;
  final Animation<double> acceptScale;
  final AnimationController acceptController;
  final VoidCallback onAccept;
  final VoidCallback onCancel;
  final ThemeData theme;

  const _ParcelActionButtons({
    required this.selectedFare,
    required this.basePrice,
    required this.isAccepting,
    required this.isCounter,
    required this.acceptScale,
    required this.acceptController,
    required this.onAccept,
    required this.onCancel,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Cancel
        GestureDetector(
          onTap: onCancel,
          child: Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.red.withOpacity(0.4)),
            ),
            child: const Icon(Icons.close_rounded, color: Colors.redAccent, size: 24),
          ),
        ),
        const SizedBox(width: 12),
        // Accept / Counter
        Expanded(
          child: GestureDetector(
            onTapDown: isAccepting ? null : (_) => acceptController.reverse(),
            onTapUp: isAccepting ? null : (_) {
              acceptController.forward();
              onAccept();
            },
            onTapCancel: () => acceptController.forward(),
            child: ScaleTransition(
              scale: acceptScale,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 58,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isCounter
                        ? [Colors.deepOrange.shade400, Colors.deepOrange.shade600]
                        : [Colors.orange.shade500, Colors.orange.shade700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: (isCounter ? Colors.deepOrange : Colors.orange).withOpacity(0.4),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Center(
                  child: isAccepting
                      ? const SizedBox(
                    width: 22, height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                      : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isCounter ? Icons.send_rounded : Icons.check_circle_outline_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isCounter ? 'Counter ₹$selectedFare' : 'Accept ₹$basePrice',
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WaitingCounterWidget extends StatelessWidget {
  final ThemeData theme;
  const _WaitingCounterWidget({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.orange.shade600.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange.shade600.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          const CircularProgressIndicator(strokeWidth: 2.5, color: Colors.orange),
          const SizedBox(height: 14),
          Text(
            'Counter offer sent',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'Waiting for customer to respond…',
            style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// RIDE SUB-WIDGETS (preserved from original)
// ─────────────────────────────────────────────────────────────────────────────

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final ThemeData theme;
  const _CircleIconButton({required this.icon, required this.onTap, required this.theme});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42, height: 42,
        decoration: BoxDecoration(
          color: theme.cardColor.withOpacity(0.9),
          shape: BoxShape.circle,
          border: Border.all(color: theme.dividerColor),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 10)],
        ),
        child: Icon(icon, size: 18, color: theme.iconTheme.color),
      ),
    );
  }
}

class _TimerRow extends StatelessWidget {
  final int secondsLeft;
  final double progress;
  final bool isUrgent;
  final Animation<Color?> urgencyColor;
  final Animation<double> pulseAnimation;
  final ThemeData theme;

  const _TimerRow({
    required this.secondsLeft,
    required this.progress,
    required this.isUrgent,
    required this.urgencyColor,
    required this.pulseAnimation,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: urgencyColor,
      builder: (_, __) {
        final color = urgencyColor.value ?? kPrimaryColor;
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.timer_rounded, size: 16, color: color),
                    const SizedBox(width: 6),
                    Text(
                      isUrgent ? 'Expiring soon!' : 'Time to respond',
                      style: theme.textTheme.bodySmall?.copyWith(color: color, fontWeight: isUrgent ? FontWeight.w700 : FontWeight.w500),
                    ),
                  ],
                ),
                AnimatedBuilder(
                  animation: pulseAnimation,
                  builder: (_, child) => Transform.scale(scale: isUrgent ? pulseAnimation.value : 1.0, child: child),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: color.withOpacity(0.4)),
                    ),
                    child: Text('${secondsLeft}s', style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 1.0, end: progress),
                duration: const Duration(milliseconds: 600),
                builder: (_, val, __) => LinearProgressIndicator(
                  value: val, minHeight: 7,
                  backgroundColor: theme.dividerColor.withOpacity(0.25),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FareDisplay extends StatelessWidget {
  final int selectedFare;
  final bool isCounterOffer;
  final int baseFare;
  final Animation<double> scaleAnimation;
  final ThemeData theme;

  const _FareDisplay({required this.selectedFare, required this.isCounterOffer, required this.baseFare, required this.scaleAnimation, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Column(
          children: [
            ScaleTransition(
              scale: scaleAnimation,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, anim) => SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero)
                      .animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: Text('₹$selectedFare', key: ValueKey(selectedFare),
                    style: theme.textTheme.titleLarge?.copyWith(fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: -1)),
              ),
            ),
            if (isCounterOffer)
              Row(
                children: [
                  const Icon(Icons.reply_rounded, size: 12, color: Colors.orange),
                  const SizedBox(width: 4),
                  Text('Counter offer (base ₹$baseFare)',
                      style: theme.textTheme.bodySmall?.copyWith(color: Colors.orange, fontWeight: FontWeight.w600)),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class _RouteCard extends StatelessWidget {
  final String pickup;
  final String drop;
  final dynamic distance;
  final dynamic duration;
  final ThemeData theme;

  const _RouteCard({required this.pickup, required this.drop, required this.distance, required this.duration, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(0.6)),
      ),
      child: Column(
        children: [
          Row(children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: Colors.green, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.5), blurRadius: 6)])),
            const SizedBox(width: 12),
            Expanded(child: Text(pickup, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
          ]),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              children: [
                Column(children: [Container(width: 2, height: 8, color: Colors.grey.shade400), const SizedBox(height: 2), Container(width: 2, height: 8, color: Colors.grey.shade400)]),
                const SizedBox(width: 16),
                if (distance != null || duration != null)
                  Row(children: [
                    if (distance != null) ...[Icon(Icons.straighten_rounded, size: 12, color: Colors.grey.shade500), const SizedBox(width: 3), Text('$distance km', style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey.shade500)), const SizedBox(width: 10)],
                    if (duration != null) ...[Icon(Icons.access_time_rounded, size: 12, color: Colors.grey.shade500), const SizedBox(width: 3), Text('$duration min', style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey.shade500))],
                  ]),
              ],
            ),
          ),
          Row(children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.5), blurRadius: 6)])),
            const SizedBox(width: 12),
            Expanded(child: Text(drop, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey.shade500))),
          ]),
        ],
      ),
    );
  }
}

class _FareEditor extends StatelessWidget {
  final TextEditingController fareController;
  final ThemeData theme;
  final ValueChanged<String> onChanged;
  final Color? accentColor;

  const _FareEditor({required this.fareController, required this.theme, required this.onChanged, this.accentColor});

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? kPrimaryColor;
    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.35), width: 1.5),
        boxShadow: [BoxShadow(color: color.withOpacity(0.06), blurRadius: 12)],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(14), bottomLeft: Radius.circular(14)),
            ),
            child: Text('₹', style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 20)),
          ),
          Expanded(
            child: TextField(
              controller: fareController,
              keyboardType: TextInputType.number,
              style: theme.textTheme.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: 'Enter your offer',
                hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 15),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onChanged: onChanged,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Icon(Icons.edit_rounded, size: 16, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}

class _QuickFareRow extends StatelessWidget {
  final int baseFare;
  final int selectedFare;
  final ValueChanged<int> onSelect;
  final ThemeData theme;
  final Color? accentColor;

  const _QuickFareRow({required this.baseFare, required this.selectedFare, required this.onSelect, required this.theme, this.accentColor});

  @override
  Widget build(BuildContext context) {
    final chips = [
      (baseFare, 'Base'),
      (baseFare + 10, '+10'),
      (baseFare + 20, '+20'),
      (baseFare + 50, '+50'),
      (baseFare + 100, '+100'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: chips.map((c) => _QuickChip(
          price: c.$1, label: c.$2,
          isSelected: selectedFare == c.$1,
          onTap: () => onSelect(c.$1),
          theme: theme,
          accentColor: accentColor,
        )).toList(),
      ),
    );
  }
}

class _QuickChip extends StatefulWidget {
  final int price;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final ThemeData theme;
  final Color? accentColor;

  const _QuickChip({required this.price, required this.label, required this.isSelected, required this.onTap, required this.theme, this.accentColor});

  @override
  State<_QuickChip> createState() => _QuickChipState();
}

class _QuickChipState extends State<_QuickChip> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 100), lowerBound: 0.92, upperBound: 1.0)..value = 1.0;
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final color = widget.accentColor ?? kPrimaryColor;
    return GestureDetector(
      onTapDown: (_) => _ctrl.reverse(),
      onTapUp: (_) { _ctrl.forward(); widget.onTap(); },
      onTapCancel: () => _ctrl.forward(),
      child: ScaleTransition(
        scale: _ctrl,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: widget.isSelected ? color : widget.theme.scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: widget.isSelected ? color : widget.theme.dividerColor),
            boxShadow: widget.isSelected ? [BoxShadow(color: color.withOpacity(0.35), blurRadius: 10, offset: const Offset(0, 4))] : [],
          ),
          child: Column(
            children: [
              Text('₹${widget.price}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: widget.isSelected ? Colors.white : widget.theme.textTheme.bodyMedium?.color)),
              const SizedBox(height: 2),
              Text(widget.label, style: TextStyle(fontSize: 9, color: widget.isSelected ? Colors.white70 : Colors.grey.shade500)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  final int selectedFare;
  final int baseFare;
  final bool isAccepting;
  final Animation<double> acceptScale;
  final AnimationController acceptController;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final ThemeData theme;

  const _ActionButtons({required this.selectedFare, required this.baseFare, required this.isAccepting, required this.acceptScale, required this.acceptController, required this.onAccept, required this.onReject, required this.theme});

  @override
  Widget build(BuildContext context) {
    final isCounter = selectedFare != baseFare;
    return Row(
      children: [
        _RejectButton(onReject: onReject, theme: theme),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: GestureDetector(
            onTapDown: isAccepting ? null : (_) => acceptController.reverse(),
            onTapUp: isAccepting ? null : (_) { acceptController.forward(); onAccept(); },
            onTapCancel: () => acceptController.forward(),
            child: ScaleTransition(
              scale: acceptScale,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 58,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isCounter ? [Colors.orange.shade500, Colors.orange.shade700] : [kPrimaryColor, kPrimaryColor.withOpacity(0.8)],
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: (isCounter ? Colors.orange : kPrimaryColor).withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
                ),
                child: Center(
                  child: isAccepting
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(isCounter ? Icons.send_rounded : Icons.check_circle_outline_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(isCounter ? 'Send ₹$selectedFare' : 'Accept Ride',
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RejectButton extends StatefulWidget {
  final VoidCallback onReject;
  final ThemeData theme;
  const _RejectButton({required this.onReject, required this.theme});

  @override
  State<_RejectButton> createState() => _RejectButtonState();
}

class _RejectButtonState extends State<_RejectButton> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 100), lowerBound: 0.92, upperBound: 1.0)..value = 1.0;
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.reverse(),
      onTapUp: (_) { _ctrl.forward(); widget.onReject(); },
      onTapCancel: () => _ctrl.forward(),
      child: ScaleTransition(
        scale: _ctrl,
        child: Container(
          height: 58, width: 58,
          decoration: BoxDecoration(
            color: Colors.red.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.red.withOpacity(0.4)),
          ),
          child: const Icon(Icons.close_rounded, color: Colors.redAccent, size: 24),
        ),
      ),
    );
  }
}