// lib/screens/parcel/parcel_complete_screen.dart
//
// Shown AFTER parcel:delivered fires.
// Lets the customer rate the driver (1–5 stars) + optional comment,
// then emits parcel:rating via UserSocketService and goes back to home.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:onpick/utils/toast.dart';

import '../../shared/sockets/user_sockets.dart';


class ParcelCompleteScreen extends StatefulWidget {
  final String  parcelId;
  final String  driverName;
  final String  driverPhoto;
  final double  driverRating;
  final String  vehicleNumber;
  final double  finalFare;
  final Map<String, dynamic> parcelData;

  const ParcelCompleteScreen({
    super.key,
    required this.parcelId,
    required this.driverName,
    required this.driverPhoto,
    required this.driverRating,
    required this.vehicleNumber,
    required this.finalFare,
    required this.parcelData,
  });

  @override
  State<ParcelCompleteScreen> createState() => _ParcelCompleteScreenState();
}

class _ParcelCompleteScreenState extends State<ParcelCompleteScreen>
    with TickerProviderStateMixin {
  // ── Rating state ──────────────────────────────────────────────────────────
  int    _selectedRating = 0;
  bool   _submitted      = false;
  bool   _isLoading      = false;
  final  TextEditingController _commentCtrl = TextEditingController();

  // ── Quick feedback chips ──────────────────────────────────────────────────
  final List<String> _positiveChips = [
    '👍 Careful with parcel',
    '⏱ On time',
    '😊 Friendly',
    '📦 Good packaging',
    '🗺 Followed route',
  ];
  final List<String> _negativeChips = [
    '⚠️ Delayed',
    '📦 Damaged parcel',
    '😑 Rude behaviour',
    '🗺 Wrong route',
    '📵 Unreachable',
  ];
  final Set<String> _selectedChips = {};

  // ── Animations ────────────────────────────────────────────────────────────
  late AnimationController _checkCtrl;
  late AnimationController _cardCtrl;
  late Animation<double>   _checkScale;
  late Animation<double>   _cardFade;
  late Animation<Offset>   _cardSlide;

  final UserSocketService _socket = UserSocketService();

  @override
  void initState() {
    super.initState();
    _initAnimations();
    HapticFeedback.heavyImpact();
  }

  void _initAnimations() {
    _checkCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _checkScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _checkCtrl, curve: Curves.elasticOut),
    );

    _cardCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _cardFade  = CurvedAnimation(parent: _cardCtrl, curve: Curves.easeIn);
    _cardSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOutCubic));

    Future.delayed(const Duration(milliseconds: 200),
            () { if (mounted) _checkCtrl.forward(); });
    Future.delayed(const Duration(milliseconds: 600),
            () { if (mounted) _cardCtrl.forward(); });
  }

  Future<void> _submitRating() async {
    if (_selectedRating == 0) {
      showAppToast('Please select a rating');
      // ScaffoldMessenger.of(context).showSnackBar(
      //   SnackBar(
      //     content: const Text('Please select a rating'),
      //     backgroundColor: Colors.orange.shade600,
      //     behavior:        SnackBarBehavior.floating,
      //     shape: RoundedRectangleBorder(
      //         borderRadius: BorderRadius.circular(12)),
      //   ),
      // );
      return;
    }

    setState(() => _isLoading = true);
    HapticFeedback.mediumImpact();

    // Emit rating via socket
    try {
      _socket.socket?.emit('parcel:rating', {
        'parcelId': widget.parcelId,
        'rating':   _selectedRating,
        'comment':  _commentCtrl.text.trim(),
        'tags':     _selectedChips.toList(),
      });
    } catch (_) {}

    await Future.delayed(const Duration(milliseconds: 800));

    if (mounted) {
      setState(() {
        _isLoading  = false;
        _submitted  = true;
      });
      HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 1200));
      Get.until((route) => route.isFirst);
    }
  }

  void _skipRating() {
    Get.until((route) => route.isFirst);
  }

  @override
  void dispose() {
    _checkCtrl.dispose();
    _cardCtrl.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  // ── BUILD ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF5F5F5),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Success animation ──────────────────────────────────────────
              _buildSuccessHero(isDark),
              const SizedBox(height: 28),

              // ── Fare summary ───────────────────────────────────────────────
              SlideTransition(
                position: _cardSlide,
                child: FadeTransition(
                  opacity: _cardFade,
                  child: _buildFareSummary(isDark),
                ),
              ),
              const SizedBox(height: 20),

              // ── Rating section ─────────────────────────────────────────────
              SlideTransition(
                position: _cardSlide,
                child: FadeTransition(
                  opacity: _cardFade,
                  child: _buildRatingSection(isDark),
                ),
              ),
              const SizedBox(height: 20),

              // ── Quick chips ────────────────────────────────────────────────
              if (_selectedRating > 0)
                FadeTransition(
                  opacity: _cardFade,
                  child: _buildChips(isDark),
                ),
              if (_selectedRating > 0) const SizedBox(height: 16),

              // ── Comment ────────────────────────────────────────────────────
              if (_selectedRating > 0)
                FadeTransition(
                  opacity: _cardFade,
                  child: _buildCommentField(isDark),
                ),
              if (_selectedRating > 0) const SizedBox(height: 24),

              // ── Submit ─────────────────────────────────────────────────────
              SlideTransition(
                position: _cardSlide,
                child: FadeTransition(
                  opacity: _cardFade,
                  child: _buildSubmitButton(isDark),
                ),
              ),
              const SizedBox(height: 12),

              // ── Skip ───────────────────────────────────────────────────────
              TextButton(
                onPressed: _skipRating,
                child: Text(
                  'Skip',
                  style: TextStyle(
                    color:    isDark ? Colors.white38 : Colors.black38,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessHero(bool isDark) {
    return Column(
      children: [
        ScaleTransition(
          scale: _checkScale,
          child: Container(
            width:  100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Colors.green.shade400, Colors.green.shade700],
                begin:  Alignment.topLeft,
                end:    Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color:      Colors.green.withOpacity(0.4),
                  blurRadius: 30,
                  offset:     const Offset(0, 10),
                ),
              ],
            ),
            child: const Icon(Icons.check_rounded,
                color: Colors.white, size: 56),
          ),
        ),
        const SizedBox(height: 20),
        _AnimatedText(
          text:  'Parcel Delivered!',
          style: TextStyle(
            color:      isDark ? Colors.white : Colors.black87,
            fontSize:   26,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Your parcel has been delivered safely',
          style: TextStyle(
            color:    isDark ? Colors.white38 : Colors.black45,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildFareSummary(bool isDark) {
    final bg  = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final sub = isDark ? Colors.white54 : Colors.black45;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color:        bg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(isDark ? 0.3 : 0.08),
            blurRadius: 14,
            offset:     const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Driver avatar
              CircleAvatar(
                radius:          26,
                backgroundColor: isDark
                    ? const Color(0xFF2A2A2A)
                    : const Color(0xFFF0F0F0),
                backgroundImage: widget.driverPhoto.isNotEmpty
                    ? NetworkImage(widget.driverPhoto)
                    : null,
                child: widget.driverPhoto.isEmpty
                    ? Text(widget.driverName.isNotEmpty
                    ? widget.driverName[0].toUpperCase()
                    : '?',
                    style: TextStyle(
                      color:      Colors.orange.shade600,
                      fontWeight: FontWeight.w800,
                    ))
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.driverName,
                        style: TextStyle(
                          color:      isDark ? Colors.white : Colors.black87,
                          fontSize:   15,
                          fontWeight: FontWeight.w700,
                        )),
                    Text(widget.vehicleNumber,
                        style: TextStyle(
                          color:         Colors.orange.shade600,
                          fontSize:      13,
                          fontWeight:    FontWeight.w600,
                          letterSpacing: 0.8,
                        )),
                  ],
                ),
              ),
              Row(children: [
                Icon(Icons.star_rounded,
                    color: Colors.amber, size: 16),
                const SizedBox(width: 4),
                Text(widget.driverRating.toStringAsFixed(2),
                    style: TextStyle(
                      color:      isDark ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w700,
                    )),
              ]),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            height: 1,
            color: isDark ? Colors.white10 : Colors.black26,
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Delivery fare',
                  style: TextStyle(color: sub, fontSize: 14)),
              Text(
                '₹${widget.finalFare.toStringAsFixed(0)}',
                style: TextStyle(
                  color:      isDark ? Colors.white : Colors.black87,
                  fontSize:   20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Payment method',
                  style: TextStyle(color: sub, fontSize: 13)),
              Row(children: [
                Icon(Icons.payments_outlined,
                    color: Colors.green.shade600, size: 14),
                const SizedBox(width: 5),
                Text('Cash',
                    style: TextStyle(
                      color:      Colors.green.shade600,
                      fontSize:   13,
                      fontWeight: FontWeight.w600,
                    )),
              ]),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRatingSection(bool isDark) {
    final bg = isDark ? const Color(0xFF1E1E1E) : Colors.white;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color:        bg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color:      Colors.black.withOpacity(isDark ? 0.3 : 0.06),
            blurRadius: 14,
            offset:     const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'How was your delivery?',
            style: TextStyle(
              color:      isDark ? Colors.white : Colors.black87,
              fontSize:   17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Rate your experience with ${widget.driverName.split(' ').first}',
            style: TextStyle(
              color:    isDark ? Colors.white : Colors.black45,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final starIndex = i + 1;
              final selected  = starIndex <= _selectedRating;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedRating = starIndex;
                    _selectedChips.clear();
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin:   const EdgeInsets.symmetric(horizontal: 6),
                  child: AnimatedScale(
                    scale:    selected ? 1.2 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      selected ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: selected ? Colors.amber : Colors.grey.shade400,
                      size:  40,
                    ),
                  ),
                ),
              );
            }),
          ),
          if (_selectedRating > 0) ...[
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                _ratingLabel,
                key: ValueKey(_selectedRating),
                style: TextStyle(
                  color:      Colors.orange.shade600,
                  fontSize:   14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String get _ratingLabel {
    switch (_selectedRating) {
      case 1: return 'Very Poor';
      case 2: return 'Poor';
      case 3: return 'Average';
      case 4: return 'Good';
      case 5: return 'Excellent!';
      default: return '';
    }
  }

  Widget _buildChips(bool isDark) {
    final chips  = _selectedRating >= 4 ? _positiveChips : _negativeChips;
    final color  = _selectedRating >= 4 ? Colors.green : Colors.red;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _selectedRating >= 4 ? 'What was great?' : 'What went wrong?',
          style: TextStyle(
            color:      isDark ? Colors.white60 : Colors.black54,
            fontSize:   13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: chips.map((chip) {
            final sel = _selectedChips.contains(chip);
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  if (sel) {
                    _selectedChips.remove(chip);
                  } else {
                    _selectedChips.add(chip);
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:  const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: sel
                      ? color.withOpacity(0.14)
                      : (isDark ? const Color(0xFF2A2A2A) : Colors.grey.shade100),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: sel
                        ? color.withOpacity(0.5)
                        : (isDark ? Colors.white12 : Colors.black12),
                  ),
                ),
                child: Text(
                  chip,
                  style: TextStyle(
                    color:      sel
                        ? color
                        : (isDark ? Colors.white60 : Colors.black54),
                    fontSize:   13,
                    fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildCommentField(bool isDark) {
    return TextField(
      controller:   _commentCtrl,
      maxLines:     3,
      maxLength:    200,
      keyboardType: TextInputType.multiline,
      style: TextStyle(
        color:    isDark ? Colors.white : Colors.black87,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: 'Add a comment (optional)…',
        hintStyle: TextStyle(
          color:    isDark ? Colors.white30 : Colors.black38,
          fontSize: 13,
        ),
        filled:     true,
        fillColor:  isDark ? const Color(0xFF1E1E1E) : Colors.white,
        counterStyle: TextStyle(
          color:    isDark ? Colors.white38 : Colors.black38,
          fontSize: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide:   BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
              color: isDark ? Colors.white12 : Colors.black12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
              color: Colors.orange.shade600, width: 1.5),
        ),
        contentPadding: const EdgeInsets.all(14),
      ),
    );
  }

  Widget _buildSubmitButton(bool isDark) {
    if (_submitted) {
      return Container(
        height:      56,
        decoration: BoxDecoration(
          color:        Colors.green.shade600.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.green.shade600.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.check_circle_rounded,
                color: Colors.green, size: 20),
            SizedBox(width: 10),
            Text('Rating Submitted!',
                style: TextStyle(
                    color:      Colors.green,
                    fontWeight: FontWeight.w700,
                    fontSize:   15)),
          ],
        ),
      );
    }

    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submitRating,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orange.shade600,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: _isLoading
            ? const SizedBox(
          width:  22,
          height: 22,
          child:  CircularProgressIndicator(
              strokeWidth: 2.5, color: Colors.white),
        )
            : const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.star_rounded, color: Colors.white, size: 20),
            SizedBox(width: 10),
            Text('Submit Rating',
                style: TextStyle(
                    color:      Colors.white,
                    fontSize:   16,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

// ─── Animated text ────────────────────────────────────────────────────────────

class _AnimatedText extends StatefulWidget {
  final String text;
  final TextStyle style;
  const _AnimatedText({required this.text, required this.style});

  @override
  State<_AnimatedText> createState() => _AnimatedTextState();
}

class _AnimatedTextState extends State<_AnimatedText>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double>   _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    Future.delayed(const Duration(milliseconds: 400),
            () { if (mounted) _ctrl.forward(); });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade,
    child: Text(widget.text, style: widget.style, textAlign: TextAlign.center),
  );
}