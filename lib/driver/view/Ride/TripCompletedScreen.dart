import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/view/Ride/DriverDashboardScreen.dart';

class TripCompletedScreen extends StatefulWidget {
  const TripCompletedScreen({
    super.key,
    required this.rideData,
    required this.rideId,
    required this.driverEarning,
  });

  final Map rideData;
  final String rideId;
  final double driverEarning;

  @override
  State<TripCompletedScreen> createState() => _TripCompletedScreenState();
}

class _TripCompletedScreenState extends State<TripCompletedScreen>
    with TickerProviderStateMixin {
  // ── Animation controllers ─────────────────────────────────────────────────
  late AnimationController _checkController;
  late AnimationController _confettiController;
  late AnimationController _cardController;
  late AnimationController _buttonController;
  late AnimationController _earningsCountController;

  late Animation<double> _checkScale;
  late Animation<double> _checkOpacity;
  late Animation<double> _ringScale;
  late Animation<double> _ringOpacity;
  late Animation<Offset> _cardSlide;
  late Animation<double> _cardFade;
  late Animation<double> _buttonScale;
  late Animation<double> _earningsCount;

  // Confetti particles
  late List<_ConfettiParticle> _particles;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();

    _particles = List.generate(28, (i) => _ConfettiParticle(seed: i));

    // Check icon bounce
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _checkScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _checkController, curve: Curves.elasticOut),
    );
    _checkOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _checkController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
      ),
    );

    // Ring expand
    _ringScale = Tween<double>(
      begin: 0.5,
      end: 1.2,
    ).animate(CurvedAnimation(parent: _checkController, curve: Curves.easeOut));
    _ringOpacity = Tween<double>(begin: 0.6, end: 0.0).animate(
      CurvedAnimation(
        parent: _checkController,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
      ),
    );

    // Confetti burst
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    // Summary card slide up
    _cardController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _cardSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _cardController, curve: Curves.easeOutCubic),
        );
    _cardFade = CurvedAnimation(parent: _cardController, curve: Curves.easeIn);

    // Button entrance
    _buttonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _buttonScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _buttonController, curve: Curves.elasticOut),
    );

    // Earnings count-up
    final fare = _toDouble(widget.rideData["fare"]);
    _earningsCountController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _earningsCount = Tween<double>(begin: 0, end: widget.driverEarning).animate(
      CurvedAnimation(
        parent: _earningsCountController,
        curve: Curves.easeOutCubic,
      ),
    );
    // Staggered sequence
    _checkController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _confettiController.forward();
    });
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _cardController.forward();
    });
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        _buttonController.forward();
        _earningsCountController.forward();
      }
    });
  }

  @override
  void dispose() {
    _checkController.dispose();
    _confettiController.dispose();
    _cardController.dispose();
    _buttonController.dispose();
    _earningsCountController.dispose();
    super.dispose();
  }

  static double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0.0;
    return 0.0;
  }

  static int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is double) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    final fare = _toDouble(widget.rideData["fare"]);
    final distance = _toDouble(widget.rideData["distance"]);
    final duration = _toInt(widget.rideData["duration"]);
    final pickup = widget.rideData["pickup"]?["address"] ?? "Pickup";
    final drop = widget.rideData["drop"]?["address"] ?? "Drop";
    final riderName = widget.rideData["rider"]?["name"] ?? "Passenger";
    final paymentMethod =
        widget.rideData["paymentMethod"]?.toString() ?? "cash";
    final isCash = paymentMethod.toLowerCase() == "cash";

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // ── CONFETTI ─────────────────────────────────────────────────
          AnimatedBuilder(
            animation: _confettiController,
            builder: (_, __) => CustomPaint(
              size: size,
              painter: _ConfettiPainter(
                particles: _particles,
                progress: _confettiController.value,
              ),
            ),
          ),

          // ── MAIN CONTENT ─────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                children: [
                  const SizedBox(height: 48),

                  // ── CHECK ICON ──────────────────────────────────────
                  _buildCheckIcon(theme, size),

                  const SizedBox(height: 24),

                  // ── TITLE + SUBTITLE ────────────────────────────────
                  FadeTransition(
                    opacity: _cardFade,
                    child: Column(
                      children: [
                        Text(
                          "Trip Completed!",
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Great job, $riderName appreciated the ride.",
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.grey.shade500,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // ── EARNINGS HERO ────────────────────────────────────
                  _buildEarningsHero(theme, isCash),

                  const SizedBox(height: 20),

                  // ── SUMMARY CARD ─────────────────────────────────────
                  SlideTransition(
                    position: _cardSlide,
                    child: FadeTransition(
                      opacity: _cardFade,
                      child: _SummaryCard(
                        distance: distance,
                        duration: duration,
                        pickup: pickup,
                        drop: drop,
                        riderName: riderName,
                        theme: theme,
                      ),
                    ),
                  ),

                  const Spacer(),

                  // ── BUTTON ───────────────────────────────────────────
                  ScaleTransition(
                    scale: _buttonScale,
                    child: _DashboardButton(theme: theme),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckIcon(ThemeData theme, Size size) {
    return AnimatedBuilder(
      animation: _checkController,
      builder: (_, __) {
        return SizedBox(
          width: 120,
          height: 120,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Expanding ring
              Transform.scale(
                scale: _ringScale.value,
                child: Opacity(
                  opacity: _ringOpacity.value.clamp(0.0, 1.0),
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: kPrimaryColor.withOpacity(0.5),
                        width: 3,
                      ),
                    ),
                  ),
                ),
              ),

              // Second outer ring
              Transform.scale(
                scale: (_ringScale.value * 1.3).clamp(0.0, 2.0),
                child: Opacity(
                  opacity: (_ringOpacity.value * 0.5).clamp(0.0, 1.0),
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: kPrimaryColor.withOpacity(0.25),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),

              // Main circle
              ScaleTransition(
                scale: _checkScale,
                child: FadeTransition(
                  opacity: _checkOpacity,
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          kPrimaryColor,
                          kPrimaryColor.withOpacity(0.75),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: kPrimaryColor.withOpacity(0.4),
                          blurRadius: 28,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 52,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEarningsHero(ThemeData theme, bool isCash) {
    return FadeTransition(
      opacity: _cardFade,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              kPrimaryColor.withOpacity(0.15),
              kPrimaryColor.withOpacity(0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kPrimaryColor.withOpacity(0.25)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Column(
              children: [
                Text(
                  "You Earned",
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedBuilder(
                  animation: _earningsCount,
                  builder: (_, __) => Text(
                    "\$${_earningsCount.value.toStringAsFixed(0)}",
                    style: TextStyle(
                      color: kPrimaryColor,
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 20),
            Container(
              height: 48,
              width: 1,
              color: kPrimaryColor.withOpacity(0.2),
            ),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isCash ? Icons.money_rounded : Icons.credit_card_rounded,
                      size: 14,
                      color: isCash ? Colors.green : Colors.blue,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      isCash ? "Cash Payment" : "Online Payment",
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isCash ? Colors.green : Colors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.green.withOpacity(0.3)),
                  ),
                  child: Text(
                    "Collected ✓",
                    style: TextStyle(
                      color: Colors.green,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Summary Card
// ─────────────────────────────────────────────────────────────────────────────
class _SummaryCard extends StatelessWidget {
  final double distance;
  final int duration;
  final String pickup;
  final String drop;
  final String riderName;
  final ThemeData theme;

  const _SummaryCard({
    required this.distance,
    required this.duration,
    required this.pickup,
    required this.drop,
    required this.riderName,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Stats row
          Row(
            children: [
              _MiniStat(
                icon: Icons.straighten_rounded,
                value: distance < 1
                    ? "${(distance * 1000).round()} m"
                    : "${distance.toStringAsFixed(1)} km",
                label: "Distance",
                color: Colors.blue,
                theme: theme,
              ),
              _VerticalDivider(),
              _MiniStat(
                icon: Icons.access_time_rounded,
                value: duration < 60
                    ? "${duration} min"
                    : "${(duration / 60).toStringAsFixed(1)} hr",
                label: "Duration",
                color: Colors.orange,
                theme: theme,
              ),
              _VerticalDivider(),
              _MiniStat(
                icon: Icons.person_rounded,
                value: riderName.split(" ").first,
                label: "Rider",
                color: kPrimaryColor,
                theme: theme,
              ),
            ],
          ),

          const SizedBox(height: 16),

          Divider(color: theme.dividerColor.withOpacity(0.5), height: 1),

          const SizedBox(height: 14),

          // Route section
          Text(
            "Route",
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),

          _RouteRow(pickup: pickup, drop: drop, theme: theme),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final ThemeData theme;

  const _MiniStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.grey.shade500,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 40,
      width: 1,
      color: Theme.of(context).dividerColor.withOpacity(0.4),
    );
  }
}

class _RouteRow extends StatelessWidget {
  final String pickup;
  final String drop;
  final ThemeData theme;

  const _RouteRow({
    required this.pickup,
    required this.drop,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Dot line
        Column(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withOpacity(0.4),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            ...List.generate(
              4,
              (_) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Container(
                  width: 2,
                  height: 4,
                  color: Colors.grey.shade400,
                ),
              ),
            ),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Colors.red.withOpacity(0.4), blurRadius: 6),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pickup,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                drop,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dashboard Button
// ─────────────────────────────────────────────────────────────────────────────
class _DashboardButton extends StatefulWidget {
  final ThemeData theme;
  const _DashboardButton({required this.theme});

  @override
  State<_DashboardButton> createState() => _DashboardButtonState();
}

class _DashboardButtonState extends State<_DashboardButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.96,
      upperBound: 1.0,
    )..value = 1.0;
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _pressCtrl.reverse(),
      onTapUp: (_) {
        _pressCtrl.forward();
        HapticFeedback.lightImpact();
        Get.offAll(() => const DriverDashboardScreen());
      },
      onTapCancel: () => _pressCtrl.forward(),
      child: ScaleTransition(
        scale: _pressCtrl,
        child: Container(
          width: double.infinity,
          height: 58,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [kPrimaryColor, kPrimaryColor.withOpacity(0.8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: kPrimaryColor.withOpacity(0.4),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.dashboard_rounded, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Text(
                "Back to Dashboard",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Confetti
// ─────────────────────────────────────────────────────────────────────────────
class _ConfettiParticle {
  final double x;
  final double angle;
  final double speed;
  final double size;
  final Color color;
  final double rotationSpeed;

  _ConfettiParticle({required int seed})
    : x = (seed * 37.7 % 100) / 100,
      angle = (seed * 13.3 % 360) * math.pi / 180,
      speed = 0.4 + (seed * 7.1 % 60) / 100,
      size = 5 + (seed * 3.7 % 8),
      rotationSpeed = (seed % 2 == 0 ? 1 : -1) * (0.5 + seed % 3),
      color = [
        kPrimaryColor,
        Colors.orange,
        Colors.green,
        Colors.blue,
        Colors.pink,
        Colors.amber,
      ][seed % 6];
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final t = (progress * (0.5 + p.speed)).clamp(0.0, 1.0);
      if (t <= 0) continue;

      final x = p.x * size.width;
      final y = -20 + t * (size.height * 0.85);
      final opacity = t < 0.7 ? 1.0 : (1.0 - (t - 0.7) / 0.3);

      final paint = Paint()
        ..color = p.color.withOpacity(opacity.clamp(0.0, 1.0))
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * p.rotationSpeed * math.pi * 2);

      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: p.size,
        height: p.size * 0.5,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(2)),
        paint,
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) =>
      old.progress != progress;
}
