import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/customer/controller/ride/controller/rideHistory_controller.dart';
import 'package:onpick/network/app_config.dart';
import 'package:onpick/utils/InternetChecker.dart';

// ── Status semantic colors (theme-independent, intentional brand colors) ──────
const _clrCompleted = Color(0xFF3FD68F);
const _clrArrived   = Color(0xFFF59E0B);
const _clrAccepted  = Color(0xFF60A5FA);
const _clrCancelled = Color(0xFFF87171);


@immutable
class RideThemeExt extends ThemeExtension<RideThemeExt> {
  const RideThemeExt({
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.accent,
  });

  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color accent;

  factory RideThemeExt.light() => const RideThemeExt(
    surface:    Color(0xFFF5F5F7),
    surfaceAlt: Color(0xFFECECF0),
    border:     Color(0xFFDDDDE5),
    accent:     Color(0xFF7C6FF7),
  );

  factory RideThemeExt.dark() => const RideThemeExt(
    surface:    Color(0xFF1A1A22),
    surfaceAlt: Color(0xFF222230),
    border:     Color(0xFF2E2E3E),
    accent:     Color(0xFF7C6FF7),
  );

  @override
  RideThemeExt copyWith({Color? surface, Color? surfaceAlt, Color? border, Color? accent}) =>
      RideThemeExt(
        surface:    surface    ?? this.surface,
        surfaceAlt: surfaceAlt ?? this.surfaceAlt,
        border:     border     ?? this.border,
        accent:     accent     ?? this.accent,
      );

  @override
  RideThemeExt lerp(RideThemeExt? other, double t) {
    if (other is! RideThemeExt) return this;
    return RideThemeExt(
      surface:    Color.lerp(surface,    other.surface,    t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border:     Color.lerp(border,     other.border,     t)!,
      accent:     Color.lerp(accent,     other.accent,     t)!,
    );
  }
}

// ── Convenience accessor ───────────────────────────────────────────────────────
extension _ThemeX on BuildContext {
  RideThemeExt get rideExt =>
      Theme.of(this).extension<RideThemeExt>() ??
          (Theme.of(this).brightness == Brightness.dark
              ? RideThemeExt.dark()
              : RideThemeExt.light());
}

// ─────────────────────────────────────────────────────────────────────────────

class RideHistoryScreen extends StatelessWidget {
  RideHistoryScreen({super.key});

  final RideHistoryController controller = Get.put(RideHistoryController());

  @override
  Widget build(BuildContext context) {
    // final driverId = ApiConfig.pref.getString("user_id");
    // controller.fetchRideHistory(driverId!);

    final theme  = Theme.of(context);
    final ext    = context.rideExt;
    final t2     = theme.colorScheme.onSurface.withOpacity(0.45);

    return ConnectivityChecker.checkInternetManagerWidget(
       GetBuilder<RideHistoryController>(
         initState: (_) async {
           final driverId = AppConfig.pref.getString("user_id");
           await controller.fetchRideHistory(driverId!);
         },
         builder: (controller) {
           return Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            appBar: _buildAppBar(context),
            body: Obx(() {
              if (controller.isLoading.value) {
                return Center(
                  child: CircularProgressIndicator(color: ext.accent),
                );
              }

              final grouped = controller.groupedRides;

              if (grouped.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.history_rounded,
                        size: 52,
                        color: t2.withOpacity(0.35),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        "No rides found",
                        style: TextStyle(color: t2, fontSize: 15),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                  color: Colors.orangeAccent,
                  onRefresh: () async {
                    final driverId = AppConfig.pref.getString("user_id");
                    await controller.fetchRideHistory(driverId!);
                  },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(), // important
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  children: grouped.entries
                      .expand(
                        (entry) => [
                      _sectionLabel(context, entry.key),
                      ...entry.value.map((r) => _RideTile(ride: r)),
                      const SizedBox(height: 8),
                    ],
                  )
                      .toList(),
                ),
              );
            }),
                 );
         }
       ), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (BuildContext context) =>  RideHistoryScreen()),
      );
    },
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    final theme  = Theme.of(context);
    final ext    = context.rideExt;
    final onSurf = theme.colorScheme.onSurface;

    return AppBar(
      backgroundColor: theme.scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back_ios_new_rounded, color: onSurf, size: 18),
        onPressed: () => Get.back(),
      ),
      centerTitle: true,
      title: Text(
        "Ride History",
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: onSurf,
          letterSpacing: 0.2,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            icon: Icon(Icons.tune_rounded, color: onSurf, size: 20),
            onPressed: () => _showStatusFilter(context),
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 0.5, color: ext.border),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String title) {
    final ext = context.rideExt;
    final t2  = Theme.of(context).colorScheme.onSurface.withOpacity(0.45);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(child: Container(height: 0.5, color: ext.border)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              title,
              style: TextStyle(
                color: t2,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ),
          Expanded(child: Container(height: 0.5, color: ext.border)),
        ],
      ),
    );
  }

  void _showStatusFilter(BuildContext context) {
    String temp = controller.selectedStatus.value;
    final ext   = context.rideExt;
    final t1    = Theme.of(context).colorScheme.onSurface;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: ext.surfaceAlt,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setState) => SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: ext.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    "Filter by status",
                    style: TextStyle(
                      color: t1,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...RideHistoryController.filterOptions.map((s) {
                    final selected = temp == s;
                    return GestureDetector(
                      onTap: () => setState(() => temp = s),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? _clrArrived.withOpacity(0.12)
                              : ext.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? _clrArrived : ext.border,
                            width: selected ? 1.5 : 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _labelFor(s),
                                style: TextStyle(
                                  color: selected ? t1 : t1.withOpacity(0.85),
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            if (selected)
                              const Icon(
                                Icons.check_circle_rounded,
                                color: _clrArrived,
                                size: 18,
                              ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _clrArrived,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () {
                      controller.selectedStatus.value = temp;
                      Navigator.pop(context);
                    },
                    child: const Text(
                      "Apply Filter",
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _labelFor(String s) =>
      const {
        'All': 'All rides',
        'completed': 'Completed',
        'cancelled': 'Cancelled',
        'driver_arrived': 'Driver arrived',
        'accepted': 'Accepted',
      }[s] ??
          s;
}

// ── Ride tile ─────────────────────────────────────────────────────────────────
class _RideTile extends StatelessWidget {
  const _RideTile({required this.ride});
  final RideHistoryModel ride;

  @override
  Widget build(BuildContext context) {
    final theme    = Theme.of(context);
    final ext      = context.rideExt;
    final t1       = theme.colorScheme.onSurface;
    final t2       = theme.colorScheme.onSurface.withOpacity(0.45);
    final clr      = _statusColor(ride.status);
    final subtitle = ride.rideDurationMinutes != null
        ? "${ride.rideDurationMinutes} min trip"
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: ext.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: ext.border, width: 0.5),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          splashColor: ext.accent.withOpacity(0.06),
          highlightColor: ext.accent.withOpacity(0.03),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Status + fare ─────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _StatusBadge(status: ride.status, color: clr),
                    Text(
                      "\$${ride.fare.toStringAsFixed(0)}",
                      style: TextStyle(
                        color: t1,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // ── Route ─────────────────────────────────────────────
                _RouteRow(
                  pickup: ride.pickupAddress,
                  destination: ride.destinationAddress,
                  borderColor: ext.border,
                  primaryText: t1,
                  secondaryText: t2,
                ),
                const SizedBox(height: 12),
                // ── Meta row ──────────────────────────────────────────
                Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 12, color: t2),
                    const SizedBox(width: 4),
                    Text(
                      _formatTime(ride.createdAt),
                      style: TextStyle(color: t2, fontSize: 12),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(width: 10),
                      Container(
                        width: 3,
                        height: 3,
                        decoration: BoxDecoration(
                          color: t2,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Icon(Icons.timer_outlined, size: 12, color: t2),
                      const SizedBox(width: 4),
                      Text(
                        subtitle,
                        style: TextStyle(color: t2, fontSize: 12),
                      ),
                    ],
                    const Spacer(),
                    Text(
                      ride.vehicleType.toUpperCase(),
                      style: TextStyle(
                        color: t2,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h    = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m    = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return "$h:$m $ampm";
  }

  Color _statusColor(String status) =>
      const {
        'completed':     _clrCompleted,
        'cancelled':     _clrCancelled,
        'driver_arrived': _clrArrived,
        'accepted':      _clrAccepted,
      }[status] ??
          const Color(0xFF8A8AA0);
}

// ── Status badge ──────────────────────────────────────────────────────────────
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status, required this.color});
  final String status;
  final Color  color;

  @override
  Widget build(BuildContext context) {
    const labels = {
      'completed':      'Completed',
      'cancelled':      'Cancelled',
      'driver_arrived': 'Driver arrived',
      'accepted':       'Accepted',
      'started':        'In progress',
    };
    final label =
        labels[status] ?? (status[0].toUpperCase() + status.substring(1));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Route row ─────────────────────────────────────────────────────────────────
class _RouteRow extends StatelessWidget {
  const _RouteRow({
    required this.pickup,
    required this.destination,
    required this.borderColor,
    required this.primaryText,
    required this.secondaryText,
  });

  final String pickup;
  final String destination;
  final Color  borderColor;
  final Color  primaryText;
  final Color  secondaryText;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              const Icon(
                Icons.radio_button_checked_rounded,
                color: _clrCompleted,
                size: 14,
              ),
              Expanded(
                child: Container(
                  width: 1,
                  color: borderColor,
                  margin: const EdgeInsets.symmetric(vertical: 3),
                ),
              ),
              const Icon(
                Icons.location_on_rounded,
                color: _clrCancelled,
                size: 14,
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _truncate(pickup, 45),
                  style: TextStyle(
                    color: primaryText,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _truncate(destination, 45),
                  style: TextStyle(color: secondaryText, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _truncate(String s, int max) =>
      s.length > max ? '${s.substring(0, max)}…' : s;
}