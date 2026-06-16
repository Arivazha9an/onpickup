// // lib/customer/view/Parcel/parcel_vehicle_select.dart
//
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// import 'model.dart';
//
//
// class ParcelVehicleSelectScreen extends StatefulWidget {
//   const ParcelVehicleSelectScreen({super.key});
//
//   @override
//   State<ParcelVehicleSelectScreen> createState() =>
//       _ParcelVehicleSelectScreenState();
// }
//
// class _ParcelVehicleSelectScreenState
//     extends State<ParcelVehicleSelectScreen> {
//   int _selected = 0;
//
//   static const _vehicles = [
//     _Vehicle(
//       icon: Icons.two_wheeler_rounded,
//       name: 'Bike',
//       desc: 'Up to 10 kg',
//       tag: 'Fastest',
//       tagColor: Color(0xFF22C55E),
//     ),
//     _Vehicle(
//       icon: Icons.directions_car_rounded,
//       name: 'Car',
//       desc: 'Up to 30 kg',
//       tag: 'Popular',
//       tagColor: Color(0xFF3B82F6),
//     ),
//     _Vehicle(
//       icon: Icons.airport_shuttle_rounded,
//       name: 'Van',
//       desc: 'Up to 100 kg',
//       tag: '',
//       tagColor: Colors.transparent,
//     ),
//     _Vehicle(
//       icon: Icons.local_shipping_rounded,
//       name: 'Truck',
//       desc: 'Up to 500 kg',
//       tag: 'Heavy',
//       tagColor: Color(0xFFF59E0B),
//     ),
//   ];
//
//   @override
//   Widget build(BuildContext context) {
//     final w  = MediaQuery.of(context).size.width;
//     final bg = Theme.of(context).scaffoldBackgroundColor;
//     final t1 = Theme.of(context).colorScheme.onSurface;
//     final t2 = t1.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: ParcelAppBar(title: 'Select Vehicle'),
//       body: Padding(
//         padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text('What vehicle do you need?',
//                 style: TextStyle(
//                     color: t1, fontSize: 18, fontWeight: FontWeight.w700)),
//             const SizedBox(height: 4),
//             Text('Based on parcel size and weight',
//                 style: TextStyle(color: t2, fontSize: 13)),
//             const SizedBox(height: 20),
//
//             Expanded(
//               child: GridView.builder(
//                 itemCount: _vehicles.length,
//                 gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                   crossAxisCount: 2,
//                   crossAxisSpacing: 14,
//                   mainAxisSpacing: 14,
//                   childAspectRatio: 1.05,
//                 ),
//                 itemBuilder: (_, i) {
//                   final v   = _vehicles[i];
//                   final sel = _selected == i;
//                   return GestureDetector(
//                     onTap: () {
//                       HapticFeedback.selectionClick();
//                       setState(() => _selected = i);
//                     },
//                     child: AnimatedContainer(
//                       duration: const Duration(milliseconds: 200),
//                       decoration: BoxDecoration(
//                         color: sel
//                             ? kParcelPrimary.withOpacity(0.10)
//                             : Theme.of(context).cardColor,
//                         borderRadius: BorderRadius.circular(20),
//                         border: Border.all(
//                           color: sel ? kParcelPrimary : Theme.of(context).dividerColor,
//                           width: sel ? 2 : 1,
//                         ),
//                       ),
//                       child: Stack(
//                         children: [
//                           Center(
//                             child: Column(
//                               mainAxisSize: MainAxisSize.min,
//                               children: [
//                                 AnimatedContainer(
//                                   duration: const Duration(milliseconds: 200),
//                                   padding: const EdgeInsets.all(14),
//                                   decoration: BoxDecoration(
//                                     color: sel
//                                         ? kParcelPrimary.withOpacity(0.15)
//                                         : t2.withOpacity(0.08),
//                                     shape: BoxShape.circle,
//                                   ),
//                                   child: Icon(v.icon,
//                                       color: sel ? kParcelPrimary : t2,
//                                       size: 36),
//                                 ),
//                                 const SizedBox(height: 12),
//                                 Text(v.name,
//                                     style: TextStyle(
//                                         color: t1,
//                                         fontWeight: FontWeight.w700,
//                                         fontSize: 15)),
//                                 const SizedBox(height: 4),
//                                 Text(v.desc,
//                                     style: TextStyle(color: t2, fontSize: 12)),
//                               ],
//                             ),
//                           ),
//                           if (v.tag.isNotEmpty)
//                             Positioned(
//                               top: 10,
//                               right: 10,
//                               child: Container(
//                                 padding: const EdgeInsets.symmetric(
//                                     horizontal: 8, vertical: 3),
//                                 decoration: BoxDecoration(
//                                   color: v.tagColor,
//                                   borderRadius: BorderRadius.circular(6),
//                                 ),
//                                 child: Text(v.tag,
//                                     style: const TextStyle(
//                                         color: Colors.white,
//                                         fontSize: 10,
//                                         fontWeight: FontWeight.w700)),
//                               ),
//                             ),
//                           if (sel)
//                             Positioned(
//                               top: 10,
//                               left: 10,
//                               child: Container(
//                                 width: 20,
//                                 height: 20,
//                                 decoration: const BoxDecoration(
//                                   color: kParcelPrimary,
//                                   shape: BoxShape.circle,
//                                 ),
//                                 child: const Icon(Icons.check,
//                                     color: Colors.white, size: 13),
//                               ),
//                             ),
//                         ],
//                       ),
//                     ),
//                   );
//                 },
//               ),
//             ),
//
//             ParcelOrangeButton(
//               label: 'Continue  →',
//               onTap: () => Navigator.pushNamed(
//                   context, ParcelRoutes.parcelType),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _Vehicle {
//   final IconData icon;
//   final String name;
//   final String desc;
//   final String tag;
//   final Color tagColor;
//   const _Vehicle({
//     required this.icon,
//     required this.name,
//     required this.desc,
//     required this.tag,
//     required this.tagColor,
//   });
// }