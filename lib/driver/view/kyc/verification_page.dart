import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:onpick/main.dart';
import 'package:onpick/network/api_services.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/driver/view/kyc/UploadDocumentsScreen.dart';
import 'package:onpick/driver/view/kyc/VehiclePhotosScreen.dart';
import 'package:onpick/driver/view/Ride/DriverDashboardScreen.dart';
import 'package:onpick/utils/InternetChecker.dart';
import 'package:onpick/widgets/role_switcher.dart';

import '../../../const/colors.dart';

// ─────────────────────────────────────────────────────────────────────────────
// DRIVER VERIFICATION GATE SCREEN
//
// Shown when the driver has NOT completed KYC / vehicle registration.
// Mirrors InDrive's "complete your profile" gate:
//   • Yellow accent, pure black bg
//   • Step checklist showing what's done / pending
//   • "Add Documents" CTA  →  UploadDocumentsScreen
//   • "Switch to Passenger" ghost button  →  AppUserType.switchTo(customer)
//   • WillPopScope / back button both switch to passenger (no plain pop)
// ─────────────────────────────────────────────────────────────────────────────

class DriverVerificationGateScreen extends StatefulWidget {
  final bool profileDone;
  final bool kycDone;
  final bool vehicleDone;

  const DriverVerificationGateScreen({
    super.key,
    required this.profileDone,
    required this.kycDone,
    required this.vehicleDone,
  });

  @override
  State<DriverVerificationGateScreen> createState() =>
      _DriverVerificationGateScreenState();
}

class _DriverVerificationGateScreenState
    extends State<DriverVerificationGateScreen>
    with SingleTickerProviderStateMixin {
  // ── palette ──────────────────────────────────────────────────────────────
  static const _bg = Color(0xFF0A0A0A);
  static const _surface = Color(0xFF141414);
  static const _card = Color(0xFF1A1A1A);
  static const _border = Color(0xFF2C2C2C);
  static const _accent = Color(0xFFFFD600);
  static const _accentDim = Color(0x1AFFD600);
  static const _success = Color(0xFF22C55E);
  static const _successDim = Color(0x1A22C55E);
  static const _textPrimary = Color(0xFFFFFFFF);
  static const _textSecondary = Color(0xFF8A8A8A);
  static const _textMuted = Color(0xFF4A4A4A);

  late final AnimationController _entryCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  // ── re-check after returning from KYC / vehicle screens ──────────────────
  Future<void> _recheckAndNavigate() async {
    try {
      final res = await AppConfig.get(ApiServices.auth, "/api/v1/users/me");
      final userData = res.data["data"];
      final profile = userData["profile"];
      final steps = userData["onboarding_status"]["driver"]["steps"] as List;

      bool _step(String key) =>
          steps.firstWhere(
            (e) => e["key"] == key,
            orElse: () => {"completed": false},
          )["completed"] ??
          false;

      if (!mounted) return;

      final profileDone = profile != null && _step("profile");
      final kycDone = _step("kyc_documents_uploaded");
      final vehicleDone = _step("vehicle_registered");

      if (profileDone && kycDone && vehicleDone) {
        // Fully verified — go to dashboard
        Get.off(
          () => const DriverDashboardScreen(),
          transition: Transition.fadeIn,
        );
      } else {
        // Still incomplete — refresh this gate with updated step state
        Get.off(
          () => DriverVerificationGateScreen(
            profileDone: profileDone,
            kycDone: kycDone,
            vehicleDone: vehicleDone,
          ),
          transition: Transition.fadeIn,
        );
      }
    } catch (_) {
      // Network error — stay on this screen, do nothing
    }
  }

  // ── CTA: go to the right next step ───────────────────────────────────────
  void _onAddDocuments() {
    HapticFeedback.mediumImpact();
    if (!widget.kycDone) {
      Get.to(
        () => UploadDocumentsScreen(),
        transition: Transition.rightToLeft,
      )?.then((_) => _recheckAndNavigate());
    } else if (!widget.vehicleDone) {
      Get.to(
        () => VehiclePhotosScreen(),
        transition: Transition.rightToLeft,
      )?.then((_) => _recheckAndNavigate());
    }
  }

  // ── back / switch to passenger ────────────────────────────────────────────
  Future<void> _switchToPassenger() async {
    HapticFeedback.lightImpact();
    await AppUserType.switchTo(kUserTypeCustomer);
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return WillPopScope(
      onWillPop: () async {
        await _switchToPassenger();
        return false;
      },
      child: ConnectivityChecker.checkInternetManagerWidget(
         Scaffold(
          backgroundColor: bg,
          body: SafeArea(
            child: FadeTransition(
              opacity: _entryCtrl,
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0, 0.06),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: _entryCtrl,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                child: Column(
                  children: [
                    // ── top bar ──────────────────────────────────────────────
                    _TopBar(onBack: _switchToPassenger),

                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 32),

                            // ── hero ────────────────────────────────────────
                            _HeroSection(),
                            const SizedBox(height: 26),

                            // ── step tracker ────────────────────────────────
                            _StepTracker(
                              profileDone: widget.profileDone,
                              kycDone: widget.kycDone,
                              vehicleDone: widget.vehicleDone,
                            ),
                            const SizedBox(height: 28),

                            // ── info card ───────────────────────────────────
                            _InfoCard(),
                            const SizedBox(height: 36),
                          ],
                        ),
                      ),
                    ),

                    // ── bottom actions ───────────────────────────────────────
                    _BottomActions(
                      onAddDocuments: _onAddDocuments,
                      onSwitchPassenger: _switchToPassenger,
                      nextLabel: !widget.kycDone
                          ? 'Upload Documents'
                          : 'Add Vehicle Photos',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),() {
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (BuildContext context) => super.widget));
      })

    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TOP BAR
// ─────────────────────────────────────────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  const _TopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          // back button → switches to passenger
          GestureDetector(
            onTap: onBack,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color:  bg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF2C2C2C), width: 1),
              ),
              child:  Icon(
                Icons.arrow_back,
                size: 16,
                color: t1,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Driver Account',
            style: GoogleFonts.sora(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: t1,
            ),
          ),
          const Spacer(),
          // InDrive-style role pill (read-only indicator)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x1AFFD600),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: kPrimaryColor.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                 Icon(
                  Icons.drive_eta_rounded,
                  color: t1,
                  size: 13,
                ),
                const SizedBox(width: 5),
                Text(
                  'Driver',
                  style: GoogleFonts.sora(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: t1,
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
// HERO SECTION
// ─────────────────────────────────────────────────────────────────────────────
class _HeroSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // icon
       Row(
         children: [
           Container(
             width: 64,
             height: 64,
             decoration: BoxDecoration(
               color: bg,
               borderRadius: BorderRadius.circular(20),
             ),
             child: Stack(
               alignment: Alignment.center,
               children: [
                 // subtle glow ring
                 Container(
                   width: 56,
                   height: 56,
                   decoration: BoxDecoration(
                     shape: BoxShape.circle,
                     border: Border.all(
                       color: kPrimaryColor.withOpacity(0.15),
                       width: 1,
                     ),
                   ),
                 ),
                  Icon(
                   Icons.shield_outlined,
                   color: t1,
                   size: 30,
                 ),
               ],
             ),
           ),
           const SizedBox(width: 20),
           Text(
             'Complete your\ndriver profile',
             style: GoogleFonts.sora(
               fontSize: 25,
               fontWeight: FontWeight.w800,
               color: t1,
               height: 1.10,
               letterSpacing: -0.5,
             ),
           ),

         ],
       ),
        const SizedBox(height: 10),
        Text(
          'Verify your identity and vehicle to start accepting rides.',
          style: GoogleFonts.sora(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: t1,
            height: 1.55,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// STEP TRACKER  — InDrive-style vertical step list
// ─────────────────────────────────────────────────────────────────────────────
class _StepTracker extends StatelessWidget {
  final bool profileDone;
  final bool kycDone;
  final bool vehicleDone;

  const _StepTracker({
    required this.profileDone,
    required this.kycDone,
    required this.vehicleDone,
  });

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    final steps = [
      _StepData(
        icon: Icons.person_outline_rounded,
        title: 'Personal Profile',
        desc: 'Name, photo & contact details',
        done: profileDone,
      ),
      _StepData(
        icon: Icons.article_outlined,
        title: 'Identity Documents',
        desc: 'Aadhaar, PAN & Driving License',
        done: kycDone,
      ),
      _StepData(
        icon: Icons.directions_car_outlined,
        title: 'Vehicle Registration',
        desc: 'Vehicle photos & RC details',
        done: vehicleDone,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF2C2C2C), width: 1),
      ),
      child: Column(
        children: List.generate(steps.length, (i) {
          final s = steps[i];
          final isLast = i == steps.length - 1;
          // "active" = the first incomplete step
          final isActive = !s.done && (i == 0 || steps[i - 1].done);

          return _StepRow(
            step: s,
            index: i,
            isLast: isLast,
            isActive: isActive,
          );
        }),
      ),
    );
  }
}

class _StepData {
  final IconData icon;
  final String title;
  final String desc;
  final bool done;
  const _StepData({
    required this.icon,
    required this.title,
    required this.desc,
    required this.done,
  });
}

class _StepRow extends StatelessWidget {
  final _StepData step;
  final int index;
  final bool isLast;
  final bool isActive;

  const _StepRow({
    required this.step,
    required this.index,
    required this.isLast,
    required this.isActive,
  });

  static const _accent = kPrimaryColor;
  static const _accentDim = Color(0x1AFFD600);
  static const _success = Color(0xFF22C55E);
  static const _successDim = Color(0x1A22C55E);
  static const _border = Color(0xFF2C2C2C);

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    final Color dotBg = step.done
        ? _successDim
        : isActive
        ? _accentDim
        : bg ;
    final Color dotColor = step.done
        ? _success
        : isActive
        ? _accent
        : const Color(0xFF4A4A4A);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Row(
            children: [
              // step icon circle
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: dotBg,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: step.done
                        ? _success.withOpacity(0.3)
                        : isActive
                        ? _accent.withOpacity(0.3)
                        : _border,
                    width: 1,
                  ),
                ),
                child: Icon(
                  step.done ? Icons.check_rounded : step.icon,
                  color: dotColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              // labels
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: GoogleFonts.sora(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: step.done
                            ? const Color(0xFF8A8A8A)
                            : t1,
                        decoration: step.done
                            ? TextDecoration.lineThrough
                            : null,
                        decorationColor: const Color(0xFF8A8A8A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      step.desc,
                      style: GoogleFonts.sora(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: t2,
                      ),
                    ),
                  ],
                ),
              ),
              // status badge
              if (step.done)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _successDim,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Done',
                    style: GoogleFonts.sora(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _success,
                    ),
                  ),
                )
              else if (isActive)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _accentDim,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Required',
                    style: GoogleFonts.sora(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _accent,
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Pending',
                    style: GoogleFonts.sora(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: t1,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (!isLast)
          Padding(
            padding: const EdgeInsets.only(left: 36),
            child: Container(height: 1, color: _border),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// INFO CARD
// ─────────────────────────────────────────────────────────────────────────────
class _InfoCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0x0DFFD600),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: kPrimaryColor.withOpacity(0.15),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.access_time_rounded,
            color: kPrimaryColor,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Verification takes ~30 minutes',
                  style: GoogleFonts.sora(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: kPrimaryColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Once submitted, our team reviews your documents. You\'ll be notified as soon as your account is activated.',
                  style: GoogleFonts.sora(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: const Color(0xFF8A8A8A),
                    height: 1.5,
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
// BOTTOM ACTIONS
// ─────────────────────────────────────────────────────────────────────────────
class _BottomActions extends StatelessWidget {
  final VoidCallback onAddDocuments;
  final VoidCallback onSwitchPassenger;
  final String nextLabel;

  const _BottomActions({
    required this.onAddDocuments,
    required this.onSwitchPassenger,
    required this.nextLabel,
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
      decoration:  BoxDecoration(
        color: bg,
        border: Border(top: BorderSide(color: Color(0xFF1E1E1E), width: 1)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).padding.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // primary CTA
          SizedBox(
            width: double.infinity,
            height: 54,
            child: GestureDetector(
              onTap: onAddDocuments,
              child: Container(
                decoration: BoxDecoration(
                  color: kPrimaryColor,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: kPrimaryColor.withOpacity(0.25),
                      blurRadius: 20,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.upload_file_rounded,
                      color: Colors.black,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      nextLabel,
                      style: GoogleFonts.sora(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // ghost CTA — switch to passenger
          SizedBox(
            width: double.infinity,
            height: 48,
            child: GestureDetector(
              onTap: onSwitchPassenger,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF2C2C2C), width: 1),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.person_rounded,
                      color: Color(0xFF8A8A8A),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Switch to Passenger',
                      style: GoogleFonts.sora(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF8A8A8A),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
