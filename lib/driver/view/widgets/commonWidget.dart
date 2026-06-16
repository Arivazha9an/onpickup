import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:onpick/const/colors.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Glass Icon Button
// ─────────────────────────────────────────────────────────────────────────────

class GlassIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;

  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.showDot = false,
  });

  @override
  State<GlassIconButton> createState() => _GlassIconButtonState();
}

class _GlassIconButtonState extends State<GlassIconButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.9,
      upperBound: 1.0,
    )..value = 1.0;
    _scale = _ctrl;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTapDown: (_) => _ctrl.reverse(),
      onTapUp: (_) {
        _ctrl.forward();
        widget.onTap();
      },
      onTapCancel: () => _ctrl.forward(),
      child: ScaleTransition(
        scale: _scale,
        child: Stack(
          children: [
            Container(
              height: 46,
              width: 46,
              decoration: BoxDecoration(
                color: theme.cardColor,
                shape: BoxShape.circle,
                border: Border.all(color: theme.dividerColor),
                boxShadow: [
                  BoxShadow(
                      color: theme.shadowColor.withOpacity(0.08),
                      blurRadius: 10)
                ],
              ),
              child: Icon(widget.icon, color: theme.iconTheme.color, size: 22),
            ),
            if (widget.showDot)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Animated Badge
// ─────────────────────────────────────────────────────────────────────────────

class AnimatedBadge extends StatefulWidget {
  final int count;

  const AnimatedBadge({super.key, required this.count});

  @override
  State<AnimatedBadge> createState() => _AnimatedBadgeState();
}

class _AnimatedBadgeState extends State<AnimatedBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _bounce;
  int _prevCount = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _bounce = Tween<double>(begin: 1.0, end: 1.4).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut),
    );
    _prevCount = widget.count;
  }

  @override
  void didUpdateWidget(AnimatedBadge old) {
    super.didUpdateWidget(old);
    if (widget.count != _prevCount) {
      _ctrl.forward(from: 0);
      _prevCount = widget.count;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _bounce,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: Colors.white.withOpacity(0.3), width: 1),
        ),
        child: Text(
          "${widget.count}",
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Animated Toggle Switch
// ─────────────────────────────────────────────────────────────────────────────

class AnimatedToggle extends StatefulWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const AnimatedToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  State<AnimatedToggle> createState() => _AnimatedToggleState();
}

class _AnimatedToggleState extends State<AnimatedToggle>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _thumb;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _thumb = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
    if (widget.value) _ctrl.value = 1.0;
  }

  @override
  void didUpdateWidget(AnimatedToggle old) {
    super.didUpdateWidget(old);
    if (widget.value != old.value) {
      widget.value ? _ctrl.forward() : _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => widget.onChanged(!widget.value),
      child: AnimatedBuilder(
        animation: _thumb,
        builder: (_, __) {
          final t = _thumb.value;
          return Container(
            width: 62,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              color: Color.lerp(Colors.grey.shade700, Colors.green, t),
              boxShadow: [
                BoxShadow(
                  color: Color.lerp(Colors.transparent, Colors.green, t)!
                      .withOpacity(0.4),
                  blurRadius: 10,
                )
              ],
            ),
            child: Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  left: widget.value ? 31 : 3,
                  top: 3,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: Icon(
                      widget.value
                          ? Icons.power_settings_new_rounded
                          : Icons.power_off_outlined,
                      size: 16,
                      color: widget.value
                          ? Colors.green
                          : Colors.grey.shade500,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stat Item
// ─────────────────────────────────────────────────────────────────────────────

class StatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final ThemeData theme;

  const StatItem({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: 52,
          width: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(height: 10),
        Text(value,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 2),
        Text(label,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: Colors.grey.shade500)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stat Divider
// ─────────────────────────────────────────────────────────────────────────────

class StatDivider extends StatelessWidget {
  const StatDivider({super.key});

  @override
  Widget build(BuildContext context) => Container(
    height: 50,
    width: 1,
    color: Theme.of(context).dividerColor.withOpacity(0.4),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Rich Service Card
// ─────────────────────────────────────────────────────────────────────────────

class RichServiceCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final Color color;
  final RxBool selected;
  final VoidCallback onTap;
  final ThemeData theme;

  const RichServiceCard({
    super.key,
    required this.icon,
    required this.title,
    required this.color,
    required this.selected,
    required this.onTap,
    required this.theme,
  });

  @override
  State<RichServiceCard> createState() => _RichServiceCardState();
}

class _RichServiceCardState extends State<RichServiceCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
      lowerBound: 0.93,
      upperBound: 1.0,
    )..value = 1.0;
    _scale = _ctrl;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isSelected = widget.selected.value;
      return GestureDetector(
        onTapDown: (_) => _ctrl.reverse(),
        onTapUp: (_) {
          _ctrl.forward();
          widget.onTap();
        },
        onTapCancel: () => _ctrl.forward(),
        child: ScaleTransition(
          scale: _scale,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: isSelected
                  ? LinearGradient(
                colors: [
                  widget.color.withOpacity(0.25),
                  widget.color.withOpacity(0.12)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
                  : null,
              color: isSelected ? null : widget.theme.cardColor,
              border: Border.all(
                color: isSelected
                    ? widget.color.withOpacity(0.5)
                    : widget.theme.dividerColor.withOpacity(0.5),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? widget.color.withOpacity(0.25)
                      : widget.theme.shadowColor.withOpacity(0.08),
                  blurRadius: isSelected ? 20 : 10,
                  offset: const Offset(0, 6),
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? widget.color.withOpacity(0.2)
                        : widget.theme.scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    widget.icon,
                    size: 24,
                    color: isSelected
                        ? widget.color
                        : widget.theme.iconTheme.color,
                  ),
                ),
                const Spacer(),
                Text(
                  widget.title,
                  style: TextStyle(
                    color: isSelected
                        ? widget.color
                        : widget.theme.textTheme.titleMedium?.color,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: isSelected ? 24 : 0,
                  height: 3,
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Service Definition Model
// ─────────────────────────────────────────────────────────────────────────────

class ServiceDef {
  final IconData icon;
  final String title;
  final Color color;
  final RxBool selected;
  final bool enabled;

  ServiceDef(this.icon, this.title, this.color, this.selected, this.enabled);
}