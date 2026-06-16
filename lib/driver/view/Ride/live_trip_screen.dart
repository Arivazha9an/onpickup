import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/controller/ride/call_controller.dart';
import 'package:onpick/driver/controller/ride/collect_cash_controller.dart';
import 'package:onpick/driver/view/Ride/TripCompletedScreen.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/services/chat/chat_fab.dart';
import 'package:onpick/services/chat/ride_chat.dart';
import 'package:onpick/services/map_marker.dart';
import 'package:onpick/shared/sockets/driver_sockets.dart';




// ── Navigation helpers ────────────────────────────────────────────────────────

enum _Maneuver {
  straight,
  slightLeft,
  slightRight,
  left,
  right,
  sharpLeft,
  sharpRight,
  uTurn,
  arrive,
}

class _NavStep {
  final LatLng point;
  final _Maneuver maneuver;
  final String instruction;
  final double distanceMeters;

  const _NavStep({
    required this.point,
    required this.maneuver,
    required this.instruction,
    required this.distanceMeters,
  });
}

_Maneuver _maneuverFromBearingChange(double delta) {
  // delta is -180..180, positive = right
  final abs = delta.abs();
  if (abs < 15) return _Maneuver.straight;
  if (abs < 35) return delta > 0 ? _Maneuver.slightRight : _Maneuver.slightLeft;
  if (abs < 100) return delta > 0 ? _Maneuver.right : _Maneuver.left;
  if (abs < 160) return delta > 0 ? _Maneuver.sharpRight : _Maneuver.sharpLeft;
  return _Maneuver.uTurn;
}

String _maneuverLabel(_Maneuver m) {
  switch (m) {
    case _Maneuver.straight:
      return "Continue straight";
    case _Maneuver.slightLeft:
      return "Keep left";
    case _Maneuver.slightRight:
      return "Keep right";
    case _Maneuver.left:
      return "Turn left";
    case _Maneuver.right:
      return "Turn right";
    case _Maneuver.sharpLeft:
      return "Sharp left";
    case _Maneuver.sharpRight:
      return "Sharp right";
    case _Maneuver.uTurn:
      return "Make a U-turn";
    case _Maneuver.arrive:
      return "You have arrived";
  }
}

IconData _maneuverIcon(_Maneuver m) {
  switch (m) {
    case _Maneuver.straight:
      return Icons.straight_rounded;
    case _Maneuver.slightLeft:
      return Icons.turn_slight_left_rounded;
    case _Maneuver.slightRight:
      return Icons.turn_slight_right_rounded;
    case _Maneuver.left:
      return Icons.turn_left_rounded;
    case _Maneuver.right:
      return Icons.turn_right_rounded;
    case _Maneuver.sharpLeft:
      return Icons.turn_sharp_left_rounded;
    case _Maneuver.sharpRight:
      return Icons.turn_sharp_right_rounded;
    case _Maneuver.uTurn:
      return Icons.u_turn_left_rounded;
    case _Maneuver.arrive:
      return Icons.flag_rounded;
  }
}

List<_NavStep> _buildNavSteps(List<LatLng> route) {
  final steps = <_NavStep>[];
  if (route.length < 3) return steps;

  // Sample every ~150 m along the route as a "decision point"
  double accumulated = 0;
  for (int i = 1; i < route.length - 1; i++) {
    final segDist = Geolocator.distanceBetween(
      route[i - 1].latitude,
      route[i - 1].longitude,
      route[i].latitude,
      route[i].longitude,
    );
    accumulated += segDist;

    if (accumulated < 150) continue;
    accumulated = 0;

    final bearingIn = Geolocator.bearingBetween(
      route[i - 1].latitude,
      route[i - 1].longitude,
      route[i].latitude,
      route[i].longitude,
    );
    final bearingOut = Geolocator.bearingBetween(
      route[i].latitude,
      route[i].longitude,
      route[i + 1].latitude,
      route[i + 1].longitude,
    );
    double delta = (bearingOut - bearingIn + 540) % 360 - 180;

    final maneuver = _maneuverFromBearingChange(delta);
    if (maneuver != _Maneuver.straight) {
      steps.add(
        _NavStep(
          point: route[i],
          maneuver: maneuver,
          instruction: _maneuverLabel(maneuver),
          distanceMeters: Geolocator.distanceBetween(
            route[i].latitude,
            route[i].longitude,
            route.last.latitude,
            route.last.longitude,
          ),
        ),
      );
    }
  }

  steps.add(
    _NavStep(
      point: route.last,
      maneuver: _Maneuver.arrive,
      instruction: _maneuverLabel(_Maneuver.arrive),
      distanceMeters: 0,
    ),
  );

  return steps;
}

// ── Main screen ───────────────────────────────────────────────────────────────

class LiveTripScreen extends StatefulWidget {
  final Map rideData;
  final String rideId;

  const LiveTripScreen({
    super.key,
    required this.rideData,
    required this.rideId,
  });

  @override
  State createState() => _LiveTripScreenState();
}

class _LiveTripScreenState extends State<LiveTripScreen>
    with TickerProviderStateMixin {
  GoogleMapController? mapController;
  final driverSocket = DriverSocketService();

  bool otpVerified = false;
  final TextEditingController otpController = TextEditingController();
  final collectCashController = Get.put(CollectCashController());

  String driverName = "";
  String? driverImageUrl;

  LatLng? driverLatLng;
  late LatLng pickupLatLng;
  late LatLng dropLatLng;
  StreamSubscription? positionStream;
  List<Polyline> polylines = [];
  bool reachedPickup = false;
  bool routeDrawn = false;
  Position? lastPosition;

  BitmapDescriptor? _driverIcon;
  BitmapDescriptor? _pickupIcon;
  BitmapDescriptor? _dropIcon;

  Set<Marker> markers = {};

  late final String _currentDriverId;
  String get _passengerName =>
      widget.rideData["rider"]?["name"] as String? ?? "Passenger";

  // ── Animation controllers ──────────────────────────────────────────────────
  late AnimationController _pulseController;
  late AnimationController _slideController;
  late AnimationController _statusChipController;
  late AnimationController _routeChangeController;

  late Animation<double> _pulseAnim;
  late Animation<Offset> _slideAnim;
  late Animation<double> _fadeAnim;
  late Animation<double> _routeChangeFade;

  bool _isEndingRide = false;
  String _etaText = "--";
  String _distanceText = "--";

  double _driverHeading = 0;
  double _targetHeading = 0;
  List<LatLng> _routePoints = [];

  // ── Navigation-mode state ──────────────────────────────────────────────────
  /// True once OTP verified — switches to tilted follow-me navigation camera.
  bool _navigationMode = false;

  List<_NavStep> _navSteps = [];
  _NavStep? _currentStep;
  String _nextTurnDistance = "--";
  double _speedKmh = 0;

  // How far ahead (meters) to look for the next maneuver
  static const double _turnLookaheadMeters = 300;

  @override
  void initState() {
    super.initState();
    _currentDriverId = AppConfig.pref.getString('user_id') ?? '';

    final pickup = widget.rideData["pickup"]["location"]["coordinates"];
    final drop = widget.rideData["drop"]["location"]["coordinates"];
    pickupLatLng = LatLng(pickup[1], pickup[0]);
    dropLatLng = LatLng(drop[1], drop[0]);

    _initAnimations();
    _loadMarkerIcons();
    _initLocation();
    _registerRideListeners();
  }

  // ── Animation setup ────────────────────────────────────────────────────────
  void _initAnimations() {
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _slideAnim = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
        );
    _fadeAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeIn));

    _statusChipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _routeChangeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _routeChangeFade = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: _routeChangeController, curve: Curves.easeOut),
    );
  }

  // ── Marker icons ───────────────────────────────────────────────────────────
  Future<void> _loadMarkerIcons() async {
    _driverIcon = await MapMarkers.driver();
    _pickupIcon = await MapMarkers.pickup();
    _dropIcon = await MapMarkers.drop();
    _updateMarkers();
    if (mounted) setState(() {});
  }

  // ── Location bootstrap ─────────────────────────────────────────────────────
  Future<void> _initLocation() async {
    LocationPermission permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever)
      return;

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    driverLatLng = LatLng(position.latitude, position.longitude);
    lastPosition = position;
    drawDynamicRoute();
    startLiveLocation();
    setState(() {});

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _slideController.forward();
    });
  }

  // ── Live location stream ───────────────────────────────────────────────────
  void startLiveLocation() {
    positionStream =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.bestForNavigation,
            distanceFilter: 5, // tighter filter for smooth navigation
          ),
        ).listen((position) {
          driverLatLng = LatLng(position.latitude, position.longitude);
          _speedKmh = position.speed * 3.6; // m/s → km/h

          // ── Heading ──────────────────────────────────────────────────────────
          if (_routePoints.length >= 2) {
            _targetHeading = _headingOnPolyline(driverLatLng!, _routePoints);
          } else if (lastPosition != null) {
            _targetHeading = Geolocator.bearingBetween(
              lastPosition!.latitude,
              lastPosition!.longitude,
              position.latitude,
              position.longitude,
            );
          }
          _driverHeading = _lerpAngle(_driverHeading, _targetHeading, 0.3);

          _updateDriverMarker();

          // ── Socket emit ───────────────────────────────────────────────────────
          driverSocket.socket?.emit("location:update", {
            "latitude": position.latitude,
            "longitude": position.longitude,
            "requestId": widget.rideData["requestId"],
          });

          // ── Reroute if drifted ────────────────────────────────────────────────
          if (lastPosition != null) {
            double distance = Geolocator.distanceBetween(
              lastPosition!.latitude,
              lastPosition!.longitude,
              position.latitude,
              position.longitude,
            );
            if (distance > 25) {
              drawDynamicRoute();
              lastPosition = position;
            }
          }

          // ── Turn-by-turn update ───────────────────────────────────────────────
          _updateNextTurn();

          // ── Camera ────────────────────────────────────────────────────────────
          if (_navigationMode) {
            _animateNavigationCamera();
          } else {
            _animateCameraToDriver();
          }

          setState(() {});
        });
  }

  // ── Navigation camera (tilted + bearing-locked) ────────────────────────────
  void _animateNavigationCamera() {
    if (mapController == null || driverLatLng == null) return;
    mapController!.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: driverLatLng!,
          zoom: 18.5,
          tilt: 60.0, // Uber-style tilt
          bearing: _driverHeading, // map rotates with driver
        ),
      ),
    );
  }

  // ── Turn-by-turn logic ────────────────────────────────────────────────────
  void _updateNextTurn() {
    if (_navSteps.isEmpty || driverLatLng == null) return;

    // Find the closest upcoming step
    _NavStep? best;
    double bestDist = double.infinity;

    for (final step in _navSteps) {
      final d = Geolocator.distanceBetween(
        driverLatLng!.latitude,
        driverLatLng!.longitude,
        step.point.latitude,
        step.point.longitude,
      );
      if (d < bestDist) {
        bestDist = d;
        best = step;
      }
    }

    if (best != null) {
      _currentStep = best;
      if (bestDist < 20 && best.maneuver != _Maneuver.arrive) {
        // Passed this step — remove it
        _navSteps.remove(best);
      }
      _nextTurnDistance = bestDist < 1000
          ? "${bestDist.round()} m"
          : "${(bestDist / 1000).toStringAsFixed(1)} km";
    }
  }

  // ── Route drawing ──────────────────────────────────────────────────────────
  Future<void> drawDynamicRoute() async {
    if (driverLatLng == null) return;

    final origin = !reachedPickup ? driverLatLng! : pickupLatLng;
    final destination = !reachedPickup ? pickupLatLng : dropLatLng;

    final polylinePoints = PolylinePoints(
      apiKey: "AIzaSyAn0GbfMmMXqXPPFIg97qdmBzgAvjB1vGo",
    );

    final result = await polylinePoints.getRouteBetweenCoordinates(
      request: PolylineRequest(
        origin: PointLatLng(origin.latitude, origin.longitude),
        destination: PointLatLng(destination.latitude, destination.longitude),
        mode: TravelMode.driving,
      ),
    );

    if (result.points.isNotEmpty) {
      final route = result.points
          .map((p) => LatLng(p.latitude, p.longitude))
          .toList();

      double totalMeters = 0;
      for (int i = 0; i < route.length - 1; i++) {
        totalMeters += Geolocator.distanceBetween(
          route[i].latitude,
          route[i].longitude,
          route[i + 1].latitude,
          route[i + 1].longitude,
        );
      }
      final km = totalMeters / 1000;
      final mins = (km / 0.4).round();
      _distanceText = km < 1
          ? "${totalMeters.round()} m"
          : "${km.toStringAsFixed(1)} km";
      _etaText = mins < 1 ? "< 1 min" : "$mins min";

      polylines = [
        Polyline(
          polylineId: const PolylineId("liveRoute"),
          points: route,
          width: _navigationMode ? 10 : 6, // thicker in nav mode
          color: _navigationMode ? Colors.blue.shade400 : kPrimaryColor,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          jointType: JointType.round,
        ),
      ];
      _routePoints = route;

      // Build turn-by-turn steps from route geometry
      _navSteps = _buildNavSteps(route);
      _updateNextTurn();

      if (!_navigationMode) _fitCamera(route);
      routeDrawn = true;
      if (mounted) setState(() {});
    }
  }

  void _fitCamera(List<LatLng> route) {
    if (mapController == null || route.isEmpty) return;
    double minLat = route.first.latitude, maxLat = route.first.latitude;
    double minLng = route.first.longitude, maxLng = route.first.longitude;
    for (var p in route) {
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

  void _animateCameraToDriver() {
    if (mapController != null && driverLatLng != null && !routeDrawn) {
      mapController!.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(target: driverLatLng!, zoom: 16),
        ),
      );
    }
  }

  // ── Socket listeners ───────────────────────────────────────────────────────
  void _registerRideListeners() {
    driverSocket.socket?.off("ride:started");
    driverSocket.socket?.on("ride:started", (data) {
      if (data == null) return;
      otpVerified = true;
      reachedPickup = true;
      routeDrawn = false;
      polylines.clear();

      // ── Activate navigation mode ─────────────────────────────────────────
      _navigationMode = true;

      drawDynamicRoute();
      _updateMarkers();
      _statusChipController.forward(from: 0);
      _routeChangeController
          .forward(from: 0)
          .then((_) => _routeChangeController.reverse());
      setState(() {});
    });

    driverSocket.socket?.off("ride:completed");
    driverSocket.socket?.off("ride:completed");
    driverSocket.socket?.on("ride:completed", (data) {
      if (data == null) return;
      final eventRideId = data["rideId"]?.toString();
      if (eventRideId != widget.rideId.toString()) return;
      positionStream?.cancel();
      driverSocket.socket?.off("ride:started");
      driverSocket.socket?.off("ride:completed");
      if (mounted) {
        // ✅ Prefer API value stored by endRide(), fallback to socket payload
        final earning = data["driverEarning"];
        final double socketEarning = earning is double
            ? earning
            : earning is int
            ? earning.toDouble()
            : double.tryParse(earning?.toString() ?? "") ?? 0.0;

        final double finalEarning = _pendingDriverEarning ?? socketEarning;
        debugPrint("✅ Navigating to TripCompletedScreen with: $finalEarning");

        Get.offAll(
              () => TripCompletedScreen(
            rideId: widget.rideId,
            rideData: widget.rideData,
            driverEarning: finalEarning,
          ),
        );
      }
    });
  }

  double? _pendingDriverEarning;
  void onArrivedPickup() {
    _showOtpBottomSheet();
    driverSocket.socket?.emit("ride:arrived:pickup", {
      "requestId": widget.rideData["requestId"],
    });
  }

  // Future<void> endRide() async {
  //   final rideId = widget.rideId.toString();
  //   if (rideId.isEmpty || _isEndingRide) return;
  //   setState(() => _isEndingRide = true);
  //
  //   try {
  //     debugPrint(
  //       "values passed are rideid = $rideId , customerId = ${widget.rideData["customerId"]?.toString() ?? ''} , amount = ${widget.rideData["fare"]} , currency = JMD",
  //     );
  //     final customerId = widget.rideData["customerId"]?.toString() ?? '';
  //     final fareRaw = widget.rideData["fare"];
  //     final double amount = fareRaw is num
  //         ? fareRaw.toDouble()
  //         : double.tryParse(fareRaw.toString()) ?? 0.0;
  //     const String currency = "JMD";
  //
  //     final cashSuccess = await collectCashController.collectCash(
  //       rideId,
  //
  //       customerId,
  //       amount,
  //       currency,
  //     );
  //
  //     // if (!cashSuccess && mounted) {
  //     //   ScaffoldMessenger.of(context).showSnackBar(
  //     //     SnackBar(
  //     //       content: const Row(
  //     //         children: [
  //     //           Icon(
  //     //             Icons.warning_amber_rounded,
  //     //             color: Colors.white,
  //     //             size: 18,
  //     //           ),
  //     //           SizedBox(width: 8),
  //     //           //   Text("Cash collection failed — ride will still end"),
  //     //         ],
  //     //       ),
  //     //       backgroundColor: Colors.orange.shade700,
  //     //       behavior: SnackBarBehavior.floating,
  //     //       shape: RoundedRectangleBorder(
  //     //         borderRadius: BorderRadius.circular(12),
  //     //       ),
  //     //       margin: const EdgeInsets.all(16),
  //     //     ),
  //     //   );
  //     // }
  //
  //     driverSocket.socket?.emit("ride:complete", {
  //       "rideId": rideId,
  //       "driverId": _currentDriverId,
  //     });
  //
  //     await Future.delayed(const Duration(seconds: 5));
  //     if (mounted && _isEndingRide) {
  //       Get.offAll(
  //         () => TripCompletedScreen(
  //           rideId: widget.rideId,
  //           rideData: widget.rideData,
  //         ),
  //       );
  //     }
  //   } catch (e) {
  //     debugPrint("endRide error: $e");
  //     if (mounted) setState(() => _isEndingRide = false);
  //   }
  // }

  // ── Marker helpers ─────────────────────────────────────────────────────────

  Future<void> endRide() async {
    final rideId = widget.rideId.toString();
    if (rideId.isEmpty || _isEndingRide) return;
    setState(() => _isEndingRide = true);

    try {
      debugPrint(
        "values passed are rideid = $rideId , customerId = ${widget.rideData["customerId"]?.toString() ?? ''} , amount = ${widget.rideData["fare"]} , currency = JMD",
      );
      final customerId = widget.rideData["customerId"]?.toString() ?? '';
      final fareRaw = widget.rideData["fare"];
      final double amount = fareRaw is num
          ? fareRaw.toDouble()
          : double.tryParse(fareRaw.toString()) ?? 0.0;
      const String currency = "JMD";

      final double? driverEarning = await collectCashController.collectCash(
        rideId,
        customerId,
        amount,
        currency,
      );

      // ✅ Store it — socket handler will pick this up when ride:completed fires
      _pendingDriverEarning = driverEarning ?? amount;
      debugPrint("✅ _pendingDriverEarning set: $_pendingDriverEarning");

      driverSocket.socket?.emit("ride:complete", {
        "rideId": rideId,
        "driverId": _currentDriverId,
      });

      // ✅ NO delayed navigation here — socket handler navigates
    } catch (e) {
      debugPrint("endRide error: $e");
      if (mounted) setState(() => _isEndingRide = false);
    }
  }
  void _updateDriverMarker() {
    markers.removeWhere((m) => m.markerId.value == 'driver');
    if (driverLatLng == null) return;
    markers.add(
      Marker(
        markerId: const MarkerId('driver'),
        position: driverLatLng!,
        icon:
            _driverIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        // In navigation mode the map itself rotates, so we keep the marker
        // pointing "up" (no extra rotation needed).
        rotation: _navigationMode ? 0 : _driverHeading,
        flat: true,
        anchor: const Offset(0.5, 0.5),
        zIndex: 3,
      ),
    );
  }

  void _updateMarkers() {
    final updated = <Marker>{};

    if (driverLatLng != null) {
      updated.add(
        Marker(
          markerId: const MarkerId('driver'),
          position: driverLatLng!,
          icon:
              _driverIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          rotation: _navigationMode ? 0 : _driverHeading,
          flat: true,
          anchor: const Offset(0.5, 0.5),
          zIndex: 3,
        ),
      );
    }

    updated.add(
      Marker(
        markerId: const MarkerId('pickup'),
        position: pickupLatLng,
        icon:
            _pickupIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        anchor: const Offset(0.5, 1.0),
        infoWindow: const InfoWindow(title: 'Pickup'),
        zIndex: 2,
      ),
    );

    if (reachedPickup) {
      updated.add(
        Marker(
          markerId: const MarkerId('drop'),
          position: dropLatLng,
          icon:
              _dropIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          anchor: const Offset(0.5, 1.0),
          infoWindow: const InfoWindow(title: 'Drop'),
          zIndex: 2,
        ),
      );
    }

    markers = updated;
  }

  // ── OTP sheet ──────────────────────────────────────────────────────────────
  void _showOtpBottomSheet() {
    otpController.clear();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
      builder: (context) {
        final theme = Theme.of(context);
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: DraggableScrollableSheet(
            initialChildSize: 0.48,
            minChildSize: 0.38,
            maxChildSize: 0.60,
            expand: false,
            builder: (context, scrollController) => _OtpSheetContent(
              theme: theme,
              scrollController: scrollController,
              otpController: otpController,
              onSubmit: _handleOtpSubmit,
            ),
          ),
        );
      },
    );
  }

  void _handleOtpSubmit() {
    final otp = otpController.text.trim();
    if (otp.length != 4) {
      _showError("Enter valid 4 digit OTP");
      return;
    }
    driverSocket.startRide(
      widget.rideId,
      otp,
      _currentDriverId,
      onSuccess: () => Navigator.pop(context),
      onError: (msg) => _showError(msg),
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(msg),
          ],
        ),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ── Geometry helpers ───────────────────────────────────────────────────────
  double _headingOnPolyline(LatLng pos, List<LatLng> points) {
    if (points.length < 2) return _driverHeading;
    double minDist = double.infinity;
    int nearestIdx = 0;
    for (int i = 0; i < points.length - 1; i++) {
      final d = _distToSegment(pos, points[i], points[i + 1]);
      if (d < minDist) {
        minDist = d;
        nearestIdx = i;
      }
    }
    return Geolocator.bearingBetween(
      points[nearestIdx].latitude,
      points[nearestIdx].longitude,
      points[nearestIdx + 1].latitude,
      points[nearestIdx + 1].longitude,
    );
  }

  double _distToSegment(LatLng p, LatLng a, LatLng b) {
    final dx = b.longitude - a.longitude;
    final dy = b.latitude - a.latitude;
    if (dx == 0 && dy == 0) {
      return Geolocator.distanceBetween(
        p.latitude,
        p.longitude,
        a.latitude,
        a.longitude,
      );
    }
    final t =
        ((p.longitude - a.longitude) * dx + (p.latitude - a.latitude) * dy) /
        (dx * dx + dy * dy);
    final clampT = t.clamp(0.0, 1.0);
    final closestLat = a.latitude + clampT * dy;
    final closestLng = a.longitude + clampT * dx;
    return Geolocator.distanceBetween(
      p.latitude,
      p.longitude,
      closestLat,
      closestLng,
    );
  }

  double _lerpAngle(double current, double target, double t) {
    double diff = (target - current + 540) % 360 - 180;
    return current + diff * t;
  }

  // ── Dispose ────────────────────────────────────────────────────────────────
  @override
  void dispose() {
    positionStream?.cancel();
    driverSocket.socket?.off("ride:started");
    driverSocket.socket?.off("ride:completed");
    otpController.dispose();
    _pulseController.dispose();
    _slideController.dispose();
    _statusChipController.dispose();
    _routeChangeController.dispose();
    super.dispose();
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (driverLatLng == null) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Center(child: _LoadingState()),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // ── Google Map ─────────────────────────────────────────────────────
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: driverLatLng!,
              zoom: 15,
              tilt: _navigationMode ? 60 : 0,
              bearing: _navigationMode ? _driverHeading : 0,
            ),
            myLocationEnabled: false,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: !_navigationMode, // hide in nav mode
            markers: Set<Marker>.of(markers),
            polylines: Set.from(polylines),
            onMapCreated: (controller) {
              mapController = controller;
              _updateMarkers();
              setState(() {});
            },
          ),

          // ── Route-change flash overlay ─────────────────────────────────────
          AnimatedBuilder(
            animation: _routeChangeFade,
            builder: (_, __) => _routeChangeFade.value < 1
                ? Positioned.fill(
                    child: IgnorePointer(
                      child: Container(
                        color: kPrimaryColor.withOpacity(
                          0.18 * (1 - _routeChangeFade.value),
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // ── TOP: Navigation HUD or status pill ────────────────────────────
          if (_navigationMode)
            _NavigationHud(
              step: _currentStep,
              turnDist: _nextTurnDistance,
              eta: _etaText,
              distance: _distanceText,
              speedKmh: _speedKmh,
            )
          else
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    AnimatedBuilder(
                      animation: _statusChipController,
                      builder: (_, __) => _TopStatusPill(
                        isLive: reachedPickup,
                        animValue: _statusChipController.value,
                      ),
                    ),
                    const Spacer(),
                    _EtaCapsule(eta: _etaText, distance: _distanceText),
                  ],
                ),
              ),
            ),

          // ── Re-center button (navigation mode) ────────────────────────────
          if (_navigationMode)
            Positioned(
              bottom: 310,
              right: 16,
              child: _RecenterButton(onTap: _animateNavigationCamera),
            ),

          // ── Chat FAB ───────────────────────────────────────────────────────
          Positioned(
            bottom: _navigationMode ? 230 : 300,
            right: 16,
            child: ChatFab(
              rideId: widget.rideId,
              myId: _currentDriverId,
              myRole: 'driver',
              otherName: _passengerName,
              otherAvatarUrl: null,
            ),
          ),

          // ── Bottom panel ───────────────────────────────────────────────────
          SlideTransition(
            position: _slideAnim,
            child: FadeTransition(
              opacity: _fadeAnim,
              child: DraggableScrollableSheet(
                initialChildSize: _navigationMode ? 0.22 : 0.33,
                minChildSize: _navigationMode ? 0.14 : 0.22,
                maxChildSize: _navigationMode ? 0.50 : 0.60,
                snap: true,
                snapSizes: _navigationMode
                    ? const [0.14, 0.22, 0.50]
                    : const [0.22, 0.33, 0.60],
                builder: (context, scrollController) =>
                    _buildBottomPanel(theme, scrollController),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel(ThemeData theme, ScrollController scrollController) {
    final isLive = reachedPickup;
    final fare = widget.rideData["fare"];
    final otp = widget.rideData["otp"];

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
            _PhaseBanner(isLive: isLive, theme: theme),
            const SizedBox(height: 14),
            _DestinationCard(
              isLive: isLive,
              rideData: widget.rideData,
              theme: theme,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _StatTile(
                  icon: Icons.currency_rupee_rounded,
                  value: "\$$fare",
                  label: "Fare",
                  color: kPrimaryColor,
                  theme: theme,
                ),
                const SizedBox(width: 10),
                _StatTile(
                  icon: Icons.timer_outlined,
                  value: _etaText,
                  label: "ETA",
                  color: Colors.orange,
                  theme: theme,
                ),
                const SizedBox(width: 10),
                _StatTile(
                  icon: Icons.route_rounded,
                  value: _distanceText,
                  label: "Distance",
                  color: Colors.blue,
                  theme: theme,
                ),
              ],
            ),
            const SizedBox(height: 14),
            _RiderCard(
              rideData: widget.rideData,
              theme: theme,
              rideId: widget.rideId,
              onChatTap: () => RideChatScreen.show(
                context,
                rideId: widget.rideId,
                myId: _currentDriverId,
                myRole: 'driver',
                otherName: _passengerName,
                otherAvatarUrl: null,
              ),
            ),
            const SizedBox(height: 20),
            _PrimaryActionButton(
              isLive: isLive,
              fare: fare,
              isLoading: _isEndingRide,
              onPressed: !reachedPickup ? onArrivedPickup : endRide,
              pulseController: _pulseController,
            ),
            if (!isLive) ...[
              const SizedBox(height: 10),
              _SafetyNote(theme: theme),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Navigation HUD ────────────────────────────────────────────────────────────

class _NavigationHud extends StatelessWidget {
  final _NavStep? step;
  final String turnDist;
  final String eta;
  final String distance;
  final double speedKmh;

  const _NavigationHud({
    required this.step,
    required this.turnDist,
    required this.eta,
    required this.distance,
    required this.speedKmh,
  });

  @override
  Widget build(BuildContext context) {
    final maneuver = step?.maneuver ?? _Maneuver.straight;
    final label = step?.instruction ?? "Follow the route";

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Turn card ──────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: Container(
                key: ValueKey(label),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.blue.shade700,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _maneuverIcon(maneuver),
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "In $turnDist",
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    // ETA badge
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          eta,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          distance,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Speed badge ────────────────────────────────────────────────────
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 16, top: 8),
              child: _SpeedBadge(speedKmh: speedKmh),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeedBadge extends StatelessWidget {
  final double speedKmh;
  const _SpeedBadge({required this.speedKmh});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.black.withOpacity(0.72),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white12),
    ),
    child: Column(
      children: [
        Text(
          speedKmh.toStringAsFixed(0),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const Text(
          "km/h",
          style: TextStyle(color: Colors.white54, fontSize: 10),
        ),
      ],
    ),
  );
}

class _RecenterButton extends StatelessWidget {
  final VoidCallback onTap;
  const _RecenterButton({required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: const Icon(Icons.navigation_rounded, color: Colors.blue, size: 24),
    ),
  );
}

// ─── Sub-widgets (unchanged from original) ────────────────────────────────────

class _LoadingState extends StatefulWidget {
  @override
  State<_LoadingState> createState() => _LoadingStateState();
}

class _LoadingStateState extends State<_LoadingState>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      RotationTransition(
        turns: _ctrl,
        child: Icon(Icons.explore_rounded, size: 52, color: kPrimaryColor),
      ),
      const SizedBox(height: 18),
      Text(
        "Getting your location…",
        style: TextStyle(
          color: Colors.grey.shade500,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
    ],
  );
}

class _TopStatusPill extends StatelessWidget {
  final bool isLive;
  final double animValue;
  const _TopStatusPill({required this.isLive, required this.animValue});
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 400),
    curve: Curves.easeInOut,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: BoxDecoration(
      color: isLive ? kPrimaryColor : Colors.grey.shade800,
      borderRadius: BorderRadius.circular(30),
      boxShadow: [
        BoxShadow(
          color: (isLive ? kPrimaryColor : Colors.grey).withOpacity(0.4),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PulsingDot(active: isLive),
        const SizedBox(width: 7),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, anim) => SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.5),
              end: Offset.zero,
            ).animate(anim),
            child: FadeTransition(opacity: anim, child: child),
          ),
          child: Text(
            isLive ? "TRIP IN PROGRESS" : "EN ROUTE TO PICKUP",
            key: ValueKey(isLive),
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

class _PulsingDot extends StatefulWidget {
  final bool active;
  const _PulsingDot({required this.active});
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.5, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _anim,
    child: Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: widget.active ? Colors.greenAccent : Colors.white54,
        shape: BoxShape.circle,
      ),
    ),
  );
}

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
        const Icon(Icons.access_time_rounded, size: 14, color: Colors.white70),
        const SizedBox(width: 5),
        Text(
          eta,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
        Container(
          height: 12,
          width: 1,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          color: Colors.white24,
        ),
        const Icon(Icons.straighten_rounded, size: 14, color: Colors.white70),
        const SizedBox(width: 5),
        Text(
          distance,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}

class _PhaseBanner extends StatelessWidget {
  final bool isLive;
  final ThemeData theme;
  const _PhaseBanner({required this.isLive, required this.theme});
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 500),
    transitionBuilder: (child, anim) => SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(-0.3, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
      child: FadeTransition(opacity: anim, child: child),
    ),
    child: Row(
      key: ValueKey(isLive),
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: kPrimaryColor.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            isLive ? Icons.flag_rounded : Icons.location_on_rounded,
            color: kPrimaryColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isLive ? "Heading to Drop" : "Heading to Pickup",
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              Text(
                isLive ? "Deliver passenger safely" : "Pick up your passenger",
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _DestinationCard extends StatelessWidget {
  final bool isLive;
  final Map rideData;
  final ThemeData theme;
  const _DestinationCard({
    required this.isLive,
    required this.rideData,
    required this.theme,
  });
  @override
  Widget build(BuildContext context) {
    final address = isLive
        ? rideData["drop"]["address"]
        : rideData["pickup"]["address"];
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
              color: isLive ? Colors.red : Colors.green,
              boxShadow: [
                BoxShadow(
                  color: (isLive ? Colors.red : Colors.green).withOpacity(0.4),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              address ?? "—",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right_rounded,
            color: Colors.grey.shade500,
            size: 20,
          ),
        ],
      ),
    );
  }
}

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
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    ),
  );
}

class _RiderCard extends StatelessWidget {
  final Map rideData;
  final ThemeData theme;
  final VoidCallback onChatTap;
  final String rideId;
  const _RiderCard({
    required this.rideData,
    required this.theme,
    required this.onChatTap,
    required this.rideId,
  });
  @override
  Widget build(BuildContext context) {
    final CallController callController = Get.put(CallController());
    final name = rideData["rider"]?["name"] ?? "Customer";
    final initials = name.isNotEmpty ? name[0].toUpperCase() : "?";
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor.withOpacity(0.6)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [kPrimaryColor.withOpacity(0.8), kPrimaryColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 13,
                      color: Colors.amber,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      "Passenger",
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _ActionIconBtn(
            icon: Icons.call_rounded,
            color: kPrimaryColor,
            onTap: () => callController.initiateCall(rideId),
          ),
          const SizedBox(width: 8),
          _ActionIconBtn(
            icon: Icons.chat_bubble_outline_rounded,
            color: Colors.blue,
            onTap: onChatTap,
          ),
        ],
      ),
    );
  }
}

class _ActionIconBtn extends StatefulWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActionIconBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });
  @override
  State<_ActionIconBtn> createState() => _ActionIconBtnState();
}

class _ActionIconBtnState extends State<_ActionIconBtn>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.88,
      upperBound: 1.0,
    )..value = 1.0;
    _scale = _ctrl;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => _ctrl.reverse(),
    onTapUp: (_) {
      _ctrl.forward();
      widget.onTap();
    },
    onTapCancel: () => _ctrl.forward(),
    child: ScaleTransition(
      scale: _scale,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: widget.color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: widget.color.withOpacity(0.25)),
        ),
        child: Icon(widget.icon, color: widget.color, size: 20),
      ),
    ),
  );
}

class _PrimaryActionButton extends StatefulWidget {
  final bool isLive;
  final dynamic fare;
  final bool isLoading;
  final VoidCallback onPressed;
  final AnimationController pulseController;
  const _PrimaryActionButton({
    required this.isLive,
    required this.fare,
    required this.isLoading,
    required this.onPressed,
    required this.pulseController,
  });
  @override
  State<_PrimaryActionButton> createState() => _PrimaryActionButtonState();
}

class _PrimaryActionButtonState extends State<_PrimaryActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressCtrl;
  late Animation<double> _pressScale;
  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.96,
      upperBound: 1.0,
    )..value = 1.0;
    _pressScale = _pressCtrl;
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = !widget.isLive
        ? "Arrived at Pickup"
        : "End Ride  •  Collect \$${widget.fare}";
    final leadIcon = !widget.isLive
        ? Icons.location_on_rounded
        : Icons.check_circle_outline_rounded;
    return GestureDetector(
      onTapDown: widget.isLoading ? null : (_) => _pressCtrl.reverse(),
      onTapUp: widget.isLoading
          ? null
          : (_) {
              _pressCtrl.forward();
              widget.onPressed();
            },
      onTapCancel: () => _pressCtrl.forward(),
      child: ScaleTransition(
        scale: _pressScale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          height: 58,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.isLive
                  ? [Colors.green.shade500, Colors.green.shade700]
                  : [kPrimaryColor, kPrimaryColor.withOpacity(0.75)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: (widget.isLive ? Colors.green : kPrimaryColor)
                    .withOpacity(0.4),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: widget.isLoading
              ? const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(leadIcon, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      label,
                      style: const TextStyle(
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

class _SafetyNote extends StatelessWidget {
  final ThemeData theme;
  const _SafetyNote({required this.theme});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(Icons.shield_outlined, size: 13, color: Colors.grey.shade500),
      const SizedBox(width: 5),
      Text(
        "Drive safely. Follow traffic rules.",
        style: theme.textTheme.bodySmall?.copyWith(
          color: Colors.grey.shade500,
          fontSize: 11,
        ),
      ),
    ],
  );
}

class _OtpSheetContent extends StatefulWidget {
  final ThemeData theme;
  final ScrollController scrollController;
  final TextEditingController otpController;
  final VoidCallback onSubmit;
  const _OtpSheetContent({
    required this.theme,
    required this.scrollController,
    required this.otpController,
    required this.onSubmit,
  });
  @override
  State<_OtpSheetContent> createState() => _OtpSheetContentState();
}

class _OtpSheetContentState extends State<_OtpSheetContent>
    with SingleTickerProviderStateMixin {
  late AnimationController _iconCtrl;
  late Animation<double> _iconBounce;
  @override
  void initState() {
    super.initState();
    _iconCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _iconBounce = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _iconCtrl, curve: Curves.elasticOut));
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
                      kPrimaryColor.withOpacity(0.2),
                      kPrimaryColor.withOpacity(0.08),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.lock_rounded, size: 38, color: kPrimaryColor),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              "Enter Ride OTP",
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Ask passenger for the 4-digit OTP to start the trip",
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade500,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 28),
            Container(
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: kPrimaryColor.withOpacity(0.4),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: kPrimaryColor.withOpacity(0.08),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: TextField(
                controller: widget.otpController,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 18,
                  color: theme.textTheme.titleLarge?.color,
                ),
                decoration: const InputDecoration(
                  hintText: "• • • •",
                  counterText: "",
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 18),
                ),
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: widget.onSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified_rounded, color: Colors.white, size: 20),
                    SizedBox(width: 10),
                    Text(
                      "Verify & Start Trip",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.4,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                "Cancel",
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
