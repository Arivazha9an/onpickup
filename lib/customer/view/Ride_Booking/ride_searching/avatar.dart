// import 'package:flutter/material.dart';
// import 'package:onpick/const/colors.dart';
//
// class Avatar extends StatelessWidget {
//   final String name;
//   final String? url;
//   const Avatar({required this.name, this.url});
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       width: 54,
//       height: 54,
//       decoration: BoxDecoration(
//         shape: BoxShape.circle,
//         color: Colors.grey.shade100,
//         border: Border.all(color: kPrimaryColor, width: 2),
//       ),
//       child: url != null
//           ? ClipOval(
//               child: Image.network(
//                 url!,
//                 fit: BoxFit.cover,
//                 errorBuilder: (_, __, ___) => _initial(),
//               ),
//             )
//           : _initial(),
//     );
//   }
//
//   Widget _initial() => Center(
//     child: Text(
//       name.isNotEmpty ? name[0].toUpperCase() : 'D',
//       style: TextStyle(
//         fontSize: 22,
//         fontWeight: FontWeight.bold,
//         color: kPrimaryColor,
//       ),
//     ),
//   );
// }
