import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../main.dart';
import '../../../network/api_services.dart';
import '../../../network/app_config.dart';
import '../../../utils/toast.dart';
import '../../view/Ride/DriverDashboardScreen.dart';

class KycPendingScreen extends StatefulWidget {
  const KycPendingScreen({super.key});

  @override
  State<KycPendingScreen> createState() => _KycPendingScreenState();
}

class _KycPendingScreenState extends State<KycPendingScreen> {
  bool _isLoading = false;

  void _refresh() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    setState(() => _isLoading = false);

    try {
      final res = await AppConfig.get(ApiServices.auth, '/api/v1/users/me');
      final userData = res.data['data'];
      final steps = userData['onboarding_status']['driver']['steps'] as List;

      bool _step(String key) =>
          steps.firstWhere(
                (e) => e['key'] == key,
            orElse: () => {'completed': false},
          )['completed'] ??
              false;

      final kycApproved = _step('kyc_approved');
      final vehicleVerified = _step('vehicle_verified');

      if (!mounted) return;

      if (kycApproved && vehicleVerified) {
        _showSuccessPopup();
      } else {
        showAppToast('Still Pending,Your documents are still under review. Please check back later.');
        // still pending — just stay on screen, optionally show a snackbar
        // Get.snackbar(
        //   "Still Pending",
        //   "Your documents are still under review. Please check back later.",
        //   snackPosition: SnackPosition.BOTTOM,
        //   backgroundColor: Theme.of(context).cardColor,
        //   colorText: Theme.of(context).colorScheme.onSurface,
        //   margin: const EdgeInsets.all(16),
        //   borderRadius: 12,
        //   duration: const Duration(seconds: 3),
        // );
      }
    } catch (_) {
      if (mounted) {
        showAppToast('Error,Could not check status. Please try again.');
        // Get.snackbar(
        //   "Error",
        //   "Could not check status. Please try again.",
        //   snackPosition: SnackPosition.BOTTOM,
        //   backgroundColor: Theme.of(context).cardColor,
        //   colorText: Theme.of(context).colorScheme.onSurface,
        //   margin: const EdgeInsets.all(16),
        //   borderRadius: 12,
        // );
      }
    }
  }

  void _showSuccessPopup() {
    final theme = Theme.of(context);
    final mq = MediaQuery.of(context);
    final sw = mq.size.width;
    final sh = mq.size.height;

    final titleFs = (sw * 0.052).clamp(17.0, 24.0);
    final bodyFs = (sw * 0.033).clamp(12.0, 15.0);
    final btnFs = (sw * 0.037).clamp(13.0, 16.0);
    final btnPadV = (sh * 0.017).clamp(13.0, 20.0);

    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(horizontal: sw * 0.07),
        child: _SuccessPopup(
          theme: theme,
          sw: sw,
          sh: sh,
          titleFs: titleFs,
          bodyFs: bodyFs,
          btnFs: btnFs,
          btnPadV: btnPadV,
          onGoToDashboard: () {
            Get.back(); // close dialog
            Get.offAll(() => const DriverDashboardScreen());
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final safeTop = mq.padding.top;
    final safeBot = mq.padding.bottom;

    final bg = theme.scaffoldBackgroundColor;
    final card = theme.cardColor;
    final divider = theme.dividerColor;
    final primary = theme.colorScheme.primary;
    final t1 = theme.colorScheme.onSurface;
    final t2 = theme.colorScheme.onSurface.withOpacity(0.50);

    final sw = size.width;
    final sh = size.height;
    final hPad = sw * 0.055;
    final iconWrap = (sw * 0.26).clamp(90.0, 120.0);
    final iconInner = (sw * 0.13).clamp(36.0, 52.0);
    final titleFs = (sw * 0.054).clamp(18.0, 28.0);
    final bodyFs = (sw * 0.033).clamp(12.0, 15.0);
    final labelFs = (sw * 0.030).clamp(11.0, 13.0);
    final btnPadV = (sh * 0.017).clamp(13.0, 20.0);
    final btnFs = (sw * 0.037).clamp(13.0, 16.0);
    final cardPadH = (sw * 0.05).clamp(16.0, 24.0);
    final cardPadV = (sh * 0.020).clamp(14.0, 22.0);
    final rowIconSize = (sw * 0.045).clamp(16.0, 20.0);
    final rowIconPad = (sw * 0.022).clamp(8.0, 12.0);
    final rowIconRadius = (sw * 0.026).clamp(9.0, 12.0);
    final cardRadius = (sw * 0.044).clamp(14.0, 20.0);
    final btnRadius = (sw * 0.038).clamp(12.0, 16.0);
    final gapSm = sh * 0.012;
    final gapMd = sh * 0.024;
    final gapLg = sh * 0.040;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                  hPad, safeTop > 0 ? 20 : 28, hPad, 28 + safeBot),
              child: ConstrainedBox(
                constraints:
                BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _isLoading
                        ? _KycShimmer(
                      key: const ValueKey('shimmer'),
                      card: card,
                      divider: divider,
                      iconWrap: iconWrap,
                      titleFs: titleFs,
                      bodyFs: bodyFs,
                      btnPadV: btnPadV,
                      cardPadH: cardPadH,
                      cardPadV: cardPadV,
                      cardRadius: cardRadius,
                      btnRadius: btnRadius,
                      gapSm: gapSm,
                      gapMd: gapMd,
                      gapLg: gapLg,
                    )
                        : _KycContent(
                      key: const ValueKey('content'),
                      primary: primary,
                      card: card,
                      divider: divider,
                      t1: t1,
                      t2: t2,
                      iconWrap: iconWrap,
                      iconInner: iconInner,
                      titleFs: titleFs,
                      bodyFs: bodyFs,
                      labelFs: labelFs,
                      btnPadV: btnPadV,
                      btnFs: btnFs,
                      cardPadH: cardPadH,
                      cardPadV: cardPadV,
                      rowIconSize: rowIconSize,
                      rowIconPad: rowIconPad,
                      rowIconRadius: rowIconRadius,
                      cardRadius: cardRadius,
                      btnRadius: btnRadius,
                      gapSm: gapSm,
                      gapMd: gapMd,
                      gapLg: gapLg,
                      onRefresh: _refresh,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SUCCESS POPUP
// ─────────────────────────────────────────────────────────────────────────────

class _SuccessPopup extends StatefulWidget {
  final ThemeData theme;
  final double sw, sh, titleFs, bodyFs, btnFs, btnPadV;
  final VoidCallback onGoToDashboard;

  const _SuccessPopup({
    required this.theme,
    required this.sw,
    required this.sh,
    required this.titleFs,
    required this.bodyFs,
    required this.btnFs,
    required this.btnPadV,
    required this.onGoToDashboard,
  });

  @override
  State<_SuccessPopup> createState() => _SuccessPopupState();
}

class _SuccessPopupState extends State<_SuccessPopup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scale = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut),
    );
    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _ctrl, curve: const Interval(0.0, 0.5, curve: Curves.easeIn)),
    );
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final card = theme.cardColor;
    final divider = theme.dividerColor;
    final primary = theme.colorScheme.primary;
    final t1 = theme.colorScheme.onSurface;
    final t2 = theme.colorScheme.onSurface.withOpacity(0.55);
    final sw = widget.sw;

    final iconWrap = (sw * 0.22).clamp(76.0, 100.0);
    final iconInner = (sw * 0.11).clamp(30.0, 44.0);
    final checkSize = (sw * 0.075).clamp(26.0, 38.0);
    final popupPadH = (sw * 0.06).clamp(20.0, 28.0);
    final popupPadV = (sw * 0.07).clamp(22.0, 32.0);
    final btnRadius = (sw * 0.038).clamp(12.0, 16.0);

    return FadeTransition(
      opacity: _fade,
      child: ScaleTransition(
        scale: _scale,
        child: Container(
          padding: EdgeInsets.fromLTRB(
              popupPadH, popupPadV, popupPadH, popupPadV),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular((sw * 0.055).clamp(18.0, 28.0)),
            border: Border.all(color: divider, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              /// ── ANIMATED SUCCESS ICON ──
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.5, end: 1.0),
                duration: const Duration(milliseconds: 700),
                curve: Curves.elasticOut,
                builder: (_, v, child) =>
                    Transform.scale(scale: v, child: child),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: iconWrap,
                      height: iconWrap,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF0A2A1A),
                        border: Border.all(
                          color: const Color(0xFF16A34A).withOpacity(0.3),
                          width: 1.5,
                        ),
                      ),
                    ),
                    Container(
                      width: iconWrap * 0.7,
                      height: iconWrap * 0.7,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF16A34A),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.check_rounded,
                          size: checkSize,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: (sw * 0.055).clamp(16.0, 24.0)),

              /// ── TITLE ──
              Text(
                "Verification Complete!",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: widget.titleFs,
                  fontWeight: FontWeight.w700,
                  color: t1,
                  letterSpacing: -0.3,
                  height: 1.2,
                ),
              ),

              SizedBox(height: (sw * 0.022).clamp(8.0, 12.0)),

              /// ── BODY ──
              Text(
                "Your KYC and vehicle documents have\nbeen approved. You're ready to drive!",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: widget.bodyFs,
                  color: t2,
                  height: 1.65,
                ),
              ),

              SizedBox(height: (sw * 0.05).clamp(16.0, 24.0)),

              /// ── DIVIDER ──
              Divider(color: divider, height: 1),

              SizedBox(height: (sw * 0.04).clamp(14.0, 20.0)),

              /// ── STATUS PILLS ──
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ApprovedPill(
                    icon: Icons.person_outline_rounded,
                    label: "KYC",
                    sw: sw,
                  ),
                  SizedBox(width: (sw * 0.03).clamp(10.0, 14.0)),
                  _ApprovedPill(
                    icon: Icons.directions_car_outlined,
                    label: "Vehicle",
                    sw: sw,
                  ),
                ],
              ),

              SizedBox(height: (sw * 0.06).clamp(20.0, 28.0)),

              /// ── GO TO DASHBOARD ──
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: widget.onGoToDashboard,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: widget.btnPadV),
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(btnRadius),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Go to Dashboard",
                        style: TextStyle(
                          fontSize: widget.btnFs,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(Icons.arrow_forward_rounded,
                          size: widget.btnFs + 2, color: Colors.white),
                    ],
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
// APPROVED PILL
// ─────────────────────────────────────────────────────────────────────────────

class _ApprovedPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final double sw;

  const _ApprovedPill({
    required this.icon,
    required this.label,
    required this.sw,
  });

  @override
  Widget build(BuildContext context) {
    final fs = (sw * 0.030).clamp(11.0, 13.0);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: (sw * 0.035).clamp(12.0, 16.0),
        vertical: (sw * 0.018).clamp(6.0, 9.0),
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0A2A1A),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: const Color(0xFF16A34A).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded,
              size: fs + 3, color: const Color(0xFF4ADE80)),
          SizedBox(width: (sw * 0.016).clamp(5.0, 8.0)),
          Text(
            "$label Approved",
            style: TextStyle(
              fontSize: fs,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF4ADE80),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CONTENT  (unchanged from previous)
// ─────────────────────────────────────────────────────────────────────────────

class _KycContent extends StatelessWidget {
  final Color primary, card, divider, t1, t2;
  final double iconWrap, iconInner, titleFs, bodyFs, labelFs;
  final double btnPadV, btnFs, cardPadH, cardPadV;
  final double rowIconSize, rowIconPad, rowIconRadius;
  final double cardRadius, btnRadius;
  final double gapSm, gapMd, gapLg;
  final VoidCallback onRefresh;

  const _KycContent({
    super.key,
    required this.primary,
    required this.card,
    required this.divider,
    required this.t1,
    required this.t2,
    required this.iconWrap,
    required this.iconInner,
    required this.titleFs,
    required this.bodyFs,
    required this.labelFs,
    required this.btnPadV,
    required this.btnFs,
    required this.cardPadH,
    required this.cardPadV,
    required this.rowIconSize,
    required this.rowIconPad,
    required this.rowIconRadius,
    required this.cardRadius,
    required this.btnRadius,
    required this.gapSm,
    required this.gapMd,
    required this.gapLg,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Spacer(),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.6, end: 1.0),
          duration: const Duration(milliseconds: 650),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            width: iconWrap,
            height: iconWrap,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: primary.withOpacity(0.09),
              border: Border.all(color: primary.withOpacity(0.18), width: 1.5),
            ),
            child: Center(
              child: Icon(Icons.hourglass_top_rounded,
                  size: iconInner, color: primary),
            ),
          ),
        ),
        SizedBox(height: gapLg),
        Text(
          "Verification Pending",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: titleFs,
            fontWeight: FontWeight.w700,
            color: t1,
            letterSpacing: -0.4,
            height: 1.2,
          ),
        ),
        SizedBox(height: gapSm),
        Text(
          "Your KYC and vehicle documents are under\nreview. Approval usually takes a few hours.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: bodyFs, color: t2, height: 1.65),
        ),
        SizedBox(height: gapLg),
        Container(
          width: double.infinity,
          padding:
          EdgeInsets.symmetric(horizontal: cardPadH, vertical: cardPadV),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(cardRadius),
            border: Border.all(color: divider, width: 1),
          ),
          child: Column(
            children: [
              _StatusRow(
                icon: Icons.person_outline_rounded,
                label: "KYC Documents",
                primary: primary,
                t1: t1,
                labelFs: labelFs,
                iconSize: rowIconSize,
                iconPad: rowIconPad,
                iconRadius: rowIconRadius,
              ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: gapMd * 0.6),
                child: Divider(color: divider, height: 1),
              ),
              _StatusRow(
                icon: Icons.directions_car_outlined,
                label: "Vehicle Documents",
                primary: primary,
                t1: t1,
                labelFs: labelFs,
                iconSize: rowIconSize,
                iconPad: rowIconPad,
                iconRadius: rowIconRadius,
              ),
            ],
          ),
        ),
        const Spacer(),
        SizedBox(height: gapMd),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: onRefresh,
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: btnPadV),
              backgroundColor: primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(btnRadius),
              ),
            ),
            child: Text("Check Again",
                style:
                TextStyle(fontSize: btnFs, fontWeight: FontWeight.w600)),
          ),
        ),
        SizedBox(height: gapSm),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => AppUserType.switchTo(kUserTypeCustomer),
            icon: Icon(Icons.swap_horiz_rounded, size: btnFs + 2, color: t1),
            label: Text(
              "Switch to Passenger",
              style: TextStyle(
                  fontSize: btnFs, color: t1, fontWeight: FontWeight.w500),
            ),
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: btnPadV),
              side: BorderSide(color: divider, width: 1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(btnRadius),
              ),
            ),
          ),
        ),
        SizedBox(height: gapSm),
        GestureDetector(
          onTap: () {},
          child: Text(
            "Need help? Contact support",
            style: TextStyle(
              fontSize: labelFs,
              color: primary,
              decoration: TextDecoration.underline,
              decorationColor: primary,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// STATUS ROW
// ─────────────────────────────────────────────────────────────────────────────

class _StatusRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color primary, t1;
  final double labelFs, iconSize, iconPad, iconRadius;

  const _StatusRow({
    super.key,
    required this.icon,
    required this.label,
    required this.primary,
    required this.t1,
    required this.labelFs,
    required this.iconSize,
    required this.iconPad,
    required this.iconRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(iconPad),
          decoration: BoxDecoration(
            color: primary.withOpacity(0.09),
            borderRadius: BorderRadius.circular(iconRadius),
          ),
          child: Icon(icon, size: iconSize, color: primary),
        ),
        SizedBox(width: iconPad + 2),
        Expanded(
          child: Text(label,
              style: TextStyle(
                  fontSize: labelFs,
                  color: t1,
                  fontWeight: FontWeight.w500)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF2D2500),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            "Under Review",
            style: TextStyle(
              fontSize: labelFs - 0.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFFF59E0B),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SHIMMER  (unchanged)
// ─────────────────────────────────────────────────────────────────────────────

class _KycShimmer extends StatelessWidget {
  final Color card, divider;
  final double iconWrap, titleFs, bodyFs, btnPadV;
  final double cardPadH, cardPadV, cardRadius, btnRadius;
  final double gapSm, gapMd, gapLg;

  const _KycShimmer({
    super.key,
    required this.card,
    required this.divider,
    required this.iconWrap,
    required this.titleFs,
    required this.bodyFs,
    required this.btnPadV,
    required this.cardPadH,
    required this.cardPadV,
    required this.cardRadius,
    required this.btnRadius,
    required this.gapSm,
    required this.gapMd,
    required this.gapLg,
  });

  @override
  Widget build(BuildContext context) {
    final btnH = btnPadV * 2 + 22.0;
    return Column(
      children: [
        const Spacer(),
        Center(child: _S(width: iconWrap, height: iconWrap, radius: iconWrap / 2)),
        SizedBox(height: gapLg),
        Center(child: _S(width: 180, height: titleFs + 4, radius: 8)),
        SizedBox(height: gapSm),
        Center(child: _S(width: 240, height: bodyFs + 2, radius: 6)),
        SizedBox(height: gapSm * 0.6),
        Center(child: _S(width: 190, height: bodyFs + 2, radius: 6)),
        SizedBox(height: gapLg),
        Container(
          width: double.infinity,
          padding:
          EdgeInsets.symmetric(horizontal: cardPadH, vertical: cardPadV),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(cardRadius),
            border: Border.all(color: divider, width: 1),
          ),
          child: Column(
            children: [
              const _ShimmerRow(),
              Padding(
                padding: EdgeInsets.symmetric(vertical: gapMd * 0.6),
                child: Divider(color: divider, height: 1),
              ),
              const _ShimmerRow(),
            ],
          ),
        ),
        const Spacer(),
        SizedBox(height: gapMd),
        _S(width: double.infinity, height: btnH, radius: btnRadius),
        SizedBox(height: gapSm),
        _S(width: double.infinity, height: btnH, radius: btnRadius),
        SizedBox(height: gapSm),
        Center(child: _S(width: 150, height: bodyFs, radius: 6)),
      ],
    );
  }
}

class _ShimmerRow extends StatelessWidget {
  const _ShimmerRow();
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _S(width: 34, height: 34, radius: 10),
        const SizedBox(width: 12),
        Expanded(child: _S(width: double.infinity, height: 13, radius: 6)),
        const SizedBox(width: 12),
        _S(width: 82, height: 26, radius: 20),
      ],
    );
  }
}

class _S extends StatefulWidget {
  final double width, height, radius;
  const _S({required this.width, required this.height, required this.radius});
  @override
  State<_S> createState() => _SState();
}

class _SState extends State<_S> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat();
    _a = Tween<double>(begin: -1.5, end: 2.5)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? const Color(0xFF1E2125) : const Color(0xFFE8E8E8);
    final shine = dark ? const Color(0xFF2C3038) : const Color(0xFFF5F5F5);
    return AnimatedBuilder(
      animation: _a,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: LinearGradient(
            stops: const [0.0, 0.5, 1.0],
            colors: [base, shine, base],
            transform: _Slide(_a.value),
          ),
        ),
      ),
    );
  }
}

class _Slide extends GradientTransform {
  final double v;
  const _Slide(this.v);
  @override
  Matrix4? transform(Rect b, {TextDirection? textDirection}) =>
      Matrix4.translationValues(b.width * v, 0, 0);
}