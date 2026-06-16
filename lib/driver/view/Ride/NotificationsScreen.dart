import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';

// ─── Data model ───────────────────────────────────────────────────────────────

class _NotifItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final String time;
  final _NotifType type;

  const _NotifItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.time,
    this.type = _NotifType.general,
  });
}

enum _NotifType { ride, payout, update, rating, general }

// ─── Dark theme color palette ─────────────────────────────────────────────────

class _DarkColors {
  static const background = Color(0xFF0D0D0F); // near-black base
  static const surface = Color(0xFF1A1A1F); // card surface
  static const surfaceHigh = Color(0xFF222228); // slightly elevated
  static const border = Color(0xFF2A2A32); // subtle divider / ring
  static const textPrimary = Color(0xFFF0F0F5);
  static const textSecondary = Color(0xFF7A7A8A);
  static const textTertiary = Color(0xFF4A4A5A);
  static const accent = Color(0xFF6C63FF); // violet accent
  static const accentGlow = Color(0x336C63FF);
  static const amber = Color(0xFFFFB547);
  static const amberGlow = Color(0x33FFB547);
  static const teal = Color(0xFF2DD4BF);
  static const tealGlow = Color(0x332DD4BF);
  static const blue = Color(0xFF60A5FA);
  static const blueGlow = Color(0x3360A5FA);
}

// ─── Screen ───────────────────────────────────────────────────────────────────

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _entryController;
  late Animation<Offset> _slideAnim;
  late Animation<double> _fadeAnim;

  final _todayItems = const [
    _NotifItem(
      icon: Icons.directions_car_rounded,
      title: 'New Ride Request',
      subtitle: 'Pickup location: Downtown',
      time: '5m ago',
      type: _NotifType.ride,
    ),
    _NotifItem(
      icon: Icons.account_balance_wallet_outlined,
      title: 'Weekly Payout Sent',
      subtitle: 'Your payout of \$450.75 has been processed.',
      time: '1h ago',
      type: _NotifType.payout,
    ),
  ];

  final _yesterdayItems = const [
    _NotifItem(
      icon: Icons.system_update_alt_rounded,
      title: 'App Update Available',
      subtitle: 'A new version of the app is ready to install.',
      time: 'Yesterday',
      type: _NotifType.update,
    ),
    _NotifItem(
      icon: Icons.star_rounded,
      title: 'You received a 5-star rating!',
      subtitle: 'Great job on your last trip!',
      time: 'Yesterday',
      type: _NotifType.rating,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _entryController, curve: Curves.easeOutCubic),
        );
    _fadeAnim = CurvedAnimation(parent: _entryController, curve: Curves.easeIn);
    _entryController.forward();
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  // ── Color + glow per notification type ──────────────────────────────────
  ({Color bg, Color glow}) _iconStyle(_NotifType type) {
    switch (type) {
      case _NotifType.ride:
        return (bg: _DarkColors.accent, glow: _DarkColors.accentGlow);
      case _NotifType.payout:
        return (bg: _DarkColors.teal, glow: _DarkColors.tealGlow);
      case _NotifType.update:
        return (bg: _DarkColors.blue, glow: _DarkColors.blueGlow);
      case _NotifType.rating:
        return (bg: _DarkColors.amber, glow: _DarkColors.amberGlow);
      case _NotifType.general:
        return (bg: _DarkColors.accent, glow: _DarkColors.accentGlow);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light, // always light icons on dark bg
      child: Scaffold(
        backgroundColor: bg,
        appBar: _buildAppBar(theme),
        body: FadeTransition(
          opacity: _fadeAnim,
          child: SlideTransition(
            position: _slideAnim,
            child: _buildBody(theme),
          ),
        ),
      ),
    );
  }

  // ── AppBar ────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar(ThemeData theme) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return AppBar(
      backgroundColor:bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      leading: InkWell(
        onTap: () {
          Get.back();
        },
        child: Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 16,
          color: t1,
        ),
      ),
      title:  Text(
        'Notifications',
        style: TextStyle(
          fontSize: 20,
          color: t1,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 14),
          child: TextButton(
            onPressed: () {},
            style: TextButton.styleFrom(
              foregroundColor: _DarkColors.accent,
              padding: EdgeInsets.zero,
              minimumSize: const Size(60, 36),
            ),
            child:  Text(
              'Clear all',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,color: t1),
            ),
          ),
        ),
      ],
    );
  }

  // ── Body ──────────────────────────────────────────────────────────────────
  Widget _buildBody(ThemeData theme) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      children: [
        _SectionHeader(label: 'Today'),
        const SizedBox(height: 12),
        ..._todayItems.asMap().entries.map(
          (e) => _AnimatedCard(
            delay: Duration(milliseconds: 80 + e.key * 60),
            child: _NotificationCard(
              item: e.value,
              iconStyle: _iconStyle(e.value.type),
            ),
          ),
        ),
        const SizedBox(height: 28),
        _SectionHeader(label: 'Yesterday'),
        const SizedBox(height: 12),
        ..._yesterdayItems.asMap().entries.map(
          (e) => _AnimatedCard(
            delay: Duration(milliseconds: 200 + e.key * 60),
            child: _NotificationCard(
              item: e.value,
              iconStyle: _iconStyle(e.value.type),
            ),
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }
}

// ─── Section header ──────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Text(
      label,
      style:  TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: t1,
        letterSpacing: -0.2,
      ),
    );
  }
}

// ─── Staggered card entrance ──────────────────────────────────────────────────

class _AnimatedCard extends StatefulWidget {
  final Widget child;
  final Duration delay;
  const _AnimatedCard({required this.child, required this.delay});

  @override
  State<_AnimatedCard> createState() => _AnimatedCardState();
}

class _AnimatedCardState extends State<_AnimatedCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<Offset> _slide;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);

    Future.delayed(widget.delay, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

// ─── Notification card ────────────────────────────────────────────────────────

class _NotificationCard extends StatefulWidget {
  final _NotifItem item;
  final ({Color bg, Color glow}) iconStyle;

  const _NotificationCard({required this.item, required this.iconStyle});

  @override
  State<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<_NotificationCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressCtrl;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.97,
      upperBound: 1.0,
    )..value = 1.0;
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: GestureDetector(
        onTapDown: (_) => _pressCtrl.reverse(),
        onTapUp: (_) => _pressCtrl.forward(),
        onTapCancel: () => _pressCtrl.forward(),
        onTap: () => HapticFeedback.selectionClick(),
        child: ScaleTransition(
          scale: _pressCtrl,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: divider, width: 1),
              boxShadow: [
                // Depth shadow
                BoxShadow(
                  color: Colors.black.withOpacity(0.35),
                  blurRadius: 16,
                  spreadRadius: 0,
                  offset: const Offset(0, 4),
                ),
                // Subtle color-matched glow from icon type
                BoxShadow(
                  color: widget.iconStyle.glow,
                  blurRadius: 20,
                  spreadRadius: -4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Icon circle ────────────────────────────────────────
                _IconCircle(
                  icon: widget.item.icon,
                  bg: widget.iconStyle.bg,
                  glow: widget.iconStyle.glow,
                ),

                const SizedBox(width: 14),

                // ── Text ───────────────────────────────────────────────
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.item.title,
                        style:  TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: t1,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        widget.item.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:  TextStyle(
                          fontSize: 13,
                          color: t1,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 10),

                // ── Time ───────────────────────────────────────────────
                Text(
                  widget.item.time,
                  style:  TextStyle(
                    fontSize: 12,
                    color: t1,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Icon circle ─────────────────────────────────────────────────────────────

class _IconCircle extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color glow;
  const _IconCircle({required this.icon, required this.bg, required this.glow});

  @override
  Widget build(BuildContext context) {
    final theme   = Theme.of(context);
    final bg      = theme.scaffoldBackgroundColor;
    final card    = theme.cardColor;
    final divider = theme.dividerColor;
    final t1      = theme.colorScheme.onSurface;
    final t2      = theme.colorScheme.onSurface.withOpacity(0.5);
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        // Use a subtle gradient inside the circle for depth
        gradient: RadialGradient(
          colors: [bg, bg.withOpacity(0.75)],
          center: Alignment.topLeft,
          radius: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: glow,
            blurRadius: 14,
            spreadRadius: 0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(icon, color: Colors.orangeAccent, size: 24),
    );
  }
}

// ─── Back button ─────────────────────────────────────────────────────────────
