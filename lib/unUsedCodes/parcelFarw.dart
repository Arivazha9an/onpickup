// // lib/customer/view/Parcel/parcel_fare.dart
//
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// import 'model.dart';
//
//
// class ParcelFareScreen extends StatefulWidget {
//   const ParcelFareScreen({super.key});
//
//   @override
//   State<ParcelFareScreen> createState() => _ParcelFareScreenState();
// }
//
// class _ParcelFareScreenState extends State<ParcelFareScreen> {
//   static const double _minFare = 60;
//   static const double _maxFare = 300;
//   double _currentFare = 120;
//
//   static const _quickFares = [80, 100, 120, 150, 180, 200];
//
//   @override
//   Widget build(BuildContext context) {
//     final bg   = Theme.of(context).scaffoldBackgroundColor;
//     final card = Theme.of(context).cardColor;
//     final t1   = Theme.of(context).colorScheme.onSurface;
//     final t2   = t1.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: ParcelAppBar(title: 'Set Your Fare'),
//       body: Padding(
//         padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text('Offer your price',
//                 style: TextStyle(
//                     color: t1, fontSize: 18, fontWeight: FontWeight.w700)),
//             const SizedBox(height: 4),
//             Text(
//                 'Drivers will accept or counter-offer. Set a fair price to get faster response.',
//                 style: TextStyle(color: t2, fontSize: 13)),
//             const SizedBox(height: 30),
//
//             // Big fare display
//             Center(
//               child: Column(children: [
//                 TweenAnimationBuilder<double>(
//                   tween: Tween(begin: _currentFare, end: _currentFare),
//                   duration: const Duration(milliseconds: 200),
//                   builder: (_, val, __) => Text(
//                     '₹${val.toStringAsFixed(0)}',
//                     style: const TextStyle(
//                       color: kParcelPrimary,
//                       fontSize: 56,
//                       fontWeight: FontWeight.w900,
//                       letterSpacing: -1,
//                     ),
//                   ),
//                 ),
//                 Text('Your offer price',
//                     style: TextStyle(color: t2, fontSize: 14)),
//               ]),
//             ),
//             const SizedBox(height: 24),
//
//             // Slider
//             ParcelSectionCard(
//               child: Column(children: [
//                 Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       Text('Min: ₹${_minFare.toStringAsFixed(0)}',
//                           style: TextStyle(color: t2, fontSize: 12)),
//                       Text('Max: ₹${_maxFare.toStringAsFixed(0)}',
//                           style: TextStyle(color: t2, fontSize: 12)),
//                     ]),
//                 const SizedBox(height: 6),
//                 SliderTheme(
//                   data: SliderThemeData(
//                     activeTrackColor: kParcelPrimary,
//                     inactiveTrackColor: kParcelPrimary.withOpacity(0.2),
//                     thumbColor: kParcelPrimary,
//                     overlayColor: kParcelPrimary.withOpacity(0.15),
//                     thumbShape: const RoundSliderThumbShape(
//                         enabledThumbRadius: 12),
//                     trackHeight: 4,
//                   ),
//                   child: Slider(
//                     value: _currentFare,
//                     min: _minFare,
//                     max: _maxFare,
//                     divisions: ((_maxFare - _minFare) / 10).round(),
//                     onChanged: (v) {
//                       HapticFeedback.selectionClick();
//                       setState(() => _currentFare = v);
//                     },
//                   ),
//                 ),
//               ]),
//             ),
//             const SizedBox(height: 16),
//
//             // Quick fare chips
//             Text('Quick Select',
//                 style: TextStyle(color: t2, fontSize: 13)),
//             const SizedBox(height: 10),
//             Wrap(
//               spacing: 10,
//               runSpacing: 8,
//               children: _quickFares.map((f) {
//                 final sel = (_currentFare - f).abs() < 1;
//                 return GestureDetector(
//                   onTap: () {
//                     HapticFeedback.selectionClick();
//                     setState(() => _currentFare = f.toDouble());
//                   },
//                   child: AnimatedContainer(
//                     duration: const Duration(milliseconds: 150),
//                     padding: const EdgeInsets.symmetric(
//                         horizontal: 16, vertical: 9),
//                     decoration: BoxDecoration(
//                       color: sel ? kParcelPrimary : card,
//                       borderRadius: BorderRadius.circular(20),
//                       border: Border.all(
//                           color: sel
//                               ? kParcelPrimary
//                               : Theme.of(context).dividerColor),
//                     ),
//                     child: Text('₹$f',
//                         style: TextStyle(
//                             color: sel ? Colors.white : t1,
//                             fontSize: 13,
//                             fontWeight: FontWeight.w700)),
//                   ),
//                 );
//               }).toList(),
//             ),
//             const SizedBox(height: 20),
//
//             // Trip summary
//             ParcelSectionCard(
//               child: Column(children: const [
//                 ParcelSummaryRow(label: 'Route',    value: 'Anna Nagar → T. Nagar'),
//                 SizedBox(height: 10),
//                 ParcelSummaryRow(label: 'Distance', value: '8.5 km'),
//                 SizedBox(height: 10),
//                 ParcelSummaryRow(label: 'Vehicle',  value: 'Bike'),
//                 SizedBox(height: 10),
//                 ParcelSummaryRow(label: 'Parcel',   value: 'Electronics'),
//               ]),
//             ),
//
//             const Spacer(),
//             ParcelOrangeButton(
//               label: 'Find Drivers  →',
//               onTap: () => Navigator.pushNamed(
//                   context, ParcelRoutes.driverRequest),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }