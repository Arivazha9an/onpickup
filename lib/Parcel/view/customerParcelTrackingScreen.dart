// lib/Parcel/view/customer_parcel_live_screen.dart
//
// Customer-side live tracking after parcel:confirmed.
//
// Socket flow handled here:
//   parcel:confirmed      → navigate here (OTP stored, hidden)
//   parcel:driver:arrived → reveal OTP with animation
//   parcel:picked_up      → hide OTP, update phase
//   parcel:in_transit     → update phase
//   parcel:delivered      → navigate to ParcelCompletionScreen
//   parcel:request:cancelled → snackbar + pop

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/Parcel/view/parcelCompletionScreen.dart';
import 'package:onpick/utils/toast.dart';

import '../../../Parcel/controller/parcelController.dart';
import '../../shared/sockets/user_sockets.dart';


// ─────────────────────────────────────────────────────────────────────────────
// ARG MODEL — built from parcel:confirmed payload
// ─────────────────────────────────────────────────────────────────────────────

class CustomerParcelLiveArgs {
  final String requestId;
  final String parcelId;
  final String otp;
  final String driverId;
  final String driverName;
  final String driverPhoto;
  final double finalPrice;
  final String pickupAddress;
  final String dropAddress;
  final LatLng? pickupLatLng;
  final LatLng? dropLatLng;

  const CustomerParcelLiveArgs({
    required this.requestId,
    required this.parcelId,
    required this.otp,
    required this.driverId,
    required this.driverName,
    this.driverPhoto = '',
    required this.finalPrice,
    required this.pickupAddress,
    required this.dropAddress,
    this.pickupLatLng,
    this.dropLatLng,
  });

  /// Build directly from the parcel:confirmed socket event + ParcelController state
  factory CustomerParcelLiveArgs.fromConfirmed(
      Map<String, dynamic> data,
      ParcelController ctrl,
      ) {
    return CustomerParcelLiveArgs(
      requestId:     data['requestId']?.toString()  ?? ctrl.parcelRequestId.value,
      parcelId:      data['parcelId']?.toString()   ?? ctrl.parcelId.value,
      otp:           data['otp']?.toString()         ?? '',
      driverId:      data['driverId']?.toString()   ?? '',
      driverName:    data['driverName']?.toString() ?? 'Your Driver',
      driverPhoto:   data['driverPhoto']?.toString() ?? '',
      finalPrice:    (data['finalPrice'] as num?)?.toDouble() ?? ctrl.fare.value,
      pickupAddress: ctrl.order.value.pickup?.address ?? '',
      dropAddress:   ctrl.order.value.dropoff?.address ?? '',
      pickupLatLng:  ctrl.order.value.pickup?.latLng,
      dropLatLng:    ctrl.order.value.dropoff?.latLng,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PHASE ENUM
// ─────────────────────────────────────────────────────────────────────────────

enum _LivePhase {
  assigned,   // Driver heading to pickup
  arrived,    // Driver at pickup — show OTP
  pickedUp,   // Parcel collected, OTP gone
  inTransit,  // Heading to drop
  delivered,  // Done
  cancelled,
}

// ─────────────────────────────────────────────────────────────────────────────
// CONTROLLER
// ─────────────────────────────────────────────────────────────────────────────

class CustomerParcelLiveController extends GetxController
    with GetTickerProviderStateMixin {
  final CustomerParcelLiveArgs args;
  CustomerParcelLiveController({required this.args});

  final _socket = UserSocketService();

  // Observable state
  final Rx<_LivePhase> phase = _LivePhase.assigned.obs;
  final RxBool otpVisible    = false.obs;
  final Rx<LatLng?> driverLoc = Rx<LatLng?>(null);
  final RxString etaText      = 'Calculating...'.obs;

  // Map
  GoogleMapController? mapCtrl;
  final RxSet<Marker>   markers   = <Marker>{}.obs;
  final RxSet<Polyline> polylines = <Polyline>{}.obs;

  // Animation controllers (managed here so widget can listen)
  late AnimationController otpRevealCtrl;
  late AnimationController pulseCtrl;
  late Animation<double>   otpRevealAnim;
  late Animation<double>   pulseAnim;

  @override
  void onInit() {
    super.onInit();
    otpRevealCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    otpRevealAnim = CurvedAnimation(
        parent: otpRevealCtrl, curve: Curves.easeOutBack);

    pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    pulseAnim = Tween<double>(begin: 0.92, end: 1.08)
        .animate(CurvedAnimation(parent: pulseCtrl, curve: Curves.easeInOut));

    _buildInitialMarkers();
    _registerCallbacks();
  }

  @override
  void onClose() {
    otpRevealCtrl.dispose();
    pulseCtrl.dispose();
    _socket.clearParcelCallbacks();
    _socket.socket?.off('parcel:driver:arrived');
    super.onClose();
  }

  // ── Map markers ─────────────────────────────────────────────────────────────

  void _buildInitialMarkers() {
    final m = <Marker>{};
    if (args.pickupLatLng != null) {
      m.add(_marker('pickup', args.pickupLatLng!,
          BitmapDescriptor.hueGreen, 'Pickup'));
    }
    if (args.dropLatLng != null) {
      m.add(_marker('drop', args.dropLatLng!,
          BitmapDescriptor.hueRed, 'Drop-off'));
    }
    markers.assignAll(m);
  }

  Marker _marker(String id, LatLng pos, double hue, String title) => Marker(
    markerId: MarkerId(id),
    position: pos,
    icon: BitmapDescriptor.defaultMarkerWithHue(hue),
    infoWindow: InfoWindow(title: title),
  );

  void _updateDriverMarker(LatLng pos) {
    final rest = markers.where((m) => m.markerId.value != 'driver').toSet();
    rest.add(Marker(
      markerId: const MarkerId('driver'),
      position: pos,
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      flat: true,
      anchor: const Offset(0.5, 0.5),
      infoWindow: InfoWindow(title: args.driverName),
    ));
    markers.assignAll(rest);
    mapCtrl?.animateCamera(CameraUpdate.newLatLng(pos));
    _updateEta(pos);
  }

  void _updateEta(LatLng driverPos) {
    final target = (phase.value == _LivePhase.pickedUp ||
        phase.value == _LivePhase.inTransit)
        ? args.dropLatLng
        : args.pickupLatLng;
    if (target == null) return;
    final dx = target.latitude  - driverPos.latitude;
    final dy = target.longitude - driverPos.longitude;
    final km = sqrt(dx * dx + dy * dy) * 111;
    final mins = (km / 0.4).round().clamp(1, 99);
    etaText.value = '$mins min away';
  }

  // ── Socket callbacks ─────────────────────────────────────────────────────────

  void _registerCallbacks() {
    _socket.registerParcelCallbacks(
      requestId: args.requestId,

      onLocationUpdated: (data) {
        final lat = (data['lat'] as num?)?.toDouble();
        final lng = (data['lng'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          driverLoc.value = LatLng(lat, lng);
          _updateDriverMarker(driverLoc.value!);
        }
      },

      onPickedUp: (_) {
        phase.value = _LivePhase.pickedUp;
        otpVisible.value = false;
        _showSnack('📦 Parcel collected', 'Driver has your parcel', Colors.teal);
      },

      onInTransit: (_) {
        phase.value = _LivePhase.inTransit;
        _showSnack('🚚 In transit', 'Heading to drop-off', Colors.indigo);
      },

      onDelivered: (_) {
        phase.value = _LivePhase.delivered;
        _goToCompletion();
      },

      onRequestCancelled: (_) {
        phase.value = _LivePhase.cancelled;
        _showSnack('❌ Cancelled', 'Parcel request was cancelled', Colors.red);
        Future.delayed(const Duration(seconds: 2), () => Get.until((r) => r.isFirst));
      },
    );

    // parcel:driver:arrived — directly on socket (not via callback map)
    _socket.socket?.off('parcel:driver:arrived');
    _socket.socket?.on('parcel:driver:arrived', (data) {
      debugPrint('[CustomerParcelLive] parcel:driver:arrived → $data');
      _revealOtp();
    });
  }

  void _revealOtp() {
    phase.value = _LivePhase.arrived;
    otpVisible.value = true;
    otpRevealCtrl.forward(from: 0);
    HapticFeedback.heavyImpact();
    _showSnack('🚗 Driver arrived!', 'Share the OTP to hand over your parcel',
        Colors.orange);
  }

  void _goToCompletion() {
    // Get.off(
    //       () => ParcelCompletionScreen(
    //     driverName:  args.driverName,
    //     driverPhoto: args.driverPhoto,
    //     fare:        args.finalPrice.toString(),
    //     pickup:      args.pickupAddress,
    //     drop:        args.dropAddress,
    //   ),
    //   transition: Transition.upToDown,
    //   duration: const Duration(milliseconds: 400),
    // );
  }

  void cancelParcel() {
    _socket.parcelEmitCancelRequest(
      requestId: args.requestId,
      reason:    'Customer cancelled',
    );
    Get.until((r) => r.isFirst);
  }

  void _showSnack(String title, String msg, Color color) {
    showAppToast('${title},${msg}');
    // Get.snackbar(title, msg,
    //     snackPosition: SnackPosition.TOP,
    //     backgroundColor: color,
    //     colorText: Colors.white,
    //     duration: const Duration(seconds: 3),
    //     margin: const EdgeInsets.all(12),
    //     borderRadius: 14);
  }

  // ── Convenience getters ──────────────────────────────────────────────────────

  bool get canCancel =>
      phase.value == _LivePhase.assigned ||
          phase.value == _LivePhase.arrived;

  String get phaseLabel {
    switch (phase.value) {
      case _LivePhase.assigned:  return 'Driver is heading to pickup';
      case _LivePhase.arrived:   return 'Driver arrived — share OTP';
      case _LivePhase.pickedUp:  return 'Parcel collected';
      case _LivePhase.inTransit: return 'On the way to destination';
      case _LivePhase.delivered: return 'Delivered!';
      case _LivePhase.cancelled: return 'Cancelled';
    }
  }

  Color get phaseColor {
    switch (phase.value) {
      case _LivePhase.assigned:  return Colors.orange;
      case _LivePhase.arrived:   return const Color(0xFF4CAF50);
      case _LivePhase.pickedUp:  return Colors.teal;
      case _LivePhase.inTransit: return Colors.indigo;
      case _LivePhase.delivered: return const Color(0xFF8BC34A);
      case _LivePhase.cancelled: return Colors.red;
    }
  }

  int get timelineStep {
    switch (phase.value) {
      case _LivePhase.assigned:  return 0;
      case _LivePhase.arrived:   return 1;
      case _LivePhase.pickedUp:  return 2;
      case _LivePhase.inTransit: return 3;
      case _LivePhase.delivered: return 4;
      case _LivePhase.cancelled: return 0;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class CustomerParcelLiveScreen extends StatelessWidget {
  final CustomerParcelLiveArgs args;
  const CustomerParcelLiveScreen({super.key, required this.args});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(
      CustomerParcelLiveController(args: args),
      tag: args.parcelId,
    );

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      body: Stack(
        children: [
          // ── Full screen map ─────────────────────────────────────────────
          Obx(() => GoogleMap(
            initialCameraPosition: CameraPosition(
              target: args.pickupLatLng ?? const LatLng(11.0168, 76.9558),
              zoom: 14,
            ),
            onMapCreated: (c) => ctrl.mapCtrl = c,
            markers:  ctrl.markers,
            polylines: ctrl.polylines,
            myLocationEnabled:       true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled:     false,
            mapToolbarEnabled:       false,
            compassEnabled:          false,
          )),

          // ── Gradient overlay ────────────────────────────────────────────
          Positioned(
            left: 0, right: 0, bottom: 0,
            height: MediaQuery.of(context).size.height * 0.62,
            child: IgnorePointer(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin:  Alignment.topCenter,
                    end:    Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Color(0xAA0D0D0D),
                      Color(0xFF0D0D0D),
                    ],
                    stops: [0, 0.3, 0.65],
                  ),
                ),
              ),
            ),
          ),

          // ── Top bar ─────────────────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _GlassBtn(
                    onTap: () => Get.back(),
                    child: const Icon(Icons.arrow_back_ios_new_rounded,
                        size: 18, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Obx(() => _StatusPill(
                    label: ctrl.phaseLabel,
                    color: ctrl.phaseColor,
                  )),
                  const Spacer(),
                  Obx(() => _GlassBtn(
                    onTap: () {},
                    child: Icon(Icons.my_location_rounded,
                        size: 18,
                        color: ctrl.driverLoc.value != null
                            ? const Color(0xFF8BC34A)
                            : Colors.white54),
                  )),
                ],
              ),
            ),
          ),

          // ── Bottom draggable panel ───────────────────────────────────────
          _BottomPanel(ctrl: ctrl, args: args),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BOTTOM PANEL — DraggableScrollableSheet
// ─────────────────────────────────────────────────────────────────────────────

class _BottomPanel extends StatelessWidget {
  final CustomerParcelLiveController ctrl;
  final CustomerParcelLiveArgs args;
  const _BottomPanel({required this.ctrl, required this.args});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.44,
      minChildSize:     0.28,
      maxChildSize:     0.82,
      snap:      true,
      snapSizes: const [0.28, 0.44, 0.82],
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF131313),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: Color(0xFF252525))),
        ),
        child: SingleChildScrollView(
          controller: scrollCtrl,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            20, 12, 20,
            MediaQuery.of(context).padding.bottom + 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 36, height: 3,
                  decoration: BoxDecoration(
                    color: const Color(0xFF333333),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // ── ETA row ─────────────────────────────────────────────────
              Obx(() => _EtaRow(
                eta:   ctrl.etaText.value,
                phase: ctrl.phase.value,
                color: ctrl.phaseColor,
              )),
              const SizedBox(height: 16),

              // ── Driver info card ─────────────────────────────────────────
              _DriverInfoCard(args: args),
              const SizedBox(height: 14),

              // ── Route summary ────────────────────────────────────────────
              _RouteCard(
                pickup: args.pickupAddress,
                drop:   args.dropAddress,
              ),
              const SizedBox(height: 14),

              // ── OTP Card (animated reveal when driver arrives) ───────────
              Obx(() => ctrl.otpVisible.value
                  ? ScaleTransition(
                scale: ctrl.otpRevealAnim,
                child: FadeTransition(
                  opacity: ctrl.otpRevealAnim,
                  child: _OtpRevealCard(
                    otp:       args.otp,
                    pulseAnim: ctrl.pulseAnim,
                  ),
                ),
              )
                  : const SizedBox.shrink()),

              // ── Timeline ─────────────────────────────────────────────────
              Obx(() => _Timeline(step: ctrl.timelineStep)),
              const SizedBox(height: 16),

              // ── Cancel button ────────────────────────────────────────────
              Obx(() => ctrl.canCancel
                  ? _CancelBtn(
                  onTap: () => _confirmCancel(context, ctrl))
                  : const SizedBox.shrink()),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmCancel(BuildContext ctx, CustomerParcelLiveController ctrl) {
    showModalBottomSheet(
      context: ctx,
      backgroundColor: Colors.transparent,
      builder: (_) => _CancelSheet(onConfirm: ctrl.cancelParcel),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ETA ROW
// ─────────────────────────────────────────────────────────────────────────────

class _EtaRow extends StatelessWidget {
  final String eta;
  final _LivePhase phase;
  final Color color;
  const _EtaRow({required this.eta, required this.phase, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // Animated dot
        _PulseDot(color: color),
        const SizedBox(width: 10),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Text(
              _label,
              key: ValueKey(phase),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ),
        // ETA badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color:  color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withOpacity(0.4)),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(
              eta,
              key: ValueKey(eta),
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  String get _label {
    switch (phase) {
      case _LivePhase.assigned:  return 'Driver en route';
      case _LivePhase.arrived:   return 'Driver arrived!';
      case _LivePhase.pickedUp:  return 'Parcel collected';
      case _LivePhase.inTransit: return 'Heading to you';
      case _LivePhase.delivered: return 'Delivered ✓';
      case _LivePhase.cancelled: return 'Cancelled';
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DRIVER INFO CARD
// ─────────────────────────────────────────────────────────────────────────────

class _DriverInfoCard extends StatelessWidget {
  final CustomerParcelLiveArgs args;
  const _DriverInfoCard({required this.args});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:  const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF2A2A2A)),
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(14),
            ),
            child: args.driverPhoto.isNotEmpty
                ? ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                args.driverPhoto,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                const Icon(Icons.person, color: Color(0xFF666666)),
              ),
            )
                : const Icon(Icons.person, color: Color(0xFF666666), size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  args.driverName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Parcel Delivery',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.45),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          // Fare chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFF8BC34A).withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: const Color(0xFF8BC34A).withOpacity(0.35)),
            ),
            child: Text(
              '₹${args.finalPrice.toStringAsFixed(0)}',
              style: const TextStyle(
                color: Color(0xFF8BC34A),
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Call button
          GestureDetector(
            onTap: () {},
            child: Container(
              width: 38, height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF252525),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.call_outlined,
                  color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ROUTE CARD
// ─────────────────────────────────────────────────────────────────────────────

class _RouteCard extends StatelessWidget {
  final String pickup, drop;
  const _RouteCard({required this.pickup, required this.drop});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2A2A2A)),
      ),
      child: Column(
        children: [
          _RoutePoint(
            dot: const Color(0xFF4CAF50),
            label: pickup.isEmpty ? 'Pickup location' : pickup,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 5),
            child: Container(
                height: 16, width: 1.5, color: const Color(0xFF333333)),
          ),
          _RoutePoint(
            dot: const Color(0xFFFF5252),
            label: drop.isEmpty ? 'Drop-off location' : drop,
          ),
        ],
      ),
    );
  }
}

class _RoutePoint extends StatelessWidget {
  final Color dot;
  final String label;
  const _RoutePoint({required this.dot, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10, height: 10,
          decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Color(0xFFCCCCCC), fontSize: 13, height: 1.3),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// OTP REVEAL CARD
// ─────────────────────────────────────────────────────────────────────────────

class _OtpRevealCard extends StatelessWidget {
  final String otp;
  final Animation<double> pulseAnim;
  const _OtpRevealCard({required this.otp, required this.pulseAnim});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1A0A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF4CAF50), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4CAF50).withOpacity(0.18),
            blurRadius: 20,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_open_rounded,
                    color: Color(0xFF4CAF50), size: 16),
              ),
              const SizedBox(width: 8),
              const Text(
                'Give this OTP to the driver',
                style: TextStyle(
                  color: Color(0xFF4CAF50),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Digit boxes
          AnimatedBuilder(
            animation: pulseAnim,
            builder: (_, __) => Transform.scale(
              scale: pulseAnim.value,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: otp.split('').map((d) {
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    width:  54,
                    height: 66,
                    decoration: BoxDecoration(
                      color: const Color(0xFF122012),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: const Color(0xFF4CAF50), width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      d,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Copy button
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: otp));
              showAppToast('Copied!,OTP copied to clipboard');
              // Get.snackbar('Copied!', 'OTP copied to clipboard',
              //     snackPosition: SnackPosition.BOTTOM,
              //     duration: const Duration(seconds: 2),
              //     backgroundColor: const Color(0xFF4CAF50),
              //     colorText: Colors.white,
              //     margin: const EdgeInsets.all(12));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: const Color(0xFF4CAF50).withOpacity(0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.copy_rounded,
                      color: Color(0xFF4CAF50), size: 14),
                  SizedBox(width: 6),
                  Text(
                    'Copy OTP',
                    style: TextStyle(
                      color: Color(0xFF4CAF50),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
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
// TIMELINE
// ─────────────────────────────────────────────────────────────────────────────

class _Timeline extends StatelessWidget {
  final int step; // 0–4
  const _Timeline({required this.step});

  static const _labels = [
    'Assigned',
    'Arrived',
    'Picked up',
    'In transit',
    'Delivered',
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(_labels.length * 2 - 1, (i) {
        if (i.isOdd) {
          final done = (i ~/ 2) < step;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                height: 2,
                decoration: BoxDecoration(
                  color: done
                      ? const Color(0xFF8BC34A)
                      : const Color(0xFF2A2A2A),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ),
          );
        }
        final idx    = i ~/ 2;
        final done   = idx <= step;
        final active = idx == step;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 350),
              width:  active ? 22 : 14,
              height: active ? 22 : 14,
              decoration: BoxDecoration(
                color: done
                    ? (active ? Colors.orange : const Color(0xFF8BC34A))
                    : const Color(0xFF252525),
                shape: BoxShape.circle,
                border: active
                    ? Border.all(color: Colors.orange, width: 2)
                    : null,
              ),
              child: done && !active
                  ? const Icon(Icons.check, color: Colors.black, size: 11)
                  : null,
            ),
            const SizedBox(height: 5),
            SizedBox(
              width: 52,
              child: Text(
                _labels[idx],
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: active
                      ? Colors.white
                      : done
                      ? const Color(0xFF8BC34A)
                      : const Color(0xFF444444),
                  fontSize: 9,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w400,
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
// CANCEL BUTTON + SHEET
// ─────────────────────────────────────────────────────────────────────────────

class _CancelBtn extends StatelessWidget {
  final VoidCallback onTap;
  const _CancelBtn({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.red.withOpacity(0.25)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cancel_outlined, color: Colors.red.shade400, size: 16),
            const SizedBox(width: 7),
            Text(
              'Cancel delivery',
              style: TextStyle(
                color: Colors.red.shade400,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CancelSheet extends StatelessWidget {
  final VoidCallback onConfirm;
  const _CancelSheet({required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
      decoration: const BoxDecoration(
        color: Color(0xFF131313),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: Color(0xFF252525))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36, height: 3,
            decoration: BoxDecoration(
              color: const Color(0xFF333333),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.cancel_outlined, color: Colors.red.shade400, size: 28),
          ),
          const SizedBox(height: 14),
          const Text(
            'Cancel parcel delivery?',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This will cancel the request. You may be charged a cancellation fee.',
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: const Color(0xFF252525),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const Text('Keep',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Get.back();
                    onConfirm();
                  },
                  child: Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.red.shade600,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const Text('Cancel',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SHARED SMALL WIDGETS
// ─────────────────────────────────────────────────────────────────────────────

class _GlassBtn extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  const _GlassBtn({required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.18)),
        ),
        child: child,
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PulseDot(color: color, size: 7),
          const SizedBox(width: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(
              label,
              key: ValueKey(label),
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  final Color color;
  final double size;
  const _PulseDot({required this.color, this.size = 9});

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ac;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.7, end: 1.3)
        .animate(CurvedAnimation(parent: _ac, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width:  widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withOpacity(0.6),
              blurRadius: 6,
            ),
          ],
        ),
      ),
    );
  }
}