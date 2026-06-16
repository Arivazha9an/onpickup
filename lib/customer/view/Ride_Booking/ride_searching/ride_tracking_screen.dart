// ════════════════════════════════════════════════════════════════════════════
// ride_tracking_screen.dart  — NO CHANGES NEEDED
// The screen already reads driverName and avatarUrl from widget params.
// The fix is in user_socket_service.dart (_buildRecoveryPayload now includes
// "driverName" and "driverImg") and in main.dart where onRecoveryNavigate
// maps the payload to RideTrackingScreen params.
//
// Update your main.dart onRecoveryNavigate like this:
//
//   socketService.onRecoveryNavigate = (data) {
//     Timer.periodic(const Duration(milliseconds: 100), (timer) {
//       if (Get.context == null) return;
//       timer.cancel();
//       Get.to(() => RideTrackingScreen(
//         rideId:               data["rideId"],
//         driverId:             data["driverId"],
//         driverName:           data["driverName"] ?? "Driver",   // 🔥 from profile API
//         avatarUrl:            data["driverImg"]?.isNotEmpty == true
//                                   ? data["driverImg"]
//                                   : null,                        // 🔥 from profile API
//         pickupLatLng:         LatLng(data["pickupLat"], data["pickupLng"]),
//         destinationLatLng:    LatLng(data["destLat"],   data["destLng"]),
//         pickupAddress:        data["pickupAddress"],
//         destinationAddress:   data["destAddress"],
//         offeredFare:          data["offeredFare"],
//         otp:                  data["otp"] ?? "",
//         initialRideStatus:    data["initialRideStatus"],
//       ));
//     });
//   };
// ════════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:onpick/customer/view/Ride_Booking/ride_searching/arrived_banner.dart';
import 'package:onpick/customer/view/Ride_Booking/ride_searching/driver_card.dart';
import 'package:onpick/customer/view/Ride_Booking/ride_searching/map_fab.dart';
import 'package:onpick/customer/view/Ride_Booking/ride_searching/rating_screen.dart';
import 'package:onpick/customer/view/Ride_Booking/ride_searching/rdie_complete.dart';
import 'package:onpick/customer/view/Ride_Booking/ride_searching/status_chip.dart';
import 'package:onpick/customer/view/homescreen.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/services/chat/chat_fab.dart';
import 'package:onpick/services/map_marker.dart';
import 'package:onpick/shared/sockets/user_sockets.dart';

import '../../../../network/api_services.dart';



const String _googleApiKey = ApiServices.googleMapsApiKey;

const kBg = Color(0xFF0D0D0D);
const kSurface = Color(0xFF161616);
const kSurface2 = Color(0xFF1E1E1E);
const kSurface3 = Color(0xFF252525);
const kBorder = Color(0x12FFFFFF);
const kBorderLt = Color(0x1FFFFFFF);
const kText = Color(0xFFF5F5F5);
const kText2 = Color(0xFF9E9E9E);
const kText3 = Color(0xFF616161);
const kGreen = Color(0xFF00C853);
const kGreenGlow = Color(0x3300C853);
const kRed = Color(0xFFFF3B30);
const kAmber = Color(0xFFFFB300);
const kBlue = Color(0xFF2979FF);

const _kDarkMapStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#0d0d0d"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#3a3a3a"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#0d0d0d"}]},
  {"elementType":"labels.icon","stylers":[{"visibility":"off"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#1c1c1c"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#141414"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#242424"}]},
  {"featureType":"road.arterial","elementType":"labels.text.fill","stylers":[{"color":"#444444"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#060606"}]},
  {"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#2a2a2a"}]},
  {"featureType":"poi","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","stylers":[{"visibility":"off"}]}
]
''';

class RideTrackingScreen extends StatefulWidget {
  final String rideId;
  final String driverId;
  final String driverName;
  final String? avatarUrl;
  final LatLng pickupLatLng;
  final LatLng destinationLatLng;
  final String pickupAddress;
  final String destinationAddress;
  final double offeredFare;
  final String otp;
  final String? initialRideStatus;

  const RideTrackingScreen({
    super.key,
    required this.rideId,
    required this.driverId,
    required this.driverName,
    this.avatarUrl,
    required this.pickupLatLng,
    required this.destinationLatLng,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.offeredFare,
    required this.otp,
    this.initialRideStatus,
  });

  @override
  State<RideTrackingScreen> createState() => _RideTrackingScreenState();
}

class _RideTrackingScreenState extends State<RideTrackingScreen>
    with TickerProviderStateMixin {
  GoogleMapController? _mapController;
  final Map<MarkerId, Marker> _markers = {};
  final Map<PolylineId, Polyline> _polylines = {};

  BitmapDescriptor? _carIcon;
  BitmapDescriptor? _pickupIcon;
  BitmapDescriptor? _destIcon;

  LatLng _driverLatLng = const LatLng(0, 0);
  double _driverHeading = 0;
  double _targetHeading = 0;
  String _liveDriverName = '';
  String _liveDriverId = '';

  List<LatLng> _activeRoutePoints = [];

  bool _arrived = false;
  bool _rideStarted = false;
  bool _completed = false;
  bool _showArrivedBanner = false;

  String _eta = '--';
  String _distance = '--';

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  late AnimationController _bannerCtrl;
  late Animation<Offset> _bannerSlide;
  late AnimationController _cardCtrl;
  late Animation<Offset> _cardSlide;

  Timer? _markerAnimTimer;
  LatLng? _prevDriverLatLng;
  Timer? _routeDebounce;

  final _socket = UserSocketService();
  late final String currentUserId;

  @override
  void initState() {
    super.initState();

    currentUserId = AppConfig.pref.getString('user_id') ?? '';
    _liveDriverName = widget.driverName; // 🔥 now populated from profile API
    _liveDriverId = widget.driverId;
    _driverLatLng = widget.pickupLatLng;

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(
      begin: 0.4,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _bannerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _bannerSlide = Tween<Offset>(
      begin: const Offset(0, -1.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _bannerCtrl, curve: Curves.easeOutBack));

    _cardCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOut));
    _cardCtrl.forward();

    // STEP 1 — Pre-register callbacks synchronously
    _socket.preRegisterCallbacks(
      rideId: widget.rideId,
      driverId: widget.driverId,
      onLocationUpdate: _onLocationData,
      onStatusChange: _onStatusData,
    );

    // STEP 2 — Load icons & apply recovered phase
    _loadMapIcons().then((_) {
      _initStaticMarkers();
      _applyInitialStatus(widget.initialRideStatus);
    });

    // STEP 3 — Full startTracking (replaces bridge listeners)
    _startTracking();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _bannerCtrl.dispose();
    _cardCtrl.dispose();
    _markerAnimTimer?.cancel();
    _routeDebounce?.cancel();
    _mapController?.dispose();
    _socket.stopTracking(widget.rideId);
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CALLBACKS
  // ═══════════════════════════════════════════════════════════════════════════

  void _onLocationData(Map<String, dynamic> data) {
    if (!mounted) return;
    final lat = (data['latitude'] as num?)?.toDouble();
    final lng = (data['longitude'] as num?)?.toDouble();
    if (lat == null || lng == null) return;

    final newPos = LatLng(lat, lng);

    setState(() {
      _liveDriverName = data['driverName']?.toString() ?? _liveDriverName;
      _liveDriverId = data['driverId']?.toString() ?? _liveDriverId;
    });

    if (_activeRoutePoints.length >= 2) {
      _targetHeading = _headingOnPolyline(newPos, _activeRoutePoints);
    } else {
      _targetHeading = (data['heading'] as num?)?.toDouble() ?? _targetHeading;
    }

    _animateCarMarker(newPos, _targetHeading);
    _updateCamera(newPos);

    _routeDebounce?.cancel();
    _routeDebounce = Timer(
      const Duration(seconds: 3),
      () => _refreshActiveRoute(newPos),
    );
  }

  void _onStatusData(String status) {
    if (!mounted) return;
    _handleStatus(status);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // RECOVERY — restore phase without re-triggering animations
  // ═══════════════════════════════════════════════════════════════════════════

  void _applyInitialStatus(String? status) {
    if (status == null || status.isEmpty) {
      _loadFullRoutePolyline();
      return;
    }

    debugPrint("🔄 RideTrackingScreen restoring phase: $status");

    switch (status.toLowerCase()) {
      case 'driver_assigned':
        _loadFullRoutePolyline();
        break;
      case 'driver_arrived':
      case 'arrived':
        _arrived = true;
        _drawDestinationRoute();
        _fitBounds([_driverLatLng, widget.destinationLatLng]);
        break;
      case 'in_progress':
      case 'started':
      case 'en_route_to_destination':
        _arrived = true;
        _rideStarted = true;
        _drawDestinationRoute();
        _fitBounds([_driverLatLng, widget.destinationLatLng]);
        break;
      default:
        _loadFullRoutePolyline();
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ICONS / MARKERS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> _loadMapIcons() async {
    _carIcon = await MapMarkers.driver();
    _pickupIcon = await MapMarkers.pickup();
    _destIcon = await MapMarkers.drop();
  }

  void _initStaticMarkers() {
    _markers[const MarkerId('pickup')] = Marker(
      markerId: const MarkerId('pickup'),
      position: widget.pickupLatLng,
      icon:
          _pickupIcon ??
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
      anchor: const Offset(0.5, 1.0),
      infoWindow: InfoWindow(
        title: 'Your Pickup',
        snippet: widget.pickupAddress,
      ),
    );
    _markers[const MarkerId('destination')] = Marker(
      markerId: const MarkerId('destination'),
      position: widget.destinationLatLng,
      icon:
          _destIcon ??
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      anchor: const Offset(0.5, 1.0),
      infoWindow: InfoWindow(
        title: 'Destination',
        snippet: widget.destinationAddress,
      ),
    );
    _updateCarMarker();
    if (mounted) setState(() {});
  }

  void _updateCarMarker() {
    _markers[const MarkerId('driver')] = Marker(
      markerId: const MarkerId('driver'),
      position: _driverLatLng,
      icon:
          _carIcon ??
          BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      rotation: _driverHeading,
      flat: true,
      anchor: const Offset(0.5, 0.5),
      zIndex: 3,
      infoWindow: InfoWindow(title: _liveDriverName, snippet: 'Your driver'),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SOCKET TRACKING
  // ═══════════════════════════════════════════════════════════════════════════

  void _startTracking() {
    _socket.startTracking(
      rideId: widget.rideId,
      driverId: widget.driverId,
      onLocationUpdate: _onLocationData,
      onStatusChange: _onStatusData,
    );
  }

  void _handleStatus(String status) {
    debugPrint("📊 RideTrackingScreen status: $status");
    switch (status.toLowerCase()) {
      case 'arrived':
      case 'driver_arrived':
        _onArrived();
        break;
      case 'started':
      case 'in_progress':
      case 'en_route_to_destination':
        _onRideStarted();
        break;
      case 'completed':
        _onCompleted();
        break;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PHASE TRANSITIONS
  // ═══════════════════════════════════════════════════════════════════════════

  void _onArrived() {
    if (_arrived) return;
    setState(() {
      _arrived = true;
      _showArrivedBanner = true;
    });
    HapticFeedback.heavyImpact();
    _bannerCtrl.forward();
    setState(() => _polylines.remove(const PolylineId('driver_to_pickup')));
    _activeRoutePoints = [];
    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: _driverLatLng, zoom: 17, tilt: 45),
      ),
    );
    Future.delayed(const Duration(seconds: 5), () {
      if (!mounted) return;
      _bannerCtrl.reverse().then((_) {
        if (mounted) setState(() => _showArrivedBanner = false);
      });
    });
  }

  void _onRideStarted() {
    if (_rideStarted) return;
    setState(() => _rideStarted = true);
    _drawDestinationRoute();
    _fitBounds([_driverLatLng, widget.destinationLatLng]);
  }

  void _onCompleted() {
    if (_completed) return;
    setState(() => _completed = true);
    _socket.stopTracking(widget.rideId);
    _activeRoutePoints = [];
    _fitBounds([widget.pickupLatLng, widget.destinationLatLng], padding: 80);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // POLYLINES
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> _loadFullRoutePolyline() async {
    final pts = await _fetchPolyline(
      widget.pickupLatLng,
      widget.destinationLatLng,
    );
    if (!mounted || pts.isEmpty) return;
    setState(() {
      _polylines[const PolylineId('full_route')] = Polyline(
        polylineId: const PolylineId('full_route'),
        points: pts,
        color: const Color(0xFF333333),
        width: 4,
        patterns: [PatternItem.dash(16), PatternItem.gap(10)],
      );
    });
    _fitBounds([widget.pickupLatLng, widget.destinationLatLng]);
  }

  Future<void> _refreshActiveRoute(LatLng driverPos) async {
    if (_rideStarted) {
      await _drawDestinationRoute(from: driverPos);
    } else if (!_arrived) {
      await _drawPickupRoute(from: driverPos);
    }
  }

  Future<void> _drawPickupRoute({LatLng? from}) async {
    final origin = from ?? _driverLatLng;
    final result = await _fetchPolylineWithMeta(origin, widget.pickupLatLng);
    if (!mounted || result == null) return;
    _activeRoutePoints = result.points;
    setState(() {
      _eta = result.duration;
      _distance = result.distance;
      _polylines[const PolylineId('driver_to_pickup_shadow')] = Polyline(
        polylineId: const PolylineId('driver_to_pickup_shadow'),
        points: result.points,
        color: Colors.black.withOpacity(0.25),
        width: 9,
      );
      _polylines[const PolylineId('driver_to_pickup')] = Polyline(
        polylineId: const PolylineId('driver_to_pickup'),
        points: result.points,
        color: kBlue,
        width: 5,
        patterns: [PatternItem.dash(20), PatternItem.gap(10)],
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
      );
    });
  }

  Future<void> _drawDestinationRoute({LatLng? from}) async {
    final origin = from ?? _driverLatLng;
    final result = await _fetchPolylineWithMeta(
      origin,
      widget.destinationLatLng,
    );
    if (!mounted || result == null) return;
    _activeRoutePoints = result.points;
    setState(() {
      _eta = result.duration;
      _distance = result.distance;
      _polylines[const PolylineId('driver_to_dest_shadow')] = Polyline(
        polylineId: const PolylineId('driver_to_dest_shadow'),
        points: result.points,
        color: Colors.black.withOpacity(0.25),
        width: 9,
      );
      _polylines[const PolylineId('driver_to_dest')] = Polyline(
        polylineId: const PolylineId('driver_to_dest'),
        points: result.points,
        color: kGreen,
        width: 5,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
      );
      _polylines.remove(const PolylineId('driver_to_pickup'));
      _polylines.remove(const PolylineId('driver_to_pickup_shadow'));
    });
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // DIRECTIONS API
  // ═══════════════════════════════════════════════════════════════════════════

  Future<List<LatLng>> _fetchPolyline(LatLng from, LatLng to) async {
    final r = await _fetchPolylineWithMeta(from, to);
    return r?.points ?? [];
  }

  Future<_RouteResult?> _fetchPolylineWithMeta(LatLng from, LatLng to) async {
    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/directions/json'
      '?origin=${from.latitude},${from.longitude}'
      '&destination=${to.latitude},${to.longitude}'
      '&departure_time=now&traffic_model=best_guess&key=$_googleApiKey',
    );
    try {
      final res = await http.get(url);
      if (res.statusCode == 200) {
        final json = jsonDecode(res.body);
        if ((json['routes'] as List).isNotEmpty) {
          final route = json['routes'][0];
          final leg = route['legs'][0];
          return _RouteResult(
            points: _decodePolyline(route['overview_polyline']['points']),
            distance: leg['distance']['text'],
            duration:
                leg['duration_in_traffic']?['text'] ?? leg['duration']['text'],
          );
        }
      }
    } catch (e) {
      debugPrint('❌ Directions API: $e');
    }
    return _RouteResult(points: [from, to], distance: '--', duration: '--');
  }

  List<LatLng> _decodePolyline(String encoded) {
    final pts = <LatLng>[];
    int index = 0, lat = 0, lng = 0;
    while (index < encoded.length) {
      int shift = 0, result = 0, b;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      lat += ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1F) << shift;
        shift += 5;
      } while (b >= 0x20);
      lng += ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      pts.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return pts;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // HEADING SNAP
  // ═══════════════════════════════════════════════════════════════════════════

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
    final ct = t.clamp(0.0, 1.0);
    return Geolocator.distanceBetween(
      p.latitude,
      p.longitude,
      a.latitude + ct * dy,
      a.longitude + ct * dx,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SMOOTH MARKER ANIMATION
  // ═══════════════════════════════════════════════════════════════════════════

  void _animateCarMarker(LatLng target, double targetHeading) {
    final from = _prevDriverLatLng ?? target;
    _prevDriverLatLng = target;
    _markerAnimTimer?.cancel();
    int step = 0;
    const steps = 30;
    _markerAnimTimer = Timer.periodic(const Duration(milliseconds: 16), (t) {
      step++;
      final f = step / steps;
      _driverLatLng = LatLng(
        _lerp(from.latitude, target.latitude, f),
        _lerp(from.longitude, target.longitude, f),
      );
      _driverHeading = _lerpAngle(_driverHeading, targetHeading, f);
      _updateCarMarker();
      if (mounted) setState(() {});
      if (step >= steps) t.cancel();
    });
  }

  double _lerp(double a, double b, double t) => a + (b - a) * t;

  double _lerpAngle(double a, double b, double t) {
    final diff = (b - a + 540) % 360 - 180;
    return a + diff * t;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CAMERA
  // ═══════════════════════════════════════════════════════════════════════════

  void _updateCamera(LatLng driverPos) {
    if (_mapController == null) return;
    if (_rideStarted) {
      _fitBounds([driverPos, widget.destinationLatLng]);
    } else if (!_arrived) {
      _fitBounds([driverPos, widget.pickupLatLng]);
    }
  }

  void _fitBounds(List<LatLng> positions, {double padding = 110}) {
    if (positions.isEmpty) return;
    double minLat = positions.first.latitude,
        maxLat = positions.first.latitude,
        minLng = positions.first.longitude,
        maxLng = positions.first.longitude;
    for (final p in positions) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    _mapController?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        padding,
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════════════════

  // @override
  // Widget build(BuildContext context) {
  //   return Theme(
  //     data: ThemeData.dark().copyWith(scaffoldBackgroundColor: kBg),
  //     child: WillPopScope(
  //       onWillPop: () async {
  //         _socket.stopTracking(widget.rideId);
  //         return true;
  //       },
  //       child: Scaffold(
  //         backgroundColor: kBg,
  //         body: Stack(
  //           children: [
  //             GoogleMap(
  //               initialCameraPosition: CameraPosition(
  //                 target: widget.pickupLatLng,
  //                 zoom: 14,
  //               ),
  //               onMapCreated: (ctrl) {
  //                 _mapController = ctrl;
  //                 ctrl.setMapStyle(_kDarkMapStyle);
  //                 _fitBounds([widget.pickupLatLng, widget.destinationLatLng]);
  //               },
  //               markers: Set<Marker>.of(_markers.values),
  //               polylines: Set<Polyline>.of(_polylines.values),
  //               myLocationEnabled: false,
  //               zoomControlsEnabled: false,
  //               mapToolbarEnabled: false,
  //               compassEnabled: false,
  //               padding: const EdgeInsets.only(bottom: 270),
  //             ),
  //
  //             if (_showArrivedBanner)
  //               Positioned(
  //                 top: MediaQuery.of(context).padding.top + 72,
  //                 left: 14,
  //                 right: 14,
  //                 child: SlideTransition(
  //                   position: _bannerSlide,
  //                   child: ArrivedBanner(driverName: _liveDriverName),
  //                 ),
  //               ),
  //
  //             SafeArea(
  //               child: Padding(
  //                 padding: const EdgeInsets.symmetric(
  //                   horizontal: 14,
  //                   vertical: 10,
  //                 ),
  //                 child: Row(
  //                   children: [
  //                     MapFab(
  //                       icon: Icons.arrow_back_rounded,
  //                       onTap: () {
  //                         _socket.stopTracking(widget.rideId);
  //                         Get.back();
  //                       },
  //                     ),
  //                     const Spacer(),
  //                     StatusChip(
  //                       arrived: _arrived,
  //                       rideStarted: _rideStarted,
  //                       pulseAnim: _pulseAnim,
  //                     ),
  //                     const Spacer(),
  //                     MapFab(
  //                       icon: Icons.my_location_rounded,
  //                       onTap: () => _updateCamera(_driverLatLng),
  //                     ),
  //                   ],
  //                 ),
  //               ),
  //             ),
  //
  //             if (!_completed)
  //               Positioned(
  //                 bottom: 0,
  //                 left: 0,
  //                 right: 0,
  //                 child: SlideTransition(
  //                   position: _cardSlide,
  //                   child: DriverCard(
  //                     otp: widget.otp,
  //                     driverName: _liveDriverName,
  //                     avatarUrl:
  //                         widget.avatarUrl, // 🔥 now populated from profile API
  //                     arrived: _arrived,
  //                     rideStarted: _rideStarted,
  //                     eta: _eta,
  //                     distance: _distance,
  //                     fare: widget.offeredFare,
  //                     driverId: _liveDriverId,
  //                     pickupAddress: widget.pickupAddress,
  //                     destinationAddress: widget.destinationAddress,
  //                     canCancel: !_arrived && !_rideStarted,
  //                     onCancel: () {
  //                       _socket.stopTracking(widget.rideId);
  //                       _socket.cancelRide(widget.rideId);
  //                       Get.offAll(() => const HomeScreen());
  //                     },
  //                   ),
  //                 ),
  //               ),
  //
  //             if (!_completed)
  //               Positioned(
  //                 bottom: 290,
  //                 right: 16,
  //                 child: ChatFab(
  //                   rideId: widget.rideId,
  //                   myId: currentUserId,
  //                   myRole: 'user',
  //                   otherName: _liveDriverName,
  //                   otherAvatarUrl: widget.avatarUrl,
  //                 ),
  //               ),
  //
  //             if (_completed)
  //               CompletedOverlay(
  //                 fare: widget.offeredFare,
  //                 onDone: () => Get.offAll(
  //                   () => RideRatingScreen(
  //                     driverId: widget.driverId,
  //                     orderId: widget.rideId,
  //                     customerId: ApiConfig.pref.getString('user_id') ?? '',
  //                     driverName: _liveDriverName,
  //                     avatarUrl: widget.avatarUrl,
  //                     fare: widget.offeredFare,
  //                   ),
  //                 ),
  //               ),
  //           ],
  //         ),
  //       ),
  //     ),
  //   );
  // }
  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;

    return WillPopScope(
      onWillPop: () async {
        _socket.stopTracking(widget.rideId);
        return true;
      },
      child: Scaffold(
        backgroundColor: bg, // ✅ FIXED (was kBg)

        body: Stack(
          children: [
            /// MAP
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: widget.pickupLatLng,
                zoom: 14,
              ),

              onMapCreated: (ctrl) {
                _mapController = ctrl;

                /// ✅ Adaptive map style
                if (theme.brightness == Brightness.dark) {
                  ctrl.setMapStyle(_kDarkMapStyle);
                } else {
                  ctrl.setMapStyle(null); // light mode
                }

                _fitBounds([
                  widget.pickupLatLng,
                  widget.destinationLatLng,
                ]);
              },

              markers: Set<Marker>.of(_markers.values),
              polylines: Set<Polyline>.of(_polylines.values),

              myLocationEnabled: false,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              compassEnabled: false,

              padding: const EdgeInsets.only(bottom: 270),
            ),

            /// ARRIVED BANNER
            if (_showArrivedBanner)
              Positioned(
                top: MediaQuery.of(context).padding.top + 72,
                left: 14,
                right: 14,
                child: SlideTransition(
                  position: _bannerSlide,
                  child: ArrivedBanner(driverName: _liveDriverName),
                ),
              ),

            /// TOP BAR
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    MapFab(
                      icon: Icons.arrow_back_rounded,
                      onTap: () {
                        _socket.stopTracking(widget.rideId);
                        Get.back();
                      },
                    ),

                    const Spacer(),

                    StatusChip(
                      arrived: _arrived,
                      rideStarted: _rideStarted,
                      pulseAnim: _pulseAnim,
                    ),

                    const Spacer(),

                    MapFab(
                      icon: Icons.my_location_rounded,
                      onTap: () => _updateCamera(_driverLatLng),
                    ),
                  ],
                ),
              ),
            ),

            /// DRIVER CARD
            if (!_completed)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: SlideTransition(
                  position: _cardSlide,
                  child: DriverCard(
                    otp: widget.otp,
                    driverName: _liveDriverName,
                    avatarUrl: widget.avatarUrl,
                    arrived: _arrived,
                    rideStarted: _rideStarted,
                    eta: _eta,
                    distance: _distance,
                    fare: widget.offeredFare,
                    driverId: _liveDriverId,
                    pickupAddress: widget.pickupAddress,
                    destinationAddress: widget.destinationAddress,
                    canCancel: !_arrived && !_rideStarted,
                    onCancel: () {
                      _socket.stopTracking(widget.rideId);
                      _socket.cancelRide(widget.rideId);
                      Get.offAll(() => const HomeScreen());
                    },
                  ),
                ),
              ),

            /// CHAT FAB
            if (!_completed)
              Positioned(
                bottom: 290,
                right: 16,
                child: ChatFab(
                  rideId: widget.rideId,
                  myId: currentUserId,
                  myRole: 'user',
                  otherName: _liveDriverName,
                  otherAvatarUrl: widget.avatarUrl,
                ),
              ),

            /// COMPLETED
            if (_completed)
              CompletedOverlay(
                fare: widget.offeredFare,
                onDone: () => Get.offAll(
                      () => RideRatingScreen(
                    driverId: widget.driverId,
                    orderId: widget.rideId,
                    customerId:
                    AppConfig.pref.getString('user_id') ?? '',
                    driverName: _liveDriverName,
                    avatarUrl: widget.avatarUrl,
                    fare: widget.offeredFare,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RouteResult {
  final List<LatLng> points;
  final String distance;
  final String duration;
  const _RouteResult({
    required this.points,
    required this.distance,
    required this.duration,
  });
}
