import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'ride_tracking_screen.dart'; // for kBg, kSurface, etc.

class DriverCard extends StatelessWidget {
  final String otp;
  final String driverName;
  final String? avatarUrl;
  final bool arrived;
  final bool rideStarted;
  final String eta;
  final String distance;
  final double fare;
  final String driverId;
  final String pickupAddress;
  final String destinationAddress;
  final bool canCancel;
  final VoidCallback onCancel;

  const DriverCard({
    super.key,
    required this.otp,
    required this.driverName,
    required this.arrived,
    required this.rideStarted,
    required this.eta,
    required this.distance,
    required this.fare,
    required this.driverId,
    required this.pickupAddress,
    required this.destinationAddress,
    required this.canCancel,
    required this.onCancel,
    this.avatarUrl,
  });

  // ── Phase config ──────────────────────────────────────────────────────────
  String get _phaseLabel {
    if (rideStarted) return 'En route to destination';
    if (arrived) return 'Driver has arrived';
    return 'Driver is on the way';
  }

  Color get _phaseColor {
    if (rideStarted) return kGreen;
    if (arrived) return kAmber;
    return kBlue;
  }

  IconData get _phaseIcon {
    if (rideStarted) return Icons.navigation_rounded;
    if (arrived) return Icons.place_rounded;
    return Icons.directions_car_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 24,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: kSurface3,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              14,
              16,
              MediaQuery.of(context).padding.bottom + 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Phase pill ──────────────────────────────────────────────
                _PhasePill(
                  label: _phaseLabel,
                  color: _phaseColor,
                  icon: _phaseIcon,
                ),
                const SizedBox(height: 14),

                // ── Driver row ──────────────────────────────────────────────
                Row(
                  children: [
                    _DriverAvatar(name: driverName, avatarUrl: avatarUrl),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            driverName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: kText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 13,
                                color: kAmber,
                              ),
                              const SizedBox(width: 3),
                              const Text(
                                '4.9',
                                style: TextStyle(fontSize: 12, color: kText2),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                width: 3,
                                height: 3,
                                decoration: const BoxDecoration(
                                  color: kText3,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.phone_rounded,
                                size: 12,
                                color: kText3,
                              ),
                              const SizedBox(width: 3),
                              const Text(
                                'Call driver',
                                style: TextStyle(fontSize: 12, color: kText2),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // OTP box
                    _OtpBox(otp: otp),
                  ],
                ),
                const SizedBox(height: 14),
                _Divider(),
                const SizedBox(height: 14),

                // ── ETA + Distance + Fare row ───────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.access_time_rounded,
                        label: arrived ? 'Waiting' : 'ETA',
                        value: arrived ? 'Here now' : eta,
                        valueColor: arrived ? kAmber : kGreen,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.route_rounded,
                        label: 'Distance',
                        value: distance,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _InfoTile(
                        icon: Icons.currency_rupee_rounded,
                        label: 'Fare',
                        value: '\$${fare.toStringAsFixed(0)}',
                        valueColor: kGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _Divider(),
                const SizedBox(height: 14),

                // ── Route summary ───────────────────────────────────────────
                _RouteRow(
                  pickupAddress: pickupAddress,
                  destinationAddress: destinationAddress,
                  rideStarted: rideStarted,
                ),
                const SizedBox(height: 14),

                // ── Cancel ──────────────────────────────────────────────────
                if (canCancel) _CancelButton(onTap: onCancel),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Phase pill ───────────────────────────────────────────────────────────────
class _PhasePill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  const _PhasePill({
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(100),
      border: Border.all(color: color.withOpacity(0.3)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    ),
  );
}

// ─── Driver avatar ────────────────────────────────────────────────────────────
class _DriverAvatar extends StatelessWidget {
  final String name;
  final String? avatarUrl;
  const _DriverAvatar({required this.name, this.avatarUrl});

  @override
  Widget build(BuildContext context) => Container(
    width: 50,
    height: 50,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: kSurface3,
      border: Border.all(color: kGreen.withOpacity(0.4), width: 2),
      boxShadow: [BoxShadow(color: kGreen.withOpacity(0.15), blurRadius: 12)],
    ),
    child: avatarUrl != null
        ? ClipOval(
            child: Image.network(
              avatarUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _initial(),
            ),
          )
        : _initial(),
  );

  Widget _initial() => Center(
    child: Text(
      name.isNotEmpty ? name[0].toUpperCase() : 'D',
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w900,
        color: kGreen,
      ),
    ),
  );
}

// ─── OTP box ──────────────────────────────────────────────────────────────────
class _OtpBox extends StatelessWidget {
  final String otp;
  const _OtpBox({required this.otp});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () {
      Clipboard.setData(ClipboardData(text: otp));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('OTP copied!', style: TextStyle(color: kText)),
          backgroundColor: kSurface2,
          duration: Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
        ),
      );
    },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: kGreen.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kGreen.withOpacity(0.35), width: 1.5),
      ),
      child: Column(
        children: [
          const Text(
            'OTP',
            style: TextStyle(
              fontSize: 9,
              color: kGreen,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            otp,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: kGreen,
              letterSpacing: 3,
            ),
          ),
        ],
      ),
    ),
  );
}

// ─── Info tile ────────────────────────────────────────────────────────────────
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    decoration: BoxDecoration(
      color: kSurface2,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: kBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 11, color: kText3),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 10, color: kText3)),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: valueColor ?? kText,
          ),
        ),
      ],
    ),
  );
}

// ─── Route row ────────────────────────────────────────────────────────────────
class _RouteRow extends StatelessWidget {
  final String pickupAddress;
  final String destinationAddress;
  final bool rideStarted;
  const _RouteRow({
    required this.pickupAddress,
    required this.destinationAddress,
    required this.rideStarted,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Column(
        children: [
          _dot(kGreen),
          Container(width: 2, height: 22, color: kBorderLt),
          _dot(kRed),
        ],
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pickupAddress,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: rideStarted ? kText3 : kText,
                decoration: rideStarted ? TextDecoration.lineThrough : null,
                decorationColor: kText3,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            Text(
              destinationAddress,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: kText,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    ],
  );

  Widget _dot(Color c) => Container(
    width: 9,
    height: 9,
    decoration: BoxDecoration(
      color: c,
      shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: c.withOpacity(0.4), blurRadius: 5)],
    ),
  );
}

// ─── Cancel button ────────────────────────────────────────────────────────────
class _CancelButton extends StatelessWidget {
  final VoidCallback onTap;
  const _CancelButton({required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      height: 48,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kRed.withOpacity(0.3)),
        color: kRed.withOpacity(0.06),
      ),
      child: const Center(
        child: Text(
          'Cancel Ride',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: kRed,
          ),
        ),
      ),
    ),
  );
}

// ─── Divider ──────────────────────────────────────────────────────────────────
class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, color: kBorder);
}
