import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:onpick/customer/controller/ride/controller/FareEstimateController.dart';
import 'package:onpick/customer/view/Ride_Booking/FareBreakdownBottomSheet.dart';
import 'package:onpick/customer/view/Ride_Booking/FareEstimateScreen.dart';

// ── Theme (identical to other screens) ───────────────────────────────────────

// ── Theme (identical to other screens) ───────────────────────────────────────
const Color _bg = Color(0xFF111315);
const Color _card = Color(0xFF1C1F24);
const Color _surface2 = Color(0xFF22262D);
const Color _border = Color(0xFF2A2E35);
const Color _divider = Color(0xFF1A1D22);
const Color _orange = Color(0xFFFFA500);
const Color _orangeDim = Color(0xFFCC7A00);
const Color _red = Color(0xFFEF4444);
const Color _green = Color(0xFF10B981);
const Color _amber = Color(0xFFF59E0B);
const Color _text1 = Color(0xFFE4E6EB);
const Color _text2 = Color(0xFFA8ADB4);
const Color _text3 = Color(0xFF8A8F98);

class ChooseARideScreen extends StatefulWidget {
  final LatLng pickupLatLng;
  final LatLng destinationLatLng;
  final String pickupAddress;
  final String destinationAddress;

  const ChooseARideScreen({
    super.key,
    required this.pickupLatLng,
    required this.destinationLatLng,
    required this.pickupAddress,
    required this.destinationAddress,
  });

  @override
  State<ChooseARideScreen> createState() => _ChooseARideScreenState();
}

class _ChooseARideScreenState extends State<ChooseARideScreen>
    with TickerProviderStateMixin {
  // ── Business logic (untouched) ─────────────────────────────────────────
  final ValueNotifier<int> selectedIndex = ValueNotifier<int>(-1);

  List<Map<String, dynamic>> rides = [];
  bool isLoading = true;
  String? errorMessage;

  double totalDistance = 0.0;
  int totalDuration = 0;

  final FareEstimationController controller = Get.put(
    FareEstimationController(),
  );

  @override
  void initState() {
    super.initState();
    fetchFareEstimate();

    // Entry animations
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
    _entryFade = CurvedAnimation(
      parent: _entryCtrl,
      curve: Curves.easeOutCubic,
    );
    _entrySlide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOutCubic));
  }

  Future<void> fetchFareEstimate() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    final result = await FareEstimationController.getFareEstimate(
      pickupLatLng: widget.pickupLatLng,
      destinationLatLng: widget.destinationLatLng,
    );

    if (result["success"]) {
      final data = result["data"];
      final vehicles = data["data"]["vehicles"] as List;

      if (vehicles.isNotEmpty) {
        totalDistance = (vehicles[0]["estimatedFare"]["distance"] as num)
            .toDouble();
        totalDuration = vehicles[0]["estimatedFare"]["duration"] as int;
      }

      final Map<String, Map<String, dynamic>> vehicleDisplayData = {
        "mini": {
          "title": "Mini",
          "seats": "3 Seats",
          "image": "assets/images/sedan.png",
        },
        "sedan": {
          "title": "Sedan",
          "seats": "4 Seats",
          "image": "assets/images/sedan.png",
        },
        "suv": {
          "title": "SUV",
          "seats": "6 Seats",
          "image": "assets/images/suv.png",
        },
        "luxury": {
          "title": "Luxury",
          "seats": "4 Seats",
          "image": "assets/images/suv.png",
        },
      };

      setState(() {
        rides = vehicles.map((vehicle) {
          final vehicleType = vehicle["vehicleType"] as String;
          final estimatedFare = vehicle["estimatedFare"];
          final breakdown = vehicle["breakdown"];
          final displayData =
              vehicleDisplayData[vehicleType] ??
              {
                "title": vehicleType.toUpperCase(),
                "seats": "4 Seats",
                "image": "assets/images/sedan.png",
              };

          final fareInUSD = FareEstimationController.convertToUSD(
            estimatedFare["finalFare"],
          );
          final minFareUSD = FareEstimationController.convertToUSD(
            estimatedFare["min"],
          );
          final maxFareUSD = FareEstimationController.convertToUSD(
            estimatedFare["max"],
          );

          return {
            "title": displayData["title"],
            "type": vehicleType,
            "seats": displayData["seats"],
            "price": "\$${fareInUSD.toStringAsFixed(2)}",
            "priceRange":
                "\$${minFareUSD.toStringAsFixed(2)} - \$${maxFareUSD.toStringAsFixed(2)}",
            "time": "${totalDuration} min",
            "distance": "${totalDistance.toStringAsFixed(2)} km",
            "duration": "${totalDuration} min",
            "image": displayData["image"],
            "estimatedFare": estimatedFare,
            "breakdown": breakdown,
            "surgeMultiplier": estimatedFare["surgeMultiplier"],
            "currency": "USD",
            "originalCurrency": estimatedFare["currency"],
          };
        }).toList();
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
        errorMessage = result["message"];
      });
    }
  }

  void _showFareBreakdown(int index) {
    final selectedRide = rides[index];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FareBreakdownBottomSheet(
        selectedRide: selectedRide,
        pickupLatLng: widget.pickupLatLng,
        destinationLatLng: widget.destinationLatLng,
        pickupAddress: widget.pickupAddress,
        destinationAddress: widget.destinationAddress,
        paymentMethod: "Cash",
      ),
    );
  }
  // ──────────────────────────────────────────────────────────────────────

  late AnimationController _entryCtrl;
  late Animation<double> _entryFade;
  late Animation<Offset> _entrySlide;

  @override
  void dispose() {
    selectedIndex.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;
    final topPad = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _bg,
        body: Column(
          children: [
            // ── HEADER ────────────────────────────────────────────────
            _ScreenHeader(topPad: topPad, w: w),

            // ── BODY ──────────────────────────────────────────────────
            Expanded(
              child: isLoading
                  ? _LoadingState()
                  : errorMessage != null
                  ? _ErrorState(
                      message: errorMessage!,
                      onRetry: fetchFareEstimate,
                    )
                  : FadeTransition(
                      opacity: _entryFade,
                      child: SlideTransition(
                        position: _entrySlide,
                        child: ValueListenableBuilder<int>(
                          valueListenable: selectedIndex,
                          builder: (context, idx, _) {
                            return Column(
                              children: [
                                // Route summary card
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    w * 0.05,
                                    12,
                                    w * 0.05,
                                    0,
                                  ),
                                  child: _RouteSummaryCard(
                                    pickupAddress: widget.pickupAddress,
                                    destinationAddress:
                                        widget.destinationAddress,
                                    totalDistance: totalDistance,
                                    totalDuration: totalDuration,
                                  ),
                                ),

                                // Section label
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    w * 0.05,
                                    16,
                                    w * 0.05,
                                    8,
                                  ),
                                  child: Row(
                                    children: const [
                                      Icon(
                                        Icons.local_taxi_rounded,
                                        color: _text3,
                                        size: 13,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        "AVAILABLE RIDES",
                                        style: TextStyle(
                                          color: _text3,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Grid
                                Expanded(
                                  child: rides.isEmpty
                                      ? _EmptyVehicles()
                                      : Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: w * 0.05,
                                          ),
                                          child: GridView.builder(
                                            padding: const EdgeInsets.only(
                                              bottom: 12,
                                            ),
                                            itemCount: rides.length,
                                            gridDelegate:
                                                SliverGridDelegateWithFixedCrossAxisCount(
                                                  crossAxisCount: 2,
                                                  mainAxisExtent: h * 0.28,
                                                  crossAxisSpacing: w * 0.04,
                                                  mainAxisSpacing: h * 0.015,
                                                ),
                                            itemBuilder: (context, i) => _RideCard(
                                              ride: rides[i],
                                              isSelected: i == idx,
                                              onTap: () {
                                                HapticFeedback.selectionClick();
                                                selectedIndex.value = i;
                                              },
                                              onInfoTap: () =>
                                                  _showFareBreakdown(i),
                                            ),
                                          ),
                                        ),
                                ),

                                // Confirm button
                                _ConfirmBar(
                                  isEnabled: idx != -1,
                                  label: idx != -1
                                      ? "Confirm ${rides[idx]["title"]}"
                                      : "Select a Ride",
                                  h: h,
                                  onTap: idx == -1
                                      ? null
                                      : () {
                                          final selectedRide = rides[idx];
                                          Get.to(
                                            () => FareEstimateScreen(
                                              selectedRide: selectedRide,
                                              pickupLatLng: widget.pickupLatLng,
                                              destinationLatLng:
                                                  widget.destinationLatLng,
                                              pickupAddress:
                                                  widget.pickupAddress,
                                              destinationAddress:
                                                  widget.destinationAddress,
                                            ),
                                          );
                                        },
                                ),
                              ],
                            );
                          },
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
// HEADER
// ─────────────────────────────────────────────────────────────────────────────
class _ScreenHeader extends StatelessWidget {
  final double topPad, w;
  const _ScreenHeader({required this.topPad, required this.w});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      padding: EdgeInsets.only(top: topPad + 6, left: 8, right: 16, bottom: 10),
      child: Row(
        children: [
          _PressableIcon(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => Get.back(),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text(
                  "Choose a Ride",
                  style: TextStyle(
                    color: _text1,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                Text(
                  "Select your preferred vehicle",
                  style: TextStyle(color: _text2, fontSize: 12),
                ),
              ],
            ),
          ),
          // Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _orange.withOpacity(0.10),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _orange.withOpacity(0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: _orange,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: _orange.withOpacity(0.5), blurRadius: 6),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                const Text(
                  "Live Fares",
                  style: TextStyle(
                    color: _orange,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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
// ROUTE SUMMARY CARD
// ─────────────────────────────────────────────────────────────────────────────
class _RouteSummaryCard extends StatelessWidget {
  final String pickupAddress, destinationAddress;
  final double totalDistance;
  final int totalDuration;

  const _RouteSummaryCard({
    required this.pickupAddress,
    required this.destinationAddress,
    required this.totalDistance,
    required this.totalDuration,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          // Pickup
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _green.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.radio_button_checked_rounded,
                  color: _green,
                  size: 15,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "PICKUP",
                      style: TextStyle(
                        color: _text3,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      pickupAddress,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _text1,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Dotted connector
          Padding(
            padding: const EdgeInsets.only(left: 11, top: 3, bottom: 3),
            child: Row(
              children: List.generate(
                16,
                (i) => Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Container(
                    width: 2,
                    height: 2,
                    decoration: const BoxDecoration(
                      color: _border,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Drop-off
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _red.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: _red,
                  size: 15,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "DROP-OFF",
                      style: TextStyle(
                        color: _text3,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      destinationAddress,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _text1,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Stats row
          if (totalDistance > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              decoration: BoxDecoration(
                color: _orange.withOpacity(0.07),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _orange.withOpacity(0.18)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.straighten_rounded,
                    color: _orange,
                    size: 13,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    "${totalDistance.toStringAsFixed(2)} km",
                    style: const TextStyle(
                      color: _orange,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 14,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    color: _border,
                  ),
                  const Icon(Icons.schedule_rounded, color: _amber, size: 13),
                  const SizedBox(width: 5),
                  Text(
                    "$totalDuration min",
                    style: const TextStyle(
                      color: _amber,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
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

// ─────────────────────────────────────────────────────────────────────────────
// RIDE CARD
// ─────────────────────────────────────────────────────────────────────────────
class _RideCard extends StatefulWidget {
  final Map<String, dynamic> ride;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onInfoTap;

  const _RideCard({
    required this.ride,
    required this.isSelected,
    required this.onTap,
    required this.onInfoTap,
  });

  @override
  State<_RideCard> createState() => _RideCardState();
}

class _RideCardState extends State<_RideCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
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
    final h = MediaQuery.of(context).size.height;

    return GestureDetector(
      onTapDown: (_) => _pressCtrl.reverse(),
      onTapUp: (_) {
        _pressCtrl.forward();
        widget.onTap();
      },
      onTapCancel: () => _pressCtrl.forward(),
      onLongPress: widget.onInfoTap,
      child: ScaleTransition(
        scale: _pressCtrl,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: widget.isSelected ? _orange.withOpacity(0.07) : _card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: widget.isSelected ? _orange : _border,
              width: widget.isSelected ? 1.8 : 1,
            ),
            boxShadow: [
              if (widget.isSelected)
                BoxShadow(
                  color: _orange.withOpacity(0.18),
                  blurRadius: 16,
                  spreadRadius: 1,
                  offset: const Offset(0, 4),
                )
              else
                BoxShadow(
                  color: Colors.black.withOpacity(0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
            ],
          ),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Vehicle image
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: widget.isSelected
                              ? _orange.withOpacity(0.08)
                              : _surface2,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: widget.isSelected
                                ? _orange.withOpacity(0.2)
                                : _border,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Image.asset(
                              widget.ride["image"],
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Title + seats
                    Text(
                      widget.ride["title"],
                      style: const TextStyle(
                        color: _text1,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.people_rounded,
                          color: _text3,
                          size: 11,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          widget.ride["seats"],
                          style: const TextStyle(color: _text3, fontSize: 11),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    // Price row
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.ride["price"],
                                style: TextStyle(
                                  color: widget.isSelected ? _orange : _text1,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                widget.ride["time"],
                                style: const TextStyle(
                                  color: _text3,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Info button
                        GestureDetector(
                          onTap: widget.onInfoTap,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: _orange.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: _orange.withOpacity(0.2),
                              ),
                            ),
                            child: const Icon(
                              Icons.info_outline_rounded,
                              size: 14,
                              color: _orange,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Selected check badge
              if (widget.isSelected)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: _orange,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),

              // Surge badge (if surgeMultiplier > 1)
              if ((widget.ride["surgeMultiplier"] ?? 1.0) > 1.0)
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _red.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: _red.withOpacity(0.3)),
                    ),
                    child: Text(
                      "⚡ ${widget.ride["surgeMultiplier"]}x",
                      style: const TextStyle(
                        color: _red,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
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
}

// ─────────────────────────────────────────────────────────────────────────────
// CONFIRM BAR
// ─────────────────────────────────────────────────────────────────────────────
class _ConfirmBar extends StatefulWidget {
  final bool isEnabled;
  final String label;
  final double h;
  final VoidCallback? onTap;

  const _ConfirmBar({
    required this.isEnabled,
    required this.label,
    required this.h,
    required this.onTap,
  });

  @override
  State<_ConfirmBar> createState() => _ConfirmBarState();
}

class _ConfirmBarState extends State<_ConfirmBar> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _bg,
        border: const Border(top: BorderSide(color: _border)),
      ),
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).padding.bottom + 16,
      ),
      child: GestureDetector(
        onTapDown: widget.isEnabled
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapUp: widget.isEnabled
            ? (_) {
                setState(() => _pressed = false);
                HapticFeedback.mediumImpact();
                widget.onTap?.call();
              }
            : null,
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: double.infinity,
            height: widget.h * 0.068,
            decoration: BoxDecoration(
              gradient: widget.isEnabled
                  ? const LinearGradient(
                      colors: [_orangeDim, _orange],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    )
                  : null,
              color: widget.isEnabled ? null : _surface2,
              borderRadius: BorderRadius.circular(16),
              border: widget.isEnabled ? null : Border.all(color: _border),
              boxShadow: widget.isEnabled
                  ? [
                      BoxShadow(
                        color: _orange.withOpacity(0.3),
                        blurRadius: 18,
                        offset: const Offset(0, 5),
                      ),
                    ]
                  : [],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  widget.isEnabled
                      ? Icons.check_circle_rounded
                      : Icons.touch_app_rounded,
                  color: widget.isEnabled ? Colors.white : _text3,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  widget.label,
                  style: TextStyle(
                    color: widget.isEnabled ? Colors.white : _text3,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
                if (widget.isEnabled) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Colors.white70,
                    size: 14,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// LOADING STATE
// ─────────────────────────────────────────────────────────────────────────────
class _LoadingState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LoadingAnimationWidget.staggeredDotsWave(color: _orange, size: 48),
          const SizedBox(height: 14),
          const Text(
            "Fetching live fares…",
            style: TextStyle(
              color: _text2,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "Finding best prices near you",
            style: TextStyle(color: _text3, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ERROR STATE
// ─────────────────────────────────────────────────────────────────────────────
class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: _red.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: _red,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Something went wrong",
              style: TextStyle(
                color: _text1,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _text2, fontSize: 13),
            ),
            const SizedBox(height: 24),
            _RetryButton(onTap: onRetry),
          ],
        ),
      ),
    );
  }
}

class _RetryButton extends StatefulWidget {
  final VoidCallback onTap;
  const _RetryButton({required this.onTap});

  @override
  State<_RetryButton> createState() => _RetryButtonState();
}

class _RetryButtonState extends State<_RetryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.mediumImpact();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_orangeDim, _orange],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: _orange.withOpacity(0.3),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text(
                "Try Again",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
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

// ─────────────────────────────────────────────────────────────────────────────
// EMPTY VEHICLES
// ─────────────────────────────────────────────────────────────────────────────
class _EmptyVehicles extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: _surface2,
              shape: BoxShape.circle,
              border: Border.all(color: _border),
            ),
            child: const Icon(
              Icons.local_taxi_rounded,
              color: _text3,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            "No vehicles available",
            style: TextStyle(
              color: _text2,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            "Try a different location",
            style: TextStyle(color: _text3, fontSize: 12),
          ),
        ],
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
  const _PressableIcon({required this.icon, required this.onTap});

  @override
  State<_PressableIcon> createState() => _PressableIconState();
}

class _PressableIconState extends State<_PressableIcon> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.9 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: 38,
          height: 38,
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: _border),
          ),
          child: Icon(widget.icon, color: _text1, size: 17),
        ),
      ),
    );
  }
}
