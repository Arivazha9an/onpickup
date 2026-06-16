// lib/screens/parcel/s9_driver_request_screen.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/Parcel/view/parcelModel.dart';

import '../../const/themes.dart';
import '../controller/parcelController.dart';
// ─────────────────────────────────────────────────────────────────────────────
// CONSTANTS
// ─────────────────────────────────────────────────────────────────────────────

const _kTimerSeconds = 10;
const Color _kOrange = Color(0xFFFF7A00); // kPrimaryColor

// ─────────────────────────────────────────────────────────────────────────────
// SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class DriverRequestScreen extends StatefulWidget {
  const DriverRequestScreen({super.key});

  @override
  State<DriverRequestScreen> createState() => _DriverRequestScreenState();
}

class _DriverRequestScreenState extends State<DriverRequestScreen> {
  late final ParcelController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = Get.find<ParcelController>();
  }

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          // ── MAP ─────────────────────────────────────────────────────────────
          Obx(() => GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _ctrl.order.value.pickup?.latLng ??
                  _ctrl.currentLocation.value,
              zoom: 14,
            ),
            markers:              _ctrl.markers,
            polylines:            _ctrl.polylines,
            myLocationEnabled:    false,
            myLocationButtonEnabled: false,
            zoomControlsEnabled:  false,
            mapToolbarEnabled:    false,
            compassEnabled:       false,
          )),

          // ── TOP: Cancel pill ─────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: _CancelPill(ctrl: _ctrl),
            ),
          ),

          // ── LEFT-SIDE DRIVER CARDS ─────────────────────────────────────────
          // Cards slide in from off-screen left, stacked vertically
          SafeArea(
            child: Align(
              alignment: Alignment.centerLeft,
              child: Obx(() {
                final drivers = _ctrl.availableDrivers.toList();
                if (drivers.isEmpty) return const SizedBox.shrink();

                return Container(
                  width: MediaQuery.of(context).size.width * 0.78,
                  constraints: const BoxConstraints(maxWidth: 340),
                  padding: const EdgeInsets.only(top: 64, bottom: 24),
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: drivers.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final driver = drivers[i];
                      return _SlideInDriverCard(
                        key: ValueKey('driver_${driver.id}'),
                        driver:     driver,
                        ctrl:       _ctrl,
                        slideDelay: Duration(milliseconds: i * 120),
                        onAccept: () => _ctrl.selectDriver(driver),
                        onDecline: () {
                          _ctrl.availableDrivers
                              .removeWhere((d) => d.id == driver.id);
                          _ctrl.driverCounterOffers.remove(driver.id);
                          _ctrl.availableDrivers.refresh();
                        },
                        onExpired: () {
                          _ctrl.availableDrivers
                              .removeWhere((d) => d.id == driver.id);
                          _ctrl.driverCounterOffers.remove(driver.id);
                          _ctrl.availableDrivers.refresh();
                        },
                      );
                    },
                  ),
                );
              }),
            ),
          ),

          // ── CHOOSE HEADER (top-right area) ───────────────────────────────
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 16, top: 14),
                child: Obx(() {
                  final count = _ctrl.availableDrivers.length;
                  if (count == 0) return const SizedBox.shrink();
                  return _CountBadge(count: count);
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SLIDE-IN DRIVER CARD
// Slides from left, has a 10-second timer on Accept button.
// ─────────────────────────────────────────────────────────────────────────────

class _SlideInDriverCard extends StatefulWidget {
  const _SlideInDriverCard({
    super.key,
    required this.driver,
    required this.ctrl,
    required this.slideDelay,
    required this.onAccept,
    required this.onDecline,
    required this.onExpired,
  });

  final DriverModel      driver;
  final ParcelController ctrl;
  final Duration         slideDelay;
  final VoidCallback     onAccept;
  final VoidCallback     onDecline;
  final VoidCallback     onExpired;

  @override
  State<_SlideInDriverCard> createState() => _SlideInDriverCardState();
}

class _SlideInDriverCardState extends State<_SlideInDriverCard>
    with TickerProviderStateMixin {
  // Entry slide animation
  late final AnimationController _slideCtrl;
  late final Animation<Offset>   _slideAnim;
  late final Animation<double>   _fadeAnim;

  // Timer
  late final AnimationController _timerCtrl;
  late final Animation<double>   _timerAnim;
  Timer? _expiryTimer;

  // Price pulse
  late final AnimationController _priceCtrl;
  late final Animation<double>   _pricePulse;

  bool _accepted = false;

  @override
  void initState() {
    super.initState();

    // ── Slide in from left ──────────────────────────────────────────────────
    _slideCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 480),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(-1.4, 0),
      end:   Offset.zero,
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
    _fadeAnim = CurvedAnimation(parent: _slideCtrl, curve: Curves.easeIn);

    // ── 10-second countdown arc ─────────────────────────────────────────────
    _timerCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(seconds: _kTimerSeconds),
    );
    _timerAnim = Tween<double>(begin: 1.0, end: 0.0).animate(_timerCtrl);

    // ── Price pulse when counter offer ──────────────────────────────────────
    _priceCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _pricePulse = Tween<double>(begin: 1.0, end: 1.07)
        .animate(CurvedAnimation(parent: _priceCtrl, curve: Curves.easeInOut));

    // Start entry after delay
    Future.delayed(widget.slideDelay, () {
      if (mounted) {
        _slideCtrl.forward();
        _timerCtrl.forward();
        // Auto-expire after timer
        _expiryTimer = Timer(
          Duration(seconds: _kTimerSeconds) + widget.slideDelay,
              () {
            if (mounted && !_accepted) widget.onExpired();
          },
        );
      }
    });
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    _timerCtrl.dispose();
    _priceCtrl.dispose();
    _expiryTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final isDark  = theme.brightness == Brightness.dark;
    final bg      = theme.cardColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    final divider = theme.dividerColor;

    return SlideTransition(
      position: _slideAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Obx(() {
          final hasCounter   = widget.ctrl.driverHasCounter(widget.driver.id);
          final displayPrice = widget.ctrl.getDriverDisplayPrice(widget.driver.id);
          final baseFare     = widget.ctrl.fare.value;
          final driver       = widget.driver;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            decoration: BoxDecoration(
              color:        bg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: hasCounter
                    ? _kOrange.withOpacity(0.6)
                    : divider.withOpacity(isDark ? 0.3 : 0.8),
                width: hasCounter ? 1.5 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color:      Colors.black.withOpacity(isDark ? 0.5 : 0.12),
                  blurRadius: 20,
                  offset:     const Offset(4, 6),
                ),
                if (hasCounter)
                  BoxShadow(
                    color:      _kOrange.withOpacity(0.08),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Timer strip at top ──────────────────────────────────
                  AnimatedBuilder(
                    animation: _timerAnim,
                    builder: (_, __) => _TimerStrip(
                      progress: _timerAnim.value,
                      seconds:  (_timerAnim.value * _kTimerSeconds).ceil(),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                    child: Column(
                      mainAxisSize:       MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Top row: avatar + info + price ───────────────
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _Avatar(
                              url:        driver.photoUrl,
                              isPlatinum: driver.isPlatinum,
                              isDark:     isDark,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    driver.name,
                                    style: TextStyle(
                                      color:      t1,
                                      fontSize:   15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    maxLines:  1,
                                    overflow:  TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Row(children: [
                                    const Icon(Icons.star_rounded,
                                        color: Color(0xFFFFBB00), size: 13),
                                    const SizedBox(width: 3),
                                    Text(
                                      driver.rating.toStringAsFixed(2),
                                      style: TextStyle(
                                          color: t1, fontSize: 12,
                                          fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${driver.totalRides} rides',
                                      style: TextStyle(color: t2, fontSize: 11),
                                    ),
                                  ]),
                                  if (driver.vehicleModel.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(driver.vehicleModel,
                                        style: TextStyle(
                                            color: t2, fontSize: 11)),
                                  ],
                                  // ETA + plate chips
                                  const SizedBox(height: 6),
                                  Wrap(spacing: 6, children: [
                                    if (driver.vehicleNumber.isNotEmpty)
                                      _Chip(
                                        label: driver.vehicleNumber,
                                        color: t2,
                                        isDark: isDark,
                                      ),
                                    _Chip(
                                      label:  '${driver.eta} min',
                                      color:  _kOrange,
                                      isDark: isDark,
                                      icon:   Icons.access_time_rounded,
                                    ),
                                  ]),
                                  if (driver.isPlatinum) ...[
                                    const SizedBox(height: 4),
                                    Text('⭐ Platinum',
                                        style: const TextStyle(
                                          color:      Color(0xFF9C6FFF),
                                          fontSize:   11,
                                          fontWeight: FontWeight.w700,
                                        )),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // ── Price block ────────────────────────────────
                            _PriceBlock(
                              hasCounter:   hasCounter,
                              displayPrice: displayPrice,
                              baseFare:     baseFare,
                              pulse:        _pricePulse,
                              t1:           t1,
                              t2:           t2,
                            ),
                          ],
                        ),

                        // ── Counter banner ─────────────────────────────────
                        if (hasCounter) ...[
                          const SizedBox(height: 10),
                          _CounterBanner(
                            counterPrice: displayPrice,
                            baseFare:     baseFare,
                          ),
                        ],

                        const SizedBox(height: 12),
                        Divider(color: divider.withOpacity(0.5), height: 1),
                        const SizedBox(height: 12),

                        // ── Action buttons ─────────────────────────────────
                        Row(children: [
                          // Decline
                          Expanded(
                            child: _ActionButton(
                              label:   'Skip',
                              icon:    Icons.close_rounded,
                              color:   t2,
                              bgColor: divider.withOpacity(0.4),
                              onTap:   widget.onDecline,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Accept with timer arc
                          Expanded(
                            flex: 2,
                            child: AnimatedBuilder(
                              animation: _timerAnim,
                              builder: (_, __) => _AcceptButton(
                                hasCounter:   hasCounter,
                                displayPrice: displayPrice,
                                baseFare:     baseFare,
                                progress:     _timerAnim.value,
                                seconds: (_timerAnim.value * _kTimerSeconds).ceil(),
                                onTap: () {
                                  _accepted = true;
                                  _expiryTimer?.cancel();
                                  HapticFeedback.mediumImpact();
                                  widget.onAccept();
                                },
                              ),
                            ),
                          ),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TIMER STRIP — thin progress bar at top of card
// ─────────────────────────────────────────────────────────────────────────────

class _TimerStrip extends StatelessWidget {
  const _TimerStrip({required this.progress, required this.seconds});
  final double progress; // 1.0 → 0.0
  final int    seconds;

  @override
  Widget build(BuildContext context) {
    // Color shifts: green → orange → red
    final Color barColor = Color.lerp(
      Colors.red,
      _kOrange,
      (progress * 2).clamp(0.0, 1.0),
    )!;

    return Stack(
      children: [
        Container(
          height: 3,
          color: barColor.withOpacity(0.15),
        ),
        FractionallySizedBox(
          widthFactor: progress,
          child: Container(
            height: 3,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [barColor.withOpacity(0.6), barColor],
              ),
            ),
          ),
        ),
        // Seconds label at right end
        Positioned(
          right: 8, top: 4,
          child: Text(
            '${seconds}s',
            style: TextStyle(
              fontSize:   9,
              fontWeight: FontWeight.w700,
              color:      barColor,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ACCEPT BUTTON with circular timer arc
// ─────────────────────────────────────────────────────────────────────────────

class _AcceptButton extends StatefulWidget {
  const _AcceptButton({
    required this.hasCounter,
    required this.displayPrice,
    required this.baseFare,
    required this.progress,
    required this.seconds,
    required this.onTap,
  });

  final bool     hasCounter;
  final double   displayPrice;
  final double   baseFare;
  final double   progress;  // 1.0 → 0.0
  final int      seconds;
  final VoidCallback onTap;

  @override
  State<_AcceptButton> createState() => _AcceptButtonState();
}

class _AcceptButtonState extends State<_AcceptButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final price = widget.hasCounter ? widget.displayPrice : widget.baseFare;
    final grad  = widget.hasCounter
        ? [const Color(0xFFFF9800), const Color(0xFFFF6D00)]
        : [_kOrange, const Color(0xFFFF5500)];

    return GestureDetector(
      onTapDown:  (_) => setState(() => _pressed = true),
      onTapUp:    (_) { setState(() => _pressed = false); widget.onTap(); },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale:    _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 70),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            gradient:     LinearGradient(colors: grad,
                begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color:      grad.first.withOpacity(0.4),
                blurRadius: 14,
                offset:     const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Timer arc
              SizedBox(
                width: 28, height: 28,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(28, 28),
                      painter: _ArcPainter(progress: widget.progress),
                    ),
                    Text(
                      '${widget.seconds}',
                      style: const TextStyle(
                        color:      Colors.white,
                        fontSize:   10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Accept',
                    style: TextStyle(
                      color:      Colors.white,
                      fontSize:   14,
                      fontWeight: FontWeight.w800,
                      height:     1,
                    ),
                  ),
                  Text(
                    '₹${price.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color:      Colors.white70,
                      fontSize:   11,
                      fontWeight: FontWeight.w600,
                      height:     1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ARC PAINTER — countdown ring
// ─────────────────────────────────────────────────────────────────────────────

class _ArcPainter extends CustomPainter {
  const _ArcPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = math.min(cx, cy) - 2;

    // Background ring
    canvas.drawCircle(
      Offset(cx, cy), r,
      Paint()
        ..color       = Colors.white.withOpacity(0.2)
        ..style       = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Progress arc
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color       = Colors.white
        ..style       = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap   = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.progress != progress;
}

// ─────────────────────────────────────────────────────────────────────────────
// ACTION BUTTON (Decline / Skip)
// ─────────────────────────────────────────────────────────────────────────────

class _ActionButton extends StatefulWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });
  final String     label;
  final IconData   icon;
  final Color      color;
  final Color      bgColor;
  final VoidCallback onTap;

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown:   (_) => setState(() => _pressed = true),
      onTapUp:     (_) { setState(() => _pressed = false); widget.onTap(); },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale:    _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 70),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color:        widget.bgColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: widget.color, size: 14),
              const SizedBox(width: 5),
              Text(
                widget.label,
                style: TextStyle(
                  color:      widget.color,
                  fontSize:   14,
                  fontWeight: FontWeight.w700,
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
// CANCEL PILL (top-left)
// ─────────────────────────────────────────────────────────────────────────────

class _CancelPill extends StatelessWidget {
  const _CancelPill({required this.ctrl});
  final ParcelController ctrl;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showCancelSheet(context, ctrl),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color:        Colors.red.shade700,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color:      Colors.red.withOpacity(0.35),
              blurRadius: 12,
              offset:     const Offset(0, 4),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.close_rounded, color: Colors.white, size: 15),
            SizedBox(width: 6),
            Text(
              'Cancel',
              style: TextStyle(
                color:      Colors.white,
                fontSize:   13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCancelSheet(BuildContext context, ParcelController ctrl) {
    showModalBottomSheet(
      context:             context,
      backgroundColor:     Colors.transparent,
      isScrollControlled:  true,
      builder: (_) => _CancelSheet(
        onConfirm: () {
          ctrl.cancelOrder();
          Get.until((route) => route.isFirst);
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// COUNT BADGE (top-right)
// ─────────────────────────────────────────────────────────────────────────────

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme  = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Container(
        key: ValueKey(count),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color:        isDark
              ? Colors.black.withOpacity(0.7)
              : Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _kOrange.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(
              color:      Colors.black.withOpacity(0.15),
              blurRadius: 12,
              offset:     const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$count',
              style: const TextStyle(
                color:      _kOrange,
                fontSize:   22,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              count == 1 ? 'offer' : 'offers',
              style: TextStyle(
                color:      theme.colorScheme.onSurface.withOpacity(0.5),
                fontSize:   10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PRICE BLOCK
// ─────────────────────────────────────────────────────────────────────────────

class _PriceBlock extends StatelessWidget {
  const _PriceBlock({
    required this.hasCounter,
    required this.displayPrice,
    required this.baseFare,
    required this.pulse,
    required this.t1,
    required this.t2,
  });

  final bool             hasCounter;
  final double           displayPrice;
  final double           baseFare;
  final Animation<double> pulse;
  final Color            t1, t2;

  @override
  Widget build(BuildContext context) {
    if (!hasCounter) {
      return Column(
        mainAxisSize:        MainAxisSize.min,
        crossAxisAlignment:  CrossAxisAlignment.end,
        children: [
          Text(
            '₹${baseFare.toStringAsFixed(0)}',
            style: TextStyle(
              color:      t1,
              fontSize:   22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color:        const Color(0xFF4CAF50).withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              '👍 Your fare',
              style: TextStyle(
                color:      Color(0xFF4CAF50),
                fontSize:   9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    }

    return ScaleTransition(
      scale: pulse,
      child: Column(
        mainAxisSize:       MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color:        _kOrange.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
              border:       Border.all(color: _kOrange, width: 1.2),
            ),
            child: Text(
              '₹${displayPrice.toStringAsFixed(0)}',
              style: const TextStyle(
                color:      _kOrange,
                fontSize:   20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '₹${baseFare.toStringAsFixed(0)}',
            style: TextStyle(
              color:       t2,
              fontSize:    11,
              decoration:  TextDecoration.lineThrough,
              decorationColor: t2,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// COUNTER BANNER
// ─────────────────────────────────────────────────────────────────────────────

class _CounterBanner extends StatelessWidget {
  const _CounterBanner({required this.counterPrice, required this.baseFare});
  final double counterPrice, baseFare;

  @override
  Widget build(BuildContext context) {
    final diff     = counterPrice - baseFare;
    final isHigher = diff > 0;
    final label    =
        '${isHigher ? '+' : ''}₹${diff.abs().toStringAsFixed(0)} ${isHigher ? 'above' : 'below'} your offer';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color:        _kOrange.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border:       Border.all(color: _kOrange.withOpacity(0.3)),
      ),
      child: Row(children: [
        const Icon(Icons.swap_horiz_rounded, color: _kOrange, size: 16),
        const SizedBox(width: 7),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)),
              children: [
                const TextSpan(text: 'Driver countered — '),
                TextSpan(
                  text:  label,
                  style: const TextStyle(
                      color: _kOrange, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CHIP
// ─────────────────────────────────────────────────────────────────────────────

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color,
    required this.isDark, this.icon});
  final String   label;
  final Color    color;
  final bool     isDark;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color:        color.withOpacity(isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              color:      color,
              fontSize:   10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// AVATAR
// ─────────────────────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.url,
    required this.isPlatinum,
    required this.isDark,
  });
  final String url;
  final bool   isPlatinum, isDark;

  @override
  Widget build(BuildContext context) {
    final circle = CircleAvatar(
      radius:          22,
      backgroundColor: isDark ? const Color(0xFF2E2E2E) : const Color(0xFFF0F0F0),
      backgroundImage: url.isNotEmpty ? NetworkImage(url) : null,
      child: url.isEmpty
          ? Icon(Icons.person,
          color: isDark ? Colors.white38 : Colors.black26, size: 22)
          : null,
    );

    if (!isPlatinum) return circle;

    return Container(
      decoration: const BoxDecoration(
        shape:    BoxShape.circle,
        gradient: SweepGradient(colors: [
          Color(0xFF9C6FFF),
          Color(0xFF6A3FBF),
          Color(0xFF9C6FFF),
        ]),
      ),
      padding: const EdgeInsets.all(2.5),
      child:   circle,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CANCEL SHEET
// ─────────────────────────────────────────────────────────────────────────────

class _CancelSheet extends StatelessWidget {
  const _CancelSheet({required this.onConfirm});
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final theme  = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg     = isDark ? const Color(0xFF1C1C1C) : Colors.white;
    final t1     = theme.colorScheme.onSurface;
    final t2     = theme.colorScheme.onSurface.withOpacity(0.5);

    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
      decoration: BoxDecoration(
        color:        bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color:        theme.dividerColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Text('Cancel request?',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: t1)),
          const SizedBox(height: 8),
          Text(
            'Are you sure you want to cancel this parcel delivery?',
            style:     TextStyle(color: t2, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  side: BorderSide(color: theme.dividerColor),
                ),
                child: Text('Keep',
                    style: TextStyle(
                        color: t1, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () { Navigator.pop(context); onConfirm(); },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Cancel',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}