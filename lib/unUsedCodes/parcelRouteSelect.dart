// // lib/customer/view/Parcel/parcel_route_select.dart
//
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// import 'model.dart';
//
//
// // ═════════════════════════════════════════════════════════════════════════════
// // ROUTE SELECT  (City-to-City / Intercity)
// // ═════════════════════════════════════════════════════════════════════════════
//
// class ParcelRouteSelectScreen extends StatefulWidget {
//   const ParcelRouteSelectScreen({super.key});
//
//   @override
//   State<ParcelRouteSelectScreen> createState() =>
//       _ParcelRouteSelectScreenState();
// }
//
// class _ParcelRouteSelectScreenState
//     extends State<ParcelRouteSelectScreen> {
//   int _routeType = 0; // 0 = city, 1 = intercity
//
//   // Hold selected addresses for display
//   String _pickupAddr  = '';
//   String _dropAddr    = '';
//
//   @override
//   Widget build(BuildContext context) {
//     final bg      = Theme.of(context).scaffoldBackgroundColor;
//     final card    = Theme.of(context).cardColor;
//     final divider = Theme.of(context).dividerColor;
//     final t1      = Theme.of(context).colorScheme.onSurface;
//     final t2      = t1.withOpacity(0.5);
//
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: ParcelAppBar(title: 'Route Type'),
//       body: Padding(
//         padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text('Choose Route Type',
//                 style: TextStyle(
//                     color: t1, fontSize: 18, fontWeight: FontWeight.w700)),
//             const SizedBox(height: 4),
//             Text('Select how far you want to send',
//                 style: TextStyle(color: t2, fontSize: 13)),
//             const SizedBox(height: 20),
//
//             // Toggle tabs
//             Container(
//               decoration: BoxDecoration(
//                   color: card, borderRadius: BorderRadius.circular(14)),
//               padding: const EdgeInsets.all(4),
//               child: Row(children: [
//                 _RouteTab(
//                   label: 'City to City',
//                   icon: Icons.location_city_rounded,
//                   selected: _routeType == 0,
//                   onTap: () => setState(() => _routeType = 0),
//                 ),
//                 const SizedBox(width: 4),
//                 _RouteTab(
//                   label: 'Intercity',
//                   icon: Icons.route_rounded,
//                   selected: _routeType == 1,
//                   onTap: () => setState(() => _routeType = 1),
//                 ),
//               ]),
//             ),
//             const SizedBox(height: 20),
//
//             // Location picker card
//             ParcelSectionCard(
//               child: Column(children: [
//                 // Pickup
//                 _LocationPickerRow(
//                   icon: Icons.my_location_rounded,
//                   iconColor: kParcelPrimary,
//                   label: 'Pickup Location',
//                   value: _pickupAddr.isEmpty
//                       ? 'Use Current Location'
//                       : _pickupAddr,
//                   t1: t1,
//                   t2: t2,
//                   onTap: () async {
//                     await Navigator.pushNamed(
//                       context,
//                       ParcelRoutes.locationSelect,
//                       arguments:
//                       const ParcelLocationArgs(isPickup: true),
//                     );
//                     // In real app read from a shared state/controller
//                     setState(() => _pickupAddr = 'Current Location');
//                   },
//                 ),
//                 Divider(color: divider, height: 24),
//                 // Drop
//                 _LocationPickerRow(
//                   icon: Icons.location_on_rounded,
//                   iconColor: Colors.redAccent,
//                   label: 'Drop Location',
//                   value: _dropAddr.isEmpty
//                       ? 'Where to deliver?'
//                       : _dropAddr,
//                   t1: t1,
//                   t2: t2,
//                   onTap: () async {
//                     await Navigator.pushNamed(
//                       context,
//                       ParcelRoutes.locationSelect,
//                       arguments:
//                       const ParcelLocationArgs(isPickup: false),
//                     );
//                     setState(() => _dropAddr = 'Selected Location');
//                   },
//                 ),
//                 if (_routeType == 1) ...[
//                   Divider(color: divider, height: 24),
//                   _LocationPickerRow(
//                     icon: Icons.location_searching_rounded,
//                     iconColor: Colors.blueAccent,
//                     label: 'Destination City',
//                     value: 'Select city',
//                     t1: t1,
//                     t2: t2,
//                     onTap: () {},
//                   ),
//                 ],
//               ]),
//             ),
//             const SizedBox(height: 14),
//
//             if (_routeType == 1)
//               ParcelSectionCard(
//                 child: Row(children: [
//                   const Icon(Icons.info_outline_rounded,
//                       color: kParcelPrimary, size: 20),
//                   const SizedBox(width: 12),
//                   Expanded(
//                     child: Text(
//                         'Intercity delivery may take 1–3 business days depending on distance.',
//                         style: TextStyle(color: t2, fontSize: 13)),
//                   ),
//                 ]),
//               ),
//
//             const Spacer(),
//             ParcelOrangeButton(
//               label: 'Confirm Route  →',
//               onTap: () =>
//                   Navigator.pushNamed(context, ParcelRoutes.schedule),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _RouteTab extends StatelessWidget {
//   final String label;
//   final IconData icon;
//   final bool selected;
//   final VoidCallback onTap;
//   const _RouteTab({
//     required this.label,
//     required this.icon,
//     required this.selected,
//     required this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     final t1 = Theme.of(context).colorScheme.onSurface;
//     return Expanded(
//       child: GestureDetector(
//         onTap: () {
//           HapticFeedback.selectionClick();
//           onTap();
//         },
//         child: AnimatedContainer(
//           duration: const Duration(milliseconds: 180),
//           padding: const EdgeInsets.symmetric(vertical: 12),
//           decoration: BoxDecoration(
//             color: selected ? kParcelPrimary : Colors.transparent,
//             borderRadius: BorderRadius.circular(10),
//           ),
//           child: Row(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 Icon(icon,
//                     color: selected ? Colors.white : t1.withOpacity(0.45),
//                     size: 18),
//                 const SizedBox(width: 6),
//                 Text(label,
//                     style: TextStyle(
//                         color: selected
//                             ? Colors.white
//                             : t1.withOpacity(0.45),
//                         fontWeight: FontWeight.w600,
//                         fontSize: 13)),
//               ]),
//         ),
//       ),
//     );
//   }
// }
//
// class _LocationPickerRow extends StatelessWidget {
//   final IconData icon;
//   final Color iconColor;
//   final String label;
//   final String value;
//   final Color t1;
//   final Color t2;
//   final VoidCallback onTap;
//
//   const _LocationPickerRow({
//     required this.icon,
//     required this.iconColor,
//     required this.label,
//     required this.value,
//     required this.t1,
//     required this.t2,
//     required this.onTap,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Row(children: [
//         Container(
//           padding: const EdgeInsets.all(8),
//           decoration: BoxDecoration(
//               color: iconColor.withOpacity(0.12),
//               borderRadius: BorderRadius.circular(10)),
//           child: Icon(icon, color: iconColor, size: 18),
//         ),
//         const SizedBox(width: 14),
//         Expanded(
//           child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(label, style: TextStyle(color: t2, fontSize: 12)),
//                 const SizedBox(height: 2),
//                 Text(value,
//                     style: TextStyle(
//                         color: t1,
//                         fontWeight: FontWeight.w600,
//                         fontSize: 14),
//                     maxLines: 1,
//                     overflow: TextOverflow.ellipsis),
//               ]),
//         ),
//         Icon(Icons.chevron_right_rounded, color: t2),
//       ]),
//     );
//   }
// }