import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/customer/view/homescreen.dart' hide kPrimaryColor;
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';

// ─── Palette (matches RideTrackingScreen) ────────────────────────────────────
const _kBg = Color(0xFF0D0D0D);
const _kSurface = Color(0xFF161616);
const _kSurface2 = Color(0xFF1E1E1E);
const _kBorder = Color(0x18FFFFFF);
const _kText = Color(0xFFF5F5F5);
const _kText2 = Color(0xFF9E9E9E);
const _kGreen = Color(0xFF00C853);
const _kAmber = Color(0xFFFFB300);

class RideRatingScreen extends StatefulWidget {
  final String orderId;
  final String customerId;
  final String driverName;
  final String? avatarUrl;
  final double fare;
  final String driverId;

  const RideRatingScreen({
    super.key,
    required this.orderId,
    required this.customerId,
    required this.driverName,
    this.avatarUrl,
    required this.fare,
    required this.driverId,
  });

  @override
  State<RideRatingScreen> createState() => _RideRatingScreenState();
}

class _RideRatingScreenState extends State<RideRatingScreen>
    with TickerProviderStateMixin {
  int _rating = 0;
  final Set<String> _selectedTags = {};
  final _reviewController = TextEditingController();
  bool _isSubmitting = false;

  // Tag config — label maps to API value
  static const _tags = [
    ('👍 Great Driver', 'great_driver'),
    ('⚡ Fast Pickup', 'fast_delivery'),
    ('🚗 Clean Car', 'clean_car'),
    ('😊 Friendly', 'friendly'),
    ('🗺️ Good Route', 'good_route'),
    ('🔇 Quiet Ride', 'quiet_ride'),
  ];

  late final AnimationController _entryCtrl;
  late final AnimationController _starCtrl;
  late final List<AnimationController> _starCtrls;

  @override
  void initState() {
    super.initState();

    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();

    _starCtrls = List.generate(
      5,
      (i) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 300),
      ),
    );
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    for (final c in _starCtrls) c.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  void _onStarTap(int index) {
    HapticFeedback.lightImpact();
    setState(() => _rating = index + 1);
    // Animate each star sequentially
    for (int i = 0; i <= index; i++) {
      Future.delayed(Duration(milliseconds: i * 60), () {
        if (mounted) _starCtrls[i].forward(from: 0);
      });
    }
    for (int i = index + 1; i < 5; i++) {
      _starCtrls[i].reverse();
    }
  }

  void _toggleTag(String tag) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
  }

  String _ratingLabel() {
    switch (_rating) {
      case 1:
        return 'Poor 😕';
      case 2:
        return 'Fair 😐';
      case 3:
        return 'Good 🙂';
      case 4:
        return 'Great 😊';
      case 5:
        return 'Excellent! 🤩';
      default:
        return 'Tap to rate';
    }
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      Get.snackbar(
        'Rate your ride',
        'Please tap a star to rate',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: _kSurface2,
        colorText: _kText,
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final res = await AppConfig.post(
        ApiServices.auth,
        "/api/v1/driver/ratings/${widget.driverId}",
        body: {
          "orderId": widget.orderId,
          "customerId": widget.customerId,
          "rating": _rating,
          "review": _reviewController.text.trim(),
          "tags": _selectedTags.toList(),
        },
      );

      if (res.data["status"] == "success") {
        HapticFeedback.heavyImpact();
        Get.offAll(() => const HomeScreen());
      } else {
        Get.snackbar(
          'Error',
          'Could not submit rating',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      debugPrint("Rating error: $e");
      Get.snackbar(
        'Error',
        'Something went wrong',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
        body: SafeArea(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut),
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0, 0.06),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut),
                  ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 32),

                    // ── Success badge ─────────────────────────────────────
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _kGreen.withOpacity(0.12),
                        border: Border.all(
                          color: _kGreen.withOpacity(0.3),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: _kGreen,
                        size: 36,
                      ),
                    ),

                    const SizedBox(height: 16),

                    Text(
                      'Ride Completed',
                      style: GoogleFonts.sora(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Fare Paid: \$${widget.fare.toStringAsFixed(0)}',
                      style: GoogleFonts.sora(
                        fontSize: 14,
                        color: _kGreen,
                        fontWeight: FontWeight.w600,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // ── Driver card ───────────────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: divider),
                      ),
                      child: Column(
                        children: [
                          // Avatar + name
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: _kSurface2,
                                backgroundImage: widget.avatarUrl != null
                                    ? NetworkImage(widget.avatarUrl!)
                                    : null,
                                child: widget.avatarUrl == null
                                    ? const Icon(
                                        Icons.person_rounded,
                                        color: _kText2,
                                        size: 28,
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 14),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.driverName,
                                    style: GoogleFonts.sora(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: _kText,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Your driver',
                                    style: GoogleFonts.sora(
                                      fontSize: 12,
                                      color: _kText2,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          // ── Stars ─────────────────────────────────────
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(5, (i) {
                              return GestureDetector(
                                onTap: () => _onStarTap(i),
                                child: AnimatedBuilder(
                                  animation: _starCtrls[i],
                                  builder: (_, __) {
                                    final scale =
                                        Tween<double>(begin: 1.0, end: 1.35)
                                            .chain(
                                              CurveTween(
                                                curve: Curves.elasticOut,
                                              ),
                                            )
                                            .evaluate(_starCtrls[i]);
                                    return Transform.scale(
                                      scale: scale,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                        ),
                                        child: Icon(
                                          i < _rating
                                              ? Icons.star_rounded
                                              : Icons.star_outline_rounded,
                                          size: 40,
                                          color: i < _rating
                                              ? _kAmber
                                              : _kText2.withOpacity(0.4),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            }),
                          ),

                          const SizedBox(height: 10),

                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Text(
                              _ratingLabel(),
                              key: ValueKey(_rating),
                              style: GoogleFonts.sora(
                                fontSize: 13,
                                color: _rating > 0 ? _kAmber : _kText2,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ── Tags ─────────────────────────────────────────────
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'WHAT WENT WELL?',
                        style: GoogleFonts.sora(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _kText2.withOpacity(0.5),
                          letterSpacing: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _tags.map((tag) {
                        final (label, value) = tag;
                        final selected = _selectedTags.contains(value);
                        return GestureDetector(
                          onTap: () => _toggleTag(value),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? kPrimaryColor.withOpacity(0.15)
                                  : bg,
                              borderRadius: BorderRadius.circular(50),
                              border: Border.all(
                                color: selected
                                    ? kPrimaryColor.withOpacity(0.6)
                                    : divider,
                                width: 1.2,
                              ),
                            ),
                            child: Text(
                              label,
                              style: GoogleFonts.sora(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: selected ? kPrimaryColor : _kText2,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 20),

                    // ── Review box ────────────────────────────────────────
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'ADD A COMMENT (OPTIONAL)',
                        style: GoogleFonts.sora(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _kText2.withOpacity(0.5),
                          letterSpacing: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: divider),
                      ),
                      child: TextField(
                        controller: _reviewController,
                        maxLines: 3,
                        style: GoogleFonts.sora(fontSize: 14, color: _kText),
                        cursorColor: kPrimaryColor,
                        decoration: InputDecoration(
                          hintText: 'Share your experience...',
                          hintStyle: GoogleFonts.sora(
                            fontSize: 14,
                            color: _kText2.withOpacity(0.3),
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.all(16),
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    // ── Submit button ─────────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kPrimaryColor,
                          disabledBackgroundColor: kPrimaryColor.withOpacity(
                            0.4,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                'Submit Rating',
                                style: GoogleFonts.sora(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Skip button
                    TextButton(
                      onPressed: () => Get.offAll(() => const HomeScreen()),
                      child: Text(
                        'Skip for now',
                        style: GoogleFonts.sora(fontSize: 13, color: _kText2),
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
