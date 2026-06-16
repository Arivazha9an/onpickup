import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';
import 'package:onpick/driver/controller/ride/driver_rideQeue_controller.dart';
import 'package:onpick/driver/view/Ride/IncomingRequestScreen.dart';

class AllRideRequestsScreen extends StatefulWidget {
  final List<Map<String, dynamic>> rides;
  const AllRideRequestsScreen({super.key, required this.rides});

  @override
  State<AllRideRequestsScreen> createState() => _AllRideRequestsScreenState();
}

class _AllRideRequestsScreenState extends State<AllRideRequestsScreen> {
  final DriverRideQueueController controller = Get.find();
  String _activeFilter = 'All';

  static const _filters = [
    'All',
    'Nearby',
    'High fare',
    'Short trip',
    'Long trip',
  ];

  List<Map<String, dynamic>> get _filtered {
    final rides = controller.rideQueue;
    switch (_activeFilter) {
      case 'High fare':
        return [...rides]..sort((a, b) {
          final fa =
              double.tryParse(a['customerOfferedFare']?.toString() ?? '0') ??
                  0;
          final fb =
              double.tryParse(b['customerOfferedFare']?.toString() ?? '0') ??
                  0;
          return fb.compareTo(fa);
        });
      case 'Short trip':
        return rides.where((r) {
          final dist =
              double.tryParse(r['distance']?.toString() ?? '99') ?? 99;
          return dist <= 5;
        }).toList();
      case 'Long trip':
        return rides.where((r) {
          final dist = double.tryParse(r['distance']?.toString() ?? '0') ?? 0;
          return dist > 10;
        }).toList();
      default:
        return rides;
    }
  }

  @override
  Widget build(BuildContext context) {
    final w       = MediaQuery.of(context).size.width;
    final h       = MediaQuery.of(context).size.height;
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return Scaffold(
      backgroundColor: bg,
      appBar: _buildAppBar(theme, t1, t2, card, divider),
      body: Column(
        children: [
          _buildFilterRow(theme, card, divider, t2),
          Expanded(
            child: Obx(() {
              final rides = _filtered;
              if (rides.isEmpty) return _buildEmpty(t2);
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                itemCount: rides.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) => _RideRequestCard(
                  ride: rides[i],
                  theme: theme,
                  isNew: i == 0,
                  onTap: () => Get.to(
                        () => IncomingRequestScreen(requestData: rides[i]),
                    transition: Transition.rightToLeft,
                    duration: const Duration(milliseconds: 250),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
      ThemeData theme,
      Color t1,
      Color t2,
      Color card,
      Color divider,
      ) {
    return AppBar(
      backgroundColor: card,
      elevation: 0,
      centerTitle: true,
      leading: GestureDetector(
        onTap: () => Get.back(),
        child: Container(
          margin: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            shape: BoxShape.circle,
            border: Border.all(color: divider),
          ),
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 16,
            color: t1,
          ),
        ),
      ),
      title: Column(
        children: [
          Text(
            "All Requests",
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 17,
              color: t1,
            ),
          ),
          Obx(
                () => Text(
              "Live · ${controller.rideQueue.length} nearby",
              style: TextStyle(
                fontSize: 11,
                color: t2,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
      actions: [
        Obx(
              () => Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: kPrimaryColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kPrimaryColor.withOpacity(0.3)),
            ),
            child: Text(
              "${controller.rideQueue.length}",
              style: TextStyle(
                color: kPrimaryColor,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterRow(
      ThemeData theme,
      Color card,
      Color divider,
      Color t2,
      ) {
    return Container(
      color: card,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Row(
          children: _filters.map((f) {
            final active = f == _activeFilter;
            return GestureDetector(
              onTap: () => setState(() => _activeFilter = f),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: active
                      ? kPrimaryColor
                      : theme.scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: active ? kPrimaryColor : divider,
                  ),
                ),
                child: Text(
                  f,
                  style: TextStyle(
                    color: active ? Colors.white : t2,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildEmpty(Color t2) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 48, color: t2),
          const SizedBox(height: 12),
          Text(
            "No rides match this filter",
            style: TextStyle(color: t2, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

// ── Ride Request Card ──────────────────────────────────────────────────────
class _RideRequestCard extends StatefulWidget {
  final Map<String, dynamic> ride;
  final ThemeData theme;
  final bool isNew;
  final VoidCallback onTap;

  const _RideRequestCard({
    required this.ride,
    required this.theme,
    required this.isNew,
    required this.onTap,
  });

  @override
  State<_RideRequestCard> createState() => _RideRequestCardState();
}

class _RideRequestCardState extends State<_RideRequestCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.97,
      upperBound: 1.0,
    )..value = 1.0;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme   = widget.theme;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    final bg      = theme.scaffoldBackgroundColor;

    final ride       = widget.ride;
    final fare       = ride['offeredFare']?.toString() ?? '--';
    final pickup     = ride['pickup']?['address'] ?? 'Pickup location';
    final drop       = ride['drop']?['address'] ?? 'Drop location';
    final distance   = ride['distance']?.toString() ?? '--';
    final duration   = ride['duration']?.toString() ?? '--';
    final riderName  = ride['riderName'] ?? 'Rider';
    final rating     = (ride['riderRating'] as num?)?.toDouble() ?? 4.5;

    return GestureDetector(
      onTapDown: (_) => _ctrl.reverse(),
      onTapUp: (_) {
        _ctrl.forward();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.forward(),
      child: ScaleTransition(
        scale: _ctrl,
        child: Container(
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: divider.withOpacity(0.5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(
                  theme.brightness == Brightness.dark ? 0.25 : 0.05,
                ),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              // ── Top: Avatar + Name + Fare ──────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Row(
                  children: [
                    // Avatar
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: kPrimaryColor.withOpacity(0.15),
                        border: Border.all(
                          color: kPrimaryColor.withOpacity(0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          riderName.isNotEmpty
                              ? riderName[0].toUpperCase()
                              : 'R',
                          style: TextStyle(
                            color: kPrimaryColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Name + stars
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                riderName,
                                style: TextStyle(
                                  color: t1,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              if (widget.isNew) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.orange.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: Colors.orange.withOpacity(0.4),
                                    ),
                                  ),
                                  child: const Text(
                                    "NEW",
                                    style: TextStyle(
                                      color: Colors.orange,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          _StarRow(rating: rating),
                        ],
                      ),
                    ),

                    // Fare
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          "₹$fare",
                          style: TextStyle(
                            color: kPrimaryColor,
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                          ),
                        ),
                        Text(
                          "offered fare",
                          style: TextStyle(fontSize: 10, color: t2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Divider ────────────────────────────────────────────
              Divider(height: 1, color: divider.withOpacity(0.5)),

              // ── Route ──────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Route dot-line
                    Column(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Container(
                          width: 1.5,
                          height: 30,
                          margin: const EdgeInsets.symmetric(vertical: 3),
                          color: divider,
                        ),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 10),

                    // Addresses
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pickup,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: t1,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            drop,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: t2,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Footer: meta + button ──────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Row(
                  children: [
                    _MetaChip(
                      icon: Icons.access_time_rounded,
                      label: "$duration min",
                      bg: bg,
                      t2: t2,
                    ),
                    const SizedBox(width: 6),
                    _MetaChip(
                      icon: Icons.straighten_rounded,
                      label: "$distance km",
                      bg: bg,
                      t2: t2,
                    ),
                    const Spacer(),
                    // View button
                    Container(
                      decoration: BoxDecoration(
                        color: kPrimaryColor,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: kPrimaryColor.withOpacity(0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: widget.onTap,
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Text(
                              "View →",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Star Row ───────────────────────────────────────────────────────────────
class _StarRow extends StatelessWidget {
  final double rating;
  const _StarRow({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(5, (i) {
        return Icon(
          i < rating.floor()
              ? Icons.star_rounded
              : (i < rating
              ? Icons.star_half_rounded
              : Icons.star_outline_rounded),
          size: 13,
          color: Colors.amber.shade600,
        );
      }),
    );
  }
}

// ── Meta Chip ──────────────────────────────────────────────────────────────
class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final Color t2;

  const _MetaChip({
    required this.icon,
    required this.label,
    required this.bg,
    required this.t2,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: t2),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: t2,
            ),
          ),
        ],
      ),
    );
  }
}