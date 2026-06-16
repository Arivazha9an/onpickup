import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/Parcel/view/parcelModel.dart';
import 'package:onpick/const/colors.dart';

import '../../const/themes.dart';
import '../controller/parcelController.dart';

// ─────────────────────────────────────────────────────────────────────────────
// CONSTANTS  — use your color codes only
// ─────────────────────────────────────────────────────────────────────────────
const Color _kOrange    = Color(0xFFFF7A00);
const Color _kGreen     = Color(0xFFB5E848);
const int   _kTimerSecs = 30;

// ─────────────────────────────────────────────────────────────────────────────
// SEARCHING SCREEN
// ─────────────────────────────────────────────────────────────────────────────
class SearchingScreen extends StatefulWidget {
  const SearchingScreen({super.key});

  @override
  State<SearchingScreen> createState() => _SearchingScreenState();
}

class _SearchingScreenState extends State<SearchingScreen>
    with TickerProviderStateMixin {
  // Pulse
  late final AnimationController _pulseCtrl;
  late final AnimationController _carCtrl;
  late final Animation<double>   _pulse1, _pulse2, _pulse3;

  // Bottom sheet
  late final AnimationController _sheetCtrl;
  late final Animation<Offset>   _sheetSlide;

  final ParcelController ctrl = Get.find<ParcelController>();
  bool _hasDrivers = false;

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat();

    _pulse1 = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(
        parent: _pulseCtrl,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut)));
    _pulse2 = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(
        parent: _pulseCtrl,
        curve: const Interval(0.2, 0.8, curve: Curves.easeOut)));
    _pulse3 = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(
        parent: _pulseCtrl,
        curve: const Interval(0.4, 1.0, curve: Curves.easeOut)));

    _carCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 4))
      ..repeat();

    _sheetCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420));
    _sheetSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end:   Offset.zero,
    ).animate(CurvedAnimation(parent: _sheetCtrl, curve: Curves.easeOutCubic));
    _sheetCtrl.forward();

    ever(ctrl.availableDrivers, (drivers) {
      if (!mounted) return;
      final nowHas = (drivers as List).isNotEmpty;
      if (nowHas != _hasDrivers) {
        setState(() => _hasDrivers = nowHas);
        if (nowHas) HapticFeedback.mediumImpact();
      }
    });

    ever(ctrl.deliveryStatus, (status) {
      if (status == ParcelDeliveryStatus.driverSelected && mounted) {
        // Get.off(() => const ParcelOtpScreen(...));
      }
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _carCtrl.dispose();
    _sheetCtrl.dispose();
    super.dispose();
  }

  List<Widget> _orbitingIcons() {
    return List.generate(4, (i) {
      return AnimatedBuilder(
        animation: _carCtrl,
        builder: (_, __) {
          final angle  = (_carCtrl.value * 2 * math.pi) + (i * math.pi / 2);
          final radius = 72.0 + (i % 2) * 26;
          return Transform.translate(
            offset: Offset(
                math.cos(angle) * radius, math.sin(angle) * radius),
            child: Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                color:  Colors.white,
                shape:  BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8),
                ],
              ),
              child: const Icon(Icons.local_shipping_rounded,
                  color: _kOrange, size: 14),
            ),
          );
        },
      );
    });
  }

  void _showCancelSheet(BuildContext context) {
    showModalBottomSheet(
      context:            context,
      backgroundColor:    Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _CancelSheet(
        onCancel: () {
          ctrl.cancelSearch();
          Get.back();
          Get.back();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme  = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final size   = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // ── FULL SCREEN MAP ───────────────────────────────────────────────
          Obx(() => GoogleMap(
            initialCameraPosition: CameraPosition(
              target: ctrl.order.value.pickup?.latLng ??
                  ctrl.currentLocation.value,
              zoom: 14,
            ),
            markers:                 ctrl.markers,
            polylines:               ctrl.polylines,
            myLocationEnabled:       false,
            myLocationButtonEnabled: false,
            zoomControlsEnabled:     false,
            mapToolbarEnabled:       false,
            compassEnabled:          false,
          )),

          // ── PULSE RINGS (no drivers yet) ──────────────────────────────────
          if (!_hasDrivers)
            IgnorePointer(
              child: Center(
                child: AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (_, __) => SizedBox(
                    width: 300, height: 300,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        _PulseRing(scale: _pulse3.value,
                            opacity: 1 - _pulse3.value),
                        _PulseRing(scale: _pulse2.value,
                            opacity: 1 - _pulse2.value),
                        _PulseRing(scale: _pulse1.value,
                            opacity: 1 - _pulse1.value),
                        ..._orbitingIcons(),
                        Container(
                          width: 16, height: 16,
                          decoration: BoxDecoration(
                            color:  _kOrange,
                            shape:  BoxShape.circle,
                            border: Border.all(
                                color: Colors.white, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color:      _kOrange.withOpacity(0.55),
                                blurRadius: 14,
                                spreadRadius: 3,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // ── TOP LEFT: Cancel pill ─────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              child: _CancelPill(ctrl: ctrl),
            ),
          ),

          // ── TOP RIGHT: offer count badge ──────────────────────────────────
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 16, top: 12),
                child: Obx(() {
                  final count = ctrl.availableDrivers.length;
                  if (count == 0) return const SizedBox.shrink();
                  return _CountBadge(count: count, isDark: isDark);
                }),
              ),
            ),
          ),

          // ── INDRIVE-STYLE DRIVER CARDS (left side, float on map) ──────────
          // Cards appear on map directly — NOT inside bottom sheet
          SafeArea(
            child: Obx(() {
              final drivers = ctrl.availableDrivers.toList();
              if (drivers.isEmpty) return const SizedBox.shrink();

              return Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  // Width: ~88% so right edge is visible (map still peeking)
                  width: size.width * 0.88,
                  // Top padding below header buttons, bottom above sheet
                  margin: EdgeInsets.only(
                    top:    64,
                    bottom: size.height * 0.30 + 12,
                  ),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    itemCount:    drivers.length,
                    separatorBuilder: (_, __) =>
                    const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final driver = drivers[i];
                      return _SlideInDriverCard(
                        key:        ValueKey('card_${driver.id}'),
                        driver:     driver,
                        ctrl:       ctrl,
                        slideDelay: Duration(milliseconds: i * 110),
                        isDark:     isDark,
                        onAccept: () => ctrl.selectDriver(driver),
                        onDecline: () {
                          print('datadecliene');
                          // ctrl.availableDrivers
                          //     .removeWhere((d) => d.id == driver.id);
                          // ctrl.driverCounterOffers.remove(driver.id);
                          // ctrl.availableDrivers.refresh();
                          ctrl.declineDriver(driver.id);
                        },
                        onExpired: () {
                          ctrl.availableDrivers
                              .removeWhere((d) => d.id == driver.id);
                          ctrl.driverCounterOffers.remove(driver.id);
                          ctrl.availableDrivers.refresh();
                        },
                      );
                    },
                  ),
                ),
              );
            }),
          ),

          // ── BOTTOM SHEET — searching info only, no driver cards ───────────
          SlideTransition(
            position: _sheetSlide,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: _SearchingBottomSheet(
                pulseCtrl: _pulseCtrl,
                ctrl:      ctrl,
                isDark:    isDark,
                hasDrivers: _hasDrivers,
                onCancel:  () => _showCancelSheet(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BOTTOM SHEET — compact, only searching info / "choose a driver" header
// No driver cards here — they float on map above
// ─────────────────────────────────────────────────────────────────────────────
class _SearchingBottomSheet extends StatelessWidget {
  const _SearchingBottomSheet({
    required this.pulseCtrl,
    required this.ctrl,
    required this.isDark,
    required this.hasDrivers,
    required this.onCancel,
  });

  final AnimationController pulseCtrl;
  final ParcelController    ctrl;
  final bool                isDark;
  final bool                hasDrivers;
  final VoidCallback        onCancel;

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return Container(
      decoration: BoxDecoration(
        color:        card,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color:      Colors.black
                .withOpacity(isDark ? 0.55 : 0.14),
            blurRadius: 28,
            offset:     const Offset(0, -6),
          ),
        ],
      ),
      child: Obx(() {
        final drivers = ctrl.availableDrivers.toList();

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color:        divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // ── Header ───────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Row(children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: drivers.isEmpty
                        ? Column(
                      key: const ValueKey('searching'),
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedBuilder(
                          animation: pulseCtrl,
                          builder: (_, __) {
                            const msgs = [
                              'Searching for drivers…',
                              'Connecting nearby drivers…',
                              'Checking availability…',
                            ];
                            final idx =
                                (pulseCtrl.value * msgs.length)
                                    .floor() %
                                    msgs.length;
                            return Text(msgs[idx],
                                style: TextStyle(
                                  color:      t1,
                                  fontSize:   18,
                                  fontWeight: FontWeight.w800,
                                ));
                          },
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Offers usually arrive within 5 min',
                          style: TextStyle(
                              color: t2, fontSize: 13),
                        ),
                      ],
                    )
                        : Column(
                      key: const ValueKey('drivers'),
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Choose a driver',
                          style: TextStyle(
                            color:         t1,
                            fontSize:      22,
                            fontWeight:    FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${drivers.length} '
                              '${drivers.length == 1 ? 'offer' : 'offers'} available',
                          style: TextStyle(
                              color: t2, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
                _SearchingBadge(pulseCtrl: pulseCtrl),
              ]),
            ),

            // ── Progress bar (searching) ──────────────────────────────────
            if (drivers.isEmpty) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _ProgressBar(pulseCtrl: pulseCtrl),
              ),
              const SizedBox(height: 14),
              // Route summary
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                child: _RouteSummary(
                    ctrl: ctrl, t1: t1, t2: t2, divider: divider),
              ),
            ],

            const SizedBox(height: 14),

            // ── Cancel button ─────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(
                  16, 0, 16,
                  MediaQuery.of(context).padding.bottom + 12),
              child: SizedBox(
                width:  double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: onCancel,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                        color: divider.withOpacity(0.5)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text(
                    'Cancel request',
                    style: TextStyle(
                      color:      Color(0xFFFF4444),
                      fontSize:   15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SLIDE-IN DRIVER CARD — slides from left like InDrive
// ─────────────────────────────────────────────────────────────────────────────
class _SlideInDriverCard extends StatefulWidget {
  const _SlideInDriverCard({
    super.key,
    required this.driver,
    required this.ctrl,
    required this.slideDelay,
    required this.isDark,
    required this.onAccept,
    required this.onDecline,
    required this.onExpired,
  });

  final DriverModel      driver;
  final ParcelController ctrl;
  final Duration         slideDelay;
  final bool             isDark;
  final VoidCallback     onAccept;
  final VoidCallback     onDecline;
  final VoidCallback     onExpired;

  @override
  State<_SlideInDriverCard> createState() => _SlideInDriverCardState();
}

class _SlideInDriverCardState extends State<_SlideInDriverCard>
    with TickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final Animation<Offset>   _slideAnim;
  late final Animation<double>   _fadeAnim;

  late final AnimationController _timerCtrl;
  late final Animation<double>   _timerAnim;
  Timer? _expiryTimer;

  late final AnimationController _priceCtrl;
  late final Animation<double>   _pricePulse;

  bool _accepted       = false;
  bool _acceptPressed  = false;
  bool _declinePressed = false;

  @override
  void initState() {
    super.initState();

    // Slide from left (InDrive style)
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 480));
    _slideAnim = Tween<Offset>(
      begin: const Offset(-1.3, 0),
      end:   Offset.zero,
    ).animate(CurvedAnimation(
        parent: _entryCtrl, curve: Curves.easeOutCubic));
    _fadeAnim = CurvedAnimation(
        parent: _entryCtrl, curve: Curves.easeIn);

    _timerCtrl = AnimationController(
      vsync:    this,
      duration: const Duration(seconds: _kTimerSecs),
    );
    _timerAnim = Tween<double>(begin: 1.0, end: 0.0)
        .animate(_timerCtrl);

    _priceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
    _pricePulse = Tween<double>(begin: 1.0, end: 1.06)
        .animate(CurvedAnimation(
        parent: _priceCtrl, curve: Curves.easeInOut));

    Future.delayed(widget.slideDelay, () {
      if (!mounted) return;
      _entryCtrl.forward();
      _timerCtrl.forward();
      _expiryTimer = Timer(
        Duration(seconds: _kTimerSecs) + widget.slideDelay,
            () { if (mounted && !_accepted) widget.onExpired(); },
      );
    });
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _timerCtrl.dispose();
    _priceCtrl.dispose();
    _expiryTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return SlideTransition(
      position: _slideAnim,
      child: FadeTransition(
        opacity: _fadeAnim,
        child: Obx(() {
          final hasCounter   =
          widget.ctrl.driverHasCounter(widget.driver.id);
          final displayPrice =
          widget.ctrl.getDriverDisplayPrice(widget.driver.id);
          final baseFare     = widget.ctrl.fare.value;
          final driver       = widget.driver;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: hasCounter
                    ? _kOrange.withOpacity(0.65)
                    : divider.withOpacity(
                    widget.isDark ? 0.25 : 0.7),
                width: hasCounter ? 1.5 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(
                      widget.isDark ? 0.45 : 0.12),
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
              borderRadius: BorderRadius.circular(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Timer strip ───────────────────────────────────────
                  AnimatedBuilder(
                    animation: _timerAnim,
                    builder: (_, __) => _TimerStrip(
                      progress: _timerAnim.value,
                      seconds:
                      (_timerAnim.value * _kTimerSecs).ceil(),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ── Top row ─────────────────────────────────────
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Avatar
                            _Avatar(
                              url:        driver.photoUrl,
                              isPlatinum: driver.isPlatinum,
                              isDark:     widget.isDark,
                            ),
                            const SizedBox(width: 10),

                            // Info
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  // Plate number LARGE — InDrive style
                                  Row(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.center,
                                    children: [
                                      Text(
                                        driver.vehicleNumber
                                            .isNotEmpty
                                            ? driver.vehicleNumber
                                            : driver.name,
                                        style: TextStyle(
                                          color:      t1,
                                          fontSize:   20,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: -0.5,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      // ETA chip — right of plate
                                      Container(
                                        padding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3),
                                        decoration: BoxDecoration(
                                          color: t2.withOpacity(
                                              widget.isDark
                                                  ? 0.12
                                                  : 0.08),
                                          borderRadius:
                                          BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${driver.eta} min',
                                          style: TextStyle(
                                            color:      t2,
                                            fontSize:   13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 4),

                                  // Your fare / counter badge
                                  Row(
                                    children: [
                                      if (!hasCounter)
                                        Container(
                                          padding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3),
                                          decoration: BoxDecoration(
                                            color: _kGreen
                                                .withOpacity(0.15),
                                            borderRadius:
                                            BorderRadius.circular(
                                                8),
                                          ),
                                          child: const Row(
                                            mainAxisSize:
                                            MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons
                                                    .thumb_up_alt_rounded,
                                                color: _kGreen,
                                                size: 11,
                                              ),
                                              SizedBox(width: 4),
                                              Text(
                                                'Your fare',
                                                style: TextStyle(
                                                  color:      _kGreen,
                                                  fontSize:   11,
                                                  fontWeight:
                                                  FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      if (driver.vehicleType
                                          .isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3),
                                          decoration: BoxDecoration(
                                            color: divider
                                                .withOpacity(0.5),
                                            borderRadius:
                                            BorderRadius.circular(
                                                8),
                                          ),
                                          child: Text(
                                            driver.vehicleType,
                                            style: TextStyle(
                                              color:      t2,
                                              fontSize:   11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),

                                  const SizedBox(height: 4),

                                  // Driver name + rating + rides
                                  Row(children: [
                                    _Avatar(
                                      url:        driver.photoUrl,
                                      isPlatinum: false,
                                      isDark:     widget.isDark,
                                      radius:     11,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        driver.name,
                                        style: TextStyle(
                                          color:      t1,
                                          fontSize:   13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines:  1,
                                        overflow:  TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.star_rounded,
                                        color: Color(0xFFFFBB00),
                                        size: 12),
                                    const SizedBox(width: 2),
                                    Text(
                                      driver.rating.toStringAsFixed(2),
                                      style: TextStyle(
                                          color:      t1,
                                          fontSize:   12,
                                          fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${driver.totalRides} rides',
                                      style: TextStyle(
                                          color: t2, fontSize: 11),
                                    ),
                                  ]),

                                  if (driver.vehicleModel.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          top: 2),
                                      child: Text(
                                        driver.vehicleModel,
                                        style: TextStyle(
                                            color: t2, fontSize: 11),
                                      ),
                                    ),

                                  if (driver.isPlatinum)
                                    const Padding(
                                      padding:
                                      EdgeInsets.only(top: 4),
                                      child: Text(
                                        '⭐ Platinum driver',
                                        style: TextStyle(
                                          color:      Color(0xFF9C6FFF),
                                          fontSize:   11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 8),

                            // Price block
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

                        // Counter banner
                        if (hasCounter) ...[
                          const SizedBox(height: 10),
                          _CounterBanner(
                            counterPrice: displayPrice,
                            baseFare:     baseFare,
                            t2:           t2,
                          ),
                        ],

                        const SizedBox(height: 12),
                        Divider(
                            color: divider.withOpacity(0.5),
                            height: 1),
                        const SizedBox(height: 12),

                        // ── Action buttons ───────────────────────────────
                        Row(children: [
                          // DECLINE
                          Expanded(
                            child: GestureDetector(
                              onTapDown: (_) => setState(
                                      () => _declinePressed = true),
                              onTapUp: (_) {
                                setState(
                                        () => _declinePressed = false);
                                widget.onDecline();
                              },
                              onTapCancel: () => setState(
                                      () => _declinePressed = false),
                              child: AnimatedScale(
                                scale: _declinePressed ? 0.96 : 1.0,
                                duration:
                                const Duration(milliseconds: 70),
                                child: Container(
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color: divider.withOpacity(
                                        widget.isDark ? 0.35 : 0.5),
                                    borderRadius:
                                    BorderRadius.circular(14),
                                  ),
                                  child: Center(
                                    child: Text('Decline',
                                        style: TextStyle(
                                          color:      t2,
                                          fontSize:   15,
                                          fontWeight: FontWeight.w700,
                                        )),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),

                          // ACCEPT with timer arc
                          Expanded(
                            flex: 2,
                            child: AnimatedBuilder(
                              animation: _timerAnim,
                              builder: (_, __) => GestureDetector(
                                onTapDown: (_) => setState(
                                        () => _acceptPressed = true),
                                onTapUp: (_) {
                                  setState(
                                          () => _acceptPressed = false);
                                  _accepted = true;
                                  _expiryTimer?.cancel();
                                  HapticFeedback.mediumImpact();
                                  widget.onAccept();
                                },
                                onTapCancel: () => setState(
                                        () => _acceptPressed = false),
                                child: AnimatedScale(
                                  scale: _acceptPressed ? 0.97 : 1.0,
                                  duration: const Duration(
                                      milliseconds: 70),
                                  child: Container(
                                    height: 50,
                                    decoration: BoxDecoration(
                                      // Use _kGreen (your color) for accept
                                      gradient: LinearGradient(
                                        colors: hasCounter
                                            ? [
                                          const Color(0xFFFF9800),
                                          const Color(0xFFFF6D00),
                                        ]
                                            : [
                                          kPrimaryColor,
                                          kPrimaryColor,
                                        ],
                                        begin: Alignment.topLeft,
                                        end:   Alignment.bottomRight,
                                      ),
                                      borderRadius:
                                      BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: (hasCounter
                                              ? _kOrange
                                              : kPrimaryColor)
                                              .withOpacity(0.4),
                                          blurRadius: 16,
                                          offset:
                                          const Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                      MainAxisAlignment.center,
                                      children: [
                                        // Timer arc
                                        SizedBox(
                                          width: 28, height: 28,
                                          child: Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              CustomPaint(
                                                size:
                                                const Size(28, 28),
                                                painter: _ArcPainter(
                                                    progress: _timerAnim
                                                        .value),
                                              ),
                                              Text(
                                                '${(_timerAnim.value * _kTimerSecs).ceil()}',
                                                style: const TextStyle(
                                                  color:  Colors.black87,
                                                  fontSize:   9,
                                                  fontWeight:
                                                  FontWeight.w900,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            const Text('Accept',
                                                style: TextStyle(
                                                  color: Colors.black87,
                                                  fontSize:   15,
                                                  fontWeight:
                                                  FontWeight.w800,
                                                  height: 1,
                                                )),
                                            Text(
                                              hasCounter
                                                  ? '₹${displayPrice.toStringAsFixed(0)}'
                                                  : '₹${baseFare.toStringAsFixed(0)}',
                                              style: const TextStyle(
                                                color:  Colors.black54,
                                                fontSize:   12,
                                                fontWeight: FontWeight.w600,
                                                height: 1.2,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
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
// TIMER STRIP
// ─────────────────────────────────────────────────────────────────────────────
class _TimerStrip extends StatelessWidget {
  const _TimerStrip({required this.progress, required this.seconds});
  final double progress;
  final int    seconds;

  @override
  Widget build(BuildContext context) {
    final color = Color.lerp(
      Colors.red,
      _kOrange,
      (progress * 2).clamp(0.0, 1.0),
    )!;

    return SizedBox(
      height: 18,
      child: Stack(
        children: [
          Container(height: 3, color: color.withOpacity(0.15)),
          FractionallySizedBox(
            widthFactor: progress,
            child: Container(
              height: 3,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [color.withOpacity(0.5), color]),
              ),
            ),
          ),
          Positioned(
            right: 8, top: 3,
            child: Text('${seconds}s',
                style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: color)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ARC PAINTER
// ─────────────────────────────────────────────────────────────────────────────
class _ArcPainter extends CustomPainter {
  const _ArcPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r  = math.min(cx, cy) - 2;

    canvas.drawCircle(
      Offset(cx, cy), r,
      Paint()
        ..color       = Colors.black.withOpacity(0.2)
        ..style       = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color       = Colors.black87
        ..style       = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap   = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.progress != progress;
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

  final bool              hasCounter;
  final double            displayPrice, baseFare;
  final Animation<double> pulse;
  final Color             t1, t2;

  @override
  Widget build(BuildContext context) {
    if (!hasCounter) {
      return Text(
        '₹${baseFare.toStringAsFixed(0)}',
        style: TextStyle(
          color:         t1,
          fontSize:      24,
          fontWeight:    FontWeight.w900,
          letterSpacing: -0.5,
        ),
      );
    }

    return ScaleTransition(
      scale: pulse,
      child: Column(
        mainAxisSize:       MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 5),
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
              color:           t2,
              fontSize:        12,
              decoration:      TextDecoration.lineThrough,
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
  const _CounterBanner({
    required this.counterPrice,
    required this.baseFare,
    required this.t2,
  });
  final double counterPrice, baseFare;
  final Color  t2;

  @override
  Widget build(BuildContext context) {
    final diff     = counterPrice - baseFare;
    final isHigher = diff > 0;
    final label    =
        '${isHigher ? '+' : ''}₹${diff.abs().toStringAsFixed(0)} '
        '${isHigher ? 'above' : 'below'} your offer';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color:        _kOrange.withOpacity(0.07),
        borderRadius: BorderRadius.circular(12),
        border:       Border.all(color: _kOrange.withOpacity(0.28)),
      ),
      child: Row(children: [
        const Icon(Icons.swap_horiz_rounded, color: _kOrange, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: TextStyle(fontSize: 13, color: t2),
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
// ROUTE SUMMARY
// ─────────────────────────────────────────────────────────────────────────────
class _RouteSummary extends StatelessWidget {
  const _RouteSummary({
    required this.ctrl,
    required this.t1,
    required this.t2,
    required this.divider,
  });
  final ParcelController ctrl;
  final Color            t1, t2, divider;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        divider.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Obx(() => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RouteRow(
            dot:  kPrimaryColor,
            text: ctrl.order.value.pickup?.address ?? '',
            t2:   t2,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 3),
            child: Container(
              width: 1.5, height: 14,
              color: divider,
              margin: const EdgeInsets.symmetric(vertical: 2),
            ),
          ),
          _RouteRow(
            dot:  kDropRed,
            text: ctrl.order.value.dropoff?.address ?? '',
            t2:   t2,
          ),
          if (ctrl.comment.value.isNotEmpty) ...[
            const SizedBox(height: 8),
            Divider(color: divider.withOpacity(0.4), height: 1),
            const SizedBox(height: 8),
            Row(children: [
              Icon(Icons.chat_bubble_outline, size: 13, color: t2),
              const SizedBox(width: 8),
              Expanded(
                child: Text(ctrl.comment.value,
                    style: TextStyle(fontSize: 12, color: t2)),
              ),
            ]),
          ],
        ],
      )),
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow(
      {required this.dot, required this.text, required this.t2});
  final Color  dot;
  final String text;
  final Color  t2;

  @override
  Widget build(BuildContext context) => Row(children: [
    Container(
      width: 8, height: 8,
      decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
    ),
    const SizedBox(width: 10),
    Expanded(
      child: Text(text,
          style: TextStyle(
              fontSize: 13,
              color:    t2,
              fontWeight: FontWeight.w500),
          maxLines:  2,
          overflow:  TextOverflow.ellipsis),
    ),
  ]);
}

// ─────────────────────────────────────────────────────────────────────────────
// SEARCHING BADGE
// ─────────────────────────────────────────────────────────────────────────────
class _SearchingBadge extends StatelessWidget {
  const _SearchingBadge({required this.pulseCtrl});
  final AnimationController pulseCtrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color:        _kOrange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border:       Border.all(color: _kOrange.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: pulseCtrl,
            builder: (_, __) => Container(
              width: 7, height: 7,
              decoration: BoxDecoration(
                color:  _kOrange
                    .withOpacity(0.4 + 0.6 * pulseCtrl.value),
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 5),
          const Text('Live',
              style: TextStyle(
                color:      _kOrange,
                fontSize:   11,
                fontWeight: FontWeight.w700,
              )),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PROGRESS BAR
// ─────────────────────────────────────────────────────────────────────────────
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.pulseCtrl});
  final AnimationController pulseCtrl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 3,
        child: AnimatedBuilder(
          animation: pulseCtrl,
          builder: (_, __) => Stack(children: [
            Container(color: theme.dividerColor),
            FractionallySizedBox(
              widthFactor: pulseCtrl.value,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_kOrange, Color(0xFFFF5500)],
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// COUNT BADGE
// ─────────────────────────────────────────────────────────────────────────────
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count, required this.isDark});
  final int  count;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t2    = theme.colorScheme.onSurface.withOpacity(0.5);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Container(
        key:     ValueKey(count),
        padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color:        theme.cardColor.withOpacity(0.92),
          borderRadius: BorderRadius.circular(20),
          border:       Border.all(color: _kOrange.withOpacity(0.4)),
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
            Text('$count',
                style: const TextStyle(
                  color:      _kOrange,
                  fontSize:   22,
                  fontWeight: FontWeight.w900,
                )),
            Text(count == 1 ? 'offer' : 'offers',
                style: TextStyle(
                  color:      t2,
                  fontSize:   10,
                  fontWeight: FontWeight.w600,
                )),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CANCEL PILL
// ─────────────────────────────────────────────────────────────────────────────
class _CancelPill extends StatelessWidget {
  const _CancelPill({required this.ctrl});
  final ParcelController ctrl;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showCancelSheet(context),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color:        Colors.red.shade700,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color:      Colors.red.withOpacity(0.35),
              blurRadius: 14,
              offset:     const Offset(0, 4),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.close_rounded, color: Colors.white, size: 15),
            SizedBox(width: 6),
            Text('Cancel request',
                style: TextStyle(
                  color:      Colors.white,
                  fontSize:   13,
                  fontWeight: FontWeight.w700,
                )),
          ],
        ),
      ),
    );
  }

  void _showCancelSheet(BuildContext context) {
    showModalBottomSheet(
      context:            context,
      backgroundColor:    Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _CancelConfirmSheet(
        onConfirm: () {
          ctrl.cancelOrder();
          Get.until((route) => route.isFirst);
        },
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
    this.radius = 22,
  });
  final String url;
  final bool   isPlatinum, isDark;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final circle = CircleAvatar(
      radius:          radius,
      backgroundColor: isDark
          ? const Color(0xFF2E2E2E)
          : const Color(0xFFF0F0F0),
      backgroundImage: url.isNotEmpty ? NetworkImage(url) : null,
      child: url.isEmpty
          ? Icon(Icons.person,
          color: isDark ? Colors.white38 : Colors.black26,
          size:  radius)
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
// PULSE RING
// ─────────────────────────────────────────────────────────────────────────────
class _PulseRing extends StatelessWidget {
  const _PulseRing({required this.scale, required this.opacity});
  final double scale, opacity;

  @override
  Widget build(BuildContext context) => Transform.scale(
    scale: scale,
    child: Container(
      width: 280, height: 280,
      decoration: BoxDecoration(
        shape:  BoxShape.circle,
        color:  _kOrange.withOpacity(opacity * 0.12),
        border: Border.all(
            color: _kOrange.withOpacity(opacity * 0.35),
            width: 1.5),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// CANCEL SHEET
// ─────────────────────────────────────────────────────────────────────────────
class _CancelSheet extends StatefulWidget {
  const _CancelSheet({required this.onCancel});
  final VoidCallback onCancel;

  @override
  State<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends State<_CancelSheet> {
  String? _selected;

  static const _reasons = [
    'Incorrect address',
    "I've got no offers from drivers",
    'To change the fare',
    'To change the departure time',
    'Changed my mind',
    'Another reason',
  ];

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    final divider = theme.dividerColor;
    final bottom  = MediaQuery.of(context).padding.bottom;

    return ConstrainedBox(
      constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: Container(
        padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 20),
        decoration: BoxDecoration(
          color:        theme.cardColor,
          borderRadius:
          const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                      color:        divider,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              Container(
                width: 72, height: 72,
                decoration: BoxDecoration(
                    color: _kOrange.withOpacity(0.1),
                    shape: BoxShape.circle),
                child: const Icon(Icons.map_outlined,
                    color: _kOrange, size: 36),
              ),
              const SizedBox(height: 10),
              Text('Check your addresses are correct',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: t1),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Why do you want to cancel?',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: t1)),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(Icons.close, color: t2),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ..._reasons.map((r) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(r,
                    style: TextStyle(
                        fontSize: 14,
                        color:    t2,
                        fontWeight: FontWeight.w500)),
                trailing: r == 'Another reason'
                    ? Icon(Icons.chevron_right, color: t2)
                    : _RadioDot(selected: _selected == r),
                onTap: () => setState(() => _selected = r),
              )),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity, height: 50,
                child: ElevatedButton(
                  onPressed: _selected == null
                      ? null
                      : () {
                    Navigator.pop(context);
                    widget.onCancel();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kOrange,
                    disabledBackgroundColor:
                    divider.withOpacity(0.3),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text('Submit',
                      style: TextStyle(
                          color:      Colors.white,
                          fontSize:   16,
                          fontWeight: FontWeight.w700)),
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
// CANCEL CONFIRM SHEET
// ─────────────────────────────────────────────────────────────────────────────
class _CancelConfirmSheet extends StatelessWidget {
  const _CancelConfirmSheet({required this.onConfirm});
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    final divider = theme.dividerColor;

    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20,
          MediaQuery.of(context).padding.bottom + 20),
      decoration: BoxDecoration(
        color:        theme.cardColor,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
                color:        divider,
                borderRadius: BorderRadius.circular(2)),
          ),
          Text('Cancel request?',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: t1)),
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
                  side: BorderSide(color: divider),
                ),
                child: Text('Keep',
                    style: TextStyle(
                        color: t1, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  onConfirm();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade700,
                  padding:
                  const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: const Text('Cancel',
                    style: TextStyle(
                        color:      Colors.white,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// RADIO DOT
// ─────────────────────────────────────────────────────────────────────────────
class _RadioDot extends StatelessWidget {
  const _RadioDot({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
    width: 22, height: 22,
    decoration: BoxDecoration(
      shape:  BoxShape.circle,
      color:  selected ? _kOrange : Colors.transparent,
      border: Border.all(
          color:
          selected ? _kOrange : Colors.grey.shade400,
          width: 2),
    ),
    child: selected
        ? const Icon(Icons.check, color: Colors.white, size: 13)
        : null,
  );
}