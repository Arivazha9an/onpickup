// import 'package:flutter/material.dart';
//
// class RouteStop extends StatelessWidget {
//   final Color color;
//   final String label;
//   final bool active;
//   const RouteStop({
//     required this.color,
//     required this.label,
//     this.active = false,
//   });
//
//   @override
//   Widget build(BuildContext context) {
//     return Row(
//       children: [
//         Container(
//           width: 10,
//           height: 10,
//           decoration: BoxDecoration(
//             color: active ? color : Colors.grey.shade300,
//             shape: BoxShape.circle,
//           ),
//         ),
//         const SizedBox(width: 6),
//         Expanded(
//           child: Text(
//             label,
//             style: TextStyle(
//               fontSize: 12,
//               fontWeight: active ? FontWeight.w600 : FontWeight.normal,
//               color: active ? Colors.black87 : Colors.grey.shade400,
//             ),
//             maxLines: 1,
//             overflow: TextOverflow.ellipsis,
//           ),
//         ),
//       ],
//     );
//   }
// }
