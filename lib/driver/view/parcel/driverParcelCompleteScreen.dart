// lib/driver/view/parcel/driver_parcel_complete_screen.dart

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/view/Ride/driverHomeTab.dart';

import '../Ride/DriverDashboardScreen.dart';

class DriverParcelCompleteScreen extends StatefulWidget {
  final Map<String, dynamic> parcelData;
  final String parcelId;
  final double driverEarning;

  const DriverParcelCompleteScreen({
    super.key,
    required this.parcelData,
    required this.parcelId,
    required this.driverEarning,
  });

  @override
  State<DriverParcelCompleteScreen> createState() =>
      _DriverParcelCompleteScreenState();
}

class _DriverParcelCompleteScreenState
    extends State<DriverParcelCompleteScreen> with TickerProviderStateMixin {
  late AnimationController _entranceCtrl;
  late AnimationController _confettiCtrl;
  late AnimationController _countUpCtrl;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  late Animation<double> _earningsAnim;

  final List<_ConfettiParticle> _particles = [];
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _generateParticles();
    HapticFeedback.heavyImpact();
    Future.delayed(const Duration(milliseconds: 100), () => _entranceCtrl.forward());
    Future.delayed(const Duration(milliseconds: 300), () => _confettiCtrl.repeat());
    Future.delayed(const Duration(milliseconds: 600), () => _countUpCtrl.forward());
  }

  void _initAnimations() {
    _entranceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _scaleAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
        CurvedAnimation(parent: _entranceCtrl, curve: Curves.elasticOut));
    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
            parent: _entranceCtrl,
            curve: const Interval(0.0, 0.5, curve: Curves.easeIn)));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOut)));

    _confettiCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2500));

    _countUpCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200));
    _earningsAnim =
        Tween<double>(begin: 0.0, end: widget.driverEarning).animate(
            CurvedAnimation(parent: _countUpCtrl, curve: Curves.easeOutCubic));
  }

  void _generateParticles() {
    final colors = [
      kPrimaryColor,                        // brand orange
      kPrimaryColor.withOpacity(0.6),
      const Color(0xFF4FC3F7),
      const Color(0xFFFF5252),
      const Color(0xFFAB47BC),
      const Color(0xFFFFEB3B),
    ];
    for (int i = 0; i < 36; i++) {
      _particles.add(_ConfettiParticle(
        x:      _rng.nextDouble(),
        y:      -_rng.nextDouble() * 0.3,
        vx:     (_rng.nextDouble() - 0.5) * 0.008,
        vy:     0.003 + _rng.nextDouble() * 0.005,
        color:  colors[_rng.nextInt(colors.length)],
        size:   4 + _rng.nextDouble() * 6,
        angle:  _rng.nextDouble() * math.pi * 2,
        spin:   (_rng.nextDouble() - 0.5) * 0.1,
        isRect: _rng.nextBool(),
      ));
    }
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _confettiCtrl.dispose();
    _countUpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // ── Theme-aware colors ───────────────────────────────────────────────────
    final theme   = Theme.of(context);
    final isDark  = theme.brightness == Brightness.dark;
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    final data     = widget.parcelData;
    final pickup   = (data['pickup']   as Map?) ?? {};
    final drop     = (data['drop']     as Map?) ?? (data['delivery'] as Map?) ?? {};
    final custName = data['customerName']?.toString() ?? 'Customer';
    final isCash   = data['paymentMethod']?.toString().toLowerCase() == 'cash';

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          // ── Confetti ───────────────────────────────────────────────────────
          AnimatedBuilder(
            animation: _confettiCtrl,
            builder: (_, __) => CustomPaint(
              painter: _ConfettiPainter(
                  particles: _particles, progress: _confettiCtrl.value),
              child: const SizedBox.expand(),
            ),
          ),

          // ── Background glow ────────────────────────────────────────────────
          Positioned(
            top: -80, left: -80,
            child: Container(
              width: 320, height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  kPrimaryColor.withOpacity(isDark ? 0.12 : 0.08),
                  Colors.transparent,
                ]),
              ),
            ),
          ),

          // ── Content ────────────────────────────────────────────────────────
          SafeArea(
            child: SlideTransition(
              position: _slideAnim,
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 120),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      ScaleTransition(
                          scale: _scaleAnim,
                          child: _buildSuccessIcon(isDark)),
                      const SizedBox(height: 28),
                      _buildTitle(t1, t2),
                      const SizedBox(height: 32),
                      _buildEarningsCard(isDark, isCash),
                      const SizedBox(height: 20),
                      _buildRouteCard(pickup, drop, card, divider, t1, t2, isDark),
                      const SizedBox(height: 20),
                      _buildParcelSummary(data, custName, card, divider, t1, t2, isDark),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Bottom bar ─────────────────────────────────────────────────────
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: FadeTransition(
              opacity: _fadeAnim,
              child: _buildBottomBar(context, bg, divider, isDark),
            ),
          ),
        ],
      ),
    );
  }

  // ── Success icon ─────────────────────────────────────────────────────────

  Widget _buildSuccessIcon(bool isDark) {
    return Container(
      width: 110, height: 110,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: kPrimaryColor.withOpacity(isDark ? 0.15 : 0.1),
        border: Border.all(color: kPrimaryColor, width: 2.5),
        boxShadow: [
          BoxShadow(
            color:      kPrimaryColor.withOpacity(0.3),
            blurRadius: 32,
            spreadRadius: 4,
          ),
        ],
      ),
      child: const Icon(Icons.check_rounded, color: kPrimaryColor, size: 56),
    );
  }

  // ── Title ─────────────────────────────────────────────────────────────────

  Widget _buildTitle(Color t1, Color t2) {
    return Column(
      children: [
        Text(
          'Delivery Complete!',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: t1,
            fontSize: 30,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Great job! The parcel has been safely delivered.',
          textAlign: TextAlign.center,
          style: TextStyle(color: t2, fontSize: 14, height: 1.5),
        ),
      ],
    );
  }

  // ── Earnings card ─────────────────────────────────────────────────────────

  Widget _buildEarningsCard(bool isDark, bool isCash) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: kPrimaryColor.withOpacity(isDark ? 0.12 : 0.07),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: kPrimaryColor.withOpacity(isDark ? 0.4 : 0.25), width: 1.5),
        boxShadow: [
          BoxShadow(
            color:      kPrimaryColor.withOpacity(0.08),
            blurRadius: 24,
            offset:     const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.payments_rounded, color: kPrimaryColor, size: 18),
              const SizedBox(width: 8),
              Text(
                'YOUR EARNINGS',
                style: TextStyle(
                  color:         kPrimaryColor.withOpacity(0.8),
                  fontSize:      11,
                  fontWeight:    FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedBuilder(
            animation: _earningsAnim,
            builder: (_, __) => Text(
              '₹${_earningsAnim.value.toStringAsFixed(0)}',
              style: const TextStyle(
                color:      kPrimaryColor,
                fontSize:   52,
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
                height: 1.0,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color:        kPrimaryColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isCash ? '💵 Cash payment' : '💳 Online payment',
              style: const TextStyle(
                color:      kPrimaryColor,
                fontSize:   13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Route card ────────────────────────────────────────────────────────────

  Widget _buildRouteCard(
      Map pickup, Map drop,
      Color card, Color divider, Color t1, Color t2,
      bool isDark,
      ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color:        card,
        borderRadius: BorderRadius.circular(20),
        border:       Border.all(color: divider.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(isDark ? 0.3 : 0.06),
            blurRadius: 12,
            offset:     const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ROUTE SUMMARY',
            style: TextStyle(
              color:         t2,
              fontSize:      10,
              fontWeight:    FontWeight.w700,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Timeline dots + line
              Column(
                children: [
                  Container(
                    width: 12, height: 12,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Color(0xFF4CAF50)),
                  ),
                  Container(
                    width: 2, height: 52,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end:   Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF4CAF50).withOpacity(0.6),
                          const Color(0xFFFF5252).withOpacity(0.6),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    width: 12, height: 12,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Color(0xFFFF5252)),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAddressBlock(
                      label:   'Collected from',
                      address: pickup['address']?.toString() ?? 'Pickup',
                      t1: t1, t2: t2,
                    ),
                    const SizedBox(height: 32),
                    _buildAddressBlock(
                      label:   'Delivered to',
                      address: drop['address']?.toString() ?? 'Delivery',
                      t1: t1, t2: t2,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAddressBlock({
    required String label,
    required String address,
    required Color t1,
    required Color t2,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                color: t2,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5)),
        const SizedBox(height: 3),
        Text(address,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: t1,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.4)),
      ],
    );
  }

  // ── Parcel summary ────────────────────────────────────────────────────────

  Widget _buildParcelSummary(
      Map<String, dynamic> data, String custName,
      Color card, Color divider, Color t1, Color t2,
      bool isDark,
      ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        card,
        borderRadius: BorderRadius.circular(18),
        border:       Border.all(color: divider.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(isDark ? 0.3 : 0.06),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: kPrimaryColor.withOpacity(0.12),
            ),
            child: const Icon(Icons.person_rounded,
                color: kPrimaryColor, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(custName,
                    style: TextStyle(
                        color: t1,
                        fontWeight: FontWeight.w700,
                        fontSize: 15)),
                Row(
                  children: [
                    if (data['parcelType'] != null)
                      Text('${data['parcelType']}',
                          style: TextStyle(color: t2, fontSize: 12)),
                    if (data['weight'] != null) ...[
                      Text(' · ', style: TextStyle(color: t2)),
                      Text('${data['weight']} kg',
                          style: TextStyle(color: t2, fontSize: 12)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          // Parcel ID badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color:        kPrimaryColor.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: kPrimaryColor.withOpacity(0.2)),
            ),
            child: Text(
              '#${widget.parcelId.length > 6 ? widget.parcelId.substring(widget.parcelId.length - 6) : widget.parcelId}',
              style: TextStyle(
                color:      kPrimaryColor,
                fontSize:   11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom bar ────────────────────────────────────────────────────────────

  Widget _buildBottomBar(
      BuildContext context, Color bg, Color divider, bool isDark) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).padding.bottom + 20),
      decoration: BoxDecoration(
        color: bg,
        border: Border(top: BorderSide(color: divider.withOpacity(0.5))),
      ),
      child: Row(
        children: [
          // Expanded(
          //   child: OutlinedButton(
          //     onPressed: () => Get.back(),
          //     style: OutlinedButton.styleFrom(
          //       padding: const EdgeInsets.symmetric(vertical: 16),
          //       side: BorderSide(
          //           color: isDark
          //               ? Colors.white.withOpacity(0.15)
          //               : Colors.black.withOpacity(0.12)),
          //       shape: RoundedRectangleBorder(
          //           borderRadius: BorderRadius.circular(14)),
          //     ),
          //     child: Text(
          //       'Back',
          //       style: TextStyle(
          //         color:      Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
          //         fontWeight: FontWeight.w700,
          //         fontSize:   15,
          //       ),
          //     ),
          //   ),
          // ),
          // const SizedBox(width: 14),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: () => Get.offAll(DriverDashboardScreen()),
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimaryColor,
                foregroundColor: Colors.white,
                elevation:       0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text(
                'Go to Dashboard',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Confetti ─────────────────────────────────────────────────────────────────

class _ConfettiParticle {
  double x, y, vx, vy, size, angle, spin;
  final Color color;
  final bool isRect;

  _ConfettiParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.angle,
    required this.spin,
    required this.color,
    required this.isRect,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final t       = progress;
      final x       = (p.x + p.vx * t * 60) * size.width;
      final y       = (p.y + p.vy * t * 60) * size.height;
      final ang     = p.angle + p.spin * t * 60;
      final opacity = (1.0 - (t * 0.8)).clamp(0.0, 1.0);

      final paint = Paint()
        ..color = p.color.withOpacity(opacity * 0.85)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(ang);

      if (p.isRect) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset.zero, width: p.size, height: p.size * 0.4),
            const Radius.circular(2),
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}