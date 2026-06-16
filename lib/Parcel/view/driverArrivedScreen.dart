// lib/Parcel/view/parcel_driver_arrival_screen.dart
//
// USER-SIDE: Shown immediately after driver confirms the parcel request.
// Driver is en-route to customer's pickup location.
// Listens to:
//   parcel:location:update  → moves driver marker on map in real-time
//   parcel:picked_up        → driver entered OTP → transition to ParcelInTransitScreen
//   parcel:request:cancelled → driver/system cancelled → pop to home
//   parcel:error            → show snackbar
//
// Navigation flow:
//   DriverRequestScreen (driver selected)
//     ↓  parcel:confirmed socket event
//   ParcelOtpShareScreen   ← existing (customer shows OTP)
//     ↓  parcel:picked_up
//   ParcelInTransitScreen  ← NEW
//     ↓  parcel:delivered
//   ParcelCompleteScreen   ← NEW

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/utils/toast.dart';

import '../../shared/sockets/user_sockets.dart';


// ─────────────────────────────────────────────────────────────────────────────

class ParcelDriverArrivalScreen extends StatefulWidget {
  /// All driver + parcel data coming from parcel:confirmed socket payload
  final String parcelId;
  final String requestId;
  final String otp;
  final String driverName;
  final String driverPhoto;
  final double driverRating;
  final String vehicleNumber;
  final String vehicleModel;
  final double fare;
  final Map<String, dynamic> parcelData;

  // Pickup location so we can show it on map immediately
  final double pickupLat;
  final double pickupLng;

  const ParcelDriverArrivalScreen({
    super.key,
    required this.parcelId,
    required this.requestId,
    required this.otp,
    required this.driverName,
    required this.driverPhoto,
    required this.driverRating,
    required this.vehicleNumber,
    required this.vehicleModel,
    required this.fare,
    required this.parcelData,
    required this.pickupLat,
    required this.pickupLng,
  });

  @override
  State<ParcelDriverArrivalScreen> createState() =>
      _ParcelDriverArrivalScreenState();
}

class _ParcelDriverArrivalScreenState extends State<ParcelDriverArrivalScreen>
    with TickerProviderStateMixin {
  // ── Map ───────────────────────────────────────────────────────────────────
  GoogleMapController? _mapCtrl;
  LatLng? _driverLatLng;
  final Set<Marker>   _markers   = {};
  final Set<Polyline> _polylines = {};

  // ── OTP visibility ────────────────────────────────────────────────────────
  bool _otpRevealed = false;
  bool _otpCopied   = false;

  // ── Transition guard ──────────────────────────────────────────────────────
  bool _transitioning = false;

  // ── Animations ────────────────────────────────────────────────────────────
  late AnimationController _pulseCtrl;
  late AnimationController _slideCtrl;
  late AnimationController _carCtrl;
  late Animation<double>   _pulseAnim;
  late Animation<Offset>   _slideAnim;
  late Animation<double>   _carAnim;

  final UserSocketService _socket = UserSocketService();

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _initMarkers();
    _listenSocket();
  }

  void _initAnimations() {
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.96, end: 1.04)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _slideCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 750));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
    _slideCtrl.forward();

    _carCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat(reverse: true);
    _carAnim = Tween<double>(begin: -6.0, end: 6.0)
        .animate(CurvedAnimation(parent: _carCtrl, curve: Curves.easeInOut));
  }

  void _initMarkers() {
    final pickup = LatLng(widget.pickupLat, widget.pickupLng);
    _markers.add(Marker(
      markerId: const MarkerId('pickup'),
      position: pickup,
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      infoWindow: const InfoWindow(title: 'Your Pickup'),
      zIndex: 2,
    ));
  }

  // ── Socket ────────────────────────────────────────────────────────────────

  void _listenSocket() {
    _socket.registerParcelCallbacks(
      requestId: widget.requestId,

      onLocationUpdated: (data) {
        final lat = (data['lat'] as num?)?.toDouble();
        final lng = (data['lng'] as num?)?.toDouble();
        if (lat == null || lng == null) return;
        final pos = LatLng(lat, lng);
        if (mounted) setState(() => _driverLatLng = pos);
        _updateDriverMarker(pos);
        _updatePolyline(pos);
        _mapCtrl?.animateCamera(CameraUpdate.newLatLng(pos));
      },

      onPickedUp: (data) {
        if (_transitioning || !mounted) return;
        _transitioning = true;
        HapticFeedback.heavyImpact();
        _goToInTransit();
      },

      onRequestCancelled: (data) {
        if (!mounted) return;
        _socket.clearParcelCallbacks();
        showAppToast('Delivery Cancelled,${data['reason']?.toString() ?? 'Your parcel request was cancelled.'}');
        // Get.snackbar(
        //   'Delivery Cancelled,${data['reason']?.toString() ?? 'Your parcel request was cancelled.}',
        //   data['reason']?.toString() ?? 'Your parcel request was cancelled.',
        //   snackPosition:   SnackPosition.TOP,
        //   backgroundColor: Colors.red.shade700,
        //   colorText:       Colors.white,
        //   duration:        const Duration(seconds: 4),
        //   margin:          const EdgeInsets.all(12),
        //   borderRadius:    12,
        // );
        Get.until((r) => r.isFirst);
      },

      onError: (data) {
        if (!mounted) return;
        showAppToast('${data['message']?.toString() ?? 'An error occurred'}');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:         Text(data['message']?.toString() ?? 'An error occurred'),
          backgroundColor: Colors.red.shade700,
          behavior:        SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ));
      },
    );
  }

  void _updateDriverMarker(LatLng pos) {
    setState(() {
      _markers.removeWhere((m) => m.markerId.value == 'driver');
      _markers.add(Marker(
        markerId: const MarkerId('driver'),
        position: pos,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        flat:   true,
        anchor: const Offset(0.5, 0.5),
        zIndex: 3,
      ));
    });
  }

  void _updatePolyline(LatLng driverPos) {
    final pickup = LatLng(widget.pickupLat, widget.pickupLng);
    setState(() {
      _polylines
        ..clear()
        ..add(Polyline(
          polylineId: const PolylineId('arrival_route'),
          points:     [driverPos, pickup],
          width:      4,
          color:      const Color(0xFF6C63FF),
          startCap:   Cap.roundCap,
          endCap:     Cap.roundCap,
          patterns:   [PatternItem.dash(16), PatternItem.gap(8)],
        ));
    });
  }

  void _goToInTransit() {
    // Get.off(
    //       () => ParcelInTransitScreen(
    //     parcelId:      widget.parcelId,
    //     requestId:     widget.requestId,
    //     driverName:    widget.driverName,
    //     driverPhoto:   widget.driverPhoto,
    //     driverRating:  widget.driverRating,
    //     vehicleNumber: widget.vehicleNumber,
    //     vehicleModel:  widget.vehicleModel,
    //     fare:          widget.fare,
    //     parcelData:    widget.parcelData,
    //     dropLat: (widget.parcelData['drop']?['location']?['coordinates']
    //     as List?)
    //         ?.elementAt(1)
    //         ?.toDouble() ??
    //         widget.pickupLat,
    //     dropLng: (widget.parcelData['drop']?['location']?['coordinates']
    //     as List?)
    //         ?.elementAt(0)
    //         ?.toDouble() ??
    //         widget.pickupLng,
    //   ),
    //   transition: Transition.fadeIn,
    // );
  }

  void _copyOtp() {
    Clipboard.setData(ClipboardData(text: widget.otp));
    HapticFeedback.lightImpact();
    setState(() => _otpCopied = true);
    Future.delayed(const Duration(seconds: 2),
            () { if (mounted) setState(() => _otpCopied = false); });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _slideCtrl.dispose();
    _carCtrl.dispose();
    _mapCtrl?.dispose();
    super.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final size   = MediaQuery.of(context).size;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // MAP (top 55%)
          SizedBox(
            height: size.height * 0.58,
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: _driverLatLng ?? LatLng(widget.pickupLat, widget.pickupLng),
                zoom: 14.5,
              ),
              markers:   _markers,
              polylines: _polylines,
              myLocationEnabled:       false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled:     false,
              compassEnabled:          false,
              mapToolbarEnabled:       false,
              onMapCreated: (c) {
                _mapCtrl = c;
                if (_driverLatLng != null) {
                  c.animateCamera(CameraUpdate.newLatLng(_driverLatLng!));
                }
              },
            ),
          ),

          // Gradient overlay at map bottom
          Positioned(
            top:   size.height * 0.40,
            left:  0, right: 0,
            height: size.height * 0.20,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin:  Alignment.topCenter,
                    end:    Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      (isDark ? const Color(0xFF0D0D0D) : Colors.white)
                          .withOpacity(0.95),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Status pill
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildStatusPill(),
            ),
          ),

          // Cancel button
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _buildCancelBtn(),
              ),
            ),
          ),

          // Bottom sheet
          SlideTransition(
            position: _slideAnim,
            child: DraggableScrollableSheet(
              initialChildSize: 0.50,
              minChildSize:     0.38,
              maxChildSize:     0.80,
              snap:      true,
              snapSizes: const [0.38, 0.50, 0.80],
              builder: (_, sc) => _buildBottomSheet(sc, isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color:        const Color(0xFF6C63FF),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color:      const Color(0xFF6C63FF).withOpacity(0.45),
            blurRadius: 16,
            offset:     const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, child) => Transform.scale(
                scale: _pulseAnim.value, child: child),
            child: Container(
              width: 7, height: 7,
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 7),
          const Text(
            'DRIVER EN ROUTE',
            style: TextStyle(
              color: Colors.white, fontSize: 11,
              fontWeight: FontWeight.w700, letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCancelBtn() {
    return GestureDetector(
      onTap: _showCancelSheet,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color:        Colors.white.withOpacity(0.92),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color:      Colors.black.withOpacity(0.12),
              blurRadius: 12,
              offset:     const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.close_rounded, size: 14, color: Colors.red.shade500),
            const SizedBox(width: 5),
            Text('Cancel', style: TextStyle(
              color:      Colors.red.shade500, fontSize: 12,
              fontWeight: FontWeight.w700,
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomSheet(ScrollController sc, bool isDark) {
    final bg      = isDark ? const Color(0xFF111111) : Colors.white;
    final surface = isDark ? const Color(0xFF1C1C1C) : const Color(0xFFF8F8F8);
    final text1   = isDark ? Colors.white : const Color(0xFF111111);
    final text2   = isDark ? Colors.white54 : Colors.black45;

    return Container(
      decoration: BoxDecoration(
        color:        bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(0.15),
            blurRadius: 24,
            offset:     const Offset(0, -4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        controller: sc,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                height: 4, width: 44,
                decoration: BoxDecoration(
                  color:        isDark ? Colors.white12 : Colors.black12,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Phase header
            _buildPhaseHeader(text1, text2),
            const SizedBox(height: 20),

            // Driver card
            _buildDriverCard(surface, text1, text2, isDark),
            const SizedBox(height: 16),

            // OTP card
            _buildOtpCard(surface, text1, isDark),
            const SizedBox(height: 16),

            // Route info
            _buildRouteCard(surface, text1, text2, isDark),
            const SizedBox(height: 20),

            // Waiting indicator
            _buildWaitingBadge(isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildPhaseHeader(Color text1, Color text2) {
    return Row(
      children: [
        AnimatedBuilder(
          animation: _carAnim,
          builder: (_, child) => Transform.translate(
              offset: Offset(_carAnim.value, 0), child: child),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color:        const Color(0xFF6C63FF).withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.local_shipping_rounded,
                color: Color(0xFF6C63FF), size: 24),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Driver Heading to You',
                  style: TextStyle(
                      color: text1, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text('Share the OTP when driver arrives',
                  style: TextStyle(color: text2, fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDriverCard(Color surface, Color text1, Color text2, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: isDark ? Colors.white10 : Colors.black.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                  colors: [Color(0xFF6C63FF), Color(0xFF4A44CC)]),
            ),
            padding: const EdgeInsets.all(2.5),
            child: CircleAvatar(
              radius: 26,
              backgroundColor: isDark
                  ? const Color(0xFF222222) : const Color(0xFFF0F0F0),
              backgroundImage: widget.driverPhoto.isNotEmpty
                  ? NetworkImage(widget.driverPhoto) : null,
              child: widget.driverPhoto.isEmpty
                  ? Text(
                  widget.driverName.isNotEmpty
                      ? widget.driverName[0].toUpperCase() : '?',
                  style: const TextStyle(
                      color: Color(0xFF6C63FF),
                      fontWeight: FontWeight.w800, fontSize: 20))
                  : null,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.driverName,
                    style: TextStyle(
                        color: text1, fontWeight: FontWeight.w700, fontSize: 15)),
                const SizedBox(height: 3),
                Row(children: [
                  const Icon(Icons.star_rounded, color: Color(0xFFFFD700), size: 14),
                  const SizedBox(width: 3),
                  Text(widget.driverRating.toStringAsFixed(1),
                      style: TextStyle(color: text2, fontSize: 12)),
                  const SizedBox(width: 10),
                  Container(height: 12, width: 1,
                      color: isDark ? Colors.white12 : Colors.black12),
                  const SizedBox(width: 10),
                  Text(widget.vehicleNumber,
                      style: const TextStyle(
                          color: Color(0xFF6C63FF), fontSize: 12,
                          fontWeight: FontWeight.w700, letterSpacing: 0.8)),
                ]),
                const SizedBox(height: 2),
                Text(widget.vehicleModel,
                    style: TextStyle(color: text2, fontSize: 11)),
              ],
            ),
          ),
          // Fare
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color:        const Color(0xFF6C63FF).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: const Color(0xFF6C63FF).withOpacity(0.3)),
            ),
            child: Text(
              '₹${widget.fare.toStringAsFixed(0)}',
              style: const TextStyle(
                  color: Color(0xFF6C63FF),
                  fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpCard(Color surface, Color text1, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: const Color(0xFF6C63FF).withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
              color:      const Color(0xFF6C63FF).withOpacity(0.08),
              blurRadius: 20, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                const Icon(Icons.lock_rounded,
                    color: Color(0xFF6C63FF), size: 18),
                const SizedBox(width: 8),
                Text('Pickup OTP',
                    style: TextStyle(
                        color: text1, fontWeight: FontWeight.w700, fontSize: 14)),
              ]),
              GestureDetector(
                onTap: () => setState(() => _otpRevealed = !_otpRevealed),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color:        const Color(0xFF6C63FF).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(
                        _otpRevealed ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                        color: const Color(0xFF6C63FF), size: 13),
                    const SizedBox(width: 5),
                    Text(_otpRevealed ? 'Hide' : 'Show',
                        style: const TextStyle(
                            color: Color(0xFF6C63FF),
                            fontSize: 11, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_otpRevealed) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: widget.otp.split('').map((digit) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  width: 52, height: 60,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF252525) : const Color(0xFFF2F2F2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: const Color(0xFF6C63FF).withOpacity(0.4)),
                  ),
                  child: Center(
                    child: Text(digit,
                        style: TextStyle(
                            color: text1, fontSize: 26, fontWeight: FontWeight.w900,
                            letterSpacing: 2)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _copyOtp,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 18, vertical: 9),
                decoration: BoxDecoration(
                  color: _otpCopied
                      ? Colors.green.withOpacity(0.1)
                      : const Color(0xFF6C63FF).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: _otpCopied
                          ? Colors.green.withOpacity(0.4)
                          : const Color(0xFF6C63FF).withOpacity(0.2)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(
                      _otpCopied ? Icons.check_rounded : Icons.copy_rounded,
                      color: _otpCopied ? Colors.green : const Color(0xFF6C63FF),
                      size: 14),
                  const SizedBox(width: 7),
                  Text(_otpCopied ? 'Copied!' : 'Copy OTP',
                      style: TextStyle(
                          color: _otpCopied
                              ? Colors.green : const Color(0xFF6C63FF),
                          fontSize: 12, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Tap "Show" to reveal your OTP.\nShare it only when the driver arrives.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color:    isDark ? Colors.white38 : Colors.black38,
                    fontSize: 13, height: 1.5),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRouteCard(
      Color surface, Color text1, Color text2, bool isDark) {
    final pickup = widget.parcelData['pickup'] as Map? ?? {};
    final drop   = widget.parcelData['drop']   as Map? ??
        widget.parcelData['delivery'] as Map? ?? {};

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: isDark ? Colors.white10 : Colors.black.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          _RouteRow(
            dot:     const Color(0xFF4CAF50),
            label:   'Pickup',
            address: pickup['address']?.toString() ?? 'Pickup location',
            text1: text1, text2: text2,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 5, top: 2, bottom: 2),
            child: Column(children: List.generate(3, (_) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Container(
                  width: 2, height: 4,
                  color: isDark ? Colors.white12 : Colors.black12),
            ))),
          ),
          _RouteRow(
            dot:     const Color(0xFFFF5252),
            label:   'Delivery',
            address: drop['address']?.toString() ?? 'Delivery location',
            text1: text1, text2: text2,
          ),
        ],
      ),
    );
  }

  Widget _buildWaitingBadge(bool isDark) {
    return ScaleTransition(
      scale: _pulseAnim,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color:        const Color(0xFF6C63FF).withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: const Color(0xFF6C63FF).withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 16, height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color:       const Color(0xFF6C63FF),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Waiting for driver to arrive…',
              style: TextStyle(
                  color:      Color(0xFF6C63FF),
                  fontSize:   13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  void _showCancelSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _CancelSheet(
        onConfirm: () {
          _socket.cancelParcelRequest(
            parcelId: widget.parcelId,
            reason:   'Customer cancelled after driver assigned',
          );
          _socket.clearParcelCallbacks();
          Get.until((r) => r.isFirst);
        },
      ),
    );
  }
}

// ─── Shared Widgets ───────────────────────────────────────────────────────────

class _RouteRow extends StatelessWidget {
  final Color  dot;
  final String label;
  final String address;
  final Color  text1;
  final Color  text2;

  const _RouteRow({
    required this.dot,
    required this.label,
    required this.address,
    required this.text1,
    required this.text2,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Container(
            width: 11, height: 11,
            decoration: BoxDecoration(
              shape:     BoxShape.circle,
              color:     dot,
              boxShadow: [
                BoxShadow(color: dot.withOpacity(0.4), blurRadius: 6)],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(
                      color: dot.withOpacity(0.7), fontSize: 10,
                      fontWeight: FontWeight.w700, letterSpacing: 0.5)),
              const SizedBox(height: 2),
              Text(address,
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: text1, fontSize: 13,
                      fontWeight: FontWeight.w500, height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }
}

class _CancelSheet extends StatelessWidget {
  final VoidCallback onConfirm;
  const _CancelSheet({required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
      decoration: BoxDecoration(
        color:        isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(height: 4, width: 44,
              decoration: BoxDecoration(
                  color:        isDark ? Colors.white24 : Colors.black12,
                  borderRadius: BorderRadius.circular(20))),
          const SizedBox(height: 20),
          Icon(Icons.warning_amber_rounded, color: Colors.red.shade400, size: 42),
          const SizedBox(height: 12),
          Text('Cancel Parcel?',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : Colors.black87)),
          const SizedBox(height: 8),
          Text(
              'The driver is already on the way.\nCancellation may incur a fee.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: isDark ? Colors.white : Colors.black45, fontSize: 13)),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    side: BorderSide(
                        color: isDark ? Colors.white24 : Colors.black12)),
                child: Text('Keep',
                    style: TextStyle(
                        color: isDark ? Colors.white70 : Colors.black87,
                        fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () { Navigator.pop(context); onConfirm(); },
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0),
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