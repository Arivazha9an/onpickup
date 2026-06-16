import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:onpick/customer/model/ride/driver_offer.dart';
import 'package:onpick/customer/model/ride/driver_request.dart';
import 'package:onpick/customer/view/Ride_Booking/ride_searching/ride_tracking_screen.dart';
import 'package:onpick/customer/view/homescreen.dart';
import 'package:onpick/shared/sockets/user_sockets.dart';

import '../../../network/api_services.dart';

const String _googleApiKey = ApiServices.googleMapsApiKey;

// ─── Design tokens ─────────────────────────────────────────────────────────
const _bg = Color(0xFF0D0D0D);
const _surface = Color(0xFF161616);
const _surface2 = Color(0xFF1E1E1E);
const _surface3 = Color(0xFF252525);
const _border = Color(0x12FFFFFF);
const _borderLight = Color(0x1FFFFFFF);
const _textPrimary = Color(0xFFF5F5F5);
const _textSecond = Color(0xFF9E9E9E);
const _textThird = Color(0xFF616161);
const _green = Color(0xFF00C853);
const _greenGlow = Color(0x4700C853);
const _red = Color(0xFFFF3B30);
const _amber = Color(0xFFFFB300);
const _blue = Color(0xFF2979FF);

// ─── Map dark style ────────────────────────────────────────────────────────
const _darkMapStyle = '''
[
  {"elementType":"geometry","stylers":[{"color":"#0d0d0d"}]},
  {"elementType":"labels.text.fill","stylers":[{"color":"#424242"}]},
  {"elementType":"labels.text.stroke","stylers":[{"color":"#0d0d0d"}]},
  {"featureType":"road","elementType":"geometry","stylers":[{"color":"#212121"}]},
  {"featureType":"road","elementType":"geometry.stroke","stylers":[{"color":"#1a1a1a"}]},
  {"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#2c2c2c"}]},
  {"featureType":"water","elementType":"geometry","stylers":[{"color":"#060606"}]},
  {"featureType":"poi","stylers":[{"visibility":"off"}]},
  {"featureType":"transit","stylers":[{"visibility":"off"}]}
]
''';

// ─── Directions helpers ────────────────────────────────────────────────────
class _DirectionsResult {
  final List<LatLng> polylinePoints;
  final String distance;
  final String duration;
  final String durationInTraffic;
  _DirectionsResult({
    required this.polylinePoints,
    required this.distance,
    required this.duration,
    required this.durationInTraffic,
  });
}

Future<_DirectionsResult?> _fetchDirections(
  LatLng origin,
  LatLng destination,
) async {
  final url = Uri.parse(
    'https://maps.googleapis.com/maps/api/directions/json'
    '?origin=${origin.latitude},${origin.longitude}'
    '&destination=${destination.latitude},${destination.longitude}'
    '&departure_time=now&traffic_model=best_guess&key=$_googleApiKey',
  );
  try {
    final response = await http.get(url);
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if ((data['routes'] as List).isNotEmpty) {
        final route = data['routes'][0];
        final leg = route['legs'][0];
        return _DirectionsResult(
          polylinePoints: _decodePolyline(
            route['overview_polyline']['points'] as String,
          ),
          distance: leg['distance']['text'] as String,
          duration: leg['duration']['text'] as String,
          durationInTraffic:
              leg['duration_in_traffic']?['text'] as String? ??
              leg['duration']['text'] as String,
        );
      }
    }
  } catch (e) {
    debugPrint("Directions API error: $e");
  }
  return null;
}

List<LatLng> _decodePolyline(String encoded) {
  List<LatLng> points = [];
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
    points.add(LatLng(lat / 1e5, lng / 1e5));
  }
  return points;
}

// ═══════════════════════════════════════════════════════════════════════════
//  SEARCHING RIDER SCREEN
// ═══════════════════════════════════════════════════════════════════════════
class SearchingRiderScreen extends StatefulWidget {
  final LatLng pickupLatLng;
  final LatLng destinationLatLng;
  final String pickupAddress;
  final String destinationAddress;
  final String selectedRide;
  final double? offeredFare;
  final double? minFare;
  final double? maxFare;
  final String? paymentMethod;
  final String? vehicleTitle;
  final String? vehicleImage;
  final String? vehicleSeats;
  final String? requestId;

  const SearchingRiderScreen({
    super.key,
    required this.pickupLatLng,
    required this.destinationLatLng,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.selectedRide,
    this.offeredFare,
    this.minFare,
    this.maxFare,
    this.paymentMethod,
    this.vehicleTitle,
    this.vehicleImage,
    this.vehicleSeats,
    this.requestId,
  });

  @override
  State<SearchingRiderScreen> createState() => _SearchingRiderScreenState();
}

class _SearchingRiderScreenState extends State<SearchingRiderScreen>
    with TickerProviderStateMixin {
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  String _distance = '--';
  String _duration = '--';
  String _durationInTraffic = '--';
  bool _directionsLoaded = false;

  int remainingSeconds = 180;
  int driversCount = 0;
  bool noDriversFound = false;
  bool _awaitingConfirm = false;

  final List<DriverOffer> _offers = [];
  final List<DriverRequest> _driverRequests = [];

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;
  late AnimationController _sheetCtrl;
  late Animation<double> _sheetAnim;

  Timer? _timer;
  Timer? _confirmTimeoutTimer;
  final _socketService = UserSocketService();
  final DraggableScrollableController _draggableCtrl =
      DraggableScrollableController();

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    _sheetCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _sheetAnim = CurvedAnimation(parent: _sheetCtrl, curve: Curves.easeOut);
    _sheetCtrl.forward();

    _setupMapMarkers();
    _loadDirections();
    _startTimer();
    _listenForOffers();

    _socketService.findNearByDrivers(
      widget.pickupLatLng,
      widget.selectedRide,
      '5',
      (count) {
        if (mounted) setState(() => driversCount = count);
      },
    );
  }

  void _setupMapMarkers() {
    _markers.add(
      Marker(
        markerId: const MarkerId('pickup'),
        position: widget.pickupLatLng,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: 'Pickup'),
      ),
    );
    _markers.add(
      Marker(
        markerId: const MarkerId('destination'),
        position: widget.destinationLatLng,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: const InfoWindow(title: 'Destination'),
      ),
    );
  }

  Future<void> _loadDirections() async {
    final result = await _fetchDirections(
      widget.pickupLatLng,
      widget.destinationLatLng,
    );
    if (result != null && mounted) {
      setState(() {
        _distance = result.distance;
        _duration = result.duration;
        _durationInTraffic = result.durationInTraffic;
        _directionsLoaded = true;
        _polylines.clear();
        _polylines.add(
          Polyline(
            polylineId: const PolylineId('shadow'),
            color: Colors.black.withOpacity(0.3),
            width: 9,
            points: result.polylinePoints,
          ),
        );
        _polylines.add(
          Polyline(
            polylineId: const PolylineId('route'),
            color: _green,
            width: 5,
            points: result.polylinePoints,
            endCap: Cap.roundCap,
            startCap: Cap.roundCap,
            jointType: JointType.round,
          ),
        );
      });
      _fitRoute(result.polylinePoints);
    }
  }

  void _fitRoute(List<LatLng> pts) {
    if (pts.isEmpty) return;
    double minLat = pts.first.latitude,
        maxLat = pts.first.latitude,
        minLng = pts.first.longitude,
        maxLng = pts.first.longitude;
    for (final p in pts) {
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
        130,
      ),
    );
  }

  void _listenForOffers() {
    _socketService.stopListeningOffers();
    _socketService.startListeningOffers(
      requestId: widget.requestId ?? '',
      onRequest: (data) {
        if (!mounted) return;
        final req = DriverRequest.fromMap(data);
        setState(() {
          final idx = _driverRequests.indexWhere(
            (r) => r.driverId == req.driverId,
          );
          if (idx >= 0) {
            final old = _driverRequests[idx];
            if (old.price == req.price && old.type == req.type) return;
            _driverRequests[idx] = req;
          } else {
            _driverRequests.add(req);
          }
          if (_driverRequests.length > 10) _driverRequests.removeAt(0);
          _sortRequests();
        });
        _addOrUpdateOffer(DriverOffer.fromMap(data));
      },
    );
  }

  void _sortRequests() {
    final myFare = widget.offeredFare ?? 0;
    _driverRequests.sort((a, b) {
      final aE = (a.price - myFare).abs() < 0.01;
      final bE = (b.price - myFare).abs() < 0.01;
      if (aE && !bE) return -1;
      if (!aE && bE) return 1;
      return a.price.compareTo(b.price);
    });
  }

  void _addOrUpdateOffer(DriverOffer offer) {
    setState(() {
      _offers.removeWhere((o) => o.driverId == offer.driverId);
      _offers.insert(0, offer);
      _offers.sort((a, b) => a.offeredFare.compareTo(b.offeredFare));
    });
    if (_offers.length == 1) {
      _draggableCtrl.animateTo(
        0.78,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    }
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (remainingSeconds == 0) {
        t.cancel();
        if (_offers.isEmpty) setState(() => noDriversFound = true);
      } else {
        setState(() => remainingSeconds--);
      }
    });
  }

  void _acceptRequest(DriverRequest req) async {
    if (_awaitingConfirm) return;
    _timer?.cancel();
    setState(() => _awaitingConfirm = true);

    _confirmTimeoutTimer?.cancel();
    _confirmTimeoutTimer = Timer(const Duration(seconds: 12), () {
      if (!mounted) return;
      setState(() => _awaitingConfirm = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connection lost. Please try accepting again.'),
          backgroundColor: _red,
          duration: Duration(seconds: 3),
        ),
      );
    });

    String driverName = req.driverName ?? 'Driver';
    String? avatarUrl = req.avatarUrl;

    try {
      final profile = await _socketService.fetchDriverProfile(req.driverId);
      if (profile['name']?.isNotEmpty == true) driverName = profile['name']!;
      if (profile['img']?.isNotEmpty == true) avatarUrl = profile['img'];
    } catch (_) {}

    _socketService.selectDriver(
      requestId: req.requestId,
      driverId: req.driverId,
      onConfirmed: (rideId, otp) {
        _confirmTimeoutTimer?.cancel();
        _navigateToTracking(
          rideId: rideId,
          driverId: req.driverId,
          driverName: driverName,
          avatarUrl: avatarUrl,
          fare: req.price,
          otp: otp,
        );
      },
    );
  }

  void _navigateToTracking({
    required String rideId,
    required String driverId,
    required String driverName,
    String? avatarUrl,
    required double fare,
    required String otp,
  }) {
    if (!mounted) return;
    _socketService.stopListeningOffers();
    Get.off(
      () => RideTrackingScreen(
        rideId: rideId,
        driverId: driverId,
        driverName: driverName,
        avatarUrl: avatarUrl,
        pickupLatLng: widget.pickupLatLng,
        destinationLatLng: widget.destinationLatLng,
        pickupAddress: widget.pickupAddress,
        destinationAddress: widget.destinationAddress,
        offeredFare: fare,
        otp: otp,
      ),
    );
  }

  void _cancelSearch() {
    _timer?.cancel();
    _socketService.cancelRide(widget.requestId ?? '');
    Get.offAll(() => const HomeScreen());
  }

  // ── Opens the full list sheet ─────────────────────────────────────────────
  void _openAllRequests() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AllDriverRequestsSheet(
        requests: List.from(_driverRequests),
        offeredFare: widget.offeredFare ?? 0,
        awaitingConfirm: _awaitingConfirm,
        onAccept: (req) {
          Navigator.pop(context);
          _acceptRequest(req);
        },
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _confirmTimeoutTimer?.cancel();
    _pulseCtrl.dispose();
    _sheetCtrl.dispose();
    _mapController?.dispose();
    _socketService.stopListeningOffers();
    super.dispose();
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  BUILD
  // ═════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(
          primary: _green,
        ),
      ),
      child: Scaffold(
        backgroundColor: bg,
        body: Stack(
          children: [
            GoogleMap(
              initialCameraPosition: CameraPosition(
                target: widget.pickupLatLng,
                zoom: 14,
              ),
              onMapCreated: (c) {
                _mapController = c;

                // ✅ Apply map style based on theme
                if (theme.brightness == Brightness.dark) {
                  c.setMapStyle(_darkMapStyle);
                } else {
                  c.setMapStyle(null); // default light map
                }

                _fitRoute([widget.pickupLatLng, widget.destinationLatLng]);
              },
              markers: _markers,
              polylines: _polylines,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              padding: const EdgeInsets.only(bottom: 300),
            ),

            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _buildStatusPill()),
                        const SizedBox(width: 10),
                        Column(
                          children: [
                            _mapFab(
                              icon: Icons.my_location_rounded,
                              onTap: () async {
                                try {
                                  final pos =
                                  await Geolocator.getCurrentPosition();
                                  _mapController?.animateCamera(
                                    CameraUpdate.newLatLng(
                                      LatLng(pos.latitude, pos.longitude),
                                    ),
                                  );
                                } catch (_) {}
                              },
                            ),
                            const SizedBox(height: 8),
                            _mapFab(
                              icon: Icons.fit_screen_rounded,
                              onTap: _loadDirections,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_driverRequests.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _buildDriverRequestStrip(),
                  ],
                ],
              ),
            ),

            SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 1),
                end: Offset.zero,
              ).animate(_sheetAnim),
              child: DraggableScrollableSheet(
                controller: _draggableCtrl,
                initialChildSize: 0.42,
                minChildSize: 0.24,
                maxChildSize: 0.92,
                builder: (ctx, sc) => _buildBottomSheet(sc),
              ),
            ),

            if (_awaitingConfirm) _buildConfirmOverlay(),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  STATUS PILL
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildStatusPill() {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: card.withOpacity(0.9), // ✅ adaptive card color
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: divider), // ✅ theme border
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.4)
                : Colors.black.withOpacity(0.08), // ✅ softer in light mode
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, __) => Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: noDriversFound ? _red : _green,
                boxShadow: [
                  BoxShadow(
                    color: (noDriversFound ? _red : _green)
                        .withOpacity(_pulseAnim.value * 0.6),
                    blurRadius: 8,
                    spreadRadius: _pulseAnim.value * 4,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          /// 🔹 Status Text
          Text(
            noDriversFound
                ? 'No drivers found'
                : driversCount == 0
                ? 'Searching...'
                : '$driversCount nearby',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: noDriversFound ? _red : t1, // ✅ adaptive text
            ),
          ),

          /// 🔹 Timer Section
          if (!noDriversFound && remainingSeconds > 0) ...[
            const SizedBox(width: 8),
            Container(
              width: 1,
              height: 14,
              color: divider, // ✅ theme divider
            ),
            const SizedBox(width: 8),
            Text(
              '${remainingSeconds ~/ 60}:${(remainingSeconds % 60).toString().padLeft(2, '0')}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: remainingSeconds < 15 ? _red : _green,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Widget _mapFab({required IconData icon, required VoidCallback onTap}) {
  //   return GestureDetector(
  //     onTap: onTap,
  //     child: Container(
  //       width: 42,
  //       height: 42,
  //       decoration: BoxDecoration(
  //         color: _bg.withOpacity(0.88),
  //         borderRadius: BorderRadius.circular(12),
  //         border: Border.all(color: _borderLight),
  //         boxShadow: [
  //           BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 10),
  //         ],
  //       ),
  //       child: Icon(icon, size: 18, color: _textPrimary),
  //     ),
  //   );
  // }

  // ─────────────────────────────────────────────────────────────────────────
  //  DRIVER REQUEST STRIP  (horizontal scroll + "View all" button)
  // ─────────────────────────────────────────────────────────────────────────

  Widget _mapFab({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: card.withOpacity(0.9), // ✅ adaptive background
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: divider), // ✅ theme border
          boxShadow: [
            BoxShadow(
              color: theme.brightness == Brightness.dark
                  ? Colors.black.withOpacity(0.3)
                  : Colors.black.withOpacity(0.08), // ✅ light-friendly shadow
              blurRadius: 10,
            ),
          ],
        ),
        child: Icon(
          icon,
          size: 18,
          color: t1, // ✅ adaptive icon color
        ),
      ),
    );
  }
  // Widget _buildDriverRequestStrip() {
  //   return Column(
  //     crossAxisAlignment: CrossAxisAlignment.start,
  //     children: [
  //       // ── Header row: label + "View all" ──
  //       Padding(
  //         padding: const EdgeInsets.only(left: 14, right: 14, bottom: 6),
  //         child: Row(
  //           children: [
  //             Container(
  //               padding: const EdgeInsets.symmetric(
  //                 horizontal: 10,
  //                 vertical: 5,
  //               ),
  //               decoration: BoxDecoration(
  //                 color: _amber.withOpacity(0.12),
  //                 borderRadius: BorderRadius.circular(100),
  //                 border: Border.all(color: _amber.withOpacity(0.3)),
  //               ),
  //               child: Row(
  //                 mainAxisSize: MainAxisSize.min,
  //                 children: [
  //                   AnimatedBuilder(
  //                     animation: _pulseAnim,
  //                     builder: (_, __) => Container(
  //                       width: 6,
  //                       height: 6,
  //                       decoration: BoxDecoration(
  //                         color: _amber.withOpacity(
  //                           0.5 + _pulseAnim.value * 0.5,
  //                         ),
  //                         shape: BoxShape.circle,
  //                       ),
  //                     ),
  //                   ),
  //                   const SizedBox(width: 5),
  //                   Text(
  //                     '${_driverRequests.length} Driver Request${_driverRequests.length > 1 ? 's' : ''}',
  //                     style: const TextStyle(
  //                       fontSize: 11,
  //                       fontWeight: FontWeight.w800,
  //                       color: _amber,
  //                       letterSpacing: 0.4,
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ),
  //             const Spacer(),
  //             // ── View all button ──
  //             GestureDetector(
  //               onTap: _openAllRequests,
  //               child: Container(
  //                 padding: const EdgeInsets.symmetric(
  //                   horizontal: 12,
  //                   vertical: 5,
  //                 ),
  //                 decoration: BoxDecoration(
  //                   color: _surface2,
  //                   borderRadius: BorderRadius.circular(100),
  //                   border: Border.all(color: _borderLight),
  //                 ),
  //                 child: Row(
  //                   mainAxisSize: MainAxisSize.min,
  //                   children: const [
  //                     Text(
  //                       'View all',
  //                       style: TextStyle(
  //                         fontSize: 11,
  //                         fontWeight: FontWeight.w700,
  //                         color: _textPrimary,
  //                       ),
  //                     ),
  //                     SizedBox(width: 4),
  //                     Icon(
  //                       Icons.arrow_forward_ios_rounded,
  //                       size: 10,
  //                       color: _textSecond,
  //                     ),
  //                   ],
  //                 ),
  //               ),
  //             ),
  //           ],
  //         ),
  //       ),
  //
  //       // ── Horizontal cards ──
  //       SizedBox(
  //         height: 136,
  //         child: ListView.builder(
  //           scrollDirection: Axis.horizontal,
  //           padding: const EdgeInsets.symmetric(horizontal: 14),
  //           itemCount: _driverRequests.length,
  //           itemBuilder: (_, i) => _buildDriverCard(_driverRequests[i], i),
  //         ),
  //       ),
  //     ],
  //   );
  // }

  Widget _buildDriverRequestStrip() {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// ── Header row ──
        Padding(
          padding: const EdgeInsets.only(left: 14, right: 14, bottom: 6),
          child: Row(
            children: [
              /// 🔸 Driver Request Badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _amber.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: _amber.withOpacity(0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _pulseAnim,
                      builder: (_, __) => Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: _amber.withOpacity(
                            0.5 + _pulseAnim.value * 0.5,
                          ),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${_driverRequests.length} Driver Request${_driverRequests.length > 1 ? 's' : ''}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _amber, // keep highlight color
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              /// 🔸 View All Button
              GestureDetector(
                onTap: _openAllRequests,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: card, // ✅ adaptive background
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: divider), // ✅ theme border
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View all',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: t1, // ✅ adaptive text
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 10,
                        color: t2, // ✅ secondary text
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        /// ── Horizontal Cards ──
        SizedBox(
          height: 136,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: _driverRequests.length,
            itemBuilder: (_, i) => _buildDriverCard(_driverRequests[i], i),
          ),
        ),
      ],
    );
  }

  Widget _buildDriverCard(DriverRequest req, int index) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.6);

    final myFare = widget.offeredFare ?? 0;
    final isExact = (req.price - myFare).abs() < 0.01;
    final isBest = index == 0 && !isExact && req.price <= myFare;

    final Color accent = isExact
        ? _green
        : isBest
        ? _blue
        : t2;

    final Color priceColor = isExact
        ? _green
        : isBest
        ? _blue
        : t1;

    final Color btnBg = isExact
        ? _green
        : isBest
        ? _blue
        : card;

    final Color btnFg = isExact || isBest ? Colors.white : t1;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: MediaQuery.of(context).size.width * 0.72,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: isExact
            ? _green.withOpacity(0.08)
            : isBest
            ? _blue.withOpacity(0.06)
            : card.withOpacity(0.95), // ✅ adaptive
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isExact
              ? _green
              : isBest
              ? _blue.withOpacity(0.6)
              : divider, // ✅ theme border
          width: isExact || isBest ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(
              isExact
                  ? 0.22
                  : isBest
                  ? 0.14
                  : (theme.brightness == Brightness.dark ? 0.12 : 0.06),
            ),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// 🔹 Driver Info
          Row(
            children: [
              _driverAvatar(req, accent),
              const SizedBox(width: 8),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req.driverName ?? 'Driver',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: t1, // ✅ adaptive
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),

                    if (req.rating != null)
                      Row(
                        children: [
                          Icon(Icons.star_rounded, size: 10, color: _amber),
                          const SizedBox(width: 2),
                          Text(
                            req.rating!.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 10,
                              color: t2, // ✅ secondary
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              if (isExact)
                _badge('EXACT', _green, Colors.black)
              else if (isBest)
                _badge('BEST', _blue, Colors.white),
            ],
          ),

          const SizedBox(height: 8),

          /// 🔹 Price Section
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '\$${req.price.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: priceColor,
                  height: 1,
                ),
              ),
              const SizedBox(width: 5),

              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  isExact
                      ? '✓ Exact match'
                      : req.price < myFare
                      ? '▼ Below offer'
                      : '▲ Above offer',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: isExact
                        ? _green.withOpacity(0.7)
                        : t2, // ✅ replaced _textThird
                  ),
                ),
              ),
            ],
          ),

          const Spacer(),

          /// 🔹 Accept Button
          GestureDetector(
            onTap: _awaitingConfirm ? null : () => _acceptRequest(req),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 30,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _awaitingConfirm
                    ? divider.withOpacity(0.3) // ✅ disabled state
                    : btnBg,
                borderRadius: BorderRadius.circular(10),
                boxShadow: _awaitingConfirm
                    ? []
                    : [
                  BoxShadow(
                    color: accent.withOpacity(0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  _awaitingConfirm ? 'Confirming…' : 'ACCEPT',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: _awaitingConfirm ? t2 : btnFg,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  ///
  Widget _driverAvatar(DriverRequest req, Color accent) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: card, // ✅ adaptive background (was _surface3)
        border: Border.all(
          color: accent.withOpacity(0.5), // keep your accent logic
          width: 1.5,
        ),
      ),
      child: req.avatarUrl != null
          ? ClipOval(
        child: Image.network(
          req.avatarUrl!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _avatarInitial(req, accent),
        ),
      )
          : _avatarInitial(req, accent),
    );
  }

  Widget _avatarInitial(DriverRequest req, Color accent) {
    final theme = Theme.of(context);
    final t1    = theme.colorScheme.onSurface;

    final screenWidth = MediaQuery.of(context).size.width;

    // ✅ Responsive font size
    double fontSize = screenWidth * 0.035;
    if (fontSize < 12) fontSize = 12;
    if (fontSize > 16) fontSize = 16;

    return Center(
      child: Text(
        (req.driverName?.isNotEmpty == true
            ? req.driverName![0]
            : 'D')
            .toUpperCase(),
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: accent, // keep accent priority
        ),
      ),
    );
  }

  Widget _badge(String label, Color bg, Color fg) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;

    // ✅ Responsive font size
    double fontSize = screenWidth * 0.022;
    if (fontSize < 7) fontSize = 7;
    if (fontSize > 9) fontSize = 9;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg, // keep your dynamic color (EXACT / BEST)
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.25)
                : Colors.black.withOpacity(0.08), // ✅ adaptive shadow
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          color: fg, // keep your foreground logic
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  //  BOTTOM SHEET
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildBottomSheet(ScrollController sc) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;

    return Container(
      decoration: BoxDecoration(
        color: card, // ✅ use card instead of bg
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.5)
                : Colors.black.withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          /// 🔹 Drag Handle
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: divider, // ✅ fixed visibility
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),

          /// 🔹 Content
          Expanded(
            child: ListView(
              controller: sc,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                const SizedBox(height: 4),
                _buildRouteSummaryCard(),
                const SizedBox(height: 10),
                _buildRideRequestCard(),
                const SizedBox(height: 10),
              ],
            ),
          ),

          /// 🔹 Bottom Button
          Padding(
            padding: EdgeInsets.fromLTRB(
              14,
              0,
              14,
              MediaQuery.of(context).padding.bottom + 14,
            ),
            child: _buildCancelButton(),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteSummaryCard() {
    final theme   = Theme.of(context);
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.6);

    final trafficDiffers = _durationInTraffic != _duration;

    return _card(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _statChip(
                  icon: Icons.straighten_rounded,
                  label: 'Distance',
                  value: _distance,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statChip(
                  icon: Icons.access_time_rounded,
                  label: 'Est. Time',
                  value: _duration,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statChip(
                  icon: Icons.traffic_rounded,
                  label: 'In Traffic',
                  value: _durationInTraffic,
                  highlight: trafficDiffers,
                ),
              ),
            ],
          ),

          if (!_directionsLoaded) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _green,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Fetching route…',
                  style: TextStyle(fontSize: 11, color: t2),
                ),
              ],
            ),
          ],

          const SizedBox(height: 14),
          _divider(),
          const SizedBox(height: 12),

          /// Pickup
          Row(
            children: [
              _stopDot(_green),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.pickupAddress,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: t1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          Row(
            children: [
              const SizedBox(width: 4),
              Container(width: 2, height: 14, color: divider),
            ],
          ),

          /// Destination
          Row(
            children: [
              _stopDot(_red),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.destinationAddress,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: t1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statChip({
    required IconData icon,
    required String label,
    required String value,
    bool highlight = false,
  }) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.6);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: highlight
            ? _amber.withOpacity(0.08)
            : card.withOpacity(0.7), // ✅ adaptive
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlight
              ? _amber.withOpacity(0.3)
              : divider, // ✅ theme border
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 11,
                color: highlight ? _amber : t2,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: highlight ? _amber : t2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: highlight ? _amber : t1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRideRequestCard() {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.6);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          /// 🔹 Header
          Row(
            children: [
              Text(
                'Your Request',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: t1, // ✅ adaptive
                ),
              ),
              const Spacer(),

              /// 🔹 Live Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(color: _green.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _pulseAnim,
                      builder: (_, __) => Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: _green.withOpacity(
                            0.5 + _pulseAnim.value * 0.5,
                          ),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'Live',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _green,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          /// 🔹 Vehicle Row
          Row(
            children: [
              if (widget.vehicleImage != null)
                Container(
                  width: 66,
                  height: 44,
                  decoration: BoxDecoration(
                    color: card, // ✅ adaptive (was _surface2)
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: divider), // ✅ theme border
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.asset(
                      widget.vehicleImage!,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),

              const SizedBox(width: 12),

              /// Vehicle Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.vehicleTitle ??
                          widget.selectedRide.toUpperCase(),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: t1, // ✅ adaptive
                      ),
                    ),
                    if (widget.vehicleSeats != null)
                      Text(
                        widget.vehicleSeats!,
                        style: TextStyle(
                          fontSize: 11,
                          color: t2, // ✅ secondary
                        ),
                      ),
                  ],
                ),
              ),

              /// Price
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'J\$${widget.offeredFare?.toStringAsFixed(0) ?? '--'}',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: _green,
                      height: 1,
                    ),
                  ),
                  Text(
                    'Your offer',
                    style: TextStyle(
                      fontSize: 10,
                      color: t2, // ✅ adaptive
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 14),
          _divider(),
          const SizedBox(height: 14),

          /// 🔹 Details Row
          Row(
            children: [
              Expanded(
                child: _detailTile(
                  icon: Icons.tune_rounded,
                  label: 'Fare Range',
                  value:
                  'J\$${widget.minFare?.toStringAsFixed(0) ?? '--'} – J\$${widget.maxFare?.toStringAsFixed(0) ?? '--'}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _detailTile(
                  icon: widget.paymentMethod == 'cash'
                      ? Icons.money_rounded
                      : Icons.phone_iphone_rounded,
                  label: 'Payment',
                  value: (widget.paymentMethod ?? 'Cash').toUpperCase(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _detailTile(
                  icon: Icons.route_rounded,
                  label: 'Distance',
                  value: _distance,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);
    final t1    = theme.colorScheme.onSurface;
    final t2    = theme.colorScheme.onSurface.withOpacity(0.6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 11, color: t2), // ✅ adaptive
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(fontSize: 10, color: t2),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: t1, // ✅ adaptive
          ),
        ),
      ],
    );
  }

  Widget _buildCancelButton() {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.6);

    return GestureDetector(
      onTap: _awaitingConfirm ? null : _cancelSearch,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 50,
        decoration: BoxDecoration(
          color: _awaitingConfirm
              ? card.withOpacity(0.6) // ✅ disabled bg
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _awaitingConfirm
                ? divider
                : divider.withOpacity(0.7), // ✅ adaptive border
          ),
        ),
        child: Center(
          child: Text(
            'Cancel Ride',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: t2, // ✅ adaptive text
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConfirmOverlay() {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.6);

    return Container(
      color: Colors.black.withOpacity(
        theme.brightness == Brightness.dark ? 0.7 : 0.5,
      ), // ✅ adaptive overlay
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.8, end: 1.0),
          duration: const Duration(milliseconds: 350),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            width: 280,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
            decoration: BoxDecoration(
              color: card, // ✅ adaptive background
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: _green.withOpacity(0.2)),
              boxShadow: [
                BoxShadow(
                  color: theme.brightness == Brightness.dark
                      ? Colors.black.withOpacity(0.6)
                      : Colors.black.withOpacity(0.1),
                  blurRadius: 40,
                ),
                BoxShadow(
                  color: _green.withOpacity(0.08),
                  blurRadius: 60,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: const AlwaysStoppedAnimation(_green),
                    backgroundColor: divider, // ✅ adaptive
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Confirming your ride…',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: t1, // ✅ adaptive
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Please wait a moment',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: t2, // ✅ adaptive
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: card, // ✅ adaptive
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: divider), // ✅ theme border
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.25)
                : Colors.black.withOpacity(0.06),
            blurRadius: 12,
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _divider() {
    final theme = Theme.of(context);
    return Divider(
      height: 1,
      color: theme.dividerColor, // ✅ adaptive
    );
  }

  Widget _stopDot(Color color) {
    final theme = Theme.of(context);

    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(
              theme.brightness == Brightness.dark ? 0.5 : 0.3,
            ),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  ALL DRIVER REQUESTS SHEET
// ═══════════════════════════════════════════════════════════════════════════
class _AllDriverRequestsSheet extends StatefulWidget {
  final List<DriverRequest> requests;
  final double offeredFare;
  final bool awaitingConfirm;
  final Function(DriverRequest) onAccept;

  const _AllDriverRequestsSheet({
    required this.requests,
    required this.offeredFare,
    required this.awaitingConfirm,
    required this.onAccept,
  });

  @override
  State<_AllDriverRequestsSheet> createState() =>
      _AllDriverRequestsSheetState();
}

class _AllDriverRequestsSheetState extends State<_AllDriverRequestsSheet> {
  String _sort = 'price'; // 'price' | 'rating'

  List<DriverRequest> get _sorted {
    final list = List<DriverRequest>.from(widget.requests);
    if (_sort == 'rating') {
      list.sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));
    } else {
      list.sort((a, b) => a.price.compareTo(b.price));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.6);

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: card, // ✅ was _surface
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.brightness == Brightness.dark
                ? Colors.black.withOpacity(0.5)
                : Colors.black.withOpacity(0.08),
            blurRadius: 24,
            offset: const Offset(0, -4),
          ),
        ],
      ),

      child: Column(
        children: [
          /// ── Handle ──
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: divider, // ✅ was _surface3
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          /// ── Header ──
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
            child: Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Driver Offers',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: t1, // ✅ adaptive
                      ),
                    ),
                    Text(
                      '${widget.requests.length} response${widget.requests.length != 1 ? 's' : ''} · your offer \$${widget.offeredFare.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: t2, // ✅ adaptive
                      ),
                    ),
                  ],
                ),
                const Spacer(),

                /// 🔹 Close Button
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: card, // ✅ was _surface2
                      shape: BoxShape.circle,
                      border: Border.all(color: divider),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: t2, // ✅ adaptive
                    ),
                  ),
                ),
              ],
            ),
          ),

          /// ── Sort Chips ──
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
            child: Row(
              children: [
                Text(
                  'Sort by:',
                  style: TextStyle(
                    fontSize: 12,
                    color: t2, // ✅ adaptive
                  ),
                ),
                const SizedBox(width: 10),

                _SortChip(
                  label: 'Lowest price',
                  active: _sort == 'price',
                  onTap: () => setState(() => _sort = 'price'),
                ),

                const SizedBox(width: 8),

                _SortChip(
                  label: 'Top rated',
                  active: _sort == 'rating',
                  onTap: () => setState(() => _sort = 'rating'),
                ),
              ],
            ),
          ),

          /// Divider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Divider(height: 1, color: divider), // ✅ was _border
          ),

          /// ── List ──
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 32),
              itemCount: _sorted.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _DriverOfferCard(
                req: _sorted[i],
                index: i,
                offeredFare: widget.offeredFare,
                awaitingConfirm: widget.awaitingConfirm,
                onAccept: widget.onAccept,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sort chip ──────────────────────────────────────────────────────────────
class _SortChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SortChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.6);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? _green.withOpacity(0.15)
              : card, // ✅ was _surface2
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: active
                ? _green.withOpacity(0.5)
                : divider, // ✅ was _borderLight
          ),
          boxShadow: active
              ? [
            BoxShadow(
              color: _green.withOpacity(0.2),
              blurRadius: 6,
            ),
          ]
              : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active
                ? _green
                : t2, // ✅ was _textSecond
          ),
        ),
      ),
    );
  }
}

// ── Full driver offer card (vertical list) ─────────────────────────────────
class _DriverOfferCard extends StatefulWidget {
  final DriverRequest req;
  final int index;
  final double offeredFare;
  final bool awaitingConfirm;
  final Function(DriverRequest) onAccept;

  const _DriverOfferCard({
    required this.req,
    required this.index,
    required this.offeredFare,
    required this.awaitingConfirm,
    required this.onAccept,
  });

  @override
  State<_DriverOfferCard> createState() => _DriverOfferCardState();
}

class _DriverOfferCardState extends State<_DriverOfferCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.97,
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
    final myFare = widget.offeredFare;
    final isExact = (widget.req.price - myFare).abs() < 0.01;
    final isBest = widget.index == 0 && !isExact && widget.req.price <= myFare;
    final isAbove = widget.req.price > myFare;

    final Color accent = isExact
        ? _green
        : isBest
        ? _blue
        : _textSecond;
    final Color priceColor = isExact
        ? _green
        : isBest
        ? _blue
        : _textPrimary;
    final Color btnBg = isExact
        ? _green
        : isBest
        ? _blue
        : _surface3;
    final Color btnFg = isExact || isBest ? Colors.white : _textPrimary;

    return GestureDetector(
      onTapDown: (_) => _pressCtrl.reverse(),
      onTapUp: (_) => _pressCtrl.forward(),
      onTapCancel: () => _pressCtrl.forward(),
      child: ScaleTransition(
        scale: _pressCtrl,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isExact
                ? _green.withOpacity(0.07)
                : isBest
                ? _blue.withOpacity(0.05)
                : _surface2,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isExact
                  ? _green.withOpacity(0.6)
                  : isBest
                  ? _blue.withOpacity(0.4)
                  : _border,
              width: isExact || isBest ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withOpacity(
                  isExact
                      ? 0.18
                      : isBest
                      ? 0.1
                      : 0,
                ),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              // ── Top row: avatar + info + price ──
              Row(
                children: [
                  // Avatar
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _surface3,
                      border: Border.all(
                        color: accent.withOpacity(0.5),
                        width: 1.5,
                      ),
                    ),
                    child: widget.req.avatarUrl != null
                        ? ClipOval(
                      child: Image.network(
                        widget.req.avatarUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            _initial(widget.req, accent),
                      ),
                    )
                        : _initial(widget.req, accent),
                  ),
                  const SizedBox(width: 12),

                  // Name + rating + badge
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                widget.req.driverName ?? 'Driver',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: _textPrimary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isExact) ...[
                              const SizedBox(width: 6),
                              _pill('EXACT MATCH', _green, Colors.black),
                            ] else if (isBest) ...[
                              const SizedBox(width: 6),
                              _pill('BEST OFFER', _blue, Colors.white),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (widget.req.rating != null)
                          Row(
                            children: [
                              ...List.generate(5, (i) {
                                return Icon(
                                  i < (widget.req.rating ?? 0).floor()
                                      ? Icons.star_rounded
                                      : i < (widget.req.rating ?? 0)
                                      ? Icons.star_half_rounded
                                      : Icons.star_outline_rounded,
                                  size: 12,
                                  color: _amber,
                                );
                              }),
                              const SizedBox(width: 4),
                              Text(
                                widget.req.rating!.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: _textSecond,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),

                  // Price block
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '\$${widget.req.price.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: priceColor,
                          height: 1,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isExact
                                ? Icons.check_circle_rounded
                                : isAbove
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_downward_rounded,
                            size: 10,
                            color: isExact
                                ? _green
                                : isAbove
                                ? _red
                                : _green,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            isExact
                                ? 'Exact match'
                                : isAbove
                                ? '+\$${(widget.req.price - myFare).toStringAsFixed(0)} above'
                                : '-\$${(myFare - widget.req.price).toStringAsFixed(0)} below',
                            style: TextStyle(
                              fontSize: 10,
                              color: isExact
                                  ? _green.withOpacity(0.7)
                                  : _textThird,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 14),
              const Divider(height: 1, color: _border),
              const SizedBox(height: 12),

              // ── Accept button ──
              GestureDetector(
                onTap: widget.awaitingConfirm
                    ? null
                    : () => widget.onAccept(widget.req),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 44,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: widget.awaitingConfirm ? _surface3 : btnBg,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: widget.awaitingConfirm
                        ? []
                        : [
                      BoxShadow(
                        color: accent.withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: widget.awaitingConfirm
                        ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _textThird,
                      ),
                    )
                        : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isExact
                              ? Icons.check_circle_outline_rounded
                              : Icons.send_rounded,
                          color: btnFg,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isExact
                              ? 'Accept Ride · \$${widget.req.price.toStringAsFixed(0)}'
                              : 'Accept Offer · \$${widget.req.price.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: btnFg,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _initial(DriverRequest req, Color accent) => Center(
    child: Text(
      (req.driverName?.isNotEmpty == true ? req.driverName![0] : 'D')
          .toUpperCase(),
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: accent,
      ),
    ),
  );

  Widget _pill(String label, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 8,
        fontWeight: FontWeight.w900,
        color: fg,
        letterSpacing: 0.5,
      ),
    ),
  );
}
