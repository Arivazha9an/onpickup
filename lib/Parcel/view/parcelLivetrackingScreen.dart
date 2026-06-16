import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:onpick/Parcel/view/parcelCompletionScreen.dart';
import 'package:onpick/Parcel/view/parcelOtpScreen.dart';

import '../controller/parcelController.dart';


// ─────────────────────────────────────────────────────────────────────────────
// CONSTANTS
// ─────────────────────────────────────────────────────────────────────────────
const Color _kPrimary   = Color(0xFFB5E848);
const Color _kSurface   = Color(0xFF111111);
const Color _kCard      = Color(0xFF1C1C1C);
const Color _kDropRed   = Color(0xFFFF5252);
const Color _kDriverBlue = Color(0xFF2196F3);

// ─────────────────────────────────────────────────────────────────────────────
// ParcelLiveTrackingScreen
// ─────────────────────────────────────────────────────────────────────────────
class ParcelLiveTrackingScreen extends StatefulWidget {
  final ParcelConfirmedData confirmed;
  const ParcelLiveTrackingScreen({super.key, required this.confirmed});

  @override
  State<ParcelLiveTrackingScreen> createState() =>
      _ParcelLiveTrackingScreenState();
}

class _ParcelLiveTrackingScreenState extends State<ParcelLiveTrackingScreen>
    with TickerProviderStateMixin {

  final ParcelController _ctrl = Get.find<ParcelController>();

  GoogleMapController? _mapCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _statusCtrl;
  late final Animation<double> _statusFade;

  // Map data
  final Set<Marker>   _markers   = {};
  final Set<Polyline> _polylines = {};

  // Current phase
  _TrackingPhase _phase = _TrackingPhase.driverEnRoute;
  String  _etaText     = 'Calculating...';
  bool    _mapReady    = false;

  // Smooth driver marker position
  LatLng? _smoothDriverPos;
  BitmapDescriptor? _driverIcon;
  BitmapDescriptor? _pickupIcon;
  BitmapDescriptor? _dropIcon;

  // Status messages per phase
  static const _phaseConfig = {
    _TrackingPhase.driverEnRoute: _PhaseConfig(
      title:    'Driver is on the way',
      subtitle: 'Heading to pickup location',
      color:    Color(0xFF2196F3),
      icon:     Icons.local_shipping_rounded,
    ),
    _TrackingPhase.driverArrived: _PhaseConfig(
      title:    'Driver arrived!',
      subtitle: 'Share your OTP to start delivery',
      color:    Color(0xFFFF9800),
      icon:     Icons.where_to_vote_rounded,
    ),
    _TrackingPhase.pickedUp: _PhaseConfig(
      title:    'Parcel picked up',
      subtitle: 'Your parcel is on its way',
      color:    Color(0xFFB5E848),
      icon:     Icons.inventory_2_rounded,
    ),
    _TrackingPhase.inTransit: _PhaseConfig(
      title:    'In transit',
      subtitle: 'Heading to delivery location',
      color:    Color(0xFFB5E848),
      icon:     Icons.local_shipping_rounded,
    ),
    _TrackingPhase.delivered: _PhaseConfig(
      title:    'Delivered! 🎉',
      subtitle: 'Your parcel has been delivered',
      color:    Color(0xFF4CAF50),
      icon:     Icons.check_circle_rounded,
    ),
  };

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 2))
      ..repeat();

    _statusCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400))
      ..forward();
    _statusFade = CurvedAnimation(parent: _statusCtrl, curve: Curves.easeOut);

    _setupSocketListeners();
    _initMarkerIcons();

    // Existing driver position from controller
    if (_ctrl.driverLiveLocation.value != null) {
      _smoothDriverPos = _ctrl.driverLiveLocation.value;
    }

    // Watch delivery status changes
    ever(_ctrl.deliveryStatus, _handleStatusChange);

    // Watch driver live location
    ever(_ctrl.driverLiveLocation, _onDriverLocationUpdate);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _statusCtrl.dispose();
    _mapCtrl?.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // SETUP
  // ─────────────────────────────────────────────────────────────────────────

  Future<void> _initMarkerIcons() async {
    // Use default hues — swap to custom BitmapDescriptor.fromAsset for production
    _driverIcon  = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure);
    _pickupIcon  = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
    _dropIcon    = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
    _rebuildMarkers();
    setState(() {});
  }

  void _setupSocketListeners() {
    // Socket events are already routed through ParcelController.
    // We just react to _ctrl's reactive vars.
  }

  // ─────────────────────────────────────────────────────────────────────────
  // REACTIVE HANDLERS
  // ─────────────────────────────────────────────────────────────────────────

  void _handleStatusChange(ParcelDeliveryStatus status) {
    _TrackingPhase? newPhase;
    switch (status) {
      case ParcelDeliveryStatus.driverSelected:
        newPhase = _TrackingPhase.driverEnRoute;
        break;
      case ParcelDeliveryStatus.pickedUp:
        newPhase = _TrackingPhase.pickedUp;
        _rebuildPolyline(); // Reroute: pickup → drop
        break;
      case ParcelDeliveryStatus.inTransit:
        newPhase = _TrackingPhase.inTransit;
        break;
      case ParcelDeliveryStatus.delivered:
        newPhase = _TrackingPhase.delivered;
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            Get.off(
                  () => ParcelDeliveryCompleteScreen(confirmed: widget.confirmed),
              transition: Transition.rightToLeft,
              duration: const Duration(milliseconds: 300),
            );
          }
        });
        break;
      default:
        break;
    }
    if (newPhase != null && newPhase != _phase) {
      setState(() => _phase = newPhase!);
      _statusCtrl
        ..reset()
        ..forward();
    }
  }

  void _onDriverLocationUpdate(LatLng? latLng) {
    if (latLng == null) return;
    setState(() => _smoothDriverPos = latLng);
    _rebuildMarkers();
    _animateCameraToDriver(latLng);
    _updateEta(latLng);
  }

  // ─────────────────────────────────────────────────────────────────────────
  // MAP HELPERS
  // ─────────────────────────────────────────────────────────────────────────

  void _rebuildMarkers() {
    final pickup  = _ctrl.order.value.pickup?.latLng;
    final dropoff = _ctrl.order.value.dropoff?.latLng;
    final driver  = _smoothDriverPos;

    setState(() {
      _markers.clear();
      if (pickup != null) {
        _markers.add(Marker(
          markerId: const MarkerId('pickup'),
          position: pickup,
          icon: _pickupIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: const InfoWindow(title: '📦 Pickup'),
        ));
      }
      if (dropoff != null) {
        _markers.add(Marker(
          markerId: const MarkerId('dropoff'),
          position: dropoff,
          icon: _dropIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: const InfoWindow(title: '🏠 Dropoff'),
        ));
      }
      if (driver != null) {
        _markers.add(Marker(
          markerId: const MarkerId('driver'),
          position: driver,
          icon: _driverIcon ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(
            title: widget.confirmed.driverName,
            snippet: 'Driver',
          ),
        ));
      }
    });
  }

  void _rebuildPolyline() {
    final pickup  = _ctrl.order.value.pickup?.latLng;
    final dropoff = _ctrl.order.value.dropoff?.latLng;
    final driver  = _smoothDriverPos;

    setState(() {
      _polylines.clear();

      // Driver → pickup (blue, dashed via dotted pattern)
      if (driver != null && pickup != null &&
          _phase == _TrackingPhase.driverEnRoute) {
        _polylines.add(Polyline(
          polylineId: const PolylineId('driver_to_pickup'),
          points: _ctrl.polylines.isNotEmpty
              ? _ctrl.polylines.first.points
              : _curveBetween(driver, pickup),
          color: _kDriverBlue,
          width: 5,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          jointType: JointType.round,
        ));
      }

      // Pickup → drop (green, after pickup)
      if (pickup != null && dropoff != null &&
          (_phase == _TrackingPhase.pickedUp ||
              _phase == _TrackingPhase.inTransit ||
              _phase == _TrackingPhase.delivered)) {
        _polylines.add(Polyline(
          polylineId: const PolylineId('pickup_to_drop'),
          points: _curveBetween(pickup, dropoff),
          color: _kPrimary,
          width: 5,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          jointType: JointType.round,
          patterns: [PatternItem.dash(15), PatternItem.gap(8)],
        ));
      }

      // Full route (grey, always visible)
      if (pickup != null && dropoff != null) {
        _polylines.add(Polyline(
          polylineId: const PolylineId('full_route'),
          points: _curveBetween(pickup, dropoff),
          color: Colors.white12,
          width: 3,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
        ));
      }
    });

    // Fit camera to show route
    if (pickup != null && dropoff != null) {
      final bounds = LatLngBounds(
        southwest: LatLng(
          min(pickup.latitude, dropoff.latitude),
          min(pickup.longitude, dropoff.longitude),
        ),
        northeast: LatLng(
          max(pickup.latitude, dropoff.latitude),
          max(pickup.longitude, dropoff.longitude),
        ),
      );
      _mapCtrl?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 100));
    }
  }

  /// Generates a smooth quadratic Bezier curve between two points.
  List<LatLng> _curveBetween(LatLng start, LatLng end) {
    final pts = <LatLng>[];
    final midLat = (start.latitude  + end.latitude)  / 2;
    final midLng = (start.longitude + end.longitude) / 2;
    final dx     = end.latitude  - start.latitude;
    final dy     = end.longitude - start.longitude;
    final len    = sqrt(dx * dx + dy * dy);
    if (len == 0) return [start, end];
    final normX       = -dy / len;
    final normY       =  dx / len;
    final cf          = min(max(len * 0.15, 0.005), 0.03);
    final control = LatLng(midLat + normX * cf, midLng + normY * cf);
    for (double t = 0; t <= 1; t += 0.02) {
      pts.add(LatLng(
        pow(1 - t, 2) * start.latitude  + 2 * (1 - t) * t * control.latitude  + pow(t, 2) * end.latitude,
        pow(1 - t, 2) * start.longitude + 2 * (1 - t) * t * control.longitude + pow(t, 2) * end.longitude,
      ));
    }
    return pts;
  }

  void _animateCameraToDriver(LatLng pos) {
    _mapCtrl?.animateCamera(
      CameraUpdate.newLatLng(pos),
    );
  }

  void _updateEta(LatLng driverPos) {
    final target = _phase == _TrackingPhase.driverEnRoute
        ? _ctrl.order.value.pickup?.latLng
        : _ctrl.order.value.dropoff?.latLng;
    if (target == null) return;
    final dist = Geolocator.distanceBetween(
      driverPos.latitude, driverPos.longitude,
      target.latitude,    target.longitude,
    );
    final mins = max(1, (dist / 1000 / 0.4).round());
    if (mounted) setState(() => _etaText = '$mins min');
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final cfg = _phaseConfig[_phase]!;
    return Scaffold(
      backgroundColor: _kSurface,
      body: Stack(
        children: [
          // ── Google Map ────────────────────────────────────────────────
          Obx(() {
            final pickup = _ctrl.order.value.pickup?.latLng;
            final dropoff = _ctrl.order.value.dropoff?.latLng;
            final driverLoc = _ctrl.driverLiveLocation.value;

            // Rebuild markers reactively
            WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildMarkers());
            WidgetsBinding.instance.addPostFrameCallback((_) => _rebuildPolyline());

            return GoogleMap(
              initialCameraPosition: CameraPosition(
                target: pickup ?? driverLoc ?? const LatLng(11.0168, 76.9558),
                zoom: 14,
              ),
              markers: _markers,
              polylines: _polylines,
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              compassEnabled: false,
              tiltGesturesEnabled: false,
              mapType: MapType.normal,
              onMapCreated: (ctrl) {
                _mapCtrl = ctrl;
                _mapReady = true;
                _rebuildMarkers();
                _rebuildPolyline();
              },
            );
          }),

          // ── Dark gradient overlay (bottom) ────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.55,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      _kSurface.withOpacity(0.85),
                      _kSurface,
                    ],
                    stops: const [0, 0.4, 1],
                  ),
                ),
              ),
            ),
          ),

          // ── Top back button ───────────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white, size: 18),
                    ),
                  ),
                  const Spacer(),
                  // Live badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.55),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.1)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedBuilder(
                          animation: _pulseCtrl,
                          builder: (_, __) => Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFFFF5252).withOpacity(
                                  0.5 + 0.5 * _pulseCtrl.value),
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom sheet ──────────────────────────────────────────────
          Align(
            alignment: Alignment.bottomCenter,
            child: _BottomSheet(
              cfg:       cfg,
              phase:     _phase,
              ctrl:      _ctrl,
              confirmed: widget.confirmed,
              etaText:   _etaText,
              statusFade: _statusFade,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PHASE CONFIG
// ─────────────────────────────────────────────────────────────────────────────
enum _TrackingPhase { driverEnRoute, driverArrived, pickedUp, inTransit, delivered }

class _PhaseConfig {
  final String   title;
  final String   subtitle;
  final Color    color;
  final IconData icon;
  const _PhaseConfig({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.icon,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// BOTTOM SHEET
// ─────────────────────────────────────────────────────────────────────────────
class _BottomSheet extends StatelessWidget {
  final _PhaseConfig       cfg;
  final _TrackingPhase     phase;
  final ParcelController   ctrl;
  final ParcelConfirmedData confirmed;
  final String             etaText;
  final Animation<double>  statusFade;

  const _BottomSheet({
    required this.cfg,
    required this.phase,
    required this.ctrl,
    required this.confirmed,
    required this.etaText,
    required this.statusFade,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: _kSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, MediaQuery.of(context).padding.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(2)),
          ),

          // Status row (animated)
          FadeTransition(
            opacity: statusFade,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: cfg.color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(cfg.icon, color: cfg.color, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cfg.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      Text(
                        cfg.subtitle,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                // ETA pill
                if (phase != _TrackingPhase.delivered)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: cfg.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cfg.color.withOpacity(0.3)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          etaText,
                          style: TextStyle(
                            color: cfg.color,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'ETA',
                          style: TextStyle(
                            color: cfg.color.withOpacity(0.7),
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Progress steps
          _ProgressSteps(phase: phase),
          const SizedBox(height: 20),

          // Driver card mini
          _DriverMiniCard(confirmed: confirmed),
          const SizedBox(height: 16),

          // Action area
          if (phase == _TrackingPhase.driverArrived)
            _OtpReminderBanner(otp: confirmed.otp),

          if (phase == _TrackingPhase.delivered) ...[
            const SizedBox(height: 8),
            _DeliveredBanner(),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PROGRESS STEPS
// ─────────────────────────────────────────────────────────────────────────────
class _ProgressSteps extends StatelessWidget {
  final _TrackingPhase phase;
  const _ProgressSteps({required this.phase});

  static const _steps = [
    _TrackingPhase.driverEnRoute,
    _TrackingPhase.pickedUp,
    _TrackingPhase.inTransit,
    _TrackingPhase.delivered,
  ];

  static const _labels = [
    'Driver\nEn Route',
    'Picked\nUp',
    'In\nTransit',
    'Delivered',
  ];

  @override
  Widget build(BuildContext context) {
    final currentIdx = _steps.indexOf(phase).clamp(0, _steps.length - 1);
    return Row(
      children: List.generate(_steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          // Connector line
          final lineIdx = i ~/ 2;
          final filled  = lineIdx < currentIdx;
          return Expanded(
            child: Container(
              height: 2,
              decoration: BoxDecoration(
                color: filled
                    ? _kPrimary
                    : Colors.white.withOpacity(0.12),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          );
        }
        final stepIdx = i ~/ 2;
        final done    = stepIdx <= currentIdx;
        final current = stepIdx == currentIdx;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done
                    ? _kPrimary
                    : Colors.white.withOpacity(0.08),
                border: Border.all(
                  color: current
                      ? _kPrimary
                      : Colors.transparent,
                  width: 2,
                ),
                boxShadow: done && current
                    ? [BoxShadow(color: _kPrimary.withOpacity(0.4), blurRadius: 8)]
                    : null,
              ),
              child: Icon(
                done && !current
                    ? Icons.check_rounded
                    : [
                  Icons.local_shipping_rounded,
                  Icons.inventory_2_rounded,
                  Icons.route_rounded,
                  Icons.check_circle_rounded,
                ][stepIdx],
                color: done ? Colors.black87 : Colors.white24,
                size: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _labels[stepIdx],
              style: TextStyle(
                color: done
                    ? Colors.white.withOpacity(0.8)
                    : Colors.white.withOpacity(0.25),
                fontSize: 9,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        );
      }),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DRIVER MINI CARD
// ─────────────────────────────────────────────────────────────────────────────
class _DriverMiniCard extends StatelessWidget {
  final ParcelConfirmedData confirmed;
  const _DriverMiniCard({required this.confirmed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: const Color(0xFF2E2E2E),
            backgroundImage: confirmed.driverPhoto.isNotEmpty
                ? NetworkImage(confirmed.driverPhoto)
                : null,
            child: confirmed.driverPhoto.isEmpty
                ? const Icon(Icons.person_rounded,
                color: Colors.white54, size: 20)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  confirmed.driverName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  confirmed.vehicleNumber,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          // Call / chat placeholder
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: const Icon(Icons.phone_rounded,
                color: Colors.white54, size: 17),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: _kPrimary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '₹${confirmed.finalPrice.toStringAsFixed(0)}',
              style: const TextStyle(
                color: _kPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// OTP REMINDER BANNER
// ─────────────────────────────────────────────────────────────────────────────
class _OtpReminderBanner extends StatelessWidget {
  final String otp;
  const _OtpReminderBanner({required this.otp});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFF9800).withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFF9800).withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.key_rounded, color: Color(0xFFFF9800), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Driver arrived — share your OTP',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'OTP: $otp',
                  style: const TextStyle(
                    color: Color(0xFFFF9800),
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// DELIVERED BANNER
// ─────────────────────────────────────────────────────────────────────────────
class _DeliveredBanner extends StatelessWidget {
  const _DeliveredBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4CAF50).withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_rounded, color: Colors.white, size: 28),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delivered Successfully! 🎉',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Your parcel has reached its destination',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}