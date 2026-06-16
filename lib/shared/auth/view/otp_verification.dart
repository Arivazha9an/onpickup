import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/shared/auth/controller/OtpController.dart';
import 'package:pinput/pinput.dart';
import 'package:sms_autofill/sms_autofill.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String mobile;
  final String Otp;

  const OtpVerificationScreen({
    super.key,
    required this.mobile,
    required this.Otp,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen>
    with CodeAutoFill {
  final controller = Get.put(OtpController());

  int resendSeconds = 30;
  bool canResend = false;
  Timer? _timer;

  // ─── Theme helpers ──────────────────────────────────────────────────────────
  bool get _isDark =>
      Theme.of(context).brightness == Brightness.dark;

  // ─── Lifecycle ───────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    startTimer();
    listenForCode();
  }

  @override
  void dispose() {
    _timer?.cancel();
    cancel();
    super.dispose();
  }

  @override
  void codeUpdated() {
    controller.otpValue.value = code!;
    controller.verifyOtp(mobile: widget.mobile);
  }

  // ─── Timer ───────────────────────────────────────────────────────────────────
  void startTimer() {
    setState(() {
      resendSeconds = 30;
      canResend = false;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resendSeconds == 0) {
        setState(() => canResend = true);
        timer.cancel();
      } else {
        setState(() => resendSeconds--);
      }
    });
  }

  // ─── Resend ───────────────────────────────────────────────────────────────────
  Future<void> onResendOtp() async {
    // 1. Trigger API resend
    await controller.resendOtp(mobile: widget.mobile);

    // 2. Auto-fill Pinput with the new OTP returned by the controller
    //    controller.newOtp should be populated by resendOtp(); adapt as needed.
    final newOtp = controller.otpValue.value; // or controller.newOtp
    if (newOtp.isNotEmpty) {
      controller.otpTextController.text = newOtp;
    }

    // 3. Restart timer & SMS listener
    startTimer();
    listenForCode();
  }

  // ─── Build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final t1      = theme.colorScheme.onSurface;
    final size = MediaQuery.of(context).size;

    // ── PinTheme (dark / light aware) ─────────────────────────────────────────
    final pinBoxColor = _isDark
        ? const Color(0xFF1C1E21)
        : theme.colorScheme.surfaceVariant;

    final pinBorderDefault = _isDark
        ? Colors.white.withOpacity(0.08)
        : theme.colorScheme.outline.withOpacity(0.3);

    final pinBorderFocused = _isDark
        ? const Color(0xffFF7A00)
        : const Color(0xffFF7A00);

    final defaultPinTheme = PinTheme(
      width: size.width * 0.14,   // ~14% of screen width
      height: size.height * 0.07,
      textStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: t1,
      ),
      decoration: BoxDecoration(
        color: pinBoxColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: pinBorderDefault),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyDecorationWith(
      border: Border.all(color: pinBorderFocused, width: 2),
    );

    final submittedPinTheme = defaultPinTheme.copyDecorationWith(
      border: Border.all(
        color: _isDark
            ? Colors.white.withOpacity(0.2)
            : theme.colorScheme.outline,
      ),
    );

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: IconThemeData(color: t1),
        title: Text("OTP Verification", style: TextStyle(color: t1)),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),

              // ── Title ─────────────────────────────────────────────────────
              Text(
                "Enter Verification Code",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: t1,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "We've sent a 6-digit code to\n${widget.mobile}",
                textAlign: TextAlign.center,
                style: TextStyle(color: t1.withOpacity(0.6), height: 1.4),
              ),
              const SizedBox(height: 8),
              // Debug: show OTP on screen (remove in production)
              Text(
                widget.Otp,
                style: TextStyle(color: t1, fontSize: 20),
              ),

              const SizedBox(height: 32),

              // ── Circular countdown timer ───────────────────────────────────
              _CircularTimer(
                totalSeconds: 30,
                remainingSeconds: resendSeconds,
                isDone: canResend,
                activeColor: const Color(0xffFF7A00),
                doneColor: Colors.green,
                textColor: t1,
                trackColor: t1.withOpacity(0.1),
              ),

              const SizedBox(height: 32),

              // ── PIN input ─────────────────────────────────────────────────
              Pinput(
                length: 6,
                controller: controller.otpTextController,
                defaultPinTheme: defaultPinTheme,
                focusedPinTheme: focusedPinTheme,
                submittedPinTheme: submittedPinTheme,
                onCompleted: (value) {
                  controller.otpValue.value = value;
                  controller.verifyOtp(mobile: widget.mobile);
                },
              ),

              const SizedBox(height: 35),

              // ── Verify button ─────────────────────────────────────────────
              Obx(
                    () => SizedBox(
                  width: double.infinity,
                  height: size.height * 0.065,
                  child: ElevatedButton(
                    onPressed: controller.isLoading.value
                        ? null
                        : () => controller.verifyOtp(mobile: widget.mobile),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xffFF7A00),
                      disabledBackgroundColor: Colors.grey.withOpacity(0.3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: controller.isLoading.value
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: kPrimaryColor,
                      ),
                    )
                        : Text(
                      "Verify OTP",
                      style: TextStyle(
                        color: t1,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 25),

              // ── Resend section ────────────────────────────────────────────
              GestureDetector(
                onTap: canResend ? onResendOtp : null,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: canResend ? 1.0 : 0.4,
                  child: Text(
                    canResend ? "Resend OTP" : "Resend OTP in ${resendSeconds}s",
                    style: TextStyle(
                      color: canResend ? const Color(0xffFF7A00) : t1,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Circular Timer Widget
// ─────────────────────────────────────────────────────────────────────────────
class _CircularTimer extends StatelessWidget {
  const _CircularTimer({
    required this.totalSeconds,
    required this.remainingSeconds,
    required this.isDone,
    required this.activeColor,
    required this.doneColor,
    required this.textColor,
    required this.trackColor,
  });

  final int totalSeconds;
  final int remainingSeconds;
  final bool isDone;
  final Color activeColor;
  final Color doneColor;
  final Color textColor;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    // Base design width (reference device)
    const baseWidth = 375;

    // Scale factor
    final scale = size.width / baseWidth;

    // Scaled sizes
    final boxSize = 80 * scale;
    final stroke = 5 * scale;
    final iconSize = 26 * scale;
    final fontSize = 18 * scale;

    final progress = isDone ? 0.0 : remainingSeconds / totalSeconds;

    final arcColor = remainingSeconds <= 10 && !isDone
        ? Colors.redAccent
        : isDone
        ? doneColor
        : activeColor;

    return SizedBox(
      width: boxSize,
      height: boxSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Track
          SizedBox(
            width: boxSize,
            height: boxSize,
            child: CircularProgressIndicator(
              value: 1.0,
              strokeWidth: stroke,
              valueColor: AlwaysStoppedAnimation(trackColor),
            ),
          ),

          // Arc
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 1.0, end: progress),
            duration: const Duration(milliseconds: 900),
            builder: (_, v, __) => SizedBox(
              width: boxSize,
              height: boxSize,
              child: CircularProgressIndicator(
                value: v,
                strokeWidth: stroke,
                strokeCap: StrokeCap.round,
                valueColor: AlwaysStoppedAnimation(arcColor),
              ),
            ),
          ),

          // Label
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: isDone
                ? Icon(
              Icons.check_rounded,
              color: doneColor,
              size: iconSize,
              key: const ValueKey('check'),
            )
                : Text(
              '$remainingSeconds',
              key: ValueKey(remainingSeconds),
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}