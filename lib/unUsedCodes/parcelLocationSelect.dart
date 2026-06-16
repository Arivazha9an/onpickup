// // lib/customer/view/Parcel/parcel_location_select.dart
//
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// import 'model.dart';
//
//
// class ParcelLocationSelectScreen extends StatefulWidget {
//   final ParcelLocationArgs? args;
//   const ParcelLocationSelectScreen({super.key, this.args});
//
//   @override
//   State<ParcelLocationSelectScreen> createState() =>
//       _ParcelLocationSelectScreenState();
// }
//
// class _ParcelLocationSelectScreenState
//     extends State<ParcelLocationSelectScreen> {
//   final _ctrl = TextEditingController();
//   int _selectedSuggestion = -1;
//
//   static const _suggestions = [
//     _Suggestion(
//       name: 'Current Location',
//       sub: 'Use GPS location',
//       icon: Icons.my_location_rounded,
//       isGps: true,
//     ),
//     _Suggestion(
//       name: 'Anna Nagar, Chennai',
//       sub: 'Chennai, Tamil Nadu',
//       icon: Icons.location_on_rounded,
//     ),
//     _Suggestion(
//       name: 'T. Nagar, Chennai',
//       sub: 'Chennai, Tamil Nadu',
//       icon: Icons.location_on_rounded,
//     ),
//     _Suggestion(
//       name: 'Velachery, Chennai',
//       sub: 'Chennai, Tamil Nadu',
//       icon: Icons.location_on_rounded,
//     ),
//     _Suggestion(
//       name: 'OMR, Chennai',
//       sub: 'Old Mahabalipuram Road',
//       icon: Icons.location_on_rounded,
//     ),
//     _Suggestion(
//       name: 'Tambaram',
//       sub: 'Chennai, Tamil Nadu',
//       icon: Icons.location_on_rounded,
//     ),
//     _Suggestion(
//       name: 'Guindy, Chennai',
//       sub: 'Chennai, Tamil Nadu',
//       icon: Icons.location_on_rounded,
//     ),
//     _Suggestion(
//       name: 'Adyar, Chennai',
//       sub: 'Chennai, Tamil Nadu',
//       icon: Icons.location_on_rounded,
//     ),
//   ];
//
//   bool get _isPickup => widget.args?.isPickup ?? true;
//
//   @override
//   void dispose() {
//     _ctrl.dispose();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final bg      = Theme.of(context).scaffoldBackgroundColor;
//     final card    = Theme.of(context).cardColor;
//     final divider = Theme.of(context).dividerColor;
//     final t1      = Theme.of(context).colorScheme.onSurface;
//     final t2      = t1.withOpacity(0.5);
//
//     final accentColor =
//     _isPickup ? kParcelPrimary : Colors.redAccent;
//     final title = _isPickup ? 'Pickup Location' : 'Drop Location';
//
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: ParcelAppBar(title: title),
//       body: Column(
//         children: [
//           // Search bar
//           Padding(
//             padding:
//             const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
//             child: Container(
//               decoration: BoxDecoration(
//                   color: card,
//                   borderRadius: BorderRadius.circular(14),
//                   border: Border.all(color: divider)),
//               padding:
//               const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
//               child: Row(children: [
//                 Icon(Icons.search_rounded, color: t2),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: TextField(
//                     controller: _ctrl,
//                     style: TextStyle(color: t1),
//                     autofocus: true,
//                     onChanged: (_) => setState(() {}),
//                     decoration: InputDecoration(
//                       hintText: 'Search location...',
//                       hintStyle: TextStyle(color: t2),
//                       border: InputBorder.none,
//                       isDense: true,
//                       contentPadding:
//                       const EdgeInsets.symmetric(vertical: 14),
//                     ),
//                   ),
//                 ),
//                 if (_ctrl.text.isNotEmpty)
//                   GestureDetector(
//                     onTap: () {
//                       _ctrl.clear();
//                       setState(() {});
//                     },
//                     child:
//                     Icon(Icons.close_rounded, color: t2, size: 20),
//                   ),
//               ]),
//             ),
//           ),
//
//           // Map placeholder
//           Container(
//             height: 170,
//             margin:
//             const EdgeInsets.symmetric(horizontal: 20),
//             decoration: BoxDecoration(
//               color: card,
//               borderRadius: BorderRadius.circular(16),
//               border: Border.all(color: divider),
//             ),
//             child: Stack(
//               children: [
//                 Center(
//                   child: Column(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Icon(Icons.pin_drop_rounded,
//                             color: accentColor, size: 36),
//                         const SizedBox(height: 8),
//                         Text('Tap on map to pin location',
//                             style: TextStyle(color: t2, fontSize: 13)),
//                       ]),
//                 ),
//                 // My location button
//                 Positioned(
//                   bottom: 12,
//                   right: 12,
//                   child: GestureDetector(
//                     onTap: () {
//                       HapticFeedback.lightImpact();
//                       setState(
//                               () => _selectedSuggestion = 0);
//                     },
//                     child: Container(
//                       padding: const EdgeInsets.all(10),
//                       decoration: BoxDecoration(
//                         color: kParcelPrimary,
//                         borderRadius: BorderRadius.circular(12),
//                         boxShadow: [
//                           BoxShadow(
//                             color: kParcelPrimary.withOpacity(0.3),
//                             blurRadius: 8,
//                             offset: const Offset(0, 3),
//                           )
//                         ],
//                       ),
//                       child: const Icon(Icons.my_location_rounded,
//                           color: Colors.white, size: 20),
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           const SizedBox(height: 14),
//
//           // Section label
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 20),
//             child: Row(children: [
//               Container(
//                 padding: const EdgeInsets.all(6),
//                 decoration: BoxDecoration(
//                   color: accentColor.withOpacity(0.1),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: Icon(Icons.history_rounded,
//                     color: accentColor, size: 14),
//               ),
//               const SizedBox(width: 8),
//               Text('Suggestions',
//                   style: TextStyle(
//                       color: t2,
//                       fontSize: 12,
//                       fontWeight: FontWeight.w600)),
//             ]),
//           ),
//           const SizedBox(height: 8),
//
//           // Suggestions list
//           Expanded(
//             child: ListView.separated(
//               padding:
//               const EdgeInsets.symmetric(horizontal: 20),
//               itemCount: _suggestions.length,
//               separatorBuilder: (_, __) =>
//                   Divider(color: divider, height: 1),
//               itemBuilder: (_, i) {
//                 final s   = _suggestions[i];
//                 final sel = _selectedSuggestion == i;
//                 final ic  = s.isGps ? accentColor : Colors.redAccent;
//                 return ListTile(
//                   contentPadding: const EdgeInsets.symmetric(
//                       horizontal: 0, vertical: 4),
//                   leading: Container(
//                     padding: const EdgeInsets.all(8),
//                     decoration: BoxDecoration(
//                       color: ic.withOpacity(0.12),
//                       borderRadius: BorderRadius.circular(10),
//                     ),
//                     child: Icon(s.icon, color: ic, size: 20),
//                   ),
//                   title: Text(s.name,
//                       style: TextStyle(
//                           color: t1,
//                           fontWeight: FontWeight.w600,
//                           fontSize: 14)),
//                   subtitle: Text(s.sub,
//                       style: TextStyle(color: t2, fontSize: 12)),
//                   trailing: sel
//                       ? const Icon(Icons.check_circle_rounded,
//                       color: kParcelPrimary)
//                       : null,
//                   onTap: () {
//                     HapticFeedback.selectionClick();
//                     setState(() => _selectedSuggestion = i);
//                     Future.delayed(
//                         const Duration(milliseconds: 300),
//                             () => Navigator.pop(context, s.name));
//                   },
//                 );
//               },
//             ),
//           ),
//
//           Padding(
//             padding: const EdgeInsets.all(20),
//             child: ParcelOrangeButton(
//               label: 'Confirm Location',
//               enabled: _selectedSuggestion >= 0,
//               onTap: () => Navigator.pop(
//                   context,
//                   _selectedSuggestion >= 0
//                       ? _suggestions[_selectedSuggestion].name
//                       : null),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
//
// class _Suggestion {
//   final String name;
//   final String sub;
//   final IconData icon;
//   final bool isGps;
//   const _Suggestion({
//     required this.name,
//     required this.sub,
//     required this.icon,
//     this.isGps = false,
//   });
// }