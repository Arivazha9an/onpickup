//
//
// // lib/customer/view/Parcel/parcel_driver_request.dart
//
// import 'dart:async';
// import 'package:flutter/material.dart';
//
// import 'model.dart';
//
//
// class ParcelDriverRequestScreen extends StatefulWidget {
//   const ParcelDriverRequestScreen({super.key});
//
//   @override
//   State<ParcelDriverRequestScreen> createState() =>
//       _ParcelDriverRequestScreenState();
// }
//
// class _ParcelDriverRequestScreenState
//     extends State<ParcelDriverRequestScreen> with TickerProviderStateMixin {
//   late AnimationController _pulseCtrl;
//   late AnimationController _dotCtrl;
//   int _dotCount = 0;
//   Timer? _autoNav;
//
//   @override
//   void initState() {
//     super.initState();
//
//     _pulseCtrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 2000),
//     )..repeat();
//
//     _dotCtrl = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 550),
//     )
//       ..addStatusListener((s) {
//         if (s == AnimationStatus.completed) {
//           if (mounted) setState(() => _dotCount = (_dotCount + 1) % 4);
//           _dotCtrl.reset();
//           _dotCtrl.forward();
//         }
//       })
//       ..forward();
//
//     // Auto-navigate after 5 s to simulate drivers arriving
//     _autoNav = Timer(const Duration(seconds: 5), () {
//       if (mounted) {
//         Navigator.pushReplacementNamed(
//             context, ParcelRoutes.driverOffers);
//       }
//     });
//   }
//
//   @override
//   void dispose() {
//     _pulseCtrl.dispose();
//     _dotCtrl.dispose();
//     _autoNav?.cancel();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final bg   = Theme.of(context).scaffoldBackgroundColor;
//     final card = Theme.of(context).cardColor;
//     final t1   = Theme.of(context).colorScheme.onSurface;
//     final t2   = t1.withOpacity(0.5);
//     final dots = '.' * _dotCount;
//
//     return Scaffold(
//       backgroundColor: bg,
//       body: SafeArea(
//         child: Column(
//           children: [
//             // Top bar
//             Padding(
//               padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
//               child: Row(children: [
//                 Expanded(
//                   child: Text('Finding Driver',
//                       style: TextStyle(
//                           color: t1,
//                           fontWeight: FontWeight.w800,
//                           fontSize: 20)),
//                 ),
//                 TextButton(
//                   onPressed: () => Navigator.pushNamed(
//                       context, ParcelRoutes.cancelReason),
//                   style: TextButton.styleFrom(
//                     foregroundColor: Colors.redAccent,
//                   ),
//                   child: const Text('Cancel Request',
//                       style: TextStyle(
//                           color: Colors.redAccent,
//                           fontWeight: FontWeight.w700)),
//                 ),
//               ]),
//             ),
//
//             // Pulse area
//             Expanded(
//               child: Center(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     // Animated pulse rings
//                     AnimatedBuilder(
//                       animation: _pulseCtrl,
//                       builder: (_, child) => SizedBox(
//                         width: 260,
//                         height: 260,
//                         child: Stack(
//                             alignment: Alignment.center,
//                             children: [
//                               _pulse(_pulseCtrl.value, 130, 0.04),
//                               _pulse(
//                                   (_pulseCtrl.value + 0.33) % 1.0,
//                                   110,
//                                   0.07),
//                               _pulse(
//                                   (_pulseCtrl.value + 0.66) % 1.0,
//                                   90,
//                                   0.10),
//                               // Center icon
//                               Container(
//                                 width: 88,
//                                 height: 88,
//                                 decoration: BoxDecoration(
//                                   color: kParcelPrimary,
//                                   shape: BoxShape.circle,
//                                   boxShadow: [
//                                     BoxShadow(
//                                       color: kParcelPrimary.withOpacity(0.35),
//                                       blurRadius: 20,
//                                       spreadRadius: 4,
//                                     )
//                                   ],
//                                 ),
//                                 child: const Icon(
//                                     Icons.local_shipping_rounded,
//                                     color: Colors.white,
//                                     size: 40),
//                               ),
//                             ]),
//                       ),
//                     ),
//
//                     const SizedBox(height: 10),
//                     Text('Searching for drivers$dots',
//                         style: TextStyle(
//                             color: t1,
//                             fontSize: 19,
//                             fontWeight: FontWeight.w700)),
//                     const SizedBox(height: 6),
//                     Text('Please wait while we find nearby drivers',
//                         style: TextStyle(color: t2, fontSize: 13)),
//                     const SizedBox(height: 32),
//
//                     // Info card
//                     Padding(
//                       padding:
//                       const EdgeInsets.symmetric(horizontal: 30),
//                       child: ParcelSectionCard(
//                         child: Column(children: const [
//                           ParcelSummaryRow(
//                               label: 'Your Offer', value: '₹120'),
//                           SizedBox(height: 10),
//                           ParcelSummaryRow(
//                               label: 'Route',
//                               value: 'Anna Nagar → T. Nagar'),
//                           SizedBox(height: 10),
//                           ParcelSummaryRow(
//                               label: 'Vehicle', value: 'Bike'),
//                           SizedBox(height: 10),
//                           ParcelSummaryRow(
//                               label: 'Schedule', value: 'Send Now'),
//                         ]),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//
//             // Bottom stats strip
//             Container(
//               color: card,
//               padding: const EdgeInsets.symmetric(
//                   horizontal: 24, vertical: 18),
//               child: Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceAround,
//                   children: [
//                     _StatChip(label: 'Nearby',       value: '12 drivers', t1: t1, t2: t2),
//                     Container(width: 1, height: 32, color: Theme.of(context).dividerColor),
//                     _StatChip(label: 'Avg Response', value: '~2 min',     t1: t1, t2: t2),
//                     Container(width: 1, height: 32, color: Theme.of(context).dividerColor),
//                     _StatChip(label: 'Status', value: 'Searching',
//                         t1: kParcelPrimary, t2: t2),
//                   ]),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _pulse(double t, double maxR, double maxOpacity) {
//     final r = maxR * t;
//     return Container(
//       width: r * 2,
//       height: r * 2,
//       decoration: BoxDecoration(
//         shape: BoxShape.circle,
//         color: kParcelPrimary.withOpacity(maxOpacity * (1 - t)),
//       ),
//     );
//   }
// }
//
// class _StatChip extends StatelessWidget {
//   final String label;
//   final String value;
//   final Color t1;
//   final Color t2;
//   const _StatChip(
//       {required this.label,
//         required this.value,
//         required this.t1,
//         required this.t2});
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(children: [
//       Text(value,
//           style: TextStyle(
//               color: t1, fontWeight: FontWeight.w700, fontSize: 13)),
//       const SizedBox(height: 2),
//       Text(label,
//           style: TextStyle(
//               color: t2.withOpacity(0.6), fontSize: 11)),
//     ]);
//   }
// }