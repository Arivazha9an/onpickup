import 'package:flutter/material.dart';
import 'package:onpick/const/colors.dart';
class CompletedOverlay extends StatefulWidget {
  final double fare;
  final VoidCallback onDone;
  const CompletedOverlay({required this.fare, required this.onDone});

  @override
  State<CompletedOverlay> createState() => _CompletedOverlayState();
}

class _CompletedOverlayState extends State<CompletedOverlay> {
  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Positioned.fill(
      child: Container(
        color: bg,
        child: Center(
          child: Container(
            margin:  EdgeInsets.symmetric(horizontal: 28),
            padding:  EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration:  BoxDecoration(
                    color: bg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: Color(0xFF00C853),
                    size: 56,
                  ),
                ),
                const SizedBox(height: 20),
                 Text(
                  'Ride Completed! 🎉',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22,color: t1),
                ),
                const SizedBox(height: 6),
                Text(
                  'Thanks for riding with us',
                  style: TextStyle(color: t2, fontSize: 14,),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: kPrimaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Fare Paid: \$${widget.fare.toStringAsFixed(0)}',
                    style: TextStyle(
                      color: t1,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: widget.onDone,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: bg,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child:  Text(
                      'Back to Home',
                      style: TextStyle(color: t1, fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
