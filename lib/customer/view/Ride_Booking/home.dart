// where_to_screen.dart — InDrive-style ride booking screen
// UPDATED: Full dark/light theme + current location pin + MediaQuery responsive
// Snake polyline animation: bright head window slides pickup→drop

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:dio/dio.dart';
import 'package:onpick/customer/controller/ride/controller/FareEstimateController.dart';
import 'package:onpick/customer/controller/ride/controller/user_address_controller.dart';
import 'package:onpick/customer/controller/ride/controller/whare_to_controller.dart';
import 'package:onpick/customer/view/Ride_Booking/FareBreakdownBottomSheet.dart';
import 'package:onpick/customer/view/Ride_Booking/map_picker.dart';
import 'package:onpick/customer/view/Ride_Booking/riderSearchingScreen.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/services/places_services.dart';
import 'package:onpick/shared/sockets/user_sockets.dart';
import 'package:onpick/utils/toast.dart';

// ─────────────────────────────────────────────────────────────────────────────
// RESPONSIVE HELPER
// ─────────────────────────────────────────────────────────────────────────────
class _R {
  final double w, h, top, bot;
  const _R({
    required this.w,
    required this.h,
    required this.top,
    required this.bot,
  });

  /// Horizontal padding
  double get hp => w * 0.042;

  /// Search card top offset (below FAB)
  double get cardTop => h * 0.072;

  /// FAB button size
  double get fabSize => w * 0.10;

  /// Primary button height
  double get btnH => h * 0.062;

  /// CTA / confirm button height
  double get ctaH => h * 0.068;

  /// Fare step button size (large circle)
  double get stepBtn => w * 0.165;

  /// Address chip / current-loc chip height
  double get chipH => h * 0.061;

  /// Vehicle row height
  double get vehicleRowH => h * 0.095;

  /// Card border radius
  double get radius => w * 0.035;

  static _R of(BuildContext ctx) {
    final mq = MediaQuery.of(ctx);
    return _R(
      w: mq.size.width,
      h: mq.size.height,
      top: mq.padding.top,
      bot: mq.padding.bottom,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// THEME SYSTEM
// ─────────────────────────────────────────────────────────────────────────────
class AppTheme {
  final bool isDark;
  const AppTheme._(this.isDark);

  static AppTheme of(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return AppTheme._(brightness == Brightness.dark);
  }

  Color get bg => isDark ? const Color(0xFF0F1012) : const Color(0xFFF2F3F5);
  Color get sheet => isDark ? const Color(0xFF161719) : const Color(0xFFFFFFFF);
  Color get card => isDark ? const Color(0xFF1C1E21) : const Color(0xFFF7F8FA);
  Color get surface =>
      isDark ? const Color(0xFF222428) : const Color(0xFFF0F1F3);
  Color get surface2 =>
      isDark ? const Color(0xFF292C31) : const Color(0xFFE8EAED);
  Color get divider =>
      isDark ? const Color(0xFF2A2D32) : const Color(0xFFE0E2E6);
  Color get stroke =>
      isDark ? const Color(0xFF32363D) : const Color(0xFFD0D3D9);
  Color get amber => const Color(0xFFFFA500);
  Color get red => const Color(0xFFD94040);
  Color get green => const Color(0xFF1E9B5E);
  Color get blue => const Color(0xFF4A90D9);
  Color get t1 => isDark ? const Color(0xFFE8EAED) : const Color(0xFF1A1C1F);
  Color get t2 => isDark ? const Color(0xFF8E9199) : const Color(0xFF5A5D66);
  Color get t3 => isDark ? const Color(0xFF555961) : const Color(0xFF9A9DA6);
  String get mapStyleAsset =>
      isDark ? 'assets/dark_map.json' : 'assets/light_map.json';
  SystemUiOverlayStyle get systemOverlay =>
      isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
  Color get fasterBg =>
      isDark ? const Color(0xFF1A3A8A) : const Color(0xFFDEEAFF);
  Color get fasterFg =>
      isDark ? const Color(0xFF5B9BFF) : const Color(0xFF1A55C8);
  Color get locChipBg =>
      isDark ? const Color(0xFF0F2640) : const Color(0xFFE6F1FB);
  Color get locChipBgPressed =>
      isDark ? const Color(0xFF1A3A5C) : const Color(0xFFCCE3F6);
}

// ─────────────────────────────────────────────────────────────────────────────
// CONSTANTS
// ─────────────────────────────────────────────────────────────────────────────
const String _kMapsKey = ApiServices.googleMapsApiKey;
const List<String> _kTypes = ['home', 'office', 'other'];

IconData _typeIcon(String t) {
  if (t == 'home') return Icons.home_rounded;
  if (t == 'office') return Icons.work_rounded;
  return Icons.place_rounded;
}

String _typeLabel(String t) {
  if (t == 'home') return 'Home';
  if (t == 'office') return 'Office';
  return 'Other';
}

Color _typeColor(String t, AppTheme th) {
  if (t == 'home') return th.amber;
  if (t == 'office') return th.blue;
  return th.green;
}

const _kVehicleMeta = <String, Map<String, String>>{
  'mini': {'title': 'Mini', 'seats': '3 Seats'},
  'sedan': {'title': 'Sedan', 'seats': '4 Seats'},
  'suv': {'title': 'SUV', 'seats': '6 Seats'},
  'luxury': {'title': 'Luxury', 'seats': '4 Seats'},
};

String _vehicleAsset(String t) {
  switch (t) {
    case 'suv':
      return 'assets/vehicles/suv.png';
    case 'luxury':
      return 'assets/vehicles/premium.png';
    case 'sedan':
      return 'assets/vehicles/sedan.png';
    default:
      return 'assets/vehicles/mini.png';
  }
}

Widget _vehicleWidget(String t, {double size = 80, Color? tint}) =>
    Image.asset(
      _vehicleAsset(t),
      width: size * 1.5,
      height: size,
      fit: BoxFit.contain,
      color: tint,
      colorBlendMode: BlendMode.srcIn,
      errorBuilder: (_, __, ___) => Icon(
        Icons.directions_car_rounded,
        color: tint ?? const Color(0xFFFFA500),
        size: size * .8,
      ),
    );

enum _Stage { whereTo, chooseRide, fareOffer }

const _snapWT = [0.32, 0.55];
const _snapCR = [0.44, 0.72];
const _snapFO = [0.52, 0.90];

// ─────────────────────────────────────────────────────────────────────────────
// MAIN SCREEN
// ─────────────────────────────────────────────────────────────────────────────
class InDriveSingleScreen extends StatefulWidget {
  const InDriveSingleScreen({super.key});
  @override
  State<InDriveSingleScreen> createState() => _ScreenState();
}

class _ScreenState extends State<InDriveSingleScreen>
    with TickerProviderStateMixin {
  final _loc = Get.put(LocationController());
  final _fareCtrl = Get.put(FareEstimationController());
  final _sock = UserSocketService();

  _Stage _stage = _Stage.whereTo;

  GoogleMapController? _mapCtrl;
  Set<Polyline> _polylines = {};
  Set<Marker> _markers = {};
  String? _mapStyle;
  bool _routeLoading = false;
  String _dist = '', _dur = '';

  // ── Snake animation ──────────────────────────────────────────────────────
  List<LatLng> _fullRoute = [];
  Timer? _polylineTimer;
  int _snakeHead = 0;
  static const int _snakeWindow = 22;

  // ── Current location pin ─────────────────────────────────────────────────
  BitmapDescriptor? _locationPinIcon;

  final _pkCtrl = TextEditingController();
  final _drCtrl = TextEditingController();
  final _pkFocus = FocusNode();
  final _drFocus = FocusNode();
  List _sugg = [];
  bool _suggLoading = false;
  bool _pkActive = true;

  List<Map<String, dynamic>> _rides = [];
  bool _ridesLoading = false;
  String? _ridesErr;
  double _totalDist = 0;
  int _totalDur = 0;
  Map<String, dynamic>? _selected;

  double _fare = 0, _minFare = 0, _maxFare = 0, _estFare = 0;
  String _payment = 'cash';
  bool _booking = false;
  final _notesCtrl = TextEditingController();

  Map<String, List<UserAddress>> _addrMap = {};
  bool _addrLoading = false;

  late DraggableScrollableController _sheetCtrl;
  LatLng? _gps;

  List<Map<String, dynamic>> _recentLocations = [];
  bool _recentLoading = false;

  @override
  void initState() {
    super.initState();
    _loadAddresses();
    _loadRecentLocations();
    _buildLocationPin();

    _pkCtrl.text = _loc.pickupAddress.value;
    _drCtrl.text = _loc.dropAddress.value;

    ever(_loc.pickupAddress, (v) {
      if (mounted) _pkCtrl.text = v;
    });
    ever(_loc.dropAddress, (v) {
      if (mounted) _drCtrl.text = v;
    });

    _pkFocus.addListener(() {
      if (_pkFocus.hasFocus) setState(() => _pkActive = true);
    });
    _drFocus.addListener(() {
      if (_drFocus.hasFocus) setState(() => _pkActive = false);
    });

    _sheetCtrl = DraggableScrollableController();

    if (_loc.pickupLatLng.value == null) {
      _initGPS();
    } else {
      _getGpsForMap();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initMapStyle();
  }

  // ── Build custom InDrive-style location pin ──────────────────────────────
  Future<void> _buildLocationPin() async {
    const double size = 120;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, size, size));
    final paint = Paint()..isAntiAlias = true;

    // Outer amber pulse ring
    paint
      ..color = const Color(0xFFFFA500).withOpacity(0.22)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(60, 60), 52, paint);

    // Mid amber ring (slightly more opaque)
    paint.color = const Color(0xFFFFA500).withOpacity(0.15);
    canvas.drawCircle(const Offset(60, 60), 44, paint);

    // Drop shadow
    paint
      ..color = Colors.black.withOpacity(0.20)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(const Offset(60, 65), 28, paint);

    // White border circle
    paint
      ..maskFilter = null
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(60, 60), 34, paint);

    // Amber inner fill
    paint.color = const Color(0xFFFFA500);
    canvas.drawCircle(const Offset(60, 60), 26, paint);

    // White center dot
    paint.color = Colors.white;
    canvas.drawCircle(const Offset(60, 60), 9, paint);

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);

    if (mounted && bytes != null) {
      setState(() {
        _locationPinIcon =
            BitmapDescriptor.fromBytes(bytes.buffer.asUint8List());
      });
    }
  }

  Future<void> _loadRecentLocations() async {
    setState(() => _recentLoading = true);
    try {
      final customerId = AppConfig.pref.getString("user_id") ?? '';
      final res = await AppConfig.get(
        ApiServices.auth,
        "/api/v1/ride/requests/recent-locations/$customerId?type=pickup",
      );
      final data = res.data["data"] as List;
      if (mounted) {
        setState(() {
          _recentLocations = data
              .map<Map<String, dynamic>>(
                (e) => {
              'address': e['address'] as String,
              'lat':
              (e['location']['coordinates'][1] as num).toDouble(),
              'lng':
              (e['location']['coordinates'][0] as num).toDouble(),
              'usedAt': e['usedAt'] as String? ?? '',
            },
          )
              .toList();
        });
      }
    } catch (e) {
      debugPrint('Recent locations error: $e');
    } finally {
      if (mounted) setState(() => _recentLoading = false);
    }
  }

  // ── GPS init — sets pickup address AND moves map camera ──────────────────
  Future<void> _initGPS() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) return;

      final p = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final ll = LatLng(p.latitude, p.longitude);

      if (mounted) {
        setState(() => _gps = ll);
        // Immediately move map camera to real GPS location
        _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(ll, 15));
        _updateMyLocationMarker(ll);
      }

      if (_loc.pickupLatLng.value == null) {
        try {
          final r = await Dio().get(
            'https://maps.googleapis.com/maps/api/geocode/json',
            queryParameters: {
              'latlng': '${ll.latitude},${ll.longitude}',
              'key': _kMapsKey,
            },
          );
          final results = r.data['results'] as List;
          final label = results.isNotEmpty
              ? results[0]['formatted_address'] as String
              : '${ll.latitude.toStringAsFixed(5)}, ${ll.longitude.toStringAsFixed(5)}';
          if (mounted) _loc.setPickup(label, ll);
        } catch (_) {
          if (mounted) _loc.setPickup('Current location', ll);
        }
      }
    } catch (_) {}
  }

  // ── Just get GPS for map camera (when pickup already set) ────────────────
  Future<void> _getGpsForMap() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final ll = LatLng(p.latitude, p.longitude);
      if (mounted) {
        setState(() => _gps = ll);
        _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(ll, 15));
        _updateMyLocationMarker(ll);
      }
    } catch (_) {}
  }

  // ── Update the "my location" marker on the map ───────────────────────────
  void _updateMyLocationMarker(LatLng ll) {
    if (!mounted) return;
    final icon = _locationPinIcon ?? BitmapDescriptor.defaultMarker;
    setState(() {
      // Keep pickup/drop markers if they exist, replace only my-location
      _markers = {
        ..._markers.where((m) => m.markerId.value != 'my_location'),
        Marker(
          markerId: const MarkerId('my_location'),
          position: ll,
          icon: icon,
          anchor: const Offset(0.5, 0.5),
          zIndex: 3,
          flat: true,
          infoWindow: const InfoWindow(title: 'You are here',),
        ),
      };
    });
  }

  @override
  void dispose() {
    _polylineTimer?.cancel();
    _mapCtrl?.dispose();
    _pkCtrl.dispose();
    _drCtrl.dispose();
    _notesCtrl.dispose();
    _pkFocus.dispose();
    _drFocus.dispose();
    _sheetCtrl.dispose();
    super.dispose();
  }

  List<double> get _snaps {
    switch (_stage) {
      case _Stage.whereTo:
        return _snapWT;
      case _Stage.chooseRide:
        return _snapCR;
      case _Stage.fareOffer:
        return _snapFO;
    }
  }

  Future<void> _initMapStyle() async {
    final th = AppTheme.of(context);
    try {
      final style =
      await DefaultAssetBundle.of(context).loadString(th.mapStyleAsset);
      if (mounted) {
        setState(() => _mapStyle = style);
        _mapCtrl?.setMapStyle(style);
      }
    } catch (_) {
      if (mounted) setState(() => _mapStyle = null);
      _mapCtrl?.setMapStyle(null);
    }
  }

  Future<void> _loadAddresses() async {
    setState(() => _addrLoading = true);
    try {
      final list = await UserAddressService.getAddresses();
      final map = <String, List<UserAddress>>{};
      for (final a in list) map.putIfAbsent(a.type, () => []).add(a);
      if (mounted) setState(() => _addrMap = map);
    } catch (_) {}
    if (mounted) setState(() => _addrLoading = false);
  }

  void _onChipTap(String type) {
    final list = _addrMap[type] ?? [];
    if (list.isEmpty) {
      _openAddSheet(type);
    } else {
      _openSelectorSheet(type, list);
    }
  }

  bool _locFilling = false;

  Future<void> _useCurrentLocation() async {
    if (_locFilling) return;
    HapticFeedback.selectionClick();
    setState(() => _locFilling = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        if (mounted) setState(() => _locFilling = false);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final ll = LatLng(pos.latitude, pos.longitude);

      if (mounted) {
        setState(() => _gps = ll);
        _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(ll, 15));
        _updateMyLocationMarker(ll);
      }

      final r = await Dio().get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {
          'latlng': '${ll.latitude},${ll.longitude}',
          'key': _kMapsKey,
        },
      );
      final results = r.data['results'] as List;
      final label = results.isNotEmpty
          ? results[0]['formatted_address'] as String
          : '${ll.latitude.toStringAsFixed(5)}, ${ll.longitude.toStringAsFixed(5)}';

      if (mounted) {
        if (_pkActive) {
          _loc.setPickup(label, ll);
        } else {
          _loc.setDrop(label, ll);
        }
        setState(() {
          _sugg = [];
          _locFilling = false;
        });
        FocusScope.of(context).unfocus();
        HapticFeedback.lightImpact();
      }
    } catch (_) {
      if (mounted) setState(() => _locFilling = false);
    }
  }

  void _fillFromAddress(UserAddress a) {
    HapticFeedback.selectionClick();
    final ll = LatLng(a.latitude, a.longitude);
    final lbl = '${a.line1}, ${a.city}';
    if (_pkActive)
      _loc.setPickup(lbl, ll);
    else
      _loc.setDrop(lbl, ll);
    setState(() => _sugg = []);
    FocusScope.of(context).unfocus();
  }

  void _openSelectorSheet(String type, List<UserAddress> list) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SelectorSheet(
        type: type,
        addresses: list,
        onSelect: (a) {
          Navigator.pop(context);
          _fillFromAddress(a);
        },
        onAddNew: () {
          Navigator.pop(context);
          _openAddSheet(type);
        },
      ),
    );
  }

  void _openAddSheet(String type) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddAddressSheet(type: type, onSaved: _loadAddresses),
    );
  }

  Future<void> _search(String query, bool isPickup) async {
    if (query.length < 2) {
      setState(() => _sugg = []);
      return;
    }
    _pkActive = isPickup;
    setState(() => _suggLoading = true);
    _sugg = await PlacesService.getSuggestions(query);
    if (mounted) setState(() => _suggLoading = false);
  }

  Future<void> _selectPlace(String id, String desc) async {
    final d = await PlacesService.getPlaceDetails(id);
    final l = d['geometry']['location'];
    final ll = LatLng(l['lat'], l['lng']);
    _pkActive ? _loc.setPickup(desc, ll) : _loc.setDrop(desc, ll);
    setState(() => _sugg = []);
    FocusScope.of(context).unfocus();
  }

  // ── Snake polyline animation ─────────────────────────────────────────────
  void _animatePolyline(List<LatLng> points) {
    _polylineTimer?.cancel();
    _fullRoute = points;
    _snakeHead = 0;
    final total = points.length;
    final step = (total / 44).ceil().clamp(1, 8);

    setState(() {
      _polylines = {
        Polyline(
          polylineId: const PolylineId('route_ghost'),
          points: _fullRoute,
          color: const Color(0xFFFFA500).withOpacity(0.12),
          width: 5,
          patterns: [PatternItem.dash(10), PatternItem.gap(6)],
        ),
      };
    });

    _polylineTimer = Timer.periodic(const Duration(milliseconds: 16), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _snakeHead = (_snakeHead + step).clamp(0, total + _snakeWindow);
      final tail = (_snakeHead - _snakeWindow).clamp(0, total);
      final head = _snakeHead.clamp(0, total);

      setState(() {
        _polylines = {
          Polyline(
            polylineId: const PolylineId('route_ghost'),
            points: _fullRoute,
            color: const Color(0xFFFFA500).withOpacity(0.12),
            width: 5,
            patterns: [PatternItem.dash(10), PatternItem.gap(6)],
          ),
          if (tail > 1)
            Polyline(
              polylineId: const PolylineId('route_trail'),
              points: _fullRoute.sublist(0, tail),
              color: const Color(0xFFFFA500).withOpacity(0.30),
              width: 5,
              startCap: Cap.roundCap,
              endCap: Cap.roundCap,
              jointType: JointType.round,
            ),
          if (head > tail)
            Polyline(
              polylineId: const PolylineId('route_head'),
              points: _fullRoute.sublist(tail, head),
              color: const Color(0xFFFFA500),
              width: 5,
              startCap: Cap.roundCap,
              endCap: Cap.roundCap,
              jointType: JointType.round,
            ),
        };
      });

      if (_snakeHead >= total + _snakeWindow) {
        timer.cancel();
        _polylineTimer = null;
        if (mounted) {
          setState(() {
            _polylines = {
              Polyline(
                polylineId: const PolylineId('route'),
                points: _fullRoute,
                color: const Color(0xFFFFA500),
                width: 5,
                startCap: Cap.roundCap,
                endCap: Cap.roundCap,
                jointType: JointType.round,
              ),
            };
          });
        }
      }
    });
  }

  Future<void> _loadRoute() async {
    setState(() => _routeLoading = true);
    try {
      final res = await Dio().get(
        'https://maps.googleapis.com/maps/api/directions/json',
        queryParameters: {
          'origin':
          '${_loc.pickupLatLng.value!.latitude},${_loc.pickupLatLng.value!.longitude}',
          'destination':
          '${_loc.dropLatLng.value!.latitude},${_loc.dropLatLng.value!.longitude}',
          'key': _kMapsKey,
        },
      );
      final route = res.data['routes'][0];
      final leg = route['legs'][0];
      final routePoints = _decodePoly(route['overview_polyline']['points']);

      final icon = _locationPinIcon ?? BitmapDescriptor.defaultMarker;

      setState(() {
        _dist = leg['distance']['text'];
        _dur = leg['duration']['text'];
        _markers = {
          // Keep current location marker
          if (_gps != null)
            Marker(
              markerId: const MarkerId('my_location'),
              position: _gps!,
              icon: icon,
              anchor: const Offset(0.5, 0.5),
              zIndex: 3,
              flat: true,
            ),
          Marker(
            markerId: const MarkerId('pickup'),
            position: _loc.pickupLatLng.value!,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueGreen,
            ),
            infoWindow: InfoWindow(
              title: 'Pickup',
              snippet: _loc.pickupAddress.value,
            ),
          ),
          Marker(
            markerId: const MarkerId('drop'),
            position: _loc.dropLatLng.value!,
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed,
            ),
            infoWindow: InfoWindow(
              title: 'Drop',
              snippet: _loc.dropAddress.value,
            ),
          ),
        };
        _routeLoading = false;
      });

      _fitBounds();
      _animatePolyline(routePoints);
    } catch (_) {
      if (mounted) setState(() => _routeLoading = false);
    }
  }

  List<LatLng> _decodePoly(String enc) {
    final pts = <LatLng>[];
    int i = 0, lat = 0, lng = 0;
    while (i < enc.length) {
      int s = 0, r = 0, b;
      do {
        b = enc.codeUnitAt(i++) - 63;
        r |= (b & 0x1f) << s;
        s += 5;
      } while (b >= 0x20);
      lat += (r & 1) != 0 ? ~(r >> 1) : (r >> 1);
      s = 0;
      r = 0;
      do {
        b = enc.codeUnitAt(i++) - 63;
        r |= (b & 0x1f) << s;
        s += 5;
      } while (b >= 0x20);
      lng += (r & 1) != 0 ? ~(r >> 1) : (r >> 1);
      pts.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return pts;
  }

  void _fitBounds() {
    if (_mapCtrl == null) return;
    final a = _loc.pickupLatLng.value!, b = _loc.dropLatLng.value!;
    _mapCtrl!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(
            math.min(a.latitude, b.latitude),
            math.min(a.longitude, b.longitude),
          ),
          northeast: LatLng(
            math.max(a.latitude, b.latitude),
            math.max(a.longitude, b.longitude),
          ),
        ),
        110,
      ),
    );
  }

  Future<void> _fetchFares() async {
    setState(() {
      _ridesLoading = true;
      _ridesErr = null;
    });
    final res = await FareEstimationController.getFareEstimate(
      pickupLatLng: _loc.pickupLatLng.value!,
      destinationLatLng: _loc.dropLatLng.value!,
    );
    if (res['success']) {
      final vs = res['data']['data']['vehicles'] as List;
      if (vs.isNotEmpty) {
        _totalDist = (vs[0]['estimatedFare']['distance'] as num).toDouble();
        _totalDur = vs[0]['estimatedFare']['duration'] as int;
      }
      if (mounted) {
        setState(() {
          _rides = vs.map<Map<String, dynamic>>((v) {
            final t = v['vehicleType'] as String;
            final fare = v['estimatedFare'];
            final meta =
                _kVehicleMeta[t] ??
                    {'title': t.toUpperCase(), 'seats': '4 Seats'};
            return {
              'title': meta['title'],
              'type': t,
              'seats': meta['seats'],
              'price':
              'J\$${FareEstimationController.convertToUSD(fare['finalFare']).toStringAsFixed(2)}',
              'priceINR':
              'J\$${(fare['finalFare'] as num).toStringAsFixed(0)}',
              'time': '$_totalDur min',
              'distance': '${_totalDist.toStringAsFixed(2)} km',
              'duration': '$_totalDur min',
              'estimatedFare': fare,
              'breakdown': v['breakdown'],
              'surge': fare['surgeMultiplier'],
            };
          }).toList();
          _ridesLoading = false;
        });
      }
    } else {
      if (mounted)
        setState(() {
          _ridesLoading = false;
          _ridesErr = res['message'] as String?;
        });
    }
  }

  Future<void> _book() async {
    if (_booking || _selected == null) return;
    setState(() => _booking = true);
    try {
      final res = await FareEstimationController.bookRide(
        vehicleType: _selected!['type'],
        pickupCoordinates: [
          _loc.pickupLatLng.value!.longitude,
          _loc.pickupLatLng.value!.latitude,
        ],
        destinationCoordinates: [
          _loc.dropLatLng.value!.longitude,
          _loc.dropLatLng.value!.latitude,
        ],
        pickupAddress: _loc.pickupAddress.value,
        destinationAddress: _loc.dropAddress.value,
        paymentMethod: _payment,
        customerNotes: _notesCtrl.text,
        fare: _fare,
      );
      if (mounted) {
        final id = res['data']['request']['requestId'] as String;
        await _sock.rideOfferCreate(id, _estFare.toInt());
        await Get.off(
              () => SearchingRiderScreen(
            pickupLatLng: _loc.pickupLatLng.value!,
            destinationLatLng: _loc.dropLatLng.value!,
            pickupAddress: _loc.pickupAddress.value,
            destinationAddress: _loc.dropAddress.value,
            selectedRide: _selected!['type'],
            offeredFare: _estFare,
            minFare: _minFare,
            maxFare: _maxFare,
          ),
        );
      }
    } catch (e) {
      if (mounted) showAppToast('Booking failed');
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  void _goChooseRide() {
    if (_loc.pickupLatLng.value == null || _loc.dropLatLng.value == null) {
      showAppToast("Missing location — please set pickup and drop-off");
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _stage = _Stage.chooseRide;
      _selected = null;
      _sugg = [];
    });
    _snapSheet(_snapCR.first);
    _loadRoute();
    _fetchFares();
  }

  void _pickRide(Map<String, dynamic> ride) {
    HapticFeedback.selectionClick();
    final f = ride['estimatedFare'];
    setState(() {
      _selected = ride;
      _minFare = (f['min'] as num).toDouble();
      _maxFare = (f['max'] as num).toDouble();
      _fare = (f['finalFare'] as num).toDouble();
      _estFare = _fare;
    });
  }

  void _goFareOffer() {
    if (_selected == null) return;
    setState(() => _stage = _Stage.fareOffer);
    _snapSheet(_snapFO.first);
  }

  void _goBack() {
    switch (_stage) {
      case _Stage.whereTo:
        Get.back();
      case _Stage.chooseRide:
        setState(() => _stage = _Stage.whereTo);
        _snapSheet(_snapWT.first);
      case _Stage.fareOffer:
        setState(() => _stage = _Stage.chooseRide);
        _snapSheet(_snapCR.first);
    }
  }

  void _snapSheet(double size) {
    try {
      _sheetCtrl.animateTo(
        size,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } catch (_) {}
  }

  void _showBreakdown(Map<String, dynamic> ride) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FareBreakdownBottomSheet(
        selectedRide: ride,
        pickupLatLng: _loc.pickupLatLng.value!,
        destinationLatLng: _loc.dropLatLng.value!,
        pickupAddress: _loc.pickupAddress.value,
        destinationAddress: _loc.dropAddress.value,
        paymentMethod: 'Cash',
      ),
    );
  }

  // ── BUILD ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: th.systemOverlay,
      child: Scaffold(
        backgroundColor: th.bg,
        body: Stack(
          children: [
            // ── Map ─────────────────────────────────────────────────────
            Positioned.fill(
              child: GoogleMap(
                // Always show user's real GPS; fall back to pickup; last resort Jamaica
                initialCameraPosition: CameraPosition(
                  target:
                  _gps ??
                      _loc.pickupLatLng.value ??
                      const LatLng(17.9712, -76.7936),
                  zoom: _gps != null ? 15 : 13,
                ),
                markers: _markers,
                polylines: _polylines,
                onMapCreated: (c) async {
                  _mapCtrl = c;
                  if (_mapStyle != null) c.setMapStyle(_mapStyle!);
                  // Animate to real GPS as soon as controller is ready
                  final target = _gps ?? _loc.pickupLatLng.value;
                  if (target != null) {
                    Future.microtask(() => c.animateCamera(
                      CameraUpdate.newLatLngZoom(target, 15),
                    ));
                  }
                },
                myLocationEnabled: true,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                padding: EdgeInsets.only(
                  bottom: r.h * _snaps.first + r.bot,
                  top: r.top + r.fabSize + r.hp,
                ),
              ),
            ),

            // ── Top gradient fade ────────────────────────────────────────
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: r.top + r.h * 0.09,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [th.bg, th.bg.withOpacity(0)],
                    ),
                  ),
                ),
              ),
            ),

            // ── Back / recenter ──────────────────────────────────────────
            Positioned(
              top: r.top + r.hp * 0.5,
              left: r.hp,
              right: r.hp,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _FabBtn(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: _goBack,
                  ),
                  if (_stage != _Stage.whereTo)
                    _FabBtn(
                      icon: Icons.my_location_rounded,
                      onTap: _fitBounds,
                    ),
                ],
              ),
            ),

            // ── Search card (stage 0) ────────────────────────────────────
            if (_stage == _Stage.whereTo)
              Positioned(
                top: r.top + r.cardTop,
                left: r.hp,
                right: r.hp,
                child: _SearchCard(
                  pkCtrl: _pkCtrl,
                  drCtrl: _drCtrl,
                  pkFocus: _pkFocus,
                  drFocus: _drFocus,
                  onClearPk: () {
                    _pkCtrl.clear();
                    setState(() {
                      _sugg = [];
                      _pkActive = true;
                    });
                  },
                  onClearDr: () {
                    _drCtrl.clear();
                    setState(() {
                      _sugg = [];
                      _pkActive = false;
                    });
                  },
                  onChangePk: (v) => _search(v, true),
                  onChangeDr: (v) => _search(v, false),
                ),
              ),

            // ── Suggestion overlay ───────────────────────────────────────
            if (_stage == _Stage.whereTo &&
                (_sugg.isNotEmpty || _suggLoading))
              Positioned(
                top: r.top + r.cardTop + r.h * 0.115 + 4,
                left: r.hp,
                right: r.hp,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    constraints: BoxConstraints(maxHeight: r.h * 0.36),
                    decoration: BoxDecoration(
                      color: th.sheet,
                      borderRadius: BorderRadius.circular(r.radius),
                      border: Border.all(color: th.divider),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(
                            th.isDark ? 0.55 : 0.12,
                          ),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _suggLoading
                        ? Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: r.h * 0.022,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: r.w * 0.035,
                            height: r.w * 0.035,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.6,
                              color: th.amber.withOpacity(.6),
                            ),
                          ),
                          SizedBox(width: r.w * 0.025),
                          Text(
                            'Searching…',
                            style: TextStyle(
                              color: th.t2,
                              fontSize: r.w * 0.030,
                            ),
                          ),
                        ],
                      ),
                    )
                        : ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: _sugg.length + 1,
                      separatorBuilder: (_, __) => Divider(
                        color: th.divider,
                        height: 1,
                        indent: r.w * 0.115,
                      ),
                      itemBuilder: (_, i) {
                        if (i == 0) {
                          return _SuggTile(
                            icon: Icons.map_outlined,
                            ic: th.amber,
                            bg: th.amber.withOpacity(.10),
                            title: 'Select on map',
                            sub: 'Choose manually',
                            onTap: () {
                              setState(() => _sugg = []);
                              Get.to(
                                    () => MapPickScreen(
                                  isPickup: _pkActive,
                                ),
                              );
                            },
                          );
                        }
                        final item = _sugg[i - 1];
                        final desc = item['description'] as String;
                        final parts = desc.split(',');
                        return _SuggTile(
                          icon: Icons.location_on_rounded,
                          ic: _pkActive ? th.amber : th.red,
                          bg: (_pkActive ? th.amber : th.red)
                              .withOpacity(.10),
                          title: parts.first.trim(),
                          sub: parts.length > 1
                              ? parts.skip(1).join(',').trim()
                              : '',
                          onTap: () => _selectPlace(
                            item['place_id'],
                            item['description'],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),

            // ── Route chip (stages 1, 2) ─────────────────────────────────
            if (_stage != _Stage.whereTo)
              Positioned(
                top: r.top + r.cardTop,
                left: r.hp,
                right: r.hp,
                child: _RouteChip(
                  pickup: _loc.pickupAddress.value,
                  drop: _loc.dropAddress.value,
                  dist: _dist,
                  dur: _dur,
                  loading: _routeLoading,
                ),
              ),

            // ── Draggable bottom sheet ───────────────────────────────────
            DraggableScrollableSheet(
              controller: _sheetCtrl,
              initialChildSize: _snaps.first,
              minChildSize: _snaps.first,
              maxChildSize: _snaps.last,
              snap: true,
              snapSizes: _snaps,
              builder: (ctx, scroll) => _SheetWrap(
                scrollCtrl: scroll,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 230),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: CurvedAnimation(
                      parent: anim,
                      curve: Curves.easeOut,
                    ),
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.04),
                        end: Offset.zero,
                      ).animate(CurvedAnimation(
                        parent: anim,
                        curve: Curves.easeOut,
                      )),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(_stage),
                    child: _buildStageContent(r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStageContent(_R r) {
    switch (_stage) {
      case _Stage.whereTo:
        return _WhereToSheet(
          pkActive: _pkActive,
          hasLocations: _loc.pickupLatLng.value != null &&
              _loc.dropLatLng.value != null,
          addrMap: _addrMap,
          addrLoading: _addrLoading,
          locFilling: _locFilling,
          onChipTap: _onChipTap,
          onCurrentLocation: _useCurrentLocation,
          onConfirm: _goChooseRide,
          r: r,
        );
      case _Stage.chooseRide:
        return _ChooseRideSheet(
          rides: _rides,
          loading: _ridesLoading,
          error: _ridesErr,
          selected: _selected,
          totalDist: _totalDist,
          totalDur: _totalDur,
          onSelect: _pickRide,
          onInfo: _showBreakdown,
          onRetry: _fetchFares,
          onConfirm: _goFareOffer,
          r: r,
        );
      case _Stage.fareOffer:
        return _FareOfferSheet(
          selected: _selected!,
          fare: _fare,
          minFare: _minFare,
          maxFare: _maxFare,
          payment: _payment,
          booking: _booking,
          notesCtrl: _notesCtrl,
          onFareChanged: (v) => setState(() => _fare = v),
          onPayment: (v) => setState(() => _payment = v),
          onBook: _book,
          r: r,
        );
    }
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// WHERE-TO SHEET
// ═════════════════════════════════════════════════════════════════════════════
class _WhereToSheet extends StatelessWidget {
  final bool pkActive, hasLocations, addrLoading, locFilling;
  final Map<String, List<UserAddress>> addrMap;
  final VoidCallback onConfirm, onCurrentLocation;
  final void Function(String) onChipTap;
  final _R r;

  const _WhereToSheet({
    required this.pkActive,
    required this.hasLocations,
    required this.addrLoading,
    required this.locFilling,
    required this.addrMap,
    required this.onChipTap,
    required this.onCurrentLocation,
    required this.onConfirm,
    required this.r,
  });

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(r.hp, 0, r.hp, r.bot + r.hp * 0.5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Plan your ride',
                      style: TextStyle(
                        color: th.t1,
                        fontSize: r.w * 0.042,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.3,
                      ),
                    ),
                    Text(
                      'Where would you like to go?',
                      style: TextStyle(
                        color: th.t3,
                        fontSize: r.w * 0.030,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusDot(color: th.green, label: 'Online'),
            ],
          ),
          SizedBox(height: r.h * 0.018),
          SizedBox(
            height: r.chipH,
            child: addrLoading
                ? Center(
              child: SizedBox(
                width: r.w * 0.04,
                height: r.w * 0.04,
                child: CircularProgressIndicator(
                  strokeWidth: 1.6,
                  color: th.amber,
                ),
              ),
            )
                : ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ...List.generate(_kTypes.length, (i) {
                  final type = _kTypes[i];
                  final list = addrMap[type] ?? [];
                  final accent = _typeColor(type, th);
                  return Padding(
                    padding: EdgeInsets.only(right: r.hp * 0.5),
                    child: _AddrChip(
                      type: type,
                      list: list,
                      accent: accent,
                      onTap: () => onChipTap(type),
                    ),
                  );
                }),
                _CurrentLocChip(
                  loading: locFilling,
                  onTap: onCurrentLocation,
                ),
              ],
            ),
          ),
          SizedBox(height: r.h * 0.015),
          _CTAButton(
            label: 'Confirm Ride',
            icon: Icons.directions_car_rounded,
            bgColor: th.amber,
            fgColor: Colors.black,
            onTap: onConfirm,
            enabled: hasLocations,
            height: r.btnH,
          ),
        ],
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// CHOOSE RIDE SHEET
// ═════════════════════════════════════════════════════════════════════════════
class _ChooseRideSheet extends StatelessWidget {
  final List<Map<String, dynamic>> rides;
  final bool loading;
  final String? error;
  final Map<String, dynamic>? selected;
  final double totalDist;
  final int totalDur;
  final void Function(Map<String, dynamic>) onSelect, onInfo;
  final VoidCallback onRetry, onConfirm;
  final _R r;

  const _ChooseRideSheet({
    required this.rides,
    required this.loading,
    required this.error,
    required this.selected,
    required this.totalDist,
    required this.totalDur,
    required this.onSelect,
    required this.onInfo,
    required this.onRetry,
    required this.onConfirm,
    required this.r,
  });

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(r.hp, r.h * 0.003, r.hp, r.h * 0.012),
          child: Center(
            child: Text(
              'Choose a trip',
              style: TextStyle(
                color: th.t1,
                fontSize: r.w * 0.046,
                fontWeight: FontWeight.w700,
                letterSpacing: -.3,
              ),
            ),
          ),
        ),
        if (loading)
          Padding(
            padding: EdgeInsets.symmetric(vertical: r.h * 0.04),
            child: Center(
              child: Column(
                children: [
                  SizedBox(
                    width: r.w * 0.056,
                    height: r.w * 0.056,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: th.amber.withOpacity(.7),
                    ),
                  ),
                  SizedBox(height: r.h * 0.012),
                  Text(
                    'Fetching live fares…',
                    style: TextStyle(color: th.t3, fontSize: r.w * 0.030),
                  ),
                ],
              ),
            ),
          )
        else if (error != null)
          Padding(
            padding: EdgeInsets.fromLTRB(r.hp, r.h * 0.01, r.hp, r.h * 0.012),
            child: Column(
              children: [
                Text(
                  error!,
                  style: TextStyle(color: th.red, fontSize: r.w * 0.030),
                ),
                SizedBox(height: r.h * 0.010),
                _CTAButton(
                  label: 'Retry',
                  icon: Icons.refresh_rounded,
                  bgColor: th.surface2,
                  fgColor: th.t1,
                  onTap: onRetry,
                  height: r.btnH,
                ),
              ],
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: rides.length,
            itemBuilder: (_, i) => _VehicleRow(
              ride: rides[i],
              isSelected: selected?['type'] == rides[i]['type'],
              onTap: () => onSelect(rides[i]),
              onInfo: () => onInfo(rides[i]),
              r: r,
            ),
          ),
        Padding(
          padding:
          EdgeInsets.fromLTRB(r.hp, 0, r.hp, r.bot + r.h * 0.015),
          child: GestureDetector(
            onTap: selected != null ? onConfirm : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: double.infinity,
              height: r.ctaH,
              decoration: BoxDecoration(
                color: selected != null ? th.amber : th.surface2,
                borderRadius: BorderRadius.circular(r.radius * 0.7),
              ),
              child: Center(
                child: Text(
                  selected != null
                      ? 'Choose ${selected!['title']}'
                      : 'Select a ride',
                  style: TextStyle(
                    color: selected != null ? Colors.black : th.t3,
                    fontSize: r.w * 0.042,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// VEHICLE ROW
// ═════════════════════════════════════════════════════════════════════════════
class _VehicleRow extends StatefulWidget {
  final Map<String, dynamic> ride;
  final bool isSelected;
  final VoidCallback onTap, onInfo;
  final _R r;

  const _VehicleRow({
    required this.ride,
    required this.isSelected,
    required this.onTap,
    required this.onInfo,
    required this.r,
  });

  @override
  State<_VehicleRow> createState() => _VehicleRowState();
}

class _VehicleRowState extends State<_VehicleRow>
    with SingleTickerProviderStateMixin {
  late AnimationController _ac;

  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: .97,
      upperBound: 1.0,
    )..value = 1.0;
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  String _arrivalTime(int etaMin) {
    final now = TimeOfDay.now();
    final totalMin = now.hour * 60 + now.minute + etaMin;
    final h = (totalMin ~/ 60) % 24;
    final m = totalMin % 60;
    final period = h >= 12 ? 'pm' : 'am';
    final hh = h > 12 ? h - 12 : (h == 0 ? 12 : h);
    return '${hh}:${m.toString().padLeft(2, '0')}$period';
  }

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = widget.r;
    final surge = (widget.ride['surge'] as num?) ?? 1.0;
    final isFaster = surge < 1.0;
    final etaMin = int.tryParse(
      widget.ride['time'].toString().replaceAll(' min', ''),
    ) ??
        5;
    final arrivalStr = _arrivalTime(etaMin);
    final type = widget.ride['type'] as String? ?? 'sedan';

    return GestureDetector(
      onTapDown: (_) => _ac.reverse(),
      onTapUp: (_) {
        _ac.forward();
        widget.onTap();
      },
      onTapCancel: () => _ac.forward(),
      onLongPress: widget.onInfo,
      child: ScaleTransition(
        scale: _ac,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: EdgeInsets.symmetric(
            horizontal: r.hp,
            vertical: r.h * 0.006,
          ),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? (th.isDark
                ? Colors.grey.shade800.withOpacity(0.6)
                : th.amber.withOpacity(0.07))
                : (th.isDark ? Colors.grey.shade900 : th.surface),
            borderRadius: BorderRadius.circular(r.radius),
            border: widget.isSelected
                ? Border.all(color: th.amber, width: 1.5)
                : Border.all(
              color: th.isDark ? Colors.transparent : th.divider,
            ),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: r.hp * 0.7,
            vertical: r.h * 0.014,
          ),
          child: Row(
            children: [
              SizedBox(
                width: r.w * 0.22,
                height: r.h * 0.085,
                child: Center(child: _vehicleWidget(type, size: r.w * 0.11)),
              ),
              SizedBox(width: r.w * 0.01),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          widget.ride['title'],
                          style: TextStyle(
                            color: th.t1,
                            fontSize: r.w * 0.040,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: r.w * 0.015),
                        Row(
                          children: [
                            Icon(
                              Icons.person_outline_rounded,
                              color: th.t2,
                              size: r.w * 0.033,
                            ),
                            Text(
                              widget.ride['seats']
                                  .toString()
                                  .replaceAll(' Seats', ''),
                              style: TextStyle(
                                color: th.t2,
                                fontSize: r.w * 0.032,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    SizedBox(height: r.h * 0.004),
                    Text(
                      '$arrivalStr · $etaMin min',
                      style: TextStyle(
                        color: th.t2,
                        fontSize: r.w * 0.032,
                      ),
                    ),
                    if (isFaster) ...[
                      SizedBox(height: r.h * 0.006),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: r.w * 0.020,
                          vertical: r.h * 0.004,
                        ),
                        decoration: BoxDecoration(
                          color: th.fasterBg,
                          borderRadius: BorderRadius.circular(r.w * 0.015),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bolt_rounded,
                              color: th.fasterFg,
                              size: r.w * 0.030,
                            ),
                            SizedBox(width: r.w * 0.005),
                            Text(
                              'Faster',
                              style: TextStyle(
                                color: th.fasterFg,
                                fontSize: r.w * 0.028,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                widget.ride['priceINR'],
                style: TextStyle(
                  color: th.t1,
                  fontSize: r.w * 0.040,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// SELECTOR SHEET
// ═════════════════════════════════════════════════════════════════════════════
class _SelectorSheet extends StatelessWidget {
  final String type;
  final List<UserAddress> addresses;
  final void Function(UserAddress) onSelect;
  final VoidCallback onAddNew;

  const _SelectorSheet({
    required this.type,
    required this.addresses,
    required this.onSelect,
    required this.onAddNew,
  });

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    final accent = _typeColor(type, th);
    return Container(
      decoration: BoxDecoration(
        color: th.sheet,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: EdgeInsets.only(bottom: r.bot + r.hp * 0.7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: r.h * 0.012),
          Center(
            child: Container(
              width: r.w * 0.08,
              height: r.h * 0.004,
              decoration: BoxDecoration(
                color: th.stroke,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          SizedBox(height: r.h * 0.022),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: r.hp * 1.2),
            child: Row(
              children: [
                Container(
                  width: r.w * 0.096,
                  height: r.w * 0.096,
                  decoration: BoxDecoration(
                    color: accent.withOpacity(.12),
                    borderRadius: BorderRadius.circular(r.radius * 0.7),
                  ),
                  child: Icon(_typeIcon(type), color: accent, size: r.w * 0.046),
                ),
                SizedBox(width: r.hp * 0.7),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_typeLabel(type)} addresses',
                      style: TextStyle(
                        color: th.t1,
                        fontSize: r.w * 0.038,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${addresses.length} saved — choose one',
                      style: TextStyle(color: th.t3, fontSize: r.w * 0.028),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: r.h * 0.014),
          Divider(
            color: th.divider,
            height: 1,
            indent: r.hp * 1.2,
            endIndent: r.hp * 1.2,
          ),
          ...addresses.asMap().entries.map(
                (e) => _AddressTile(
              addr: e.value,
              accent: accent,
              showDivider: e.key < addresses.length - 1,
              onTap: () => onSelect(e.value),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              r.hp * 1.2,
              r.h * 0.018,
              r.hp * 1.2,
              0,
            ),
            child: _CTAButton(
              label: 'Add another ${_typeLabel(type)}',
              icon: Icons.add_location_alt_rounded,
              bgColor: accent.withOpacity(.10),
              fgColor: accent,
              onTap: onAddNew,
              height: 50,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddressTile extends StatefulWidget {
  final UserAddress addr;
  final Color accent;
  final bool showDivider;
  final VoidCallback onTap;

  const _AddressTile({
    required this.addr,
    required this.accent,
    required this.showDivider,
    required this.onTap,
  });

  @override
  State<_AddressTile> createState() => _AddressTileState();
}

class _AddressTileState extends State<_AddressTile> {
  bool _p = false;

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTapDown: (_) => setState(() => _p = true),
          onTapUp: (_) {
            setState(() => _p = false);
            HapticFeedback.selectionClick();
            widget.onTap();
          },
          onTapCancel: () => setState(() => _p = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            color: _p
                ? (th.isDark
                ? Colors.white.withOpacity(.03)
                : Colors.black.withOpacity(.03))
                : Colors.transparent,
            padding: EdgeInsets.symmetric(
              horizontal: r.hp * 1.2,
              vertical: r.h * 0.018,
            ),
            child: Row(
              children: [
                Container(
                  width: r.w * 0.106,
                  height: r.w * 0.106,
                  decoration: BoxDecoration(
                    color: th.surface2,
                    borderRadius: BorderRadius.circular(r.radius * 0.8),
                    border: Border.all(color: th.divider),
                  ),
                  child: Icon(
                    Icons.location_on_rounded,
                    color: th.t2,
                    size: r.w * 0.046,
                  ),
                ),
                SizedBox(width: r.hp * 0.7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.addr.line1,
                        style: TextStyle(
                          color: th.t1,
                          fontSize: r.w * 0.033,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: r.h * 0.003),
                      Text(
                        [
                          if (widget.addr.line2.isNotEmpty) widget.addr.line2,
                          widget.addr.city,
                          widget.addr.state,
                        ].join(', '),
                        style: TextStyle(color: th.t3, fontSize: r.w * 0.028),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  width: r.w * 0.076,
                  height: r.w * 0.076,
                  decoration: BoxDecoration(
                    color: widget.accent.withOpacity(.10),
                    borderRadius: BorderRadius.circular(r.w * 0.020),
                  ),
                  child: Icon(
                    Icons.north_west_rounded,
                    color: widget.accent,
                    size: r.w * 0.033,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (widget.showDivider)
          Divider(
            color: th.divider,
            height: 1,
            indent: r.w * 0.186,
            endIndent: r.hp * 1.2,
          ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// ADD ADDRESS SHEET
// ═════════════════════════════════════════════════════════════════════════════
class _AddAddressSheet extends StatefulWidget {
  final String type;
  final VoidCallback onSaved;

  const _AddAddressSheet({required this.type, required this.onSaved});

  @override
  State<_AddAddressSheet> createState() => _AddAddressSheetState();
}

class _AddAddressSheetState extends State<_AddAddressSheet>
    with SingleTickerProviderStateMixin {
  GoogleMapController? _mapCtrl;
  LatLng _centre = const LatLng(13.0827, 80.2707);
  bool _dragging = false, _geocoding = false, _saving = false;
  String _resolvedAddr = '';
  String? _mapStyle;
  late AnimationController _liftCtrl;
  late Animation<double> _lift;
  final _f1 = TextEditingController();
  final _f2 = TextEditingController();
  final _fc = TextEditingController();
  final _fs = TextEditingController();
  final _fp = TextEditingController();
  final _fo = TextEditingController();

  @override
  void initState() {
    super.initState();
    _liftCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _lift = Tween<double>(begin: 0, end: -20).animate(
      CurvedAnimation(parent: _liftCtrl, curve: Curves.easeOut),
    );
    _initLocation();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadStyle();
  }

  @override
  void dispose() {
    _liftCtrl.dispose();
    _mapCtrl?.dispose();
    for (final c in [_f1, _f2, _fc, _fs, _fp, _fo]) c.dispose();
    super.dispose();
  }

  Future<void> _loadStyle() async {
    final th = AppTheme.of(context);
    try {
      final style =
      await DefaultAssetBundle.of(context).loadString(th.mapStyleAsset);
      if (mounted) {
        setState(() => _mapStyle = style);
        _mapCtrl?.setMapStyle(style);
      }
    } catch (_) {
      if (mounted) setState(() => _mapStyle = null);
    }
  }

  Future<void> _initLocation() async {
    try {
      final p = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final ll = LatLng(p.latitude, p.longitude);
      setState(() => _centre = ll);
      _mapCtrl?.animateCamera(CameraUpdate.newLatLng(ll));
      _reverseGeocode(ll);
    } catch (_) {}
  }

  void _onPanStart(DragStartDetails _) {
    setState(() => _dragging = true);
    _liftCtrl.forward();
    HapticFeedback.lightImpact();
  }

  void _onPanUpdate(DragUpdateDetails d) {
    _mapCtrl?.moveCamera(CameraUpdate.scrollBy(-d.delta.dx, -d.delta.dy));
  }

  Future<void> _onPanEnd(DragEndDetails _) async {
    _liftCtrl.reverse();
    setState(() {
      _dragging = false;
      _geocoding = true;
    });
    try {
      final bounds = await _mapCtrl!.getVisibleRegion();
      final ll = LatLng(
        (bounds.northeast.latitude + bounds.southwest.latitude) / 2,
        (bounds.northeast.longitude + bounds.southwest.longitude) / 2,
      );
      setState(() => _centre = ll);
      await _reverseGeocode(ll);
    } catch (_) {}
    if (mounted) setState(() => _geocoding = false);
  }

  Future<void> _reverseGeocode(LatLng ll) async {
    try {
      final r = await Dio().get(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {
          'latlng': '${ll.latitude},${ll.longitude}',
          'key': _kMapsKey,
        },
      );
      final results = r.data['results'] as List;
      if (results.isEmpty) return;
      final comps = results[0]['address_components'] as List;
      String l1 = '', city = '', state = '', postal = '', country = '';
      for (final c in comps) {
        final types = (c['types'] as List).cast<String>();
        if (types.contains('street_number') || types.contains('route'))
          l1 = l1.isEmpty ? c['long_name'] : '$l1 ${c['long_name']}';
        if (types.contains('locality')) city = c['long_name'];
        if (types.contains('administrative_area_level_1'))
          state = c['long_name'];
        if (types.contains('postal_code')) postal = c['long_name'];
        if (types.contains('country')) country = c['long_name'];
      }
      final fmt = results[0]['formatted_address'] as String;
      if (!mounted) return;
      setState(() {
        _resolvedAddr = fmt;
        _f1.text = l1.isEmpty ? fmt.split(',').first : l1;
        _fc.text = city;
        _fs.text = state;
        _fp.text = postal;
        _fo.text = country;
      });
    } catch (_) {}
  }

  Future<void> _save() async {
    final th = AppTheme.of(context);
    if (_f1.text.trim().isEmpty) {
      Get.snackbar(
        'Required',
        'Please fill Address line 1',
        backgroundColor: th.card,
        colorText: th.t1,
        borderRadius: 12,
        margin: const EdgeInsets.all(16),
        snackPosition: SnackPosition.TOP,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await UserAddressService.addAddress(
        UserAddress(
          line1: _f1.text.trim(),
          line2: _f2.text.trim(),
          latitude: _centre.latitude,
          longitude: _centre.longitude,
          city: _fc.text.trim(),
          state: _fs.text.trim(),
          pinCode: _fp.text.trim(),
          country: _fo.text.trim(),
          type: widget.type,
        ),
      );
      widget.onSaved();
      if (mounted) {
        Get.snackbar(
          'Saved',
          '${_typeLabel(widget.type)} address saved',
          backgroundColor: th.card,
          colorText: th.t1,
          borderRadius: 12,
          margin: const EdgeInsets.all(16),
          snackPosition: SnackPosition.TOP,
          icon: Icon(Icons.check_circle_outline, color: th.green, size: 18),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted)
        Get.snackbar(
          'Error',
          e.toString(),
          backgroundColor: th.card,
          colorText: th.t1,
          borderRadius: 12,
          margin: const EdgeInsets.all(16),
          snackPosition: SnackPosition.TOP,
          icon: Icon(Icons.error_outline_rounded, color: th.red, size: 18),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    final accent = _typeColor(widget.type, th);
    return DraggableScrollableSheet(
      initialChildSize: 0.94,
      minChildSize: 0.6,
      maxChildSize: 0.97,
      builder: (_, scroll) => Container(
        decoration: BoxDecoration(
          color: th.sheet,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Column(
          children: [
            SizedBox(height: r.h * 0.012),
            Center(
              child: Container(
                width: r.w * 0.08,
                height: r.h * 0.004,
                decoration: BoxDecoration(
                  color: th.stroke,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            SizedBox(height: r.h * 0.020),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: r.hp * 1.2),
              child: Row(
                children: [
                  Container(
                    width: r.w * 0.096,
                    height: r.w * 0.096,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(.12),
                      borderRadius: BorderRadius.circular(r.radius * 0.7),
                    ),
                    child: Icon(
                      _typeIcon(widget.type),
                      color: accent,
                      size: r.w * 0.046,
                    ),
                  ),
                  SizedBox(width: r.hp * 0.7),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add ${_typeLabel(widget.type)} address',
                          style: TextStyle(
                            color: th.t1,
                            fontSize: r.w * 0.038,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Drag the map — pin stays in centre',
                          style: TextStyle(color: th.t3, fontSize: r.w * 0.028),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _initLocation,
                    child: Container(
                      width: r.w * 0.091,
                      height: r.w * 0.091,
                      decoration: BoxDecoration(
                        color: th.surface2,
                        borderRadius: BorderRadius.circular(r.radius * 0.7),
                        border: Border.all(color: th.divider),
                      ),
                      child: Icon(
                        Icons.my_location_rounded,
                        color: accent,
                        size: r.w * 0.041,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: r.h * 0.018),
            // Map preview
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: r.h * 0.30,
              margin: EdgeInsets.symmetric(horizontal: r.hp),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(r.radius),
                border: Border.all(
                  color:
                  _dragging ? accent.withOpacity(.6) : th.divider,
                  width: _dragging ? 1.5 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: _centre,
                          zoom: 16,
                        ),
                        onMapCreated: (c) async {
                          _mapCtrl = c;
                          if (_mapStyle != null) c.setMapStyle(_mapStyle!);
                          c.moveCamera(CameraUpdate.newLatLng(_centre));
                        },
                        myLocationEnabled: false,
                        myLocationButtonEnabled: false,
                        zoomControlsEnabled: false,
                        scrollGesturesEnabled: false,
                        zoomGesturesEnabled: false,
                        rotateGesturesEnabled: false,
                        tiltGesturesEnabled: false,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onPanStart: _onPanStart,
                      onPanUpdate: _onPanUpdate,
                      onPanEnd: _onPanEnd,
                    ),
                  ),
                  Center(
                    child: AnimatedBuilder(
                      animation: _lift,
                      builder: (_, child) => Transform.translate(
                        offset: Offset(0, _lift.value),
                        child: child,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            width: _dragging ? 6 : 10,
                            height: _dragging ? 3 : 6,
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(.4),
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          const SizedBox(height: 2),
                          AnimatedScale(
                            scale: _dragging ? 1.2 : 1.0,
                            duration: const Duration(milliseconds: 160),
                            child: Icon(
                              Icons.location_pin,
                              color: accent,
                              size: r.w * 0.116,
                              shadows: const [
                                Shadow(
                                  color: Colors.black45,
                                  offset: Offset(0, 3),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 23),
                        ],
                      ),
                    ),
                  ),
                  if (!_dragging && !_geocoding)
                    Positioned(
                      top: r.h * 0.012,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.w * 0.025,
                            vertical: r.h * 0.006,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(.55),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.open_with_rounded,
                                color: th.t2,
                                size: r.w * 0.030,
                              ),
                              SizedBox(width: r.w * 0.012),
                              Text(
                                'Drag to move map',
                                style: TextStyle(
                                  color: th.t2,
                                  fontSize: r.w * 0.028,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (_geocoding)
                    Positioned(
                      bottom: r.h * 0.012,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.w * 0.025,
                            vertical: r.h * 0.006,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(.6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: r.w * 0.028,
                                height: r.w * 0.028,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                  color: accent.withOpacity(.8),
                                ),
                              ),
                              SizedBox(width: r.w * 0.018),
                              Text(
                                'Finding address…',
                                style: TextStyle(
                                  color: th.t2,
                                  fontSize: r.w * 0.028,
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
            SizedBox(height: r.h * 0.008),
            if (_resolvedAddr.isNotEmpty)
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: r.hp,
                  vertical: r.h * 0.005,
                ),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.hp * 0.7,
                    vertical: r.h * 0.011,
                  ),
                  decoration: BoxDecoration(
                    color: th.surface,
                    borderRadius: BorderRadius.circular(r.radius * 0.7),
                    border: Border.all(color: th.divider),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        color: th.green,
                        size: r.w * 0.033,
                      ),
                      SizedBox(width: r.w * 0.020),
                      Expanded(
                        child: Text(
                          _resolvedAddr,
                          style: TextStyle(
                            color: th.t2,
                            fontSize: r.w * 0.028,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: ListView(
                controller: scroll,
                padding: EdgeInsets.fromLTRB(
                  r.hp,
                  r.h * 0.010,
                  r.hp,
                  r.bot + r.h * 0.020,
                ),
                children: [
                  _FormField(
                    ctrl: _f1,
                    hint: 'Address line 1 *',
                    icon: Icons.edit_location_alt_rounded,
                    accent: accent,
                  ),
                  SizedBox(height: r.h * 0.010),
                  _FormField(
                    ctrl: _f2,
                    hint: 'Landmark / Floor (optional)',
                    icon: Icons.add_location_alt_rounded,
                    accent: accent,
                  ),
                  SizedBox(height: r.h * 0.010),
                  Row(
                    children: [
                      Expanded(
                        child: _FormField(
                          ctrl: _fc,
                          hint: 'City',
                          icon: Icons.location_city_rounded,
                          accent: accent,
                        ),
                      ),
                      SizedBox(width: r.hp * 0.5),
                      Expanded(
                        child: _FormField(
                          ctrl: _fs,
                          hint: 'State',
                          icon: Icons.map_rounded,
                          accent: accent,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: r.h * 0.010),
                  Row(
                    children: [
                      Expanded(
                        child: _FormField(
                          ctrl: _fp,
                          hint: 'Postal code',
                          icon: Icons.pin_drop_rounded,
                          accent: accent,
                          numeric: true,
                        ),
                      ),
                      SizedBox(width: r.hp * 0.5),
                      Expanded(
                        child: _FormField(
                          ctrl: _fo,
                          hint: 'Country',
                          icon: Icons.public_rounded,
                          accent: accent,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: r.h * 0.020),
                  _CTAButton(
                    label: _saving
                        ? 'Saving…'
                        : 'Save ${_typeLabel(widget.type)}',
                    icon: _saving
                        ? Icons.hourglass_empty_rounded
                        : Icons.check_rounded,
                    bgColor: accent,
                    fgColor: Colors.black,
                    onTap: _saving ? () {} : _save,
                    enabled: !_saving,
                    height: 50,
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

class _FormField extends StatelessWidget {
  final TextEditingController ctrl;
  final String hint;
  final IconData icon;
  final Color accent;
  final bool numeric;

  const _FormField({
    required this.ctrl,
    required this.hint,
    required this.icon,
    required this.accent,
    this.numeric = false,
  });

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return Container(
      decoration: BoxDecoration(
        color: th.surface,
        borderRadius: BorderRadius.circular(r.radius * 0.7),
        border: Border.all(color: th.divider),
      ),
      child: TextField(
        controller: ctrl,
        style: TextStyle(color: th.t1, fontSize: r.w * 0.033),
        cursorColor: accent,
        keyboardType: numeric ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: th.t3, fontSize: r.w * 0.033),
          contentPadding: EdgeInsets.symmetric(
            horizontal: r.hp * 0.65,
            vertical: r.h * 0.012,
          ),
          border: InputBorder.none,
          prefixIcon: Padding(
            padding: EdgeInsets.only(
              left: r.hp * 0.6,
              right: r.hp * 0.35,
              top: r.h * 0.012,
            ),
            child: Icon(icon, color: th.t3, size: r.w * 0.035),
          ),
          prefixIconConstraints:
          const BoxConstraints(minWidth: 0, minHeight: 0),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// FARE OFFER SHEET
// ═════════════════════════════════════════════════════════════════════════════
class _FareOfferSheet extends StatefulWidget {
  final Map<String, dynamic> selected;
  final double fare, minFare, maxFare;
  final String payment;
  final bool booking;
  final TextEditingController notesCtrl;
  final void Function(double) onFareChanged;
  final void Function(String) onPayment;
  final VoidCallback onBook;
  final _R r;

  const _FareOfferSheet({
    required this.selected,
    required this.fare,
    required this.minFare,
    required this.maxFare,
    required this.payment,
    required this.booking,
    required this.notesCtrl,
    required this.onFareChanged,
    required this.onPayment,
    required this.onBook,
    required this.r,
  });

  @override
  State<_FareOfferSheet> createState() => _FareOfferSheetState();
}

class _FareOfferSheetState extends State<_FareOfferSheet>
    with TickerProviderStateMixin {
  late double _localFare;
  late AnimationController _numCtrl;
  late Animation<double> _numSlide;
  bool _goingUp = true;
  late AnimationController _limitCtrl;
  late Animation<double> _limitAnim;
  int? _limitSide;
  DateTime? _pressStart;

  @override
  void initState() {
    super.initState();
    _localFare = widget.fare;
    _numCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _numSlide = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _numCtrl, curve: Curves.easeOutCubic),
    );
    _limitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _limitAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _limitCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void didUpdateWidget(_FareOfferSheet old) {
    super.didUpdateWidget(old);
    if (old.fare != widget.fare) {
      _goingUp = widget.fare > _localFare;
      _localFare = widget.fare;
    }
  }

  @override
  void dispose() {
    _numCtrl.dispose();
    _limitCtrl.dispose();
    super.dispose();
  }

  void _step(int delta) {
    final step = (widget.maxFare - widget.minFare) <= 100 ? 1.0 : 5.0;
    final next =
    (_localFare + delta * step).clamp(widget.minFare, widget.maxFare);
    if (next == _localFare) {
      setState(() => _limitSide = delta);
      _limitCtrl.forward(from: 0).then((_) {
        if (mounted) setState(() => _limitSide = null);
      });
      HapticFeedback.lightImpact();
      return;
    }
    _goingUp = next > _localFare;
    setState(() => _localFare = next);
    widget.onFareChanged(next);
    HapticFeedback.selectionClick();
    _numCtrl.forward(from: 0);
  }

  void _startRepeat(int delta) {
    _pressStart = DateTime.now();
    _repeatStep(delta);
  }

  void _repeatStep(int delta) async {
    if (_pressStart == null) return;
    _step(delta);
    final elapsed = DateTime.now().difference(_pressStart!).inMilliseconds;
    final delay = elapsed < 600 ? 180 : 80;
    await Future.delayed(Duration(milliseconds: delay));
    if (_pressStart != null && mounted) _repeatStep(delta);
  }

  void _stopRepeat() => _pressStart = null;

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = widget.r;
    final pct = widget.maxFare == widget.minFare
        ? .5
        : ((_localFare - widget.minFare) /
        (widget.maxFare - widget.minFare))
        .clamp(0.0, 1.0);
    final atMin = _localFare <= widget.minFare;
    final atMax = _localFare >= widget.maxFare;
    final fareColor = atMin
        ? th.red.withOpacity(.85)
        : atMax
        ? th.green.withOpacity(.85)
        : th.t1;

    return SingleChildScrollView(
      padding:
      EdgeInsets.fromLTRB(r.hp, 0, r.hp, r.bot + r.h * 0.010),
      child: Column(
        children: [
          // Selected vehicle strip
          Container(
            padding: EdgeInsets.all(r.hp * 0.7),
            decoration: BoxDecoration(
              color: th.surface,
              borderRadius: BorderRadius.circular(r.radius),
              border: Border.all(color: th.divider),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: r.w * 0.14,
                  height: r.h * 0.050,
                  child: Center(
                    child: _vehicleWidget(
                      widget.selected['type'] as String? ?? 'sedan',
                      size: r.w * 0.060,
                    ),
                  ),
                ),
                SizedBox(width: r.hp * 0.6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.selected['title'] as String? ?? '',
                        style: TextStyle(
                          color: th.t1,
                          fontSize: r.w * 0.036,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${widget.selected['seats']}  ·  ${widget.selected['distance']}  ·  ${widget.selected['duration']}',
                        style: TextStyle(
                          color: th.t3,
                          fontSize: r.w * 0.028,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'J\$${_localFare.toStringAsFixed(0)}',
                      style: TextStyle(
                        color: th.amber,
                        fontSize: r.w * 0.046,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.4,
                      ),
                    ),
                    Text(
                      'your offer',
                      style: TextStyle(color: th.t3, fontSize: r.w * 0.025),
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: r.h * 0.025),

          // Range labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Min  J\$${widget.minFare.toStringAsFixed(0)}',
                style: TextStyle(
                  color: atMin ? th.red.withOpacity(.8) : th.t3,
                  fontSize: r.w * 0.028,
                  fontWeight: atMin ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              Text(
                'Recommended range',
                style: TextStyle(color: th.t3, fontSize: r.w * 0.025),
              ),
              Text(
                'Max  J\$${widget.maxFare.toStringAsFixed(0)}',
                style: TextStyle(
                  color: atMax ? th.green.withOpacity(.8) : th.t3,
                  fontSize: r.w * 0.028,
                  fontWeight: atMax ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
          SizedBox(height: r.h * 0.010),

          // Progress bar
          LayoutBuilder(
            builder: (_, box) => Stack(
              children: [
                Container(
                  height: r.h * 0.005,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: th.surface2,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: r.h * 0.005,
                  width: box.maxWidth * pct,
                  decoration: BoxDecoration(
                    color: atMin ? th.red : atMax ? th.green : th.amber,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 160),
                  left: (box.maxWidth * pct - 6).clamp(0.0, box.maxWidth - 12),
                  top: -(r.h * 0.005),
                  child: Container(
                    width: r.w * 0.030,
                    height: r.w * 0.030,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: atMin ? th.red : atMax ? th.green : th.amber,
                      border: Border.all(color: th.bg, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: r.h * 0.034),

          // Fare stepper row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _InDriveStepBtn(
                icon: Icons.remove_rounded,
                limitAnim: _limitSide == -1 ? _limitAnim : null,
                onTap: () => _step(-1),
                onLongPressStart: () => _startRepeat(-1),
                onLongPressEnd: _stopRepeat,
                size: r.stepBtn,
              ),
              AnimatedBuilder(
                animation: _numCtrl,
                builder: (_, child) {
                  final offset = _goingUp
                      ? Offset(0, (1 - _numSlide.value) * 6)
                      : Offset(0, (_numSlide.value - 1) * 6);
                  return Transform.translate(offset: offset, child: child);
                },
                child: Column(
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 160),
                      style: TextStyle(
                        color: fareColor,
                        fontSize: r.w * 0.152,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -3,
                        height: 1,
                      ),
                      child: Text('J\$${_localFare.toStringAsFixed(0)}'),
                    ),
                    SizedBox(height: r.h * 0.005),
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 160),
                      style: TextStyle(
                        color: atMin
                            ? th.red.withOpacity(.7)
                            : atMax
                            ? th.green.withOpacity(.7)
                            : th.t3,
                        fontSize: r.w * 0.030,
                        fontWeight: FontWeight.w500,
                      ),
                      child: Text(
                        atMin
                            ? '⚠ Minimum offer'
                            : atMax
                            ? '✓ Maximum offer'
                            : 'Offer to driver',
                      ),
                    ),
                  ],
                ),
              ),
              _InDriveStepBtn(
                icon: Icons.add_rounded,
                limitAnim: _limitSide == 1 ? _limitAnim : null,
                onTap: () => _step(1),
                onLongPressStart: () => _startRepeat(1),
                onLongPressEnd: _stopRepeat,
                size: r.stepBtn,
              ),
            ],
          ),

          SizedBox(height: r.h * 0.030),
          Divider(color: th.divider, height: 1),
          SizedBox(height: r.h * 0.018),

          // Payment label
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'PAYMENT',
              style: TextStyle(
                color: th.t3,
                fontSize: r.w * 0.025,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ),
          SizedBox(height: r.h * 0.010),

          // Payment chips
          Row(
            children: [
              Expanded(
                child: _PayChip(
                  id: 'cash',
                  label: 'Cash',
                  icon: Icons.payments_rounded,
                  sel: widget.payment == 'cash',
                  onTap: () => widget.onPayment('cash'),
                ),
              ),
              SizedBox(width: r.hp * 0.5),
              Expanded(
                child: _PayChip(
                  id: 'online',
                  label: 'Online',
                  icon: Icons.phone_android_rounded,
                  sel: widget.payment == 'online',
                  onTap: () => widget.onPayment('online'),
                ),
              ),
              SizedBox(width: r.hp * 0.5),
              Expanded(
                child: _PayChip(
                  id: 'card',
                  label: 'Card',
                  icon: Icons.credit_card_rounded,
                  sel: widget.payment == 'card',
                  onTap: () => widget.onPayment('card'),
                ),
              ),
            ],
          ),
          SizedBox(height: r.h * 0.012),

          // Notes field
          Container(
            decoration: BoxDecoration(
              color: th.surface,
              borderRadius: BorderRadius.circular(r.radius * 0.7),
              border: Border.all(color: th.divider),
            ),
            child: TextField(
              controller: widget.notesCtrl,
              maxLines: 2,
              style: TextStyle(color: th.t1, fontSize: r.w * 0.033),
              cursorColor: th.amber,
              decoration: InputDecoration(
                hintText: 'Special instructions…',
                hintStyle: TextStyle(color: th.t3, fontSize: r.w * 0.033),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: r.hp * 0.7,
                  vertical: r.h * 0.012,
                ),
                border: InputBorder.none,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(
                    left: r.hp * 0.7,
                    right: r.hp * 0.47,
                    top: r.h * 0.012,
                  ),
                  child: Icon(
                    Icons.edit_note_rounded,
                    color: th.t3,
                    size: r.w * 0.043,
                  ),
                ),
                prefixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
              ),
            ),
          ),
          SizedBox(height: r.h * 0.018),
          _BookBtn(loading: widget.booking, onTap: widget.onBook, height: r.btnH),
          SizedBox(height: r.h * 0.005),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// InDrive Step Button
// ─────────────────────────────────────────────────────────────────────────────
class _InDriveStepBtn extends StatefulWidget {
  final IconData icon;
  final Animation<double>? limitAnim;
  final VoidCallback onTap;
  final VoidCallback onLongPressStart;
  final VoidCallback onLongPressEnd;
  final double size;

  const _InDriveStepBtn({
    required this.icon,
    required this.onTap,
    required this.onLongPressStart,
    required this.onLongPressEnd,
    required this.size,
    this.limitAnim,
  });

  @override
  State<_InDriveStepBtn> createState() => _InDriveStepBtnState();
}

class _InDriveStepBtnState extends State<_InDriveStepBtn> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      onLongPressStart: (_) {
        setState(() => _pressed = true);
        widget.onLongPressStart();
      },
      onLongPressEnd: (_) {
        setState(() => _pressed = false);
        widget.onLongPressEnd();
      },
      child: AnimatedBuilder(
        animation: widget.limitAnim ?? const AlwaysStoppedAnimation(0),
        builder: (_, child) {
          final lp = widget.limitAnim?.value ?? 0;
          final limitColor = th.red.withOpacity(lp * 0.5);
          return AnimatedScale(
            scale: _pressed ? 0.90 : 1.0,
            duration: const Duration(milliseconds: 80),
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _pressed
                    ? th.surface2
                    : Color.lerp(th.surface, limitColor, lp) ?? th.surface,
                border: Border.all(
                  color:
                  lp > 0.1 ? th.red.withOpacity(lp * 0.8) : th.stroke,
                  width: 1.5,
                ),
                boxShadow: _pressed
                    ? []
                    : [
                  BoxShadow(
                    color: Colors.black.withOpacity(
                      th.isDark ? .18 : .08,
                    ),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                widget.icon,
                color: lp > 0.1
                    ? th.red.withOpacity(0.5 + lp * 0.5)
                    : th.amber,
                size: widget.size * 0.43,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════════
// SHARED MICRO-WIDGETS
// ═════════════════════════════════════════════════════════════════════════════
class _SheetWrap extends StatelessWidget {
  final ScrollController scrollCtrl;
  final Widget child;

  const _SheetWrap({required this.scrollCtrl, required this.child});

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return Material(
      color: th.sheet,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      child: CustomScrollView(
        controller: scrollCtrl,
        physics: const ClampingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: r.h * 0.012),
                Center(
                  child: Container(
                    width: r.w * 0.08,
                    height: r.h * 0.004,
                    decoration: BoxDecoration(
                      color: th.stroke,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                SizedBox(height: r.h * 0.015),
              ],
            ),
          ),
          SliverToBoxAdapter(child: child),
        ],
      ),
    );
  }
}

class _FabBtn extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _FabBtn({required this.icon, required this.onTap});

  @override
  State<_FabBtn> createState() => _FabBtnState();
}

class _FabBtnState extends State<_FabBtn> {
  bool _p = false;

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return GestureDetector(
      onTapDown: (_) => setState(() => _p = true),
      onTapUp: (_) {
        setState(() => _p = false);
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _p = false),
      child: AnimatedScale(
        scale: _p ? .87 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          width: r.fabSize,
          height: r.fabSize,
          decoration: BoxDecoration(
            color: th.sheet,
            borderRadius: BorderRadius.circular(r.radius * 0.7),
            border: Border.all(color: th.divider),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(th.isDark ? .28 : .10),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(widget.icon, color: th.t1, size: r.w * 0.040),
        ),
      ),
    );
  }
}

class _SearchCard extends StatelessWidget {
  final TextEditingController pkCtrl, drCtrl;
  final FocusNode pkFocus, drFocus;
  final VoidCallback onClearPk, onClearDr;
  final ValueChanged<String> onChangePk, onChangeDr;

  const _SearchCard({
    required this.pkCtrl,
    required this.drCtrl,
    required this.pkFocus,
    required this.drFocus,
    required this.onClearPk,
    required this.onClearDr,
    required this.onChangePk,
    required this.onChangeDr,
  });

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return Container(
      decoration: BoxDecoration(
        color: th.sheet,
        borderRadius: BorderRadius.circular(r.radius),
        border: Border.all(color: th.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(th.isDark ? .32 : .10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: EdgeInsets.all(r.hp * 0.7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: r.w * 0.018,
                height: r.w * 0.018,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: th.amber,
                ),
              ),
              ...List.generate(
                4,
                    (_) => Padding(
                  padding: EdgeInsets.symmetric(vertical: r.h * 0.003),
                  child: Container(
                    width: 1.5,
                    height: r.h * 0.005,
                    color: th.divider,
                  ),
                ),
              ),
              Icon(Icons.location_on_rounded, color: th.red, size: r.w * 0.033),
            ],
          ),
          SizedBox(width: r.hp * 0.7),
          Expanded(
            child: Column(
              children: [
                _InputLine(
                  ctrl: pkCtrl,
                  focus: pkFocus,
                  hint: 'Pickup location',
                  accent: th.amber,
                  onClear: onClearPk,
                  onChange: onChangePk,
                ),
                SizedBox(height: r.h * 0.008),
                _InputLine(
                  ctrl: drCtrl,
                  focus: drFocus,
                  hint: 'Where to?',
                  accent: th.red,
                  onClear: onClearDr,
                  onChange: onChangeDr,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InputLine extends StatelessWidget {
  final TextEditingController ctrl;
  final FocusNode focus;
  final String hint;
  final Color accent;
  final VoidCallback onClear;
  final ValueChanged<String> onChange;

  const _InputLine({
    required this.ctrl,
    required this.focus,
    required this.hint,
    required this.accent,
    required this.onClear,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: th.surface,
        borderRadius: BorderRadius.circular(r.radius * 0.5),
        border: Border.all(
          color: focus.hasFocus ? accent.withOpacity(.5) : th.divider,
        ),
      ),
      child: TextField(
        controller: ctrl,
        focusNode: focus,
        onTap: onClear,
        onChanged: onChange,
        style: TextStyle(color: th.t1, fontSize: r.w * 0.033),
        cursorColor: accent,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: th.t3, fontSize: r.w * 0.033),
          contentPadding: EdgeInsets.symmetric(
            horizontal: r.hp * 0.65,
            vertical: r.h * 0.011,
          ),
          border: InputBorder.none,
          suffixIcon: ctrl.text.isNotEmpty
              ? GestureDetector(
            onTap: () {
              ctrl.clear();
              onClear();
            },
            child: Icon(
              Icons.close_rounded,
              color: th.t3,
              size: r.w * 0.033,
            ),
          )
              : null,
        ),
      ),
    );
  }
}

class _RouteChip extends StatelessWidget {
  final String pickup, drop, dist, dur;
  final bool loading;

  const _RouteChip({
    required this.pickup,
    required this.drop,
    required this.dist,
    required this.dur,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return Container(
      decoration: BoxDecoration(
        color: th.sheet,
        borderRadius: BorderRadius.circular(r.radius),
        border: Border.all(color: th.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(th.isDark ? .28 : .08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: EdgeInsets.all(r.hp * 0.65),
      child: loading
          ? Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: r.w * 0.033,
            height: r.w * 0.033,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: th.amber.withOpacity(.5),
            ),
          ),
          SizedBox(width: r.hp * 0.5),
          Text(
            'Calculating route…',
            style: TextStyle(color: th.t2, fontSize: r.w * 0.030),
          ),
        ],
      )
          : Column(
        children: [
          _RouteRow(dot: th.amber, label: 'PICKUP', addr: pickup),
          Padding(
            padding: EdgeInsets.only(
              left: r.hp * 0.5,
              top: r.h * 0.003,
              bottom: r.h * 0.003,
            ),
            child: Row(
              children: List.generate(
                9,
                    (_) => Padding(
                  padding: EdgeInsets.only(right: r.w * 0.010),
                  child: Container(
                    width: r.w * 0.005,
                    height: r.w * 0.005,
                    decoration: BoxDecoration(
                      color: th.divider,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),
          _RouteRow(dot: th.red, label: 'DROP-OFF', addr: drop),
          if (dist.isNotEmpty) ...[
            SizedBox(height: r.h * 0.008),
            Row(
              children: [
                _Pill(
                  icon: Icons.straighten_rounded,
                  value: dist,
                  color: th.amber,
                ),
                SizedBox(width: r.hp * 0.5),
                _Pill(
                  icon: Icons.schedule_rounded,
                  value: dur,
                  color: th.t2,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  final Color dot;
  final String label, addr;

  const _RouteRow({required this.dot, required this.label, required this.addr});

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return Row(
      children: [
        Container(
          width: r.w * 0.018,
          height: r.w * 0.018,
          margin: EdgeInsets.only(right: r.w * 0.018),
          decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: th.t3,
                  fontSize: r.w * 0.023,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .5,
                ),
              ),
              Text(
                addr,
                style: TextStyle(
                  color: th.t1,
                  fontSize: r.w * 0.030,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SuggTile extends StatefulWidget {
  final IconData icon;
  final Color ic, bg;
  final String title, sub;
  final VoidCallback onTap;

  const _SuggTile({
    required this.icon,
    required this.ic,
    required this.bg,
    required this.title,
    required this.sub,
    required this.onTap,
  });

  @override
  State<_SuggTile> createState() => _SuggTileState();
}

class _SuggTileState extends State<_SuggTile> {
  bool _p = false;

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return GestureDetector(
      onTapDown: (_) => setState(() => _p = true),
      onTapUp: (_) {
        setState(() => _p = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _p = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        color: _p
            ? (th.isDark
            ? Colors.white.withOpacity(.03)
            : Colors.black.withOpacity(.03))
            : Colors.transparent,
        padding: EdgeInsets.symmetric(
          horizontal: r.hp * 0.83,
          vertical: r.h * 0.014,
        ),
        child: Row(
          children: [
            Container(
              width: r.w * 0.076,
              height: r.w * 0.076,
              decoration: BoxDecoration(
                color: widget.bg,
                borderRadius: BorderRadius.circular(r.w * 0.018),
              ),
              child: Icon(widget.icon, color: widget.ic, size: r.w * 0.035),
            ),
            SizedBox(width: r.hp * 0.65),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: TextStyle(
                      color: th.t1,
                      fontSize: r.w * 0.033,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (widget.sub.isNotEmpty)
                    Text(
                      widget.sub,
                      style: TextStyle(color: th.t3, fontSize: r.w * 0.028),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            Icon(Icons.north_west_rounded, color: th.t3, size: r.w * 0.028),
          ],
        ),
      ),
    );
  }
}

class _CTAButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final Color bgColor, fgColor;
  final VoidCallback onTap;
  final bool enabled;
  final double height;

  const _CTAButton({
    required this.label,
    required this.icon,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
    required this.height,
    this.enabled = true,
  });

  @override
  State<_CTAButton> createState() => _CTAButtonState();
}

class _CTAButtonState extends State<_CTAButton> {
  bool _p = false;

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return GestureDetector(
      onTapDown: widget.enabled ? (_) => setState(() => _p = true) : null,
      onTapUp: widget.enabled
          ? (_) {
        setState(() => _p = false);
        HapticFeedback.mediumImpact();
        widget.onTap();
      }
          : null,
      onTapCancel: () => setState(() => _p = false),
      child: AnimatedScale(
        scale: _p ? .97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          height: widget.height,
          decoration: BoxDecoration(
            color: widget.enabled ? widget.bgColor : th.surface2,
            borderRadius: BorderRadius.circular(r.radius),
            border: widget.enabled ? null : Border.all(color: th.divider),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.icon,
                color: widget.enabled ? widget.fgColor : th.t3,
                size: r.w * 0.038,
              ),
              SizedBox(width: r.w * 0.018),
              Text(
                widget.label,
                style: TextStyle(
                  color: widget.enabled ? widget.fgColor : th.t3,
                  fontSize: r.w * 0.036,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookBtn extends StatefulWidget {
  final bool loading;
  final VoidCallback onTap;
  final double height;

  const _BookBtn({
    required this.loading,
    required this.onTap,
    required this.height,
  });

  @override
  State<_BookBtn> createState() => _BookBtnState();
}

class _BookBtnState extends State<_BookBtn> {
  bool _p = false;

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return GestureDetector(
      onTapDown: widget.loading ? null : (_) => setState(() => _p = true),
      onTapUp: widget.loading
          ? null
          : (_) {
        setState(() => _p = false);
        HapticFeedback.mediumImpact();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _p = false),
      child: AnimatedScale(
        scale: _p ? .97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: double.infinity,
          height: widget.height,
          decoration: BoxDecoration(
            color: widget.loading ? th.amber.withOpacity(.8) : th.amber,
            borderRadius: BorderRadius.circular(r.radius),
          ),
          child: Center(
            child: widget.loading
                ? SizedBox(
              width: r.w * 0.046,
              height: r.w * 0.046,
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(Colors.white),
              ),
            )
                : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.local_taxi_rounded,
                  color: Colors.white,
                  size: r.w * 0.038,
                ),
                SizedBox(width: r.w * 0.018),
                Text(
                  'Book Now',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: r.w * 0.036,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: r.w * 0.018),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white54,
                  size: r.w * 0.028,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PayChip extends StatefulWidget {
  final String id, label;
  final IconData icon;
  final bool sel;
  final VoidCallback onTap;

  const _PayChip({
    required this.id,
    required this.label,
    required this.icon,
    required this.sel,
    required this.onTap,
  });

  @override
  State<_PayChip> createState() => _PayChipState();
}

class _PayChipState extends State<_PayChip> {
  bool _p = false;

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return GestureDetector(
      onTapDown: (_) => setState(() => _p = true),
      onTapUp: (_) {
        setState(() => _p = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _p = false),
      child: AnimatedScale(
        scale: _p ? .93 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: EdgeInsets.symmetric(vertical: r.h * 0.011),
          decoration: BoxDecoration(
            color: widget.sel ? th.amber.withOpacity(.07) : th.surface,
            borderRadius: BorderRadius.circular(r.radius * 0.7),
            border: Border.all(
              color: widget.sel ? th.amber.withOpacity(.45) : th.divider,
            ),
          ),
          child: Column(
            children: [
              Icon(
                widget.icon,
                color: widget.sel ? th.amber : th.t3,
                size: r.w * 0.040,
              ),
              SizedBox(height: r.h * 0.005),
              Text(
                widget.label,
                style: TextStyle(
                  color: widget.sel ? th.amber : th.t2,
                  fontSize: r.w * 0.025,
                  fontWeight:
                  widget.sel ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color color;

  const _Pill({required this.icon, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.hp * 0.5,
        vertical: r.h * 0.005,
      ),
      decoration: BoxDecoration(
        color: th.surface,
        borderRadius: BorderRadius.circular(r.w * 0.015),
        border: Border.all(color: th.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: r.w * 0.028),
          SizedBox(width: r.w * 0.010),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: r.w * 0.028,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusDot extends StatelessWidget {
  final Color color;
  final String label;

  const _StatusDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.hp * 0.5,
        vertical: r.h * 0.005,
      ),
      decoration: BoxDecoration(
        color: th.surface,
        borderRadius: BorderRadius.circular(r.w * 0.05),
        border: Border.all(color: th.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: r.w * 0.013,
            height: r.w * 0.013,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          SizedBox(width: r.w * 0.013),
          Text(
            label,
            style: TextStyle(
              color: th.t2,
              fontSize: r.w * 0.025,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentLocChip extends StatefulWidget {
  final bool loading;
  final VoidCallback onTap;

  const _CurrentLocChip({required this.loading, required this.onTap});

  @override
  State<_CurrentLocChip> createState() => _CurrentLocChipState();
}

class _CurrentLocChipState extends State<_CurrentLocChip>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 80),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: r.chipH,
          padding: EdgeInsets.symmetric(horizontal: r.hp * 0.83),
          decoration: BoxDecoration(
            color: _pressed ? th.locChipBgPressed : th.locChipBg,
            borderRadius: BorderRadius.circular(r.chipH / 2),
            border: Border.all(color: th.blue.withOpacity(.5), width: 1.2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.loading
                    ? Icons.location_searching
                    : Icons.location_on,
                color: th.blue,
                size: r.w * 0.038,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddrChip extends StatefulWidget {
  final String type;
  final List<UserAddress> list;
  final Color accent;
  final VoidCallback onTap;

  const _AddrChip({
    required this.type,
    required this.list,
    required this.accent,
    required this.onTap,
  });

  @override
  State<_AddrChip> createState() => _AddrChipState();
}

class _AddrChipState extends State<_AddrChip> {
  bool _p = false;

  @override
  Widget build(BuildContext context) {
    final th = AppTheme.of(context);
    final r = _R.of(context);
    final has = widget.list.isNotEmpty;
    final count = widget.list.length;
    return GestureDetector(
      onTapDown: (_) => setState(() => _p = true),
      onTapUp: (_) {
        setState(() => _p = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _p = false),
      child: AnimatedScale(
        scale: _p ? .93 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(
            horizontal: r.hp * 0.7,
            vertical: r.h * 0.011,
          ),
          decoration: BoxDecoration(
            color: has ? widget.accent.withOpacity(.08) : th.surface,
            borderRadius: BorderRadius.circular(r.radius),
            border: Border.all(
              color: has ? widget.accent.withOpacity(.40) : th.stroke,
              width: has ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _typeIcon(widget.type),
                color: has ? widget.accent : th.t3,
                size: r.w * 0.038,
              ),
              SizedBox(width: r.w * 0.018),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _typeLabel(widget.type),
                    style: TextStyle(
                      color: has ? th.t1 : th.t2,
                      fontSize: r.w * 0.030,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (has)
                    count == 1
                        ? Text(
                      widget.list.first.line1.length > 14
                          ? '${widget.list.first.line1.substring(0, 14)}…'
                          : widget.list.first.line1,
                      style: TextStyle(
                        color: widget.accent.withOpacity(.8),
                        fontSize: r.w * 0.025,
                      ),
                    )
                        : Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.w * 0.013,
                        vertical: r.h * 0.002,
                      ),
                      decoration: BoxDecoration(
                        color: widget.accent.withOpacity(.15),
                        borderRadius:
                        BorderRadius.circular(r.w * 0.015),
                      ),
                      child: Text(
                        '$count saved',
                        style: TextStyle(
                          color: widget.accent,
                          fontSize: r.w * 0.023,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Icon(
                          Icons.add_rounded,
                          color: th.t3,
                          size: r.w * 0.025,
                        ),
                        SizedBox(width: r.w * 0.005),
                        Text(
                          'Add',
                          style: TextStyle(
                            color: th.t3,
                            fontSize: r.w * 0.025,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}