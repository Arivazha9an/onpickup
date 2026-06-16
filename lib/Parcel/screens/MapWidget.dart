import 'package:flutter/material.dart';

import '../../const/themes.dart';


class MapWidget extends StatelessWidget {
  final bool showRoute;
  final String? pickupLabel;
  final String? dropoffLabel;
  final double height;

  const MapWidget({
    super.key,
    this.showRoute = false,
    this.pickupLabel,
    this.dropoffLabel,
    this.height = 280,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: height,
      child: Stack(
        children: [
          // Map background
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A2332) : const Color(0xFFE8F0E8),
            ),
            child: CustomPaint(
              painter: _MapPainter(isDark: isDark, showRoute: showRoute),
            ),
          ),
          // Route line if both points set
          if (showRoute)
            Positioned.fill(
              child: CustomPaint(
                painter: _RoutePainter(),
              ),
            ),
          // Pickup marker (green)
          if (showRoute || pickupLabel != null)
            Positioned(
              right: 60,
              top: height * 0.35,
              child: _LocationMarker(
                color: const Color(0xFF4CAF50),
                label: pickupLabel,
              ),
            ),
          // Dropoff marker (red/orange)
          if (showRoute || dropoffLabel != null)
            Positioned(
              left: 40,
              bottom: height * 0.2,
              child: _LocationMarker(
                color: kPrimary,
                label: dropoffLabel,
                isDestination: true,
              ),
            ),
          // Map overlay gradient at bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 60,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Theme.of(context).scaffoldBackgroundColor,
                    Theme.of(context).scaffoldBackgroundColor.withOpacity(0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationMarker extends StatelessWidget {
  final Color color;
  final String? label;
  final bool isDestination;

  const _LocationMarker({
    required this.color,
    this.label,
    this.isDestination = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
  final bool isDark;
  final bool showRoute;

  _MapPainter({required this.isDark, required this.showRoute});

  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()
      ..color = isDark ? const Color(0xFF2A3A4A) : Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final roadPaintWide = Paint()
      ..color = isDark
          ? const Color(0xFF3A4A5A)
          : const Color(0xFFCDD8CD)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Draw grid-like road network
    // Horizontal roads
    for (int i = 1; i <= 5; i++) {
      final y = size.height * i / 6;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        i % 2 == 0 ? roadPaintWide : roadPaint,
      );
    }

    // Vertical roads
    for (int i = 1; i <= 5; i++) {
      final x = size.width * i / 6;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % 2 == 0 ? roadPaintWide : roadPaint,
      );
    }

    // Diagonal road
    final diagPaint = Paint()
      ..color = isDark
          ? const Color(0xFF4A5A6A)
          : const Color(0xFFBBCCBB)
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(size.width * 0.05, size.height * 0.6),
      Offset(size.width * 0.95, size.height * 0.3),
      diagPaint,
    );
  }

  @override
  bool shouldRepaint(_MapPainter old) => false;
}

class _RoutePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2196F3)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(size.width * 0.87, size.height * 0.35);

    // Curved route line
    path.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.1,
      size.width * 0.1,
      size.height * 0.65,
    );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_RoutePainter old) => false;
}