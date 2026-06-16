import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Call once in initState, await all three, then use in Marker(icon: ...).
/// Zero assets needed — everything drawn with Canvas.
class MapMarkers {
  MapMarkers._();

  // ── Driver car marker (top-down view, rotates with heading) ───────────────
  static Future<BitmapDescriptor> driver({
    Color bodyColor = const Color(0xFF1565C0), // dark blue car body
    Color glassColor = const Color(0xFFB3E5FC),
    int size = 140,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final s = size.toDouble();
    final cx = s / 2;

    // ── Shadow ────────────────────────────────────────────────────────────
    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, s * 0.56),
        width: s * 0.52,
        height: s * 0.18,
      ),
      shadowPaint,
    );

    // ── Body ──────────────────────────────────────────────────────────────
    final bodyPaint = Paint()
      ..color = bodyColor
      ..style = PaintingStyle.fill;
    final bodyPath = Path();
    // Car shape: narrow at top (front), wider at middle, narrow at bottom (rear)
    bodyPath.moveTo(cx - s * 0.14, s * 0.08); // front-left
    bodyPath.quadraticBezierTo(
      cx,
      s * 0.04,
      cx + s * 0.14,
      s * 0.08,
    ); // front curve
    bodyPath.lineTo(cx + s * 0.22, s * 0.42); // right side
    bodyPath.quadraticBezierTo(
      cx + s * 0.23,
      s * 0.66,
      cx + s * 0.18,
      s * 0.88,
    );
    bodyPath.lineTo(cx - s * 0.18, s * 0.88);
    bodyPath.quadraticBezierTo(
      cx - s * 0.23,
      s * 0.66,
      cx - s * 0.22,
      s * 0.42,
    );
    bodyPath.close();
    canvas.drawPath(bodyPath, bodyPaint);

    // ── Windshield (front glass) ──────────────────────────────────────────
    final glassPaint = Paint()..color = glassColor.withOpacity(0.85);
    final windshield = Path();
    windshield.moveTo(cx - s * 0.11, s * 0.12);
    windshield.quadraticBezierTo(cx, s * 0.09, cx + s * 0.11, s * 0.12);
    windshield.lineTo(cx + s * 0.14, s * 0.28);
    windshield.lineTo(cx - s * 0.14, s * 0.28);
    windshield.close();
    canvas.drawPath(windshield, glassPaint);

    // ── Rear glass ────────────────────────────────────────────────────────
    final rearGlass = Path();
    rearGlass.moveTo(cx - s * 0.13, s * 0.68);
    rearGlass.lineTo(cx + s * 0.13, s * 0.68);
    rearGlass.lineTo(cx + s * 0.10, s * 0.82);
    rearGlass.lineTo(cx - s * 0.10, s * 0.82);
    rearGlass.close();
    canvas.drawPath(rearGlass, glassPaint);

    // ── Headlights ────────────────────────────────────────────────────────
    final headlight = Paint()..color = const Color(0xFFFFF9C4);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - s * 0.09, s * 0.09),
        width: s * 0.09,
        height: s * 0.05,
      ),
      headlight,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + s * 0.09, s * 0.09),
        width: s * 0.09,
        height: s * 0.05,
      ),
      headlight,
    );

    // ── Tail lights ───────────────────────────────────────────────────────
    final taillight = Paint()..color = const Color(0xFFEF5350);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - s * 0.10, s * 0.87),
        width: s * 0.08,
        height: s * 0.04,
      ),
      taillight,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + s * 0.10, s * 0.87),
        width: s * 0.08,
        height: s * 0.04,
      ),
      taillight,
    );

    // ── Wheels ────────────────────────────────────────────────────────────
    final wheelPaint = Paint()..color = const Color(0xFF212121);
    final wheelRimPaint = Paint()
      ..color = const Color(0xFF9E9E9E)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    for (final pos in [
      Offset(cx - s * 0.22, s * 0.30),
      Offset(cx + s * 0.22, s * 0.30),
      Offset(cx - s * 0.22, s * 0.68),
      Offset(cx + s * 0.22, s * 0.68),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(center: pos, width: s * 0.10, height: s * 0.13),
        wheelPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(center: pos, width: s * 0.06, height: s * 0.08),
        wheelRimPaint,
      );
    }

    // ── Roof stripe ───────────────────────────────────────────────────────
    final stripe = Paint()
      ..color = Colors.white.withOpacity(0.15)
      ..strokeWidth = s * 0.04
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(cx, s * 0.30), Offset(cx, s * 0.66), stripe);

    return _toBitmap(recorder, size);
  }

  // ── Pickup pin (green) ────────────────────────────────────────────────────
  static Future<BitmapDescriptor> pickup({int size = 100}) => _pin(
    size: size,
    fillColor: const Color(0xFF00C853),
    icon: Icons.person_pin_rounded,
  );

  // ── Drop pin (red) ────────────────────────────────────────────────────────
  static Future<BitmapDescriptor> drop({int size = 100}) => _pin(
    size: size,
    fillColor: const Color(0xFFFF3B30),
    icon: Icons.location_on_rounded,
  );

  // ── Generic pin builder ───────────────────────────────────────────────────
  static Future<BitmapDescriptor> _pin({
    required int size,
    required Color fillColor,
    required IconData icon,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final s = size.toDouble();
    final cx = s / 2;
    final pinBodyH = s * 0.72; // height of the round part
    final r = cx * 0.80; // radius of circle

    // ── Drop shadow ───────────────────────────────────────────────────────
    final shadow = Paint()
      ..color = Colors.black.withOpacity(0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, s * 0.96),
        width: s * 0.38,
        height: s * 0.10,
      ),
      shadow,
    );

    // ── Pin body path ─────────────────────────────────────────────────────
    final pinPath = Path();
    final circleCenter = Offset(cx, r + s * 0.04);
    // Circle
    pinPath.addOval(Rect.fromCircle(center: circleCenter, radius: r));
    // Pointer triangle
    pinPath.moveTo(cx - s * 0.14, circleCenter.dy + r * 0.55);
    pinPath.lineTo(cx, s * 0.96);
    pinPath.lineTo(cx + s * 0.14, circleCenter.dy + r * 0.55);
    pinPath.close();

    // Gradient fill
    final grad = Paint()
      ..shader = ui.Gradient.linear(Offset(cx, 0), Offset(cx, pinBodyH), [
        fillColor,
        Color.lerp(fillColor, Colors.black, 0.35)!,
      ]);
    canvas.drawPath(pinPath, grad);

    // Highlight ring
    final ring = Paint()
      ..color = Colors.white.withOpacity(0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.025;
    canvas.drawCircle(circleCenter, r - s * 0.01, ring);

    // ── Icon inside circle ────────────────────────────────────────────────
    final tp = TextPainter(textDirection: TextDirection.ltr);
    tp.text = TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: r * 1.05,
        color: Colors.white,
        shadows: [Shadow(color: Colors.black26, blurRadius: 4)],
      ),
    );
    tp.layout();
    tp.paint(canvas, circleCenter - Offset(tp.width / 2, tp.height / 2));

    return _toBitmap(recorder, size);
  }

  // ── Convert PictureRecorder → BitmapDescriptor ────────────────────────────
  static Future<BitmapDescriptor> _toBitmap(
    ui.PictureRecorder recorder,
    int size,
  ) async {
    final picture = recorder.endRecording();
    final img = await picture.toImage(size, size);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }
}
