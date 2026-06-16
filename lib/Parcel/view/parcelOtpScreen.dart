import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/Parcel/view/parcelLivetrackingScreen.dart';
import 'package:onpick/const/colors.dart';

import '../controller/parcelController.dart';

// ─────────────────────────────────────────────────────────────────────────────
// CONSTANTS
// ─────────────────────────────────────────────────────────────────────────────
const Color _kPrimary = Color(0xFFFF7A00);
const Color _kOrange  = Color(0xFFFF7A00);

// ─────────────────────────────────────────────────────────────────────────────
// ParcelConfirmedData DTO
// ─────────────────────────────────────────────────────────────────────────────
class ParcelConfirmedData {
  final String requestId;
  final String parcelId;
  final String driverId;
  final String otp;
  final double finalPrice;
  final String assignedAt;
  final String driverName;
  final String driverPhoto;
  final String vehicleModel;
  final String vehicleNumber;
  final double rating;
  final int    eta;

  const ParcelConfirmedData({
    required this.requestId,
    required this.parcelId,
    required this.driverId,
    required this.otp,
    required this.finalPrice,
    required this.assignedAt,
    this.driverName    = 'Your Driver',
    this.driverPhoto   = '',
    this.vehicleModel  = 'Delivery Vehicle',
    this.vehicleNumber = '—',
    this.rating        = 4.8,
    this.eta           = 5,
  });

  factory ParcelConfirmedData.fromSocket(Map<String, dynamic> d) {
    return ParcelConfirmedData(
      requestId:     d['requestId']?.toString()     ?? '',
      parcelId:      d['parcelId']?.toString()      ?? '',
      driverId:      d['driverId']?.toString()      ?? '',
      otp:           d['otp']?.toString()           ?? '',
      finalPrice:    (d['finalPrice'] as num?)?.toDouble() ?? 0,
      assignedAt:    d['assignedAt']?.toString()    ?? '',
      driverName:    d['driverName']?.toString()    ?? 'Your Driver',
      driverPhoto:   d['driverPhoto']?.toString()   ?? '',
      vehicleModel:  d['vehicleModel']?.toString()  ?? 'Delivery Vehicle',
      vehicleNumber: d['vehicleNumber']?.toString() ?? '—',
      rating:        (d['rating'] as num?)?.toDouble() ?? 4.8,
      eta:           (d['eta']    as num?)?.toInt()    ?? 5,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SCREEN
// ─────────────────────────────────────────────────────────────────────────────
class ParcelOtpScreen extends StatefulWidget {
  final ParcelConfirmedData confirmed;
  const ParcelOtpScreen({super.key, required this.confirmed});

  @override
  State<ParcelOtpScreen> createState() => _ParcelOtpScreenState();
}

class _ParcelOtpScreenState extends State<ParcelOtpScreen>
    with TickerProviderStateMixin {
  // ── Animations ──────────────────────────────────────────────────────────────
  late final AnimationController _sheetCtrl;
  late final Animation<Offset>   _sheetSlide;

  late final AnimationController _pulseCtrl;
  late final AnimationController _otpGlowCtrl;
  late final Animation<double>   _otpGlow;
  late final Animation<double>   _pulseFade;

  // ── Map ─────────────────────────────────────────────────────────────────────
  GoogleMapController? _mapController;

  // ── State ───────────────────────────────────────────────────────────────────
  final ParcelController _ctrl = Get.find<ParcelController>();
  bool _copied = false;

  @override
  void initState() {
    super.initState();

    // Bottom sheet slides up
    _sheetCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 550));
    _sheetSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end:   Offset.zero,
    ).animate(
        CurvedAnimation(parent: _sheetCtrl, curve: Curves.easeOutCubic));
    _sheetCtrl.forward();

    // Pulse rings on success icon
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
    _pulseFade = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeOut);

    // OTP card glow
    _otpGlowCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _otpGlow = Tween<double>(begin: 0.3, end: 1.0).animate(
        CurvedAnimation(parent: _otpGlowCtrl, curve: Curves.easeInOut));

    // Navigate to live tracking when driver picks up
    ever(_ctrl.deliveryStatus, (status) {
      if (status == ParcelDeliveryStatus.pickedUp && mounted) {
        _goToTracking();
      }
    });
  }

  @override
  void dispose() {
    _sheetCtrl.dispose();
    _pulseCtrl.dispose();
    _otpGlowCtrl.dispose();
    super.dispose();
  }

  void _copyOtp() {
    Clipboard.setData(ClipboardData(text: widget.confirmed.otp));
    setState(() => _copied = true);
    HapticFeedback.mediumImpact();
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _goToTracking() {
    Get.off(
          () => ParcelLiveTrackingScreen(confirmed: widget.confirmed),
      transition: Transition.rightToLeft,
      duration:   const Duration(milliseconds: 300),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final isDark  = theme.brightness == Brightness.dark;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    final inputBg = theme.colorScheme.onSurface.withOpacity(0.05);
    final d       = widget.confirmed;

    // Map initial position — use pickup if available
    final mapTarget = _ctrl.order.value.pickup?.latLng ??
        const LatLng(11.1271, 78.6569);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // ── TOP HALF: LIVE MAP ───────────────────────────────────────────
          Positioned(
            top:    0,
            left:   0,
            right:  0,
            height: MediaQuery.of(context).size.height * 0.48,
            child: Stack(
              children: [
                // Map
                Obx(() => GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _ctrl.order.value.pickup?.latLng ?? mapTarget,
                    zoom:   14,
                  ),
                  markers:                 _ctrl.markers,
                  polylines:               _ctrl.polylines,
                  myLocationEnabled:       false,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled:     false,
                  mapToolbarEnabled:       false,
                  compassEnabled:          false,
                  onMapCreated: (c) {
                    _mapController = c;
                  },
                )),

                // Gradient fade at bottom of map → into sheet
                Positioned(
                  bottom: 0, left: 0, right: 0,
                  child: Container(
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end:   Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          theme.scaffoldBackgroundColor,
                        ],
                      ),
                    ),
                  ),
                ),

                // Top bar — back + title over map
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(children: [
                      // Back button
                      GestureDetector(
                        onTap: () => Get.back(),
                        child: Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color:        Colors.black.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white, size: 18),
                        ),
                      ),
                      const Spacer(),
                      // Title pill
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color:        Colors.black.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_rounded,
                                color: _kPrimary, size: 14),
                            SizedBox(width: 6),
                            Text(
                              'Booking Confirmed',
                              style: TextStyle(
                                color:      Colors.white,
                                fontSize:   13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 40),
                    ]),
                  ),
                ),

                // Driver ETA badge — bottom right of map
                Positioned(
                  bottom: 20, right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color:        Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: _kPrimary.withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.access_time_rounded,
                            color: _kPrimary, size: 14),
                        const SizedBox(width: 5),
                        Text(
                          '${d.eta} min',
                          style: const TextStyle(
                            color:      Colors.white,
                            fontSize:   13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── BOTTOM HALF: SHEET slides up ─────────────────────────────────
          Align(
            alignment: Alignment.bottomCenter,
            child: SlideTransition(
              position: _sheetSlide,
              child: Container(
                // height = 58% of screen so it overlaps map nicely
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.62,
                ),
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
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    20, 8, 20,
                    MediaQuery.of(context).padding.bottom + 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Handle bar
                      Center(
                        child: Container(
                          width: 40, height: 4,
                          margin: const EdgeInsets.only(
                              top: 8, bottom: 16),
                          decoration: BoxDecoration(
                            color:        divider,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),

                      // ── DRIVER ROW ──────────────────────────────────────
                      _DriverRow(
                        data:     d,
                        card:     card,
                        divider:  divider,
                        t1:       t1,
                        t2:       t2,
                        inputBg:  inputBg,
                        isDark:   isDark,
                        pulseCtrl: _pulseCtrl,
                      ),

                      const SizedBox(height: 18),

                      // ── OTP CARD ────────────────────────────────────────
                      AnimatedBuilder(
                        animation: _otpGlow,
                        builder: (_, __) => _OtpCard(
                          otp:      d.otp,
                          copied:   _copied,
                          glow:     _otpGlow.value,
                          card:     card,
                          divider:  divider,
                          t2:       t2,
                          isDark:   isDark,
                          onCopy:   _copyOtp,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // ── PRICE + TRACK ───────────────────────────────────
                      Row(children: [
                        // Price pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color:        inputBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: divider.withOpacity(0.6)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.currency_rupee_rounded,
                                  color: t2, size: 16),
                              Text(
                                d.finalPrice.toStringAsFixed(0),
                                style: TextStyle(
                                  color:      t1,
                                  fontSize:   20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text('Final fare',
                                  style: TextStyle(
                                      color: t2, fontSize: 11)),
                            ],
                          ),
                        ),

                        const SizedBox(width: 12),

                        // Track Live button
                        Expanded(
                          child: _TrackButton(onTap: _goToTracking),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DRIVER ROW — compact horizontal layout
// ─────────────────────────────────────────────────────────────────────────────
class _DriverRow extends StatelessWidget {
  const _DriverRow({
    required this.data,
    required this.card,
    required this.divider,
    required this.t1,
    required this.t2,
    required this.inputBg,
    required this.isDark,
    required this.pulseCtrl,
  });

  final ParcelConfirmedData  data;
  final Color                card, divider, t1, t2, inputBg;
  final bool                 isDark;
  final AnimationController  pulseCtrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: divider.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color:      Colors.black
                .withOpacity(isDark ? 0.35 : 0.07),
            blurRadius: 16,
            offset:     const Offset(0, 4),
          ),
        ],
      ),
      child: Row(children: [
        // Avatar with live dot
        Stack(
          children: [
            CircleAvatar(
              radius:          26,
              backgroundColor: inputBg,
              backgroundImage: data.driverPhoto.isNotEmpty
                  ? NetworkImage(data.driverPhoto)
                  : null,
              child: data.driverPhoto.isEmpty
                  ? Icon(Icons.person, color: t2, size: 26)
                  : null,
            ),
            Positioned(
              bottom: 0, right: 0,
              child: AnimatedBuilder(
                animation: pulseCtrl,
                builder: (_, __) => Container(
                  width: 12, height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _kPrimary,
                    border: Border.all(
                        color: card, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: _kPrimary.withOpacity(
                            0.4 + 0.5 * pulseCtrl.value),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),

        // Name + vehicle
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.driverName,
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
                    color: Color(0xFFFFBB00), size: 12),
                const SizedBox(width: 3),
                Text(data.rating.toStringAsFixed(1),
                    style: TextStyle(
                        color: t1,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ]),
              if (data.vehicleModel.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(data.vehicleModel,
                    style: TextStyle(color: t2, fontSize: 11)),
              ],
            ],
          ),
        ),

        const SizedBox(width: 10),

        // Plate + ETA column
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Plate number
            if (data.vehicleNumber != '—')
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color:        inputBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: divider.withOpacity(0.6)),
                ),
                child: Text(
                  data.vehicleNumber,
                  style: TextStyle(
                    color:         t1,
                    fontSize:      11,
                    fontWeight:    FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            const SizedBox(height: 6),
            // ETA pill
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color:        _kPrimary.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: _kPrimary.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.access_time_rounded,
                      color: _kPrimary, size: 11),
                  const SizedBox(width: 3),
                  Text(
                    '${data.eta} min',
                    style: const TextStyle(
                      color:      _kPrimary,
                      fontSize:   11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// OTP CARD — compact, always revealed (map screen la space குறைவு)
// ─────────────────────────────────────────────────────────────────────────────
class _OtpCard extends StatelessWidget {
  const _OtpCard({
    required this.otp,
    required this.copied,
    required this.glow,
    required this.card,
    required this.divider,
    required this.t2,
    required this.isDark,
    required this.onCopy,
  });

  final String     otp;
  final bool       copied;
  final double     glow;
  final Color      card, divider, t2;
  final bool       isDark;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        color:        card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _kPrimary.withOpacity(0.2 + 0.25 * glow),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color:      _kPrimary.withOpacity(0.05 + 0.08 * glow),
            blurRadius: 24,
            spreadRadius: 3,
          ),
        ],
      ),
      child: Column(
        children: [
          // Label row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline_rounded,
                  color: _kPrimary.withOpacity(0.8), size: 13),
              const SizedBox(width: 6),
              const Text(
                'SHARE THIS OTP WITH DRIVER',
                style: TextStyle(
                  color:         _kPrimary,
                  fontSize:      10,
                  fontWeight:    FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // OTP digits — compact size
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: otp.split('').map((digit) {
              return Container(
                width:  48,
                height: 56,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF7A00), Color(0xFFFF7A00)],
                    begin:  Alignment.topLeft,
                    end:    Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color:      _kPrimary.withOpacity(0.3),
                      blurRadius: 10,
                      offset:     const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    digit,
                    style: const TextStyle(
                      color:      Colors.black87,
                      fontSize:   24,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 12),

          // Copy button — small
          GestureDetector(
            onTap: onCopy,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: copied
                    ? kPrimaryColor.withOpacity(0.15)
                    : divider.withOpacity(0.5),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: copied
                      ?kPrimaryColor.withOpacity(0.5)
                      : divider.withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    copied
                        ? Icons.check_circle_outline_rounded
                        : Icons.copy_rounded,
                    color: copied
                        ?  kPrimaryColor
                        : t2,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    copied ? 'Copied!' : 'Copy OTP',
                    style: TextStyle(
                      color: copied
                          ? kPrimaryColor
                          : t2,
                      fontSize:   12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TRACK LIVE BUTTON
// ─────────────────────────────────────────────────────────────────────────────
class _TrackButton extends StatefulWidget {
  const _TrackButton({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_TrackButton> createState() => _TrackButtonState();
}

class _TrackButtonState extends State<_TrackButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown:   (_) => setState(() => _pressed = true),
      onTapUp:     (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale:    _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 70),
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [kPrimaryColor, kPrimaryColor],
              begin:  Alignment.topLeft,
              end:    Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color:      _kPrimary.withOpacity(0.35),
                blurRadius: 16,
                offset:     const Offset(0, 5),
              ),
            ],
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.my_location_rounded,
                  color: Colors.black87, size: 18),
              SizedBox(width: 8),
              Text(
                'Track Live',
                style: TextStyle(
                  color:      Colors.black87,
                  fontSize:   15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}