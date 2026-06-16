// lib/driver/view/parcel/driver_parcel_otp_screen.dart
//
// DRIVER-SIDE OTP entry screen.
// Driver enters the 4-digit OTP shared by the customer to collect the parcel.
// On success  → navigates to DriverParcelLiveScreen (tracking)
// On failure  → shakes the OTP field and shows error

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controller/parcel/DriverParcelController.dart';
import 'DriverParcelActiveScreen.dart';

class DriverParcelOtpScreen extends StatefulWidget {
  final Map<String, dynamic> parcelData;
  final String requestId;
  final String parcelId;

  const DriverParcelOtpScreen({
    super.key,
    required this.parcelData,
    required this.requestId,
    required this.parcelId,
  });

  @override
  State<DriverParcelOtpScreen> createState() => _DriverParcelOtpScreenState();
}

class _DriverParcelOtpScreenState extends State<DriverParcelOtpScreen>
    with TickerProviderStateMixin {
  // ── Controllers ─────────────────────────────────────────────────────────────
  final List<TextEditingController> _otpControllers =
  List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());

  // ── Animations ───────────────────────────────────────────────────────────────
  late AnimationController _shakeCtrl;
  late AnimationController _slideCtrl;
  late AnimationController _successCtrl;
  late Animation<double>   _shakeAnim;
  late Animation<Offset>   _slideAnim;
  late Animation<double>   _successScale;
  late Animation<double>   _successOpacity;

  // ── State ────────────────────────────────────────────────────────────────────
  bool _isVerifying = false;
  bool _hasError    = false;
  bool _showSuccess = false;
  String _errorMsg  = '';

  DriverParcelController get _ctrl => Get.find<DriverParcelController>();

  @override
  void initState() {
    super.initState();
    _initAnimations();
    Future.delayed(const Duration(milliseconds: 400),
            () => _focusNodes[0].requestFocus());
  }

  void _initAnimations() {
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _shakeAnim = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: -12.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -12.0, end: 12.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 12.0, end: -8.0),  weight: 2),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 8.0),   weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: 0.0),    weight: 1),
    ]).animate(CurvedAnimation(parent: _shakeCtrl, curve: Curves.easeInOut));

    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
    _slideCtrl.forward();

    _successCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _successScale   = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _successCtrl, curve: Curves.elasticOut),
    );
    _successOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _successCtrl, curve: Curves.easeIn),
    );
  }

  @override
  void dispose() {
    for (final c in _otpControllers) c.dispose();
    for (final f in _focusNodes) f.dispose();
    _shakeCtrl.dispose();
    _slideCtrl.dispose();
    _successCtrl.dispose();
    super.dispose();
  }

  // ── OTP Helpers ──────────────────────────────────────────────────────────────

  String get _enteredOtp =>
      _otpControllers.map((c) => c.text).join();

  bool get _isComplete => _enteredOtp.length == 4;

  void _onOtpChanged(int index, String value) {
    if (_hasError) setState(() { _hasError = false; _errorMsg = ''; });

    if (value.length == 1 && index < 3) {
      _focusNodes[index + 1].requestFocus();
    }
    if (value.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    setState(() {});
    if (_isComplete) _verifyOtp();
  }

  void _handleBackspace(int index, RawKeyEvent event) {
    if (event is RawKeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _otpControllers[index].text.isEmpty &&
        index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
  }

  Future<void> _verifyOtp() async {
    if (_isVerifying || !_isComplete) return;
    setState(() { _isVerifying = true; _hasError = false; });

    final success = await _ctrl.startParcel(_enteredOtp);

    if (!mounted) return;

    if (success) {
      HapticFeedback.heavyImpact();
      setState(() { _showSuccess = true; });
      _successCtrl.forward();

      await Future.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;

      Get.off(
            () => DriverParcelLiveScreen(
          parcelData: widget.parcelData,
          requestId:  widget.requestId,
          parcelId:   widget.parcelId,
        ),
        transition: Transition.fadeIn,
        duration: const Duration(milliseconds: 400),
      );
    } else {
      HapticFeedback.vibrate();
      setState(() {
        _isVerifying = false;
        _hasError    = true;
        _errorMsg    = 'Invalid OTP. Please check and try again.';
      });
      _shakeCtrl.forward(from: 0);
      for (final c in _otpControllers) c.clear();
      _focusNodes[0].requestFocus();
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            child: SlideTransition(
              position: _slideAnim,
              child: FadeTransition(
                opacity: _slideCtrl,
                child: _showSuccess
                    ? _buildSuccessOverlay()
                    : _buildContent(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return Positioned.fill(
      child: CustomPaint(painter: _BgPainter()),
    );
  }

  Widget _buildSuccessOverlay() {
    return Center(
      child: ScaleTransition(
        scale: _successScale,
        child: FadeTransition(
          opacity: _successOpacity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 100, height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFB5E848).withOpacity(0.15),
                  border: Border.all(
                      color: const Color(0xFFB5E848), width: 2.5),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Color(0xFFB5E848),
                  size: 52,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'OTP Verified!',
                style: TextStyle(
                  color:      Color(0xFFB5E848),
                  fontSize:   26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Parcel collected successfully',
                style: TextStyle(
                  color:    Colors.white.withOpacity(0.5),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    final data     = widget.parcelData;
    final pickup   = (data['pickup'] as Map?)??{};
    final drop     = (data['drop'] as Map?) ?? (data['delivery'] as Map?) ?? {};
    final custName = data['customerName']?.toString() ?? 'Customer';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopBar(),
          const SizedBox(height: 36),
          _buildHeading(),
          const SizedBox(height: 32),
          _buildParcelInfoCard(pickup, drop, custName, data),
          const SizedBox(height: 32),
          _buildOtpSection(),
          const SizedBox(height: 20),
          if (_hasError) _buildErrorBanner(),
          const SizedBox(height: 28),
          _buildVerifyButton(),
          const SizedBox(height: 16),
          _buildHelpText(),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Get.back(),
          child: Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color:        Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: Colors.white.withOpacity(0.1)),
            ),
            child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: Colors.white70, size: 16),
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color:        const Color(0xFFFF9800).withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: const Color(0xFFFF9800).withOpacity(0.4)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inventory_2_rounded,
                  color: Color(0xFFFF9800), size: 14),
              SizedBox(width: 6),
              Text(
                'PARCEL PICKUP',
                style: TextStyle(
                  color:         Color(0xFFFF9800),
                  fontSize:      11,
                  fontWeight:    FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Enter OTP',
          style: TextStyle(
            color:      Colors.white.withOpacity(0.95),
            fontSize:   34,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Ask the customer for the 4-digit code\nto collect this parcel.',
          style: TextStyle(
            color:    Colors.white.withOpacity(0.4),
            fontSize: 14,
            height:   1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildParcelInfoCard(Map pickup, Map drop,
      String custName, Map<String, dynamic> data) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color:        const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer row
          Row(
            children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFF9800).withOpacity(0.15),
                ),
                child: const Icon(Icons.person,
                    color: Color(0xFFFF9800), size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    custName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    'Parcel sender',
                    style: TextStyle(
                      color:    Colors.white.withOpacity(0.35),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // Fare badge
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFB5E848).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFB5E848).withOpacity(0.3),
                  ),
                ),
                child: Text(
                  '₹${(data['basePrice'] as num?)?.toStringAsFixed(0) ?? (data['customerPrice'] as num?)?.toStringAsFixed(0) ?? '--'}',
                  style: const TextStyle(
                    color:      Color(0xFFB5E848),
                    fontWeight: FontWeight.w800,
                    fontSize:   15,
                  ),
                ),
              ),
            ],
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: _buildDivider(),
          ),

          // Address row
          _buildAddressRow(
            icon:    Icons.trip_origin_rounded,
            color:   const Color(0xFF4CAF50),
            label:   'Pickup',
            address: pickup['address']?.toString() ?? 'Pickup location',
          ),
          const SizedBox(height: 12),
          _buildAddressRow(
            icon:    Icons.location_on_rounded,
            color:   const Color(0xFFFF5252),
            label:   'Delivery',
            address: drop['address']?.toString() ?? 'Delivery location',
          ),

          if ((data['description']?.toString().isNotEmpty == true) ||
              (data['parcelType']?.toString().isNotEmpty == true)) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: _buildDivider(),
            ),
            Row(
              children: [
                if (data['parcelType'] != null)
                  _buildChip(
                    '📦 ${data['parcelType']}',
                    const Color(0xFF9E9E9E),
                  ),
                if (data['weight'] != null) ...[
                  const SizedBox(width: 8),
                  _buildChip(
                    '⚖️ ${data['weight']} kg',
                    const Color(0xFF9E9E9E),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAddressRow({
    required IconData icon,
    required Color color,
    required String label,
    required String address,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color:    color.withOpacity(0.7),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color:    Colors.white.withOpacity(0.7),
                  fontSize: 13,
                  height:   1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color:        color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border:       Border.all(color: color.withOpacity(0.2)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color:    color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildDivider() => Container(
    height: 1,
    color: Colors.white.withOpacity(0.06),
  );

  Widget _buildOtpSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Verification Code',
          style: TextStyle(
            color:      Colors.white.withOpacity(0.5),
            fontSize:   12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 16),
        AnimatedBuilder(
          animation: _shakeAnim,
          builder: (_, child) => Transform.translate(
            offset: Offset(_shakeAnim.value, 0),
            child: child,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(4, (i) => _buildOtpBox(i)),
          ),
        ),
      ],
    );
  }

  Widget _buildOtpBox(int index) {
    final isFocused  = _focusNodes[index].hasFocus;
    final isFilled   = _otpControllers[index].text.isNotEmpty;
    final borderColor = _hasError
        ? Colors.red.shade400
        : isFocused
        ? const Color(0xFFB5E848)
        : isFilled
        ? Colors.white.withOpacity(0.3)
        : Colors.white.withOpacity(0.1);

    return SizedBox(
      width:  68,
      height: 72,
      child: RawKeyboardListener(
        focusNode: FocusNode(skipTraversal: true),
        onKey: (e) => _handleBackspace(index, e),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: isFocused
                ? const Color(0xFFB5E848).withOpacity(0.06)
                : Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(16),
            border:       Border.all(color: borderColor, width: 1.5),
            boxShadow: isFocused
                ? [BoxShadow(
              color:      const Color(0xFFB5E848).withOpacity(0.15),
              blurRadius: 16,
              spreadRadius: 2,
            )]
                : null,
          ),
          child: TextField(
            controller:      _otpControllers[index],
            focusNode:       _focusNodes[index],
            keyboardType:    TextInputType.number,
            textAlign:       TextAlign.center,
            maxLength:       1,
            obscureText:     false,
            style: TextStyle(
              color:      _hasError
                  ? Colors.red.shade300
                  : const Color(0xFFB5E848),
              fontSize:   28,
              fontWeight: FontWeight.w900,
            ),
            decoration: const InputDecoration(
              counterText: '',
              border:      InputBorder.none,
            ),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (v) => _onOtpChanged(index, v),
            onTap: () => setState(() {}),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner() {
    return AnimatedOpacity(
      opacity: _hasError ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color:        Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border:       Border.all(color: Colors.red.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded,
                color: Colors.red.shade400, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _errorMsg,
                style: TextStyle(
                  color:    Colors.red.shade300,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVerifyButton() {
    final isReady = _isComplete && !_isVerifying;
    return GestureDetector(
      onTap: isReady ? _verifyOtp : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 58,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: isReady
              ? const Color(0xFFB5E848)
              : Colors.white.withOpacity(0.06),
          boxShadow: isReady
              ? [BoxShadow(
            color:      const Color(0xFFB5E848).withOpacity(0.35),
            blurRadius: 24,
            offset:     const Offset(0, 6),
          )]
              : null,
        ),
        child: Center(
          child: _isVerifying
              ? SizedBox(
            width: 22, height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color:       isReady
                  ? Colors.black
                  : Colors.white.withOpacity(0.3),
            ),
          )
              : Text(
            'Verify & Collect Parcel',
            style: TextStyle(
              color:      isReady ? Colors.black : Colors.white30,
              fontSize:   16,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHelpText() {
    return Center(
      child: Text(
        'Do not collect the parcel without OTP verification',
        textAlign: TextAlign.center,
        style: TextStyle(
          color:    Colors.white.withOpacity(0.25),
          fontSize: 12,
          height:   1.5,
        ),
      ),
    );
  }
}

// ─── Background painter ────────────────────────────────────────────────────────

class _BgPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Paint()
      ..color   = const Color(0xFFB5E848).withOpacity(0.04)
      ..style   = PaintingStyle.fill;
    final p2 = Paint()
      ..color   = const Color(0xFFFF9800).withOpacity(0.03)
      ..style   = PaintingStyle.fill;

    canvas.drawCircle(
        Offset(size.width * 0.85, size.height * 0.08), 180, p1);
    canvas.drawCircle(
        Offset(size.width * 0.1,  size.height * 0.75), 140, p2);
  }

  @override
  bool shouldRepaint(_) => false;
}