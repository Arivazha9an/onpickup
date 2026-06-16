import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:dio/dio.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:onpick/customer/view/Ride_Booking/ChooseARideScreen.dart';

import '../../../network/api_services.dart';

// ── Theme ─────────────────────────────────────────────────────────────────────
const Color _bg = Color(0xFF111315);
const Color _card = Color(0xFF1C1F24);
const Color _surface2 = Color(0xFF17181C);
const Color _border = Color(0xFF2A2E35);
const Color _orange = Color(0xFFFFA500);
const Color _orangeDim = Color(0xFFCC7A00);
const Color _red = Color(0xFFEF4444);
const Color _green = Color(0xFF10B981);
const Color _amber = Color(0xFFF59E0B);
const Color _text1 = Color(0xFFE4E6EB);
const Color _text2 = Color(0xFFA8ADB4);
const Color _text3 = Color(0xFF8A8F98);

class Routes extends StatefulWidget {
  final LatLng pickupLatLng;
  final LatLng dropLatLng;
  final String pickupAddress;
  final String dropAddress;

  const Routes({
    super.key,
    required this.pickupLatLng,
    required this.dropLatLng,
    required this.pickupAddress,
    required this.dropAddress,
  });

  @override
  State<Routes> createState() => _RoutesState();
}

class _RoutesState extends State<Routes> with TickerProviderStateMixin {
  // ── Business logic (untouched) ─────────────────────────────────────────
  GoogleMapController? mapController;
  Set<Polyline> polylines = {};
  Set<Marker> markers = {};
  bool isLoading = true;
  String distance = "";
  String duration = "";
  String? _darkMapStyle;

  @override
  void initState() {
    super.initState();
    _loadMapStyle();
    _loadRoute();

    _panelCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _panelSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _panelCtrl, curve: Curves.easeOutCubic));
    _panelFade = CurvedAnimation(parent: _panelCtrl, curve: Curves.easeIn);

    _cardCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, -0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOutCubic));
    _cardFade = CurvedAnimation(parent: _cardCtrl, curve: Curves.easeIn);
  }

  Future<void> _loadMapStyle() async {
    _darkMapStyle = await rootBundle.loadString('assets/map/dark_map.json');
  }

  Future<void> _loadRoute() async {
    setState(() => isLoading = true);
    final routeData = await _getPolyline(
      widget.pickupLatLng,
      widget.dropLatLng,
    );
    setState(() {
      polylines = {
        Polyline(
          polylineId: const PolylineId("route"),
          color: _orange,
          width: 5,
          points: routeData['points'],
        ),
      };
      markers = {
        Marker(
          markerId: const MarkerId("pickup"),
          position: widget.pickupLatLng,
          infoWindow: InfoWindow(
            title: "Pickup",
            snippet: widget.pickupAddress,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
        ),
        Marker(
          markerId: const MarkerId("drop"),
          position: widget.dropLatLng,
          infoWindow: InfoWindow(
            title: "Drop-off",
            snippet: widget.dropAddress,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
      };
      distance = routeData['distance'];
      duration = routeData['duration'];
      isLoading = false;
    });
    _fitBounds();
    _cardCtrl.forward();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _panelCtrl.forward();
    });
  }

  Future<Map<String, dynamic>> _getPolyline(LatLng start, LatLng end) async {
    const String apiKey = ApiServices.googleMapsApiKey;
    try {
      final response = await Dio().get(
        "https://maps.googleapis.com/maps/api/directions/json",
        queryParameters: {
          "origin": "${start.latitude},${start.longitude}",
          "destination": "${end.latitude},${end.longitude}",
          "key": apiKey,
        },
      );
      final route = response.data["routes"][0];
      final leg = route["legs"][0];
      return {
        'points': _decodePolyline(route["overview_polyline"]["points"]),
        'distance': leg["distance"]["text"],
        'duration': leg["duration"]["text"],
      };
    } catch (e) {
      return {'points': <LatLng>[], 'distance': "N/A", 'duration': "N/A"};
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> polyline = [];
    int index = 0, lat = 0, lng = 0;
    while (index < encoded.length) {
      int shift = 0, result = 0, b;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      lat += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      lng += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      polyline.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return polyline;
  }

  void _fitBounds() {
    if (mapController == null) return;
    final bounds = LatLngBounds(
      southwest: LatLng(
        widget.pickupLatLng.latitude < widget.dropLatLng.latitude
            ? widget.pickupLatLng.latitude
            : widget.dropLatLng.latitude,
        widget.pickupLatLng.longitude < widget.dropLatLng.longitude
            ? widget.pickupLatLng.longitude
            : widget.dropLatLng.longitude,
      ),
      northeast: LatLng(
        widget.pickupLatLng.latitude > widget.dropLatLng.latitude
            ? widget.pickupLatLng.latitude
            : widget.dropLatLng.latitude,
        widget.pickupLatLng.longitude > widget.dropLatLng.longitude
            ? widget.pickupLatLng.longitude
            : widget.dropLatLng.longitude,
      ),
    );
    mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 120));
  }
  // ──────────────────────────────────────────────────────────────────────

  late AnimationController _panelCtrl;
  late Animation<Offset> _panelSlide;
  late Animation<double> _panelFade;

  late AnimationController _cardCtrl;
  late Animation<Offset> _cardSlide;
  late Animation<double> _cardFade;

  @override
  void dispose() {
    _panelCtrl.dispose();
    _cardCtrl.dispose();
    mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    const sheetH = 220.0;
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: bg,
        body: Stack(
          children: [
            // ── MAP ──────────────────────────────────────────────────
            Positioned.fill(
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: widget.pickupLatLng,
                  zoom: 13,
                ),
                markers: markers,
                polylines: polylines,
                onMapCreated: (controller) async {
                  mapController = controller;
                  if (_darkMapStyle != null) {
                    mapController!.setMapStyle(_darkMapStyle);
                  }
                  Future.delayed(const Duration(milliseconds: 500), _fitBounds);
                },
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                padding: EdgeInsets.only(bottom: sheetH, top: topPad + 170),
              ),
            ),

            // ── LOADING OVERLAY ──────────────────────────────────────
            if (isLoading)
              Positioned.fill(
                child: Container(
                  color: _bg.withOpacity(0.75),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LoadingAnimationWidget.staggeredDotsWave(
                          color: _orange,
                          size: 48,
                        ),
                        const SizedBox(height: 14),
                         Text(
                          "Loading route…",
                          style: TextStyle(
                            color: t2,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // ── TOP GRADIENT ─────────────────────────────────────────
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topPad + 170,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [bg, bg.withOpacity(0)],
                    ),
                  ),
                ),
              ),
            ),

            // ── BACK + RECENTER ──────────────────────────────────────
            if (!isLoading) ...[
              Positioned(
                top: topPad + 10,
                left: 16,
                child: _PressableIcon(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: () => Get.back(),
                ),
              ),
              Positioned(
                top: topPad + 10,
                right: 16,
                child: _PressableIcon(
                  icon: Icons.my_location_rounded,
                  onTap: _fitBounds,
                ),
              ),

              // Route info card
              Positioned(
                top: topPad + 62,
                left: 16,
                right: 16,
                child: SlideTransition(
                  position: _cardSlide,
                  child: FadeTransition(
                    opacity: _cardFade,
                    child: _RouteInfoCard(
                      pickupAddress: widget.pickupAddress,
                      dropAddress: widget.dropAddress,
                      distance: distance,
                      duration: duration,
                    ),
                  ),
                ),
              ),
            ],

            // ── BOTTOM GRADIENT ──────────────────────────────────────
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: sheetH + bottomPad + 40,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [bg, bg.withOpacity(0)],
                    ),
                  ),
                ),
              ),
            ),

            // ── BOTTOM PANEL ─────────────────────────────────────────
            if (!isLoading)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: SlideTransition(
                  position: _panelSlide,
                  child: FadeTransition(
                    opacity: _panelFade,
                    child: _BottomPanel(
                      distance: distance,
                      duration: duration,
                      bottomPad: bottomPad,
                      onConfirm: () => Get.to(
                        () => ChooseARideScreen(
                          pickupLatLng: widget.pickupLatLng,
                          destinationLatLng: widget.dropLatLng,
                          pickupAddress: widget.pickupAddress,
                          destinationAddress: widget.dropAddress,
                        ),
                      ),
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
// ROUTE INFO CARD
// ─────────────────────────────────────────────────────────────────────────────
class _RouteInfoCard extends StatelessWidget {
  final String pickupAddress, dropAddress, distance, duration;
  const _RouteInfoCard({
    required this.pickupAddress,
    required this.dropAddress,
    required this.distance,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Container(
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _AddressRow(
            icon: Icons.radio_button_checked_rounded,
            iconColor: _green,
            label: "PICKUP",
            address: pickupAddress,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 9, top: 3, bottom: 3),
            child: Row(
              children: List.generate(
                18,
                (i) => Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Container(
                    width: 2,
                    height: 2,
                    decoration:  BoxDecoration(
                      color: divider,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),
          _AddressRow(
            icon: Icons.location_on_rounded,
            iconColor: _red,
            label: "DROP-OFF",
            address: dropAddress,
          ),

          if (distance.isNotEmpty && duration.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
              decoration: BoxDecoration(
                color: _orange.withOpacity(0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _orange.withOpacity(0.2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _StatChip(
                    icon: Icons.straighten_rounded,
                    value: distance,
                    color: _orange,
                  ),
                  Container(
                    width: 1,
                    height: 18,
                    margin:  EdgeInsets.symmetric(horizontal: 16),
                    color: divider,
                  ),
                  _StatChip(
                    icon: Icons.schedule_rounded,
                    value: duration,
                    color: _orange,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AddressRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label, address;
  const _AddressRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.address,
  });

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: iconColor, size: 16),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style:  TextStyle(
                  color: t2,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:  TextStyle(
                  color: t1,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color color;
  const _StatChip({
    required this.icon,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 15),
        const SizedBox(width: 6),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BOTTOM PANEL
// ─────────────────────────────────────────────────────────────────────────────
class _BottomPanel extends StatelessWidget {
  final String distance, duration;
  final double bottomPad;
  final VoidCallback onConfirm;

  const _BottomPanel({
    required this.distance,
    required this.duration,
    required this.bottomPad,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Container(
      decoration: BoxDecoration(
        color: card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 32,
            offset: const Offset(0, -6),
          ),
          // Subtle orange top glow
          BoxShadow(
            color: _orange.withOpacity(0.05),
            blurRadius: 40,
            spreadRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPad + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: divider,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Title row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children:  [
                    Text(
                      "Route confirmed",
                      style: TextStyle(
                        color: t1,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      "Ready to find your driver",
                      style: TextStyle(color: t2, fontSize: 12),
                    ),
                  ],
                ),
              ),
              // Live badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _green.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _green.withOpacity(0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _green,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: _green.withOpacity(0.5),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      "Live",
                      style: TextStyle(
                        color: _green,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Stat boxes
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  icon: Icons.straighten_rounded,
                  label: "Distance",
                  value: distance,
                  iconColor: _orange,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  icon: Icons.schedule_rounded,
                  label: "Est. time",
                  value: duration,
                  iconColor: _amber,
                ),
              ),
              const SizedBox(width: 10),
              // Expanded(
              //   child: _StatBox(
              //     icon: Icons.local_taxi_rounded,
              //     label: "Drivers",
              //     value: "8 nearby",
              //     iconColor: _green,
              //   ),
              // ),
            ],
          ),

          const SizedBox(height: 16),

          // CTA
          _ConfirmButton(onTap: onConfirm),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color iconColor;
  const _StatBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Container(
      padding:  EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 14),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style:  TextStyle(
              color: t1,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style:  TextStyle(
              color: t2,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CONFIRM BUTTON
// ─────────────────────────────────────────────────────────────────────────────
class _ConfirmButton extends StatefulWidget {
  final VoidCallback onTap;
  const _ConfirmButton({required this.onTap});

  @override
  State<_ConfirmButton> createState() => _ConfirmButtonState();
}

class _ConfirmButtonState extends State<_ConfirmButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final divider = theme.dividerColor;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.mediumImpact();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),

      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),

        child: Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_orangeDim, _orange],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(16),

            /// ✅ Adaptive shadow
            boxShadow: [
              BoxShadow(
                color: theme.brightness == Brightness.dark
                    ? _orange.withOpacity(0.35)
                    : _orange.withOpacity(0.25),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
            ],

            /// ✅ Subtle border for light mode clarity
            border: Border.all(
              color: theme.brightness == Brightness.light
                  ? divider.withOpacity(0.4)
                  : Colors.transparent,
            ),
          ),

          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.local_taxi_rounded, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text(
                "Choose a Ride",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
              SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white70,
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PRESSABLE ICON
// ─────────────────────────────────────────────────────────────────────────────
class _PressableIcon extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _PressableIcon({
    required this.icon,
    required this.onTap,
  });

  @override
  State<_PressableIcon> createState() => _PressableIconState();
}

class _PressableIconState extends State<_PressableIcon> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),

      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1.0,
        duration: const Duration(milliseconds: 100),

        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: card, // ✅ adaptive background
            borderRadius: BorderRadius.circular(13),

            /// ✅ adaptive border
            border: Border.all(
              color: divider,
            ),

            /// ✅ FIXED shadow (light/dark)
            boxShadow: [
              BoxShadow(
                color: theme.brightness == Brightness.dark
                    ? Colors.black.withOpacity(0.35)
                    : Colors.black.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),

          child: Icon(
            widget.icon,
            color: t1, // ✅ adaptive icon color
            size: 18,
          ),
        ),
      ),
    );
  }
}
