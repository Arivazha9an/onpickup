import 'package:flutter/material.dart';
//
// class MapFab extends StatelessWidget {
//   final IconData icon;
//   final VoidCallback onTap;
//   const MapFab({required this.icon, required this.onTap});
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         width: 44,
//         height: 44,
//         decoration: BoxDecoration(
//           color: Colors.white,
//           shape: BoxShape.circle,
//           boxShadow: [
//             BoxShadow(
//               color: Colors.black.withOpacity(0.14),
//               blurRadius: 8,
//               offset: const Offset(0, 3),
//             ),
//           ],
//         ),
//         child: Icon(icon, size: 22, color: Colors.black87),
//       ),
//     );
//   }
// }

class MapFab extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const MapFab({
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final t1      = theme.colorScheme.onSurface;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: card, // ✅ was Colors.white
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: theme.brightness == Brightness.dark
                  ? Colors.black.withOpacity(0.35)
                  : Colors.black.withOpacity(0.14), // ✅ adaptive shadow
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(
          icon,
          size: 22,
          color: t1, // ✅ was Colors.black87
        ),
      ),
    );
  }
}