// // lib/customer/view/Parcel/parcel_type_select.dart
//
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// import 'model.dart';
//
//
// class ParcelTypeScreen extends StatefulWidget {
//   const ParcelTypeScreen({super.key});
//
//   @override
//   State<ParcelTypeScreen> createState() => _ParcelTypeScreenState();
// }
//
// class _ParcelTypeScreenState extends State<ParcelTypeScreen> {
//   int _selected = 0;
//   final _weightCtrl = TextEditingController();
//
//   static const _types = [
//     _ParcelType(emoji: '📱', name: 'Electronics', color: Color(0xFF3B82F6)),
//     _ParcelType(emoji: '👗', name: 'Clothing',    color: Color(0xFFA855F7)),
//     _ParcelType(emoji: '🍱', name: 'Food',        color: Color(0xFFFF7A00)),
//     _ParcelType(emoji: '💊', name: 'Medicine',    color: Color(0xFF22C55E)),
//     _ParcelType(emoji: '📄', name: 'Documents',   color: Color(0xFFEF4444)),
//     _ParcelType(emoji: '🎁', name: 'Gift',        color: Color(0xFFEC4899)),
//     _ParcelType(emoji: '🏺', name: 'Fragile',     color: Color(0xFFF59E0B)),
//     _ParcelType(emoji: '📦', name: 'Others',      color: Color(0xFF6B7280)),
//   ];
//
//   @override
//   void dispose() {
//     _weightCtrl.dispose();
//     super.dispose();
//   }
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
//       appBar: ParcelAppBar(title: 'Parcel Type'),
//       body: Padding(
//         padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text('What are you sending?',
//                 style: TextStyle(
//                     color: t1, fontSize: 18, fontWeight: FontWeight.w700)),
//             const SizedBox(height: 4),
//             Text('Select the category that fits best',
//                 style: TextStyle(color: t2, fontSize: 13)),
//             const SizedBox(height: 20),
//
//             Expanded(
//               child: GridView.builder(
//                 itemCount: _types.length,
//                 gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
//                   crossAxisCount: 4,
//                   crossAxisSpacing: 10,
//                   mainAxisSpacing: 10,
//                   childAspectRatio: 0.85,
//                 ),
//                 itemBuilder: (_, i) {
//                   final t   = _types[i];
//                   final sel = _selected == i;
//                   return GestureDetector(
//                     onTap: () {
//                       HapticFeedback.selectionClick();
//                       setState(() => _selected = i);
//                     },
//                     child: AnimatedContainer(
//                       duration: const Duration(milliseconds: 180),
//                       decoration: BoxDecoration(
//                         color: sel
//                             ? t.color.withOpacity(0.12)
//                             : card,
//                         borderRadius: BorderRadius.circular(16),
//                         border: Border.all(
//                           color: sel ? t.color : Theme.of(context).dividerColor,
//                           width: sel ? 2 : 1,
//                         ),
//                       ),
//                       child: Column(
//                         mainAxisAlignment: MainAxisAlignment.center,
//                         children: [
//                           Text(t.emoji,
//                               style: const TextStyle(fontSize: 26)),
//                           const SizedBox(height: 6),
//                           Text(t.name,
//                               style: TextStyle(
//                                   color: t1,
//                                   fontSize: 11,
//                                   fontWeight: FontWeight.w600),
//                               textAlign: TextAlign.center,
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis),
//                         ],
//                       ),
//                     ),
//                   );
//                 },
//               ),
//             ),
//
//             const SizedBox(height: 12),
//
//             // Weight input
//             Container(
//               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
//               decoration: BoxDecoration(
//                 color: card,
//                 borderRadius: BorderRadius.circular(14),
//                 border: Border.all(color: Theme.of(context).dividerColor),
//               ),
//               child: Row(children: [
//                 Icon(Icons.scale_rounded, color: kParcelPrimary, size: 22),
//                 const SizedBox(width: 12),
//                 Expanded(
//                   child: TextField(
//                     controller: _weightCtrl,
//                     style: TextStyle(color: t1),
//                     keyboardType:
//                     const TextInputType.numberWithOptions(decimal: true),
//                     decoration: InputDecoration(
//                       hintText: 'Approx. weight (kg)',
//                       hintStyle: TextStyle(color: t2, fontSize: 14),
//                       border: InputBorder.none,
//                       isDense: true,
//                       contentPadding:
//                       const EdgeInsets.symmetric(vertical: 14),
//                     ),
//                   ),
//                 ),
//                 Text('kg', style: TextStyle(color: t2, fontSize: 13)),
//               ]),
//             ),
//
//             const SizedBox(height: 16),
//             ParcelOrangeButton(
//               label: 'Continue  →',
//               onTap: () =>
//                   Navigator.pushNamed(context, ParcelRoutes.routeSelect),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
//
// class _ParcelType {
//   final String emoji;
//   final String name;
//   final Color color;
//   const _ParcelType({
//     required this.emoji,
//     required this.name,
//     required this.color,
//   });
// }