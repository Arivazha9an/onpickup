// lib/view/Ride_Booking/FareEstimateScreen.dart
import 'package:cherry_toast/cherry_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:onpick/customer/controller/ride/controller/FareEstimateController.dart';
import 'package:onpick/customer/view/Ride_Booking/riderSearchingScreen.dart';
import 'package:onpick/shared/sockets/user_sockets.dart';

// ── Theme ─────────────────────────────────────────────────────────────────────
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

class FareEstimateScreen extends StatefulWidget {
  final Map<String, dynamic> selectedRide;
  final LatLng pickupLatLng;
  final LatLng destinationLatLng;
  final String pickupAddress;
  final String destinationAddress;

  const FareEstimateScreen({
    super.key,
    required this.selectedRide,
    required this.pickupLatLng,
    required this.destinationLatLng,
    required this.pickupAddress,
    required this.destinationAddress,
  });

  @override
  State<FareEstimateScreen> createState() => _FareEstimateScreenState();
}

class _FareEstimateScreenState extends State<FareEstimateScreen>
    with SingleTickerProviderStateMixin {
  // ── Business logic (untouched) ─────────────────────────────────────────
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  late double estimatedFare;
  late double minFare;
  late double maxFare;
  late double currentFare;

  static const double stepAmount = 1;

  String paymentMethod = "UPI";
  TextEditingController notesController = TextEditingController();
  bool _isBooking = false;

  final FareEstimationController controller = Get.put(
    FareEstimationController(),
  );
  final userSocket = UserSocketService();

  @override
  void initState() {
    super.initState();

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation = Tween<double>(
      begin: 0,
      end: 12,
    ).chain(CurveTween(curve: Curves.elasticIn)).animate(_shakeController);

    final estimatedFareData = widget.selectedRide["estimatedFare"];
    minFare = (estimatedFareData['min'] as num).toDouble();
    maxFare = (estimatedFareData['max'] as num).toDouble();
    currentFare = (estimatedFareData['finalFare'] as num).toDouble();
    estimatedFare = currentFare;
  }

  @override
  void dispose() {
    _shakeController.dispose();
    notesController.dispose();
    super.dispose();
  }

  void decreaseFare() {
    final next = currentFare - stepAmount;
    if (next < minFare) {
      _shakeController.forward(from: 0);
      HapticFeedback.mediumImpact();
      return;
    }
    setState(() => currentFare = next);
  }

  void increaseFare() {
    final next = currentFare + stepAmount;
    if (next > maxFare) {
      _shakeController.forward(from: 0);
      HapticFeedback.mediumImpact();
      return;
    }
    setState(() => currentFare = next);
  }

  Future<void> _handleBookRide() async {
    if (_isBooking) return;
    setState(() => _isBooking = true);

    try {
      final response = await FareEstimationController.bookRide(
        vehicleType: widget.selectedRide['type'],
        pickupCoordinates: [
          widget.pickupLatLng.longitude,
          widget.pickupLatLng.latitude,
        ],
        destinationCoordinates: [
          widget.destinationLatLng.longitude,
          widget.destinationLatLng.latitude,
        ],
        pickupAddress: widget.pickupAddress,
        destinationAddress: widget.destinationAddress,
        paymentMethod: paymentMethod,
        customerNotes: notesController.text,
        fare: currentFare,
      );

      if (!mounted) return;

      // ── Parse requestId correctly from response ────────────────
      final String requestId =
          response["data"]["request"]["requestId"] as String;

      debugPrint("✅ Book Ride Success — requestId: $requestId");

      // ── Send ride offer via socket ─────────────────────────────
      await userSocket.rideOfferCreate(requestId, currentFare.toInt());

      // ── Navigate to searching screen ───────────────────────────
      Get.off(
        () => SearchingRiderScreen(
          pickupLatLng: widget.pickupLatLng,
          destinationLatLng: widget.destinationLatLng,
          pickupAddress: widget.pickupAddress,
          destinationAddress: widget.destinationAddress,
          selectedRide: widget.selectedRide["type"],
          offeredFare: currentFare, // ← use currentFare (user's offer)
          minFare: minFare,
          maxFare: maxFare,
          requestId: requestId, // ← now correctly passed
          vehicleTitle: widget.selectedRide["title"],
          vehicleImage: widget.selectedRide["image"],
          vehicleSeats: widget.selectedRide["seats"],
          paymentMethod: paymentMethod,
        ),
      );
    } catch (e) {
      debugPrint("❌ Book Ride Failed: $e");
      if (mounted) {
        CherryToast.error(
          title: const Text("Booking Failed"),
          description: Text(e.toString().replaceAll("Exception: ", "")),
        ).show(context);
      }
    } finally {
      if (mounted) setState(() => _isBooking = false);
    }
  }
  // ──────────────────────────────────────────────────────────────────────

  // Progress fraction 0.0–1.0 for fare slider indicator
  double get _fareProgress {
    if (maxFare == minFare) return 0.5;
    return ((currentFare - minFare) / (maxFare - minFare)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;
    final topPad = MediaQuery.of(context).padding.top;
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
        body: Column(
          children: [
            // ── Custom header ────────────────────────────────────────
            _TopBar(topPad: topPad),

            // ── Scrollable body ──────────────────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Vehicle card
                    _VehicleCard(
                      selectedRide: widget.selectedRide,
                      currentFare: currentFare,
                    ),

                    const SizedBox(height: 16),

                    // Route card
                    _RouteCard(
                      pickupAddress: widget.pickupAddress,
                      destinationAddress: widget.destinationAddress,
                    ),

                    const SizedBox(height: 20),

                    // Payment method
                    _SectionLabel(label: "Payment Method"),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _PaymentOption(
                            label: "Cash",
                            value: "cash",
                            icon: Icons.payments_rounded,
                            selected: paymentMethod == "cash",
                            onTap: () => setState(() => paymentMethod = "cash"),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _PaymentOption(
                            label: "Online",
                            value: "online",
                            icon: Icons.phone_android_rounded,
                            selected: paymentMethod == "online",
                            onTap: () =>
                                setState(() => paymentMethod = "online"),
                          ),
                        ),
                        // const SizedBox(width: 10),
                        // Expanded(
                        //   child: _PaymentOption(
                        //     label: "UPI",
                        //     value: "UPI",
                        //     icon: Icons.account_balance_rounded,
                        //     selected: paymentMethod == "UPI",
                        //     onTap: () => setState(() => paymentMethod = "UPI"),
                        //   ),
                        // ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Notes
                    _SectionLabel(label: "Add Notes"),
                    const SizedBox(height: 10),
                    _NotesField(controller: notesController),

                    const SizedBox(height: 20),

                    // Offer fare
                    _SectionLabel(label: "Offer Your Fare"),
                    const SizedBox(height: 10),

                    AnimatedBuilder(
                      animation: _shakeAnimation,
                      builder: (_, child) => Transform.translate(
                        offset: Offset(_shakeAnimation.value, 0),
                        child: child,
                      ),
                      child: _FareOfferCard(
                        currentFare: currentFare,
                        minFare: minFare,
                        maxFare: maxFare,
                        fareProgress: _fareProgress,
                        onDecrease: decreaseFare,
                        onIncrease: increaseFare,
                      ),
                    ),

                    const SizedBox(height: 28),

                    // Book Now
                    _BookButton(isBooking: _isBooking, onTap: _handleBookRide),
                  ],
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
// TOP BAR
// ─────────────────────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final double topPad;
  const _TopBar({required this.topPad});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _bg,
      padding: EdgeInsets.only(top: topPad + 6, left: 8, right: 16, bottom: 12),
      child: Row(
        children: [
          _PressableIcon(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => Get.back(),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Fare Estimate",
                  style: TextStyle(
                    color: _text1,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                Text(
                  "Review and offer your price",
                  style: TextStyle(color: _text2, fontSize: 12),
                ),
              ],
            ),
          ),
          // Fare badge
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// VEHICLE CARD
// ─────────────────────────────────────────────────────────────────────────────
class _VehicleCard extends StatelessWidget {
  final Map<String, dynamic> selectedRide;
  final double currentFare;
  const _VehicleCard({required this.selectedRide, required this.currentFare});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Vehicle image with glow
          Container(
            width: 90,
            height: 70,
            decoration: BoxDecoration(
              color: _surface2,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: _orange.withOpacity(0.12),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ],
            ),
            padding: const EdgeInsets.all(8),
            child: Image.asset(selectedRide["image"], fit: BoxFit.contain),
          ),
          const SizedBox(width: 14),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selectedRide["title"],
                  style: const TextStyle(
                    color: _text1,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(Icons.people_rounded, color: _text3, size: 13),
                    const SizedBox(width: 4),
                    Text(
                      selectedRide["seats"],
                      style: const TextStyle(color: _text3, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _surface2,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _border),
                  ),
                  child: Text(
                    "${selectedRide["distance"]} · ${selectedRide["duration"]}",
                    style: const TextStyle(
                      color: _text2,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Fare
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                "\$${currentFare.toStringAsFixed(0)}",
                style: const TextStyle(
                  color: _orange,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const Text(
                "Offered",
                style: TextStyle(color: _text3, fontSize: 10),
              ),
            ],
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
  final String pickupAddress, destinationAddress;
  const _RouteCard({
    required this.pickupAddress,
    required this.destinationAddress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Route line
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 12),
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _green,
                    boxShadow: [
                      BoxShadow(color: _green.withOpacity(0.4), blurRadius: 6),
                    ],
                  ),
                ),
                ...List.generate(
                  5,
                  (i) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Container(width: 1.5, height: 4, color: _border),
                  ),
                ),
                const Icon(Icons.location_on_rounded, color: _red, size: 14),
              ],
            ),
          ),
          const SizedBox(width: 14),

          // Addresses
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _AddressBlock(label: "PICKUP", address: pickupAddress),
                Divider(color: _divider, height: 20),
                _AddressBlock(label: "DROP-OFF", address: destinationAddress),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AddressBlock extends StatelessWidget {
  final String label, address;
  const _AddressBlock({required this.label, required this.address});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _text3,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          address,
          style: const TextStyle(
            color: _text1,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SECTION LABEL
// ─────────────────────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            color: _orange,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: _text1,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// PAYMENT OPTION
// ─────────────────────────────────────────────────────────────────────────────
class _PaymentOption extends StatefulWidget {
  final String label, value;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentOption({
    required this.label,
    required this.value,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_PaymentOption> createState() => _PaymentOptionState();
}

class _PaymentOptionState extends State<_PaymentOption> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: widget.selected ? _orange.withOpacity(0.10) : _card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.selected ? _orange : _border,
              width: widget.selected ? 1.5 : 1,
            ),
            boxShadow: widget.selected
                ? [
                    BoxShadow(
                      color: _orange.withOpacity(0.12),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ]
                : [],
          ),
          child: Column(
            children: [
              Icon(
                widget.icon,
                color: widget.selected ? _orange : _text3,
                size: 20,
              ),
              const SizedBox(height: 6),
              Text(
                widget.label,
                style: TextStyle(
                  color: widget.selected ? _orange : _text2,
                  fontSize: 11,
                  fontWeight: widget.selected
                      ? FontWeight.w700
                      : FontWeight.w500,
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
// NOTES FIELD
// ─────────────────────────────────────────────────────────────────────────────
class _NotesField extends StatelessWidget {
  final TextEditingController controller;
  const _NotesField({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: TextField(
        controller: controller,
        maxLines: 3,
        style: const TextStyle(color: _text1, fontSize: 14),
        cursorColor: _orange,
        decoration: const InputDecoration(
          hintText: "Any special instructions…",
          hintStyle: TextStyle(color: _text3, fontSize: 14),
          contentPadding: EdgeInsets.all(14),
          border: InputBorder.none,
          prefixIcon: Padding(
            padding: EdgeInsets.only(left: 14, right: 10, top: 14),
            child: Icon(Icons.edit_note_rounded, color: _text3, size: 20),
          ),
          prefixIconConstraints: BoxConstraints(minWidth: 0, minHeight: 0),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// FARE OFFER CARD
// ─────────────────────────────────────────────────────────────────────────────
class _FareOfferCard extends StatelessWidget {
  final double currentFare, minFare, maxFare, fareProgress;
  final VoidCallback onDecrease, onIncrease;

  const _FareOfferCard({
    required this.currentFare,
    required this.minFare,
    required this.maxFare,
    required this.fareProgress,
    required this.onDecrease,
    required this.onIncrease,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: _orange.withOpacity(0.06),
            blurRadius: 30,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        children: [
          // Fare amount
          Text(
            "\$${currentFare.toStringAsFixed(0)}",
            style: const TextStyle(
              color: _orange,
              fontSize: 52,
              fontWeight: FontWeight.w900,
              letterSpacing: -2,
            ),
          ),

          const SizedBox(height: 4),
          const Text(
            "Your offer to driver",
            style: TextStyle(color: _text3, fontSize: 12),
          ),

          const SizedBox(height: 16),

          // Progress bar
          LayoutBuilder(
            builder: (ctx, constraints) {
              return Stack(
                children: [
                  Container(
                    height: 6,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: _surface2,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Container(
                    height: 6,
                    width: constraints.maxWidth * fareProgress,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_orangeDim, _orange],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: _orange.withOpacity(0.4),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: 10),

          // Min / max labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _RangePill(
                label: "Min",
                value: "\$${minFare.toStringAsFixed(0)}",
                color: _green,
              ),
              _RangePill(
                label: "Max",
                value: "\$${maxFare.toStringAsFixed(0)}",
                color: _red,
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Stepper buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _FareStepButton(icon: Icons.remove_rounded, onTap: onDecrease),
              const SizedBox(width: 40),
              _FareStepButton(icon: Icons.add_rounded, onTap: onIncrease),
            ],
          ),

          const SizedBox(height: 14),

          // Hint text
          Text(
            "Tap + or − to adjust by \$1",
            style: TextStyle(color: _text3, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _RangePill extends StatelessWidget {
  final String label, value;
  final Color color;
  const _RangePill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text("$label  ", style: TextStyle(color: _text3, fontSize: 11)),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _FareStepButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _FareStepButton({required this.icon, required this.onTap});

  @override
  State<_FareStepButton> createState() => _FareStepButtonState();
}

class _FareStepButtonState extends State<_FareStepButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.9 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [_orangeDim, _orange],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: _orange.withOpacity(0.35),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(widget.icon, color: Colors.white, size: 26),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BOOK NOW BUTTON
// ─────────────────────────────────────────────────────────────────────────────
class _BookButton extends StatefulWidget {
  final bool isBooking;
  final VoidCallback onTap;
  const _BookButton({required this.isBooking, required this.onTap});

  @override
  State<_BookButton> createState() => _BookButtonState();
}

class _BookButtonState extends State<_BookButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        if (!widget.isBooking) setState(() => _pressed = true);
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        if (!widget.isBooking) {
          HapticFeedback.mediumImpact();
          widget.onTap();
        }
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: double.infinity,
          height: 58,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.isBooking
                  ? [_orangeDim.withOpacity(0.5), _orange.withOpacity(0.5)]
                  : [_orangeDim, _orange],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: widget.isBooking
                ? []
                : [
                    BoxShadow(
                      color: _orange.withOpacity(0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: Center(
            child: widget.isBooking
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.local_taxi_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        "Book Now",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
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
