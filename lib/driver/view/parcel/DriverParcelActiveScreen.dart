// ─────────────────────────────────────────────────────────────────────────────
// DriverParcelLiveScreen
// Mirrors LiveTripScreen for parcel delivery.
// Phases:
//   1. confirmed  → en route to pickup  → "Arrived at Pickup" button
//   2. arrived    → OTP sheet           → parcel:start
//   3. pickedUp   → "Start Delivery"    → parcel:in_transit
//   4. inTransit  → "Mark Delivered"    → parcel:delivered
//
// CASH FLOW (if paymentMethod == 'cash'):
//   → Before markDelivered(): show _CashCollectionSheet for driver confirmation
//   → After markDelivered(): hit /api/v1/payments/cash/complete
//   → Show earning dialog on success, soft warning snackbar on failure
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../const/colors.dart';
import '../../../network/app_config.dart';
import '../../../services/map_marker.dart';
import '../../controller/parcel/DriverParcelController.dart';

import '../../controller/ride/collect_cash_controller.dart';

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
  // ── Controller ─────────────────────────────────────────────────────────────
  late final DriverParcelController _ctrl;

  // ── Map ─────────────────────────────────────────────────────────────────────
  GoogleMapController? mapController;
  BitmapDescriptor? _driverIcon;
  BitmapDescriptor? _pickupIcon;
  BitmapDescriptor? _dropIcon;
  Set<Marker> _markers = {};

  // ── OTP ─────────────────────────────────────────────────────────────────────
  final _otpController = TextEditingController();

  // ── Animations ──────────────────────────────────────────────────────────────
  late AnimationController _slideCtrl;
  late AnimationController _pulseCtrl;
  late AnimationController _routeFlashCtrl;

  late Animation<Offset> _slideAnim;
  late Animation<double> _fadeAnim;
  late Animation<double> _pulseAnim;
  late Animation<double> _routeFlash;

  // ── Phase helpers ────────────────────────────────────────────────────────────

  bool get _isPrePickup =>
      _ctrl.status.value == DriverParcelStatus.confirmed ||
          _ctrl.status.value == DriverParcelStatus.arrived;

  bool get _isPostPickup =>
      _ctrl.status.value == DriverParcelStatus.pickedUp ||
          _ctrl.status.value == DriverParcelStatus.inTransit;

  // ── Cash helpers ─────────────────────────────────────────────────────────────

  bool get _isCashPayment =>
      (widget.parcelData['paymentMethod']?.toString().toLowerCase() == 'cash');

  double get _fareAmount {
    final fare =
        widget.parcelData['basePrice'] ?? widget.parcelData['customerPrice'] ?? 0;
    return fare is double
        ? fare
        : fare is int
        ? fare.toDouble()
        : double.tryParse(fare.toString()) ?? 0.0;
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();

    _ctrl = Get.isRegistered<DriverParcelController>()
        ? Get.find<DriverParcelController>()
        : Get.put(DriverParcelController(), permanent: true);

    _ctrl.onReadyToShowOtp = () {
      if (mounted) _showOtpBottomSheet();
    };

    _initAnimations();
    _loadMarkerIcons();
    _ctrl.initLocation();

    ever(_ctrl.driverLatLng, (_) => _rebuildMarkers());
    ever(_ctrl.routePoints, (_) => _fitCamera());
    ever(_ctrl.status, (_) {
      _rebuildMarkers();
      if (mounted) setState(() {});
    });

    Future.delayed(const Duration(milliseconds: 350), () {
      if (mounted) _slideCtrl.forward();
    });
  }

  void _initAnimations() {
    _slideCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _slideAnim = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
    _fadeAnim = CurvedAnimation(parent: _slideCtrl, curve: Curves.easeIn);

    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.15)
        .animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _routeFlashCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _routeFlash = Tween<double>(begin: 1, end: 0)
        .animate(CurvedAnimation(parent: _routeFlashCtrl, curve: Curves.easeOut));
  }

  Future<void> _loadMarkerIcons() async {
    _driverIcon = await MapMarkers.driver();
    _pickupIcon = await MapMarkers.pickup();
    _dropIcon = await MapMarkers.drop();
    _rebuildMarkers();
    if (mounted) setState(() {});
  }

  void _rebuildMarkers() {
    final dLatLng = _ctrl.driverLatLng.value;
    final pickup = _ctrl.pickupLatLng.value;
    final drop = _ctrl.deliveryLatLng.value;

    final updated = <Marker>{};

    if (dLatLng != null) {
      updated.add(Marker(
        markerId: const MarkerId('driver'),
        position: dLatLng,
        icon: _driverIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        flat: true,
        anchor: const Offset(0.5, 0.5),
        zIndex: 3,
      ));
    }

    if (pickup != null && _isPrePickup) {
      updated.add(Marker(
        markerId: const MarkerId('pickup'),
        position: pickup,
        icon: _pickupIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        anchor: const Offset(0.5, 1.0),
        infoWindow: const InfoWindow(title: 'Pickup'),
        zIndex: 2,
      ));
    }

    if (drop != null && _isPostPickup) {
      updated.add(Marker(
        markerId: const MarkerId('drop'),
        position: drop,
        icon: _dropIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        anchor: const Offset(0.5, 1.0),
        infoWindow: const InfoWindow(title: 'Delivery'),
        zIndex: 2,
      ));
    }

    if (mounted) setState(() => _markers = updated);
  }

  void _fitCamera() {
    if (mapController == null || _ctrl.routePoints.isEmpty) return;
    final pts = _ctrl.routePoints;
    double minLat = pts.first.latitude, maxLat = pts.first.latitude;
    double minLng = pts.first.longitude, maxLng = pts.first.longitude;
    for (final p in pts) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        80,
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // ACTION HANDLERS
  // ─────────────────────────────────────────────────────────────────────────

  void _handleArrivedAtPickup() async {
    if (_ctrl.isArrivingAction.value) return;
    HapticFeedback.mediumImpact();

    final confirmed = await _ctrl.arrivedAtPickup();

    if (!mounted) return;

    if (confirmed) {
      _showOtpBottomSheet();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.error_outline, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Could not confirm arrival. Please check your connection and try again.',
              ),
            ),
          ]),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  void _handleMarkInTransit() async {
    HapticFeedback.mediumImpact();
    await _ctrl.markInTransit();
    _routeFlashCtrl.forward(from: 0).then((_) => _routeFlashCtrl.reverse());
    _rebuildMarkers();
  }

  // ── CASH FLOW ──────────────────────────────────────────────────────────────
  //
  // If payment is cash:
  //   1. Show cash collection confirmation sheet (driver must confirm they
  //      have collected the cash from the recipient).
  //   2. Only after confirmation → markDelivered() on server.
  //   3. Then call /api/v1/payments/cash/complete to record the transaction.
  //   4. Show earning dialog on success, soft warning on API failure.
  //
  // If payment is NOT cash:
  //   → markDelivered() directly (no cash sheet, no cash API).
  //
  void _handleMarkDelivered() async {
    HapticFeedback.heavyImpact();

    if (_isCashPayment) {
      // Step 1: driver confirms cash collected
      final cashConfirmed = await _showCashCollectionSheet();
      if (!cashConfirmed || !mounted) return;

      // Step 2: mark delivered on server
      await _ctrl.markDelivered();

      if (!mounted) return;

      // Step 3: record cash payment
      _processCashPayment();
    } else {
      // Non-cash — just mark delivered
      await _ctrl.markDelivered();
    }
  }

  /// Shows the cash collection bottom sheet.
  /// Returns true if driver tapped "Cash Collected — Mark Delivered",
  /// false if they tapped "Not Yet".
  Future<bool> _showCashCollectionSheet() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (ctx) => _CashCollectionSheet(
        fare: _fareAmount,
        theme: Theme.of(ctx),
      ),
    );
    return result ?? false;
  }

  /// Calls CollectCashController to hit /api/v1/payments/cash/complete.
  /// Shows earning dialog on success, soft snackbar on failure.
  void _processCashPayment() async {
    final cashCtrl = Get.isRegistered<CollectCashController>()
        ? Get.find<CollectCashController>()
        : Get.put(CollectCashController());

    final rideId = widget.requestId;
    final customerId = widget.parcelData['customerId']?.toString() ??
        widget.parcelData['customer_id']?.toString() ??
        '';
    final currency =
        widget.parcelData['currency']?.toString() ?? 'INR';

    final earning = await cashCtrl.collectCash(
      rideId,
      customerId,
      _fareAmount,
      currency,
    );

    if (!mounted) return;

    if (earning != null) {
      _showEarningDialog(earning);
    } else {
      // Soft warning — ride is already completed, don't block driver
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.warning_amber_rounded, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Expanded(
              child: Text('Cash recorded locally. Will sync automatically.'),
            ),
          ]),
          backgroundColor: Colors.orange.shade700,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  /// Shows the earning confirmation dialog after successful cash API call.
  void _showEarningDialog(double earning) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check_circle_rounded,
                  color: Colors.green.shade600, size: 52),
            ),
            const SizedBox(height: 18),
            const Text(
              'Cash Collected!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Your earning',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              '₹${earning.toStringAsFixed(2)}',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: Colors.green.shade700,
              ),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: ElevatedButton(
                onPressed: () {
                  Get.back(); // close dialog
                  // TODO: Navigate to home/earnings screen if needed
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text(
                  'Done',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────

  void _handleCancel() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _CancelReasonSheet(
        theme: Theme.of(context),
        onConfirm: (reason) {
          Get.back(); // close sheet
          _ctrl.cancelParcel(reason: reason);
        },
      ),
    );
  }


  // ─────────────────────────────────────────────────────────────────────────
  // OTP SHEET
  // ─────────────────────────────────────────────────────────────────────────

  void _showOtpBottomSheet() {
    _otpController.clear();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      isDismissible: false,
      enableDrag: false,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: DraggableScrollableSheet(
            initialChildSize: 0.50,
            minChildSize: 0.40,
            maxChildSize: 0.65,
            expand: false,
            builder: (_, scrollController) => _ParcelOtpSheet(
              theme: theme,
              scrollController: scrollController,
              otpController: _otpController,
              onSubmit: _handleOtpSubmit,
              onCancel: () => Navigator.pop(context),
            ),
          ),
        );
      },
    );
  }

  void _handleOtpSubmit() async {
    final otp = _otpController.text.trim();
    if (otp.length < 4) {
      _showError('Enter valid OTP');
      return;
    }

    if (mounted) setState(() {});

    final ok = await _ctrl.startParcel(otp);

    if (!mounted) return;

    if (ok) {
      Navigator.pop(context);
      _routeFlashCtrl.forward(from: 0).then((_) => _routeFlashCtrl.reverse());
      _rebuildMarkers();
    } else {
      _showError('Invalid OTP — please try again');
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.error_outline, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Text(msg),
        ]),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  void dispose() {
    _ctrl.onReadyToShowOtp = null;
    _slideCtrl.dispose();
    _pulseCtrl.dispose();
    _routeFlashCtrl.dispose();
    _otpController.dispose();
    super.dispose();
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Obx(() {
      final dLatLng = _ctrl.driverLatLng.value;

      if (dLatLng == null) {
        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(color: Colors.orange.shade600),
                const SizedBox(height: 18),
                Text('Getting your location…',
                    style:
                    TextStyle(color: Colors.grey.shade500, fontSize: 15)),
              ],
            ),
          ),
        );
      }

      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Stack(
          children: [
            // ── MAP ───────────────────────────────────────────────────────
            GoogleMap(
              initialCameraPosition: CameraPosition(target: dLatLng, zoom: 15),
              myLocationEnabled: false,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              compassEnabled: true,
              markers: _markers,
              polylines: _ctrl.routeReady.value
                  ? {
                Polyline(
                  polylineId: const PolylineId('parcelRoute'),
                  points: List<LatLng>.from(_ctrl.routePoints),
                  width: 6,
                  color: Colors.orange.shade600,
                  startCap: Cap.roundCap,
                  endCap: Cap.roundCap,
                  jointType: JointType.round,
                  patterns: [
                    if (_isPostPickup) PatternItem.dash(20),
                    if (_isPostPickup) PatternItem.gap(10),
                  ],
                ),
              }
                  : {},
              onMapCreated: (ctrl) {
                mapController = ctrl;
                _fitCamera();
              },
            ),

            // ── ROUTE FLASH ───────────────────────────────────────────────
            AnimatedBuilder(
              animation: _routeFlash,
              builder: (_, __) => _routeFlash.value < 1
                  ? Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    color: Colors.orange
                        .withOpacity(0.15 * (1 - _routeFlash.value)),
                  ),
                ),
              )
                  : const SizedBox.shrink(),
            ),

            // ── GRADIENT ──────────────────────────────────────────────────
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.45, 1.0],
                      colors: [
                        Colors.transparent,
                        Colors.transparent,
                        theme.scaffoldBackgroundColor.withOpacity(0.88),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ── TOP STATUS PILL ───────────────────────────────────────────
            SafeArea(
              child: Padding(
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    _ParcelStatusPill(status: _ctrl.status.value),
                    const Spacer(),
                    _EtaCapsule(
                      eta: _ctrl.etaText.value,
                      distance: _ctrl.distanceText.value,
                    ),
                  ],
                ),
              ),
            ),

            // ── BOTTOM PANEL ──────────────────────────────────────────────
            SlideTransition(
              position: _slideAnim,
              child: FadeTransition(
                opacity: _fadeAnim,
                child: DraggableScrollableSheet(
                  initialChildSize: 0.34,
                  minChildSize: 0.22,
                  maxChildSize: 0.62,
                  snap: true,
                  snapSizes: const [0.22, 0.34, 0.62],
                  builder: (_, scrollController) =>
                      _buildBottomPanel(theme, scrollController),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  // BOTTOM PANEL
  // ─────────────────────────────────────────────────────────────────────────

  Widget _buildBottomPanel(ThemeData theme, ScrollController scrollController) {
    final data = widget.parcelData;
    final fare = data['basePrice'] ?? data['customerPrice'] ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.22),
            blurRadius: 32,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SingleChildScrollView(
        controller: scrollController,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                height: 4,
                width: 44,
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            const SizedBox(height: 16),

            _ParcelPhaseBanner(status: _ctrl.status.value, theme: theme),
            const SizedBox(height: 14),

            _ParcelDestinationCard(
              status: _ctrl.status.value,
              data: data,
              theme: theme,
            ),
            const SizedBox(height: 14),

            Obx(() => Row(
              children: [
                _StatTile(
                  icon: Icons.inventory_2_rounded,
                  value: '₹$fare',
                  label: 'Fare',
                  color: Colors.orange.shade600,
                  theme: theme,
                ),
                const SizedBox(width: 10),
                _StatTile(
                  icon: Icons.timer_outlined,
                  value: _ctrl.etaText.value,
                  label: 'ETA',
                  color: Colors.blue,
                  theme: theme,
                ),
                const SizedBox(width: 10),
                _StatTile(
                  icon: Icons.route_rounded,
                  value: _ctrl.distanceText.value,
                  label: 'Distance',
                  color: kPrimaryColor,
                  theme: theme,
                ),
              ],
            )),
            const SizedBox(height: 14),

            // Payment method badge
            if (_isCashPayment) ...[
              _CashBadge(theme: theme),
              const SizedBox(height: 14),
            ],

            _ParcelInfoPanel(data: data, theme: theme),
            const SizedBox(height: 20),

            Obx(() => _ParcelActionButton(
              status: _ctrl.status.value,
              fare: fare,
              isLoading: _ctrl.isLoadingAction.value,
              isArriving: _ctrl.isArrivingAction.value,
              pulseAnim: _pulseAnim,
              onArrived: _handleArrivedAtPickup,
              onInTransit: _handleMarkInTransit,
              onDelivered: _handleMarkDelivered,
              onCancel: _handleCancel,
            )),
          ],
        ),
      ),
    );
  }
}

class _CancelReasonSheet extends StatefulWidget {
  final ThemeData theme;
  final void Function(String reason) onConfirm;

  const _CancelReasonSheet({
    required this.theme,
    required this.onConfirm,
  });

  @override
  State<_CancelReasonSheet> createState() => _CancelReasonSheetState();
}

class _CancelReasonSheetState extends State<_CancelReasonSheet> {
  static const _reasons = [
    'Changed mind',
    'Customer not responding',
    'Wrong pickup location',
    'Vehicle issue',
    'Emergency',
    'Other',
  ];

  String? _selected;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 32,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                height: 4,
                width: 44,
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            const SizedBox(height: 20),
        
            // Title
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.cancel_outlined,
                      color: Colors.red.shade600, size: 20),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cancel Delivery',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      'Select a reason to continue',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
        
            // Reason list
            ..._reasons.map((reason) {
              final isSelected = _selected == reason;
              return GestureDetector(
                onTap: () => setState(() => _selected = reason),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.red.shade50
                        : theme.scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? Colors.red.shade400
                          : theme.dividerColor.withOpacity(0.5),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? Colors.red.shade600
                              : Colors.transparent,
                          border: Border.all(
                            color: isSelected
                                ? Colors.red.shade600
                                : Colors.grey.shade400,
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? const Icon(Icons.check,
                            size: 11, color: Colors.white)
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        reason,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: isSelected
                              ? Colors.red.shade700
                              : theme.textTheme.bodyMedium?.color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        
            const SizedBox(height: 16),
        
            // Confirm button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _selected == null
                    ? null
                    : () => widget.onConfirm(_selected!),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  disabledBackgroundColor: Colors.grey.shade300,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(
                  _selected == null
                      ? 'Select a reason'
                      : 'Confirm Cancellation',
                  style: TextStyle(
                    color: _selected == null
                        ? Colors.grey.shade500
                        : Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        
            const SizedBox(height: 10),
        
            // Keep delivery button
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Get.back(),
                child: Text(
                  'Keep Delivery',
                  style: TextStyle(
                    color: theme.textTheme.bodyMedium?.color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// ─────────────────────────────────────────────────────────────────────────────
// Cash Badge — shown in bottom panel when payment is cash
// ─────────────────────────────────────────────────────────────────────────────

class _CashBadge extends StatelessWidget {
  final ThemeData theme;
  const _CashBadge({required this.theme});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.payments_rounded, size: 16, color: Colors.green.shade700),
          const SizedBox(width: 8),
          Text(
            'Cash Payment — Collect from recipient',
            style: TextStyle(
              color: Colors.green.shade700,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Cash Collection Sheet
// Shown before markDelivered() when payment is cash.
// Driver must confirm they've collected cash from the recipient.
// ─────────────────────────────────────────────────────────────────────────────

class _CashCollectionSheet extends StatefulWidget {
  final double fare;
  final ThemeData theme;
  const _CashCollectionSheet({required this.fare, required this.theme});

  @override
  State<_CashCollectionSheet> createState() => _CashCollectionSheetState();
}

class _CashCollectionSheetState extends State<_CashCollectionSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _iconCtrl;
  late Animation<double> _iconBounce;

  @override
  void initState() {
    super.initState();
    _iconCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _iconBounce = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _iconCtrl, curve: Curves.elasticOut));
    _iconCtrl.forward();
  }

  @override
  void dispose() {
    _iconCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 36),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.28),
            blurRadius: 32,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              height: 4,
              width: 44,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            const SizedBox(height: 20),
        
            // Icon
            ScaleTransition(
              scale: _iconBounce,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.green.shade600.withOpacity(0.18),
                      Colors.green.shade400.withOpacity(0.08),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.payments_rounded,
                    size: 42, color: Colors.green.shade600),
              ),
            ),
            const SizedBox(height: 18),
        
            Text(
              'Collect Cash from Recipient',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please collect the payment from the\nrecipient before marking as delivered.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade500,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
        
            // Amount display
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.green.shade200, width: 1.5),
              ),
              child: Column(
                children: [
                  Text(
                    'Amount to Collect',
                    style: TextStyle(
                      color: Colors.green.shade600,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '₹${widget.fare.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      color: Colors.green.shade700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
        
            // Confirm button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_rounded, color: Colors.white, size: 22),
                    SizedBox(width: 10),
                    Text(
                      'Cash Collected — Mark Delivered',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
        
            // Not yet button
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Not Yet',
                style: TextStyle(
                  color: theme.textTheme.bodyMedium?.color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// OTP Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _ParcelOtpSheet extends StatefulWidget {
  final ThemeData theme;
  final ScrollController scrollController;
  final TextEditingController otpController;
  final VoidCallback onSubmit;
  final VoidCallback onCancel;

  const _ParcelOtpSheet({
    required this.theme,
    required this.scrollController,
    required this.otpController,
    required this.onSubmit,
    required this.onCancel,
  });

  @override
  State<_ParcelOtpSheet> createState() => _ParcelOtpSheetState();
}

class _ParcelOtpSheetState extends State<_ParcelOtpSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _iconCtrl;
  late Animation<double> _iconBounce;

  @override
  void initState() {
    super.initState();
    _iconCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _iconBounce = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _iconCtrl, curve: Curves.elasticOut));
    _iconCtrl.forward();
  }

  @override
  void dispose() {
    _iconCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return Container(
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.28),
            blurRadius: 32,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SingleChildScrollView(
        controller: widget.scrollController,
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 4,
              width: 44,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            const SizedBox(height: 24),
            ScaleTransition(
              scale: _iconBounce,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.orange.shade600.withOpacity(0.2),
                      Colors.orange.shade400.withOpacity(0.08),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.lock_rounded,
                    size: 38, color: Colors.orange.shade600),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Parcel OTP',
              style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800, fontSize: 22),
            ),
            const SizedBox(height: 6),
            Text(
              'Ask sender for the OTP to collect the parcel',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: Colors.grey.shade500, height: 1.4),
            ),
            const SizedBox(height: 28),
            Container(
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: Colors.orange.shade600.withOpacity(0.4),
                    width: 1.5),
                boxShadow: [
                  BoxShadow(
                      color: Colors.orange.withOpacity(0.08),
                      blurRadius: 16),
                ],
              ),
              child: TextField(
                controller: widget.otpController,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 14,
                  color: theme.textTheme.titleLarge?.color,
                ),
                decoration: const InputDecoration(
                  hintText: '• • • •',
                  counterText: '',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 18),
                ),
                onSubmitted: (_) => widget.onSubmit(),
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: widget.onSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade600,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified_rounded, color: Colors.white, size: 20),
                    SizedBox(width: 10),
                    Text(
                      'Verify & Pick Up',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: widget.onCancel,
              child: Text(
                'Cancel',
                style: TextStyle(
                    color: theme.textTheme.bodyMedium?.color,
                    fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Status Pill
// ─────────────────────────────────────────────────────────────────────────────

class _ParcelStatusPill extends StatelessWidget {
  final DriverParcelStatus status;
  const _ParcelStatusPill({required this.status});

  String get _label {
    switch (status) {
      case DriverParcelStatus.confirmed:
        return 'EN ROUTE TO PICKUP';
      case DriverParcelStatus.arrived:
        return 'WAITING FOR OTP';
      case DriverParcelStatus.pickedUp:
        return 'PARCEL COLLECTED';
      case DriverParcelStatus.inTransit:
        return 'IN TRANSIT';
      case DriverParcelStatus.delivered:
        return 'DELIVERED ✓';
      default:
        return 'PARCEL DELIVERY';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.orange.shade600,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
                color: Colors.white, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Text(
              _label,
              key: ValueKey(_label),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Phase Banner
// ─────────────────────────────────────────────────────────────────────────────

class _ParcelPhaseBanner extends StatelessWidget {
  final DriverParcelStatus status;
  final ThemeData theme;
  const _ParcelPhaseBanner({required this.status, required this.theme});

  String get _title {
    switch (status) {
      case DriverParcelStatus.confirmed:
      case DriverParcelStatus.arrived:
        return 'Heading to Pickup';
      case DriverParcelStatus.pickedUp:
        return 'Parcel Collected';
      case DriverParcelStatus.inTransit:
        return 'Delivering Parcel';
      default:
        return 'Parcel Delivery';
    }
  }

  String get _subtitle {
    switch (status) {
      case DriverParcelStatus.confirmed:
        return 'Navigate to pickup location';
      case DriverParcelStatus.arrived:
        return 'Enter OTP to collect parcel';
      case DriverParcelStatus.pickedUp:
        return 'Head to delivery destination';
      case DriverParcelStatus.inTransit:
        return 'Deliver safely to recipient';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      transitionBuilder: (child, anim) => SlideTransition(
        position:
        Tween<Offset>(begin: const Offset(-0.3, 0), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
        child: FadeTransition(opacity: anim, child: child),
      ),
      child: Row(
        key: ValueKey(_title),
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.orange.shade600.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              status == DriverParcelStatus.confirmed ||
                  status == DriverParcelStatus.arrived
                  ? Icons.location_on_rounded
                  : Icons.inventory_2_rounded,
              color: Colors.orange.shade600,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _title,
                  style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800, fontSize: 18),
                ),
                Text(
                  _subtitle,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: Colors.grey.shade500),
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
// Destination Card
// ─────────────────────────────────────────────────────────────────────────────

class _ParcelDestinationCard extends StatelessWidget {
  final DriverParcelStatus status;
  final Map<String, dynamic> data;
  final ThemeData theme;
  const _ParcelDestinationCard(
      {required this.status, required this.data, required this.theme});

  @override
  Widget build(BuildContext context) {
    final isToPickup = status == DriverParcelStatus.confirmed ||
        status == DriverParcelStatus.arrived;
    final address = isToPickup
        ? (data['pickup']?['address'] ?? 'Pickup location')
        : (data['drop']?['address'] ??
        data['delivery']?['address'] ??
        'Delivery location');
    final dotColor = isToPickup ? Colors.green : Colors.orange.shade600;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(0.6)),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dotColor,
              boxShadow: [
                BoxShadow(color: dotColor.withOpacity(0.4), blurRadius: 8),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              address.toString(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w500, height: 1.4),
            ),
          ),
          const SizedBox(width: 8),
          Icon(Icons.chevron_right_rounded,
              color: Colors.grey.shade500, size: 20),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Parcel Info Panel
// ─────────────────────────────────────────────────────────────────────────────

class _ParcelInfoPanel extends StatelessWidget {
  final Map<String, dynamic> data;
  final ThemeData theme;
  const _ParcelInfoPanel({required this.data, required this.theme});

  @override
  Widget build(BuildContext context) {
    final senderName = data['senderName']?.toString();
    final receiverName = data['receiverName']?.toString();
    final description = data['description']?.toString();
    final weight = data['weight'];

    if (senderName == null &&
        receiverName == null &&
        description == null &&
        weight == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.info_outline_rounded,
                size: 13, color: Colors.grey.shade500),
            const SizedBox(width: 6),
            Text(
              'Parcel Details',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ]),
          const SizedBox(height: 10),
          if (description != null)
            _InfoRow(
                icon: Icons.description_outlined,
                label: 'Item',
                value: description,
                theme: theme),
          if (weight != null)
            _InfoRow(
                icon: Icons.scale_outlined,
                label: 'Weight',
                value: '$weight kg',
                theme: theme),
          if (senderName != null)
            _InfoRow(
                icon: Icons.person_outline_rounded,
                label: 'Sender',
                value: senderName,
                theme: theme),
          if (receiverName != null)
            _InfoRow(
                icon: Icons.person_pin_outlined,
                label: 'Receiver',
                value: receiverName,
                theme: theme),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final ThemeData theme;
  const _InfoRow(
      {required this.icon,
        required this.label,
        required this.value,
        required this.theme});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade500),
        const SizedBox(width: 8),
        Text('$label: ',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: Colors.grey.shade500)),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Action Button
// ─────────────────────────────────────────────────────────────────────────────

class _ParcelActionButton extends StatefulWidget {
  final DriverParcelStatus status;
  final dynamic fare;
  final bool isLoading;
  final bool isArriving;
  final Animation<double> pulseAnim;
  final VoidCallback onArrived;
  final VoidCallback onInTransit;
  final VoidCallback onDelivered;
  final VoidCallback onCancel;

  const _ParcelActionButton({
    required this.status,
    required this.fare,
    required this.isLoading,
    required this.isArriving,
    required this.pulseAnim,
    required this.onArrived,
    required this.onInTransit,
    required this.onDelivered,
    required this.onCancel,
  });

  @override
  State<_ParcelActionButton> createState() => _ParcelActionButtonState();
}

class _ParcelActionButtonState extends State<_ParcelActionButton>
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
    String label;
    IconData icon;
    Color btnColor;
    VoidCallback action;

    final bool buttonBusy = widget.isLoading || widget.isArriving;

    switch (widget.status) {
      case DriverParcelStatus.confirmed:
        label = widget.isArriving ? 'Confirming Arrival…' : 'Arrived at Pickup';
        icon = Icons.location_on_rounded;
        btnColor = Colors.orange.shade600;
        action = widget.onArrived;
        break;
      case DriverParcelStatus.arrived:
        label = widget.isArriving ? 'Confirming Arrival…' : 'Arrived at Pickup';
        icon = Icons.location_on_rounded;
        btnColor = Colors.orange.shade700;
        action = widget.onArrived;
        break;
      case DriverParcelStatus.pickedUp:
        label = 'Start Delivery';
        icon = Icons.local_shipping_rounded;
        btnColor = Colors.blue.shade600;
        action = widget.onInTransit;
        break;
      case DriverParcelStatus.inTransit:
        label = 'Mark as Delivered  •  ₹${widget.fare}';
        icon = Icons.check_circle_outline_rounded;
        btnColor = kPrimaryColor;
        action = widget.onDelivered;
        break;
      default:
        return const SizedBox.shrink();
    }

    return Column(
      children: [
        GestureDetector(
          onTapDown: buttonBusy ? null : (_) => _pressCtrl.reverse(),
          onTapUp: buttonBusy
              ? null
              : (_) {
            _pressCtrl.forward();
            action();
          },
          onTapCancel: () => _pressCtrl.forward(),
          child: ScaleTransition(
            scale: _pressCtrl,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 58,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [btnColor, btnColor.withOpacity(0.8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: btnColor.withOpacity(0.4),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: buttonBusy
                  ? const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.white),
                ),
              )
                  : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: widget.onCancel,
          child: Container(
            width: double.infinity,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.06),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.red.withOpacity(0.25)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.cancel_outlined, color: Colors.red.shade400, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Cancel Delivery',
                  style: TextStyle(
                    color: Colors.red.shade400,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ETA Capsule
// ─────────────────────────────────────────────────────────────────────────────

class _EtaCapsule extends StatelessWidget {
  final String eta, distance;
  const _EtaCapsule({required this.eta, required this.distance});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.black.withOpacity(0.65),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Colors.white12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.access_time_rounded,
            size: 14, color: Colors.white70),
        const SizedBox(width: 5),
        Text(eta,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold)),
        Container(
          height: 12,
          width: 1,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          color: Colors.white24,
        ),
        const Icon(Icons.straighten_rounded,
            size: 14, color: Colors.white70),
        const SizedBox(width: 5),
        Text(distance,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold)),
      ],
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Stat Tile
// ─────────────────────────────────────────────────────────────────────────────

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final Color color;
  final ThemeData theme;
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 6),
          Text(value,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800, color: color)),
          Text(label,
              style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 10, color: Colors.grey.shade500)),
        ],
      ),
    ),
  );
}