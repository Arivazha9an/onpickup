// lib/driver/view/parcel/driver_parcel_live_screen.dart
//
// DRIVER-SIDE live tracking screen for parcel delivery.
// Shows map with route, driver location, pickup/drop pins.
// Phases: confirmed → arrived → pickedUp → inTransit → delivered
// Integrates fully with DriverParcelController + DriverSocketService.

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../controller/parcel/DriverParcelController.dart';
import 'driverParcelCompleteScreen.dart';
import 'driverParcelOtpScreen.dart';

class DriverParcelLiveScreen extends StatefulWidget {
  final Map<String, dynamic> parcelData;
  final String requestId;
  final String parcelId;

  const DriverParcelLiveScreen({
    super.key,
    required this.parcelData,
    required this.requestId,
    required this.parcelId,
  });

  @override
  State<DriverParcelLiveScreen> createState() => _DriverParcelLiveScreenState();
}

class _DriverParcelLiveScreenState extends State<DriverParcelLiveScreen>
    with TickerProviderStateMixin {
  // ── Map ───────────────────────────────────────────────────────────────────
  GoogleMapController? _mapCtrl;

  // ── Animations ────────────────────────────────────────────────────────────
  late AnimationController _slideCtrl;
  late AnimationController _pulseCtrl;
  late Animation<Offset>   _slideAnim;
  late Animation<double>   _pulseAnim;

  DriverParcelController get _ctrl => Get.find<DriverParcelController>();

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _ctrl.initLocation();

    // Watch for delivered status → auto-navigate
    ever(_ctrl.status, _onStatusChange);

    Future.delayed(const Duration(milliseconds: 400),
            () { if (mounted) _slideCtrl.forward(); });
  }

  void _onStatusChange(DriverParcelStatus status) {
    if (status == DriverParcelStatus.delivered) {
      _navigateToComplete();
    }
  }

  void _initAnimations() {
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 1),
      end:   Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideCtrl,
      curve:  Curves.easeOutCubic,
    ));

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.94, end: 1.06)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    _pulseCtrl.dispose();
    _mapCtrl?.dispose();
    super.dispose();
  }

  void _navigateToComplete() {
    final data = _ctrl.parcelData.value;
    Get.off(
          () => DriverParcelCompleteScreen(
        parcelData:    data,
        parcelId:      _ctrl.parcelId.value,
        driverEarning: (data['basePrice'] as num?)?.toDouble() ?? 0.0,
      ),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 400),
    );
  }

  // ── Map markers & polylines ───────────────────────────────────────────────

  Set<Marker> _buildMarkers(DriverParcelStatus status, LatLng? driverPos) {
    final markers = <Marker>{};

    if (driverPos != null) {
      markers.add(Marker(
        markerId: const MarkerId('driver'),
        position: driverPos,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        flat:   true,
        anchor: const Offset(0.5, 0.5),
        zIndex: 3,
      ));
    }

    final pickup = _ctrl.pickupLatLng.value;
    if (pickup != null) {
      markers.add(Marker(
        markerId:   const MarkerId('pickup'),
        position:   pickup,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: 'Pickup'),
        zIndex: 2,
      ));
    }

    final delivery = _ctrl.deliveryLatLng.value;
    if (delivery != null) {
      markers.add(Marker(
        markerId:   const MarkerId('delivery'),
        position:   delivery,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: const InfoWindow(title: 'Delivery'),
        zIndex: 2,
      ));
    }

    return markers;
  }

  Set<Polyline> _buildPolylines(List<LatLng> routePoints) {
    if (routePoints.length < 2) return {};
    return {
      Polyline(
        polylineId: const PolylineId('parcel_route'),
        points:     routePoints,
        width:      5,
        color:      const Color(0xFFB5E848),
        startCap:   Cap.roundCap,
        endCap:     Cap.roundCap,
        jointType:  JointType.round,
        patterns:   [],
      ),
    };
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        final confirmed = await _showCancelDialog();
        return confirmed;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0A0A),
        body: Stack(
          children: [
            // MAP
            Obx(() {
              final driverPos   = _ctrl.driverLatLng.value;
              final routePts    = _ctrl.routePoints.toList();
              final status      = _ctrl.status.value;
              final initPos     = driverPos ?? _ctrl.pickupLatLng.value
                  ?? const LatLng(13.0827, 80.2707);

              return GoogleMap(
                initialCameraPosition: CameraPosition(
                    target: initPos, zoom: 15),
                markers:   _buildMarkers(status, driverPos),
                polylines: _buildPolylines(routePts),
                myLocationEnabled:       false,
                myLocationButtonEnabled: false,
                zoomControlsEnabled:     false,
                compassEnabled:          true,
                mapType:                 MapType.normal,
                onMapCreated: (ctrl) {
                  _mapCtrl = ctrl;
                  if (driverPos != null) {
                    ctrl.animateCamera(
                        CameraUpdate.newLatLng(driverPos));
                  }
                },
              );
            }),

            // Gradient overlay
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end:   Alignment.bottomCenter,
                      stops: const [0.0, 0.5, 1.0],
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        const Color(0xFF0A0A0A).withOpacity(0.85),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Status pill (top)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
                child: Obx(() => _StatusPill(status: _ctrl.status.value)),
              ),
            ),

            // Bottom panel
            SlideTransition(
              position: _slideAnim,
              child: DraggableScrollableSheet(
                initialChildSize: 0.42,
                minChildSize:     0.26,
                maxChildSize:     0.72,
                snap:      true,
                snapSizes: const [0.26, 0.42, 0.72],
                builder:   (_, sc) => _buildBottomPanel(sc),
              ),
            ),

            // Center FAB: locate me
            Positioned(
              bottom: MediaQuery.of(context).size.height * 0.44,
              right: 16,
              child: _buildLocateFab(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocateFab() {
    return Obx(() {
      final pos = _ctrl.driverLatLng.value;
      return GestureDetector(
        onTap: () {
          if (pos != null && _mapCtrl != null) {
            _mapCtrl!.animateCamera(
              CameraUpdate.newCameraPosition(
                CameraPosition(target: pos, zoom: 16),
              ),
            );
          }
        },
        child: Container(
          width: 44, height: 44,
          decoration: BoxDecoration(
            color:        const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
            boxShadow: [
              BoxShadow(
                color:      Colors.black.withOpacity(0.4),
                blurRadius: 12,
                offset:     const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(Icons.my_location_rounded,
              color: Colors.white70, size: 20),
        ),
      );
    });
  }

  Widget _buildBottomPanel(ScrollController sc) {
    return Container(
      decoration: BoxDecoration(
        color:        const Color(0xFF111111),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(0.5),
            blurRadius: 30,
            offset:     const Offset(0, -4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        controller: sc,
        physics:    const BouncingScrollPhysics(),
        padding:    const EdgeInsets.fromLTRB(18, 12, 18, 36),
        child: Obx(() {
          final status = _ctrl.status.value;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  height: 4, width: 44,
                  decoration: BoxDecoration(
                    color:        Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // ETA strip
              _buildEtaStrip(),
              const SizedBox(height: 16),

              // Phase banner
              _PhaseBanner(status: status),
              const SizedBox(height: 16),

              // Route addresses
              _buildRouteCard(),
              const SizedBox(height: 16),

              // Parcel meta
              _buildParcelMeta(),
              const SizedBox(height: 20),

              // Action button
              _buildActionButton(status),
              const SizedBox(height: 12),

              // Cancel button
              if (status == DriverParcelStatus.confirmed ||
                  status == DriverParcelStatus.arrived)
                _buildCancelButton(),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildEtaStrip() {
    return Row(
      children: [
        _EtaChip(
          icon:  Icons.access_time_rounded,
          label: 'ETA',
          value: _ctrl.etaText.value,
          color: const Color(0xFFFF9800),
        ),
        const SizedBox(width: 10),
        _EtaChip(
          icon:  Icons.straighten_rounded,
          label: 'Distance',
          value: _ctrl.distanceText.value,
          color: const Color(0xFF4FC3F7),
        ),
        const Spacer(),
        // Route recalculate
        GestureDetector(
          onTap: _ctrl.drawRoute,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color:        Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.refresh_rounded,
                    color: Colors.white54, size: 14),
                SizedBox(width: 4),
                Text('Refresh Route',
                    style: TextStyle(
                        color: Colors.white54, fontSize: 11)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRouteCard() {
    final data   = _ctrl.parcelData.value;
    final pickup = (data['pickup'] as Map?) ?? {};
    final drop   = (data['drop']   as Map?) ?? (data['delivery'] as Map?) ?? {};

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:        const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        children: [
          _RouteRow(
            dot:     const Color(0xFF4CAF50),
            label:   'Pickup',
            address: pickup['address']?.toString() ?? 'Pickup location',
          ),
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Column(
              children: List.generate(
                3,
                    (_) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Container(
                    width: 2, height: 5,
                    color: Colors.white.withOpacity(0.12),
                  ),
                ),
              ),
            ),
          ),
          _RouteRow(
            dot:     const Color(0xFFFF5252),
            label:   'Delivery',
            address: drop['address']?.toString() ?? 'Delivery location',
          ),
        ],
      ),
    );
  }

  Widget _buildParcelMeta() {
    final data        = _ctrl.parcelData.value;
    final description = data['description']?.toString();
    final parcelType  = data['parcelType']?.toString();
    final weight      = data['weight'];
    if (description == null && parcelType == null && weight == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:        const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          if (parcelType != null)
            _MetaChip(label: '📦 $parcelType'),
          if (weight != null)
            _MetaChip(label: '⚖️ $weight kg'),
          if (description != null && description.isNotEmpty)
            _MetaChip(label: description, flex: true),
        ],
      ),
    );
  }

  Widget _buildActionButton(DriverParcelStatus status) {
    String label   = '';
    Color  bg      = const Color(0xFFB5E848);
    Color  fg      = Colors.black;
    VoidCallback? onTap;

    switch (status) {
      case DriverParcelStatus.confirmed:
      case DriverParcelStatus.goingToPickup:
        label = '📍 Arrived at Pickup';
        onTap = () {
          HapticFeedback.mediumImpact();
          _ctrl.arrivedAtPickup();
        };
        break;

      case DriverParcelStatus.arrived:
        label = '🔑 Enter OTP to Collect';
        bg    = const Color(0xFFFF9800);
        fg    = Colors.white;
        onTap = () {
          HapticFeedback.mediumImpact();
          Get.to(
                () => DriverParcelOtpScreen(
              parcelData: widget.parcelData,
              requestId:  widget.requestId,
              parcelId:   widget.parcelId,
            ),
            transition: Transition.rightToLeft,
          );
        };
        break;

      case DriverParcelStatus.pickedUp:
        label = '🚗 Start Transit';
        onTap = () {
          HapticFeedback.mediumImpact();
          _ctrl.markInTransit();
        };
        break;

      case DriverParcelStatus.inTransit:
        label = '✅ Mark as Delivered';
        onTap = () async {
          final confirmed = await _showDeliverConfirm();
          if (confirmed) _ctrl.markDelivered();
        };
        break;

      default:
        return const SizedBox.shrink();
    }

    return Obx(() {
      final loading = _ctrl.isLoadingAction.value;
      return GestureDetector(
        onTap: loading ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height:   58,
          decoration: BoxDecoration(
            color:        bg,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color:      bg.withOpacity(0.35),
                blurRadius: 20,
                offset:     const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: loading
                ? SizedBox(
              width: 22, height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color:       fg,
              ),
            )
                : Text(
              label,
              style: TextStyle(
                color:      fg,
                fontSize:   16,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildCancelButton() {
    return GestureDetector(
      onTap: () async {
        final confirmed = await _showCancelDialog();
        if (confirmed) _ctrl.cancelParcel(reason: 'Driver cancelled');
      },
      child: Container(
        height:  48,
        decoration: BoxDecoration(
          color:        Colors.red.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border:       Border.all(color: Colors.red.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cancel_outlined,
                color: Colors.red.shade400, size: 16),
            const SizedBox(width: 8),
            Text(
              'Cancel Parcel',
              style: TextStyle(
                color:      Colors.red.shade400,
                fontSize:   14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _showCancelDialog() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _ConfirmSheet(
        title:    'Cancel Parcel?',
        subtitle: 'Are you sure you want to cancel this delivery?',
        confirmLabel: 'Yes, Cancel',
        confirmColor: Colors.red.shade600,
      ),
    );
    return result ?? false;
  }

  Future<bool> _showDeliverConfirm() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => const _ConfirmSheet(
        title:        'Mark as Delivered?',
        subtitle:     'Confirm the parcel has been handed over to the recipient.',
        confirmLabel: 'Yes, Delivered',
        confirmColor: Color(0xFFB5E848),
        confirmTextColor: Colors.black,
      ),
    );
    return result ?? false;
  }
}

// ─── Status Pill ──────────────────────────────────────────────────────────────

class _StatusPill extends StatelessWidget {
  final DriverParcelStatus status;
  const _StatusPill({required this.status});

  String get _label {
    switch (status) {
      case DriverParcelStatus.confirmed:
      case DriverParcelStatus.goingToPickup: return 'HEADING TO PICKUP';
      case DriverParcelStatus.arrived:       return 'ARRIVED AT PICKUP';
      case DriverParcelStatus.pickedUp:      return 'PARCEL COLLECTED';
      case DriverParcelStatus.inTransit:     return 'IN TRANSIT';
      case DriverParcelStatus.delivered:     return 'DELIVERED ✓';
      default:                               return 'ACTIVE DELIVERY';
    }
  }

  Color get _color {
    switch (status) {
      case DriverParcelStatus.arrived:   return const Color(0xFFFF9800);
      case DriverParcelStatus.pickedUp:  return const Color(0xFF4FC3F7);
      case DriverParcelStatus.inTransit: return const Color(0xFF9C6FFF);
      case DriverParcelStatus.delivered: return const Color(0xFF4CAF50);
      default:                           return const Color(0xFFB5E848);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding:  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color:        _color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(30),
        border:       Border.all(color: _color.withOpacity(0.4)),
        boxShadow: [
          BoxShadow(
            color:      _color.withOpacity(0.2),
            blurRadius: 12,
            offset:     const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7, height: 7,
            decoration: BoxDecoration(
                color: _color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Text(
              _label,
              key: ValueKey(_label),
              style: TextStyle(
                color:         _color,
                fontSize:      11,
                fontWeight:    FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Phase Banner ─────────────────────────────────────────────────────────────

class _PhaseBanner extends StatelessWidget {
  final DriverParcelStatus status;
  const _PhaseBanner({required this.status});

  String get _title {
    switch (status) {
      case DriverParcelStatus.confirmed:
      case DriverParcelStatus.goingToPickup: return 'Go to Pickup Point';
      case DriverParcelStatus.arrived:       return 'At Pickup Location';
      case DriverParcelStatus.pickedUp:      return 'Parcel in Hand!';
      case DriverParcelStatus.inTransit:     return 'Heading to Delivery';
      case DriverParcelStatus.delivered:     return 'Delivery Complete';
      default:                               return 'Active Delivery';
    }
  }

  String get _subtitle {
    switch (status) {
      case DriverParcelStatus.confirmed:
      case DriverParcelStatus.goingToPickup:
        return 'Navigate to pickup and mark arrival';
      case DriverParcelStatus.arrived:
        return 'Ask customer for OTP to collect parcel';
      case DriverParcelStatus.pickedUp:
        return 'Tap to start transit to delivery location';
      case DriverParcelStatus.inTransit:
        return 'Deliver to drop location and confirm';
      case DriverParcelStatus.delivered:
        return 'Parcel delivered successfully';
      default:
        return '';
    }
  }

  IconData get _icon {
    switch (status) {
      case DriverParcelStatus.confirmed:
      case DriverParcelStatus.goingToPickup: return Icons.navigation_rounded;
      case DriverParcelStatus.arrived:       return Icons.lock_open_rounded;
      case DriverParcelStatus.pickedUp:      return Icons.inventory_2_rounded;
      case DriverParcelStatus.inTransit:     return Icons.local_shipping_rounded;
      case DriverParcelStatus.delivered:     return Icons.check_circle_rounded;
      default:                               return Icons.inventory_2_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      transitionBuilder: (child, anim) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-0.2, 0), end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
        child: FadeTransition(opacity: anim, child: child),
      ),
      child: Container(
        key: ValueKey(_title),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:        const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color:        const Color(0xFFB5E848).withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(_icon, color: const Color(0xFFB5E848), size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _title,
                    style: const TextStyle(
                      color:      Colors.white,
                      fontSize:   16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _subtitle,
                    style: TextStyle(
                      color:    Colors.white.withOpacity(0.4),
                      fontSize: 12,
                      height:   1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── ETA Chip ─────────────────────────────────────────────────────────────────

class _EtaChip extends StatelessWidget {
  final IconData icon;
  final String   label;
  final String   value;
  final Color    color;

  const _EtaChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color:    color.withOpacity(0.6),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  color:      color,
                  fontSize:   13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Route Row ────────────────────────────────────────────────────────────────

class _RouteRow extends StatelessWidget {
  final Color  dot;
  final String label;
  final String address;
  const _RouteRow({
    required this.dot,
    required this.label,
    required this.address,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Container(
            width: 12, height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dot,
              boxShadow: [
                BoxShadow(
                    color: dot.withOpacity(0.4), blurRadius: 6),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color:    dot.withOpacity(0.7),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color:    Colors.white.withOpacity(0.65),
                  fontSize: 13,
                  height:   1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Meta Chip ────────────────────────────────────────────────────────────────

class _MetaChip extends StatelessWidget {
  final String label;
  final bool   flex;
  const _MetaChip({required this.label, this.flex = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color:        Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color:    Colors.white.withOpacity(0.55),
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

// ─── Confirm Bottom Sheet ─────────────────────────────────────────────────────

class _ConfirmSheet extends StatelessWidget {
  final String title;
  final String subtitle;
  final String confirmLabel;
  final Color  confirmColor;
  final Color  confirmTextColor;

  const _ConfirmSheet({
    required this.title,
    required this.subtitle,
    required this.confirmLabel,
    required this.confirmColor,
    this.confirmTextColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
      decoration: const BoxDecoration(
        color:        Color(0xFF1A1A1A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 4, width: 44,
            decoration: BoxDecoration(
              color:        Colors.white24,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: const TextStyle(
              color:      Colors.white,
              fontSize:   18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color:    Colors.white.withOpacity(0.45),
              fontSize: 13,
              height:   1.5,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side:    BorderSide(color: Colors.white.withOpacity(0.12)),
                    shape:   RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Back',
                      style: TextStyle(
                          color:      Colors.white70,
                          fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: confirmColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape:   RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: Text(
                    confirmLabel,
                    style: TextStyle(
                      color:      confirmTextColor,
                      fontWeight: FontWeight.w700,
                    ),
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