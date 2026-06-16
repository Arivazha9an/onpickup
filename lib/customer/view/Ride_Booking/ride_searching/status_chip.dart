import 'package:flutter/material.dart';
import 'ride_tracking_screen.dart';
//
// class StatusChip extends StatelessWidget {
//   final bool arrived;
//   final bool rideStarted;
//   final Animation<double> pulseAnim;
//
//   const StatusChip({
//     super.key,
//     required this.arrived,
//     required this.rideStarted,
//     required this.pulseAnim,
//   });
//
//   String get _label {
//     if (rideStarted) return 'In Progress';
//     if (arrived) return 'Driver Arrived';
//     return 'Driver En Route';
//   }
//
//   Color get _color {
//     if (rideStarted) return kGreen;
//     if (arrived) return kAmber;
//     return kBlue;
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//       decoration: BoxDecoration(
//         color: kBg.withOpacity(0.88),
//         borderRadius: BorderRadius.circular(100),
//         border: Border.all(color: kBorderLt),
//         boxShadow: [
//           BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 16),
//         ],
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           AnimatedBuilder(
//             animation: pulseAnim,
//             builder: (_, __) => Container(
//               width: 8,
//               height: 8,
//               decoration: BoxDecoration(
//                 shape: BoxShape.circle,
//                 color: _color,
//                 boxShadow: [
//                   BoxShadow(
//                     color: _color.withOpacity(pulseAnim.value * 0.7),
//                     blurRadius: 7,
//                     spreadRadius: pulseAnim.value * 3,
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           const SizedBox(width: 7),
//           Text(
//             _label,
//             style: const TextStyle(
//               fontSize: 12,
//               fontWeight: FontWeight.w700,
//               color: kText,
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

class StatusChip extends StatelessWidget {
  final bool arrived;
  final bool rideStarted;
  final Animation<double> pulseAnim;

  const StatusChip({
    super.key,
    required this.arrived,
    required this.rideStarted,
    required this.pulseAnim,
  });

  String get _label {
    if (rideStarted) return 'In Progress';
    if (arrived) return 'Driver Arrived';
    return 'Driver En Route';
  }

  Color get _color {
    if (rideStarted) return kGreen;
    if (arrived) return kAmber;
    return kBlue;
  }

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: card.withOpacity(0.9), // ✅ was kBg
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: divider), // ✅ was kBorderLt

        /// ✅ adaptive shadow
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.4)
                : Colors.black.withOpacity(0.08),
            blurRadius: 16,
          ),
        ],
      ),

      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          /// Pulse dot
          AnimatedBuilder(
            animation: pulseAnim,
            builder: (_, __) => Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _color,
                boxShadow: [
                  BoxShadow(
                    color: _color.withOpacity(pulseAnim.value * 0.7),
                    blurRadius: 7,
                    spreadRadius: pulseAnim.value * 3,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 7),

          /// Label
          Text(
            _label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: t1, // ✅ was kText
            ),
          ),
        ],
      ),
    );
  }
}