import 'package:flutter/material.dart';
import 'ride_tracking_screen.dart';
//
// class ArrivedBanner extends StatelessWidget {
//   final String driverName;
//   const ArrivedBanner({super.key, required this.driverName});
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
//       decoration: BoxDecoration(
//         color: kAmber.withOpacity(0.12),
//         borderRadius: BorderRadius.circular(20),
//         border: Border.all(color: kAmber.withOpacity(0.45), width: 1.5),
//         boxShadow: [
//           BoxShadow(
//             color: kAmber.withOpacity(0.15),
//             blurRadius: 20,
//             offset: const Offset(0, 6),
//           ),
//           const BoxShadow(
//             color: Colors.black54,
//             blurRadius: 16,
//             offset: Offset(0, 4),
//           ),
//         ],
//       ),
//       child: Row(
//         children: [
//           Container(
//             width: 42,
//             height: 42,
//             decoration: BoxDecoration(
//               shape: BoxShape.circle,
//               color: kAmber.withOpacity(0.15),
//               border: Border.all(color: kAmber.withOpacity(0.4)),
//             ),
//             child: const Center(
//               child: Text('🚗', style: TextStyle(fontSize: 20)),
//             ),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text(
//                   '$driverName has arrived!',
//                   style: const TextStyle(
//                     fontSize: 14,
//                     fontWeight: FontWeight.w800,
//                     color: kAmber,
//                   ),
//                 ),
//                 const SizedBox(height: 2),
//                 const Text(
//                   'Please show your OTP to the driver',
//                   style: TextStyle(fontSize: 11, color: kText2),
//                 ),
//               ],
//             ),
//           ),
//           Container(
//             padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//             decoration: BoxDecoration(
//               color: kAmber.withOpacity(0.2),
//               borderRadius: BorderRadius.circular(8),
//               border: Border.all(color: kAmber.withOpacity(0.4)),
//             ),
//             child: const Text(
//               'HERE',
//               style: TextStyle(
//                 fontSize: 10,
//                 fontWeight: FontWeight.w900,
//                 color: kAmber,
//                 letterSpacing: 1,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }


class ArrivedBanner extends StatelessWidget {
  final String driverName;
  const ArrivedBanner({super.key, required this.driverName});

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: kAmber.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: kAmber.withOpacity(
            theme.brightness == Brightness.dark ? 0.55 : 0.45,
          ),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: kAmber.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),

          /// ✅ adaptive shadow
          BoxShadow(
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.5)
                : Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),

      child: Row(
        children: [
          /// Icon circle
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kAmber.withOpacity(0.15),
              border: Border.all(color: kAmber.withOpacity(0.4)),
            ),
            child: const Center(
              child: Text('🚗', style: TextStyle(fontSize: 20)),
            ),
          ),

          const SizedBox(width: 12),

          /// Text section
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$driverName has arrived!',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: kAmber,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  'Please show your OTP to the driver',
                  style: TextStyle(
                    fontSize: 11,
                    color: t2, // ✅ FIXED (was kText2)
                  ),
                ),
              ],
            ),
          ),

          /// HERE badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: kAmber.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: kAmber.withOpacity(0.4)),
            ),
            child: const Text(
              'HERE',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: kAmber,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}