// // lib/customer/view/Parcel/parcel_cancel_reason.dart
//
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
//
// import 'model.dart';
//
//
// class ParcelCancelReasonScreen extends StatefulWidget {
//   const ParcelCancelReasonScreen({super.key});
//
//   @override
//   State<ParcelCancelReasonScreen> createState() =>
//       _ParcelCancelReasonScreenState();
// }
//
// class _ParcelCancelReasonScreenState
//     extends State<ParcelCancelReasonScreen> {
//   int _selected = -1;
//   final _ctrl = TextEditingController();
//
//   static const _reasons = [
//     'Changed my mind',
//     'Driver is taking too long',
//     'Found another delivery option',
//     'Wrong pickup / drop location entered',
//     'Price is too high',
//     'Emergency / urgent change of plans',
//     'Parcel no longer needs to be sent',
//     'Other reason',
//   ];
//
//   bool get _isOther => _selected == _reasons.length - 1;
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
//     return Scaffold(
//       backgroundColor: bg,
//       appBar: ParcelAppBar(title: 'Cancel Request'),
//       body: Column(
//         children: [
//           Expanded(
//             child: SingleChildScrollView(
//               padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   // Warning banner
//                   Container(
//                     padding: const EdgeInsets.all(14),
//                     decoration: BoxDecoration(
//                       color: Colors.redAccent.withOpacity(0.08),
//                       borderRadius: BorderRadius.circular(12),
//                       border: Border.all(
//                           color: Colors.redAccent.withOpacity(0.25)),
//                     ),
//                     child: Row(children: [
//                       const Icon(Icons.warning_amber_rounded,
//                           color: Colors.redAccent, size: 20),
//                       const SizedBox(width: 10),
//                       Expanded(
//                         child: Text(
//                           'Frequent cancellations may affect your account standing.',
//                           style: TextStyle(
//                               color: Colors.redAccent.withOpacity(0.9),
//                               fontSize: 12),
//                         ),
//                       ),
//                     ]),
//                   ),
//                   const SizedBox(height: 20),
//
//                   Text('Why are you cancelling?',
//                       style: TextStyle(
//                           color: t1,
//                           fontSize: 16,
//                           fontWeight: FontWeight.w700)),
//                   const SizedBox(height: 14),
//
//                   // Reasons
//                   Container(
//                     decoration: BoxDecoration(
//                         color: card,
//                         borderRadius: BorderRadius.circular(16)),
//                     child: ListView.separated(
//                       shrinkWrap: true,
//                       physics: const NeverScrollableScrollPhysics(),
//                       itemCount: _reasons.length,
//                       separatorBuilder: (_, __) =>
//                           Divider(color: divider, height: 1),
//                       itemBuilder: (_, i) {
//                         final sel = _selected == i;
//                         return ListTile(
//                           contentPadding: const EdgeInsets.symmetric(
//                               horizontal: 16, vertical: 4),
//                           onTap: () {
//                             HapticFeedback.selectionClick();
//                             setState(() => _selected = i);
//                           },
//                           title: Text(_reasons[i],
//                               style: TextStyle(
//                                   color: t1,
//                                   fontSize: 14,
//                                   fontWeight: FontWeight.w500)),
//                           trailing: AnimatedContainer(
//                             duration: const Duration(milliseconds: 150),
//                             width: 22,
//                             height: 22,
//                             decoration: BoxDecoration(
//                               shape: BoxShape.circle,
//                               color: sel
//                                   ? kParcelPrimary
//                                   : Colors.transparent,
//                               border: Border.all(
//                                   color: sel ? kParcelPrimary : divider,
//                                   width: 2),
//                             ),
//                             child: sel
//                                 ? const Icon(Icons.check,
//                                 color: Colors.white, size: 14)
//                                 : null,
//                           ),
//                         );
//                       },
//                     ),
//                   ),
//
//                   // Extra text for "Other"
//                   if (_isOther) ...[
//                     const SizedBox(height: 14),
//                     Container(
//                       padding: const EdgeInsets.all(14),
//                       decoration: BoxDecoration(
//                           color: card,
//                           borderRadius: BorderRadius.circular(14),
//                           border: Border.all(color: divider)),
//                       child: TextField(
//                         controller: _ctrl,
//                         maxLines: 4,
//                         style: TextStyle(color: t1, fontSize: 14),
//                         decoration: InputDecoration(
//                           hintText:
//                           'Tell us more about your reason...',
//                           hintStyle: TextStyle(color: t2),
//                           border: InputBorder.none,
//                           isDense: true,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ],
//               ),
//             ),
//           ),
//
//           // Bottom buttons
//           Padding(
//             padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
//             child: Column(children: [
//               // Confirm cancel
//               SizedBox(
//                 width: double.infinity,
//                 height: 54,
//                 child: ElevatedButton(
//                   onPressed: _selected == -1
//                       ? null
//                       : () {
//                     HapticFeedback.heavyImpact();
//                     // Pop back to root
//                     Navigator.of(context)
//                         .popUntil((r) => r.isFirst);
//                     ScaffoldMessenger.of(context).showSnackBar(
//                       SnackBar(
//                         content: const Text(
//                           'Parcel request cancelled.',
//                           style: TextStyle(
//                               fontWeight: FontWeight.w600),
//                         ),
//                         backgroundColor: Colors.redAccent,
//                         behavior: SnackBarBehavior.floating,
//                         shape: RoundedRectangleBorder(
//                             borderRadius:
//                             BorderRadius.circular(12)),
//                       ),
//                     );
//                   },
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.redAccent,
//                     disabledBackgroundColor:
//                     Colors.redAccent.withOpacity(0.3),
//                     foregroundColor: Colors.white,
//                     shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(14)),
//                     elevation: 0,
//                   ),
//                   child: const Text('Confirm Cancellation',
//                       style: TextStyle(
//                           fontSize: 16, fontWeight: FontWeight.w700)),
//                 ),
//               ),
//               const SizedBox(height: 10),
//               // Go back
//               SizedBox(
//                 width: double.infinity,
//                 height: 48,
//                 child: TextButton(
//                   onPressed: () => Navigator.pop(context),
//                   child: const Text('Go Back',
//                       style: TextStyle(
//                           color: kParcelPrimary,
//                           fontWeight: FontWeight.w600,
//                           fontSize: 15)),
//                 ),
//               ),
//             ]),
//           ),
//         ],
//       ),
//     );
//   }
// }