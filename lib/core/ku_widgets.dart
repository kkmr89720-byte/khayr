import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Smooth sliding pill tab bar with `نطة + انزلاق` (slide + subtle spring overshoot).
class KuSlidingTabs extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final Color activeColor;
  final Color trackColor;
  final Color activeTextColor;
  final Color inactiveTextColor;
  final double height;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  const KuSlidingTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    required this.activeColor,
    required this.trackColor,
    this.activeTextColor = Colors.white,
    required this.inactiveTextColor,
    this.height = 46,
    this.fontSize = 13.5,
    this.padding = const EdgeInsets.all(4),
  });

  @override
  Widget build(BuildContext context) {
    final count = labels.length;
    if (count == 0) return const SizedBox.shrink();
    final safeIdx = selectedIndex.clamp(0, count - 1);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.55),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tabW = constraints.maxWidth / count;
          final visualIdx = isRtl ? (count - 1 - safeIdx) : safeIdx;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutBack, // نطة + انزلاق
                left: visualIdx * tabW,
                top: 0,
                bottom: 0,
                width: tabW,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: activeColor,
                    borderRadius: BorderRadius.circular(height / 2),
                    boxShadow: [
                      BoxShadow(
                        color: activeColor.withValues(alpha: 0.28),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: List.generate(count, (i) {
                  final active = i == safeIdx;
                  return Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(height / 2),
                      onTap: () => onChanged(i),
                      child: Center(
                        child: AnimatedScale(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutBack,
                          scale: active ? 1.04 : 0.96,
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 200),
                            style: TextStyle(
                              fontFamily: 'ThmanyahSans',
                              fontSize: fontSize,
                              fontWeight: FontWeight.w700,
                              color:
                                  active ? activeTextColor : inactiveTextColor,
                            ),
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Button 01 (`PRESS DOWN` from ui_motion_prompts): sinks tactilely into its bed on tap.
class KuPressDown extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double depth;
  final double scaleDown;

  const KuPressDown({
    super.key,
    required this.child,
    this.onTap,
    this.depth = 3.0,
    this.scaleDown = 0.97,
  });

  @override
  State<KuPressDown> createState() => _KuPressDownState();
}

class _KuPressDownState extends State<KuPressDown> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapUp: widget.onTap == null ? null : (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _down ? widget.depth : 0, 0)
          ..scale(_down ? widget.scaleDown : 1.0),
        transformAlignment: Alignment.center,
        child: widget.child,
      ),
    );
  }
}

/// Button 05 (`LOAD & SUCCESS` from ui_motion_prompts):
/// Shrinks into a spinner circle, locks double-taps to protect Supabase, and shows a checkmark on success.
enum KuSaveState { idle, loading, success }

class KuSaveButton extends StatelessWidget {
  final String label;
  final KuSaveState state;
  final VoidCallback onPressed;
  final Color color;
  final Color textColor;
  final double height;
  final double minWidth;

  const KuSaveButton({
    super.key,
    required this.label,
    required this.state,
    required this.onPressed,
    this.color = const Color(0xFF5B7691),
    this.textColor = Colors.white,
    this.height = 46,
    this.minWidth = 148,
  });

  @override
  Widget build(BuildContext context) {
    final isCompact = state != KuSaveState.idle;
    final bg = state == KuSaveState.success ? const Color(0xFF22A06B) : color;

    return GestureDetector(
      onTap: state == KuSaveState.loading ? null : onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutBack,
        width: isCompact ? height : minWidth,
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(height / 2),
          boxShadow: [
            BoxShadow(
              color: bg.withValues(alpha: 0.28),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: state == KuSaveState.loading
              ? SizedBox(
                  key: const ValueKey('load'),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: textColor,
                  ),
                )
              : state == KuSaveState.success
                  ? Icon(
                      Icons.check_rounded,
                      key: const ValueKey('ok'),
                      color: textColor,
                      size: 24,
                    )
                  : Text(
                      label,
                      key: const ValueKey('lbl'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'ThmanyahSans',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: textColor,
                      ),
                    ),
        ),
      ),
    );
  }
}

/// Bottom floating 3-item dock (`03 · FLOATING NOTCH` from ui_motion_prompts Tab Bar Part 22):
/// Order (RTL): `ودجت` | `الرئيسية` (center) | `رجوع`
/// Active circular badge floats above the top edge and hops smoothly in an arc!
class KuFloatingNotchDock extends StatelessWidget {
  final int activeIndex; // 0 = ودجت, 1 = الرئيسية, 2 = رجوع
  final VoidCallback onWidgetTap;
  final VoidCallback onHomeTap;
  final VoidCallback onBackTap;
  final Color accentColor;
  final bool isDark;

  const KuFloatingNotchDock({
    super.key,
    required this.activeIndex,
    required this.onWidgetTap,
    required this.onHomeTap,
    required this.onBackTap,
    this.accentColor = const Color(0xFF5B7691),
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final safeIdx = activeIndex.clamp(0, 2);
    final barBg = isDark
        ? const Color(0xFF1A2B3C)
        : Colors.white;
    final muted = isDark ? Colors.white60 : const Color(0xFF5B7083);

    const items = [
      (icon: Icons.widgets_rounded, label: 'ودجت'),
      (icon: Icons.home_rounded, label: 'الرئيسية'),
      (icon: Icons.arrow_back_rounded, label: 'رجوع'),
    ];
    final callbacks = [onWidgetTap, onHomeTap, onBackTap];

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
      child: SizedBox(
        height: 76,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final slotW = constraints.maxWidth / 3;
            final centerX = slotW * safeIdx + slotW / 2 - 26;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // Base rounded dock bar
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 58,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: barBg,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.14),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                  ),
                ),
                // Floating circular stud that hops with overshoot arc
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutBack,
                  left: centerX,
                  top: 0,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: accentColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: barBg, width: 4),
                      boxShadow: [
                        BoxShadow(
                          color: accentColor.withValues(alpha: 0.38),
                          blurRadius: 12,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(
                      items[safeIdx].icon,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                ),
                // Tappable items + small labels below
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 58,
                  child: Row(
                    children: List.generate(3, (i) {
                      final active = i == safeIdx;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: callbacks[i],
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (!active)
                                Icon(
                                  items[i].icon,
                                  size: 21,
                                  color: muted,
                                )
                              else
                                const SizedBox(height: 18),
                              const SizedBox(height: 2),
                              Text(
                                items[i].label,
                                style: TextStyle(
                                  fontFamily: 'ThmanyahSans',
                                  fontSize: 10.5,
                                  fontWeight: active
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: active ? accentColor : muted,
                                ),
                              ),
                              const SizedBox(height: 7),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Fast animated counter from 0 to [target].
class KuCountUp extends StatelessWidget {
  final num target;
  final String suffix;
  final String prefix;
  final TextStyle style;
  final Duration duration;
  final bool decimals;

  const KuCountUp({
    super.key,
    required this.target,
    this.suffix = '',
    this.prefix = '',
    required this.style,
    this.duration = const Duration(milliseconds: 520),
    this.decimals = false,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, val, __) {
        final formatted = decimals
            ? (val == val.roundToDouble()
                  ? val.toInt().toString()
                  : val.toStringAsFixed(1))
            : val.round().toString();
        return Text('$prefix$formatted$suffix', style: style);
      },
    );
  }
}

/// Fast lightweight slide-up entrance animation (GPU-accelerated).
class KuSlideUp extends StatelessWidget {
  final Widget child;
  final int index;
  final Duration duration;
  final double offsetY;

  const KuSlideUp({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = const Duration(milliseconds: 380),
    this.offsetY = 24,
  });

  @override
  Widget build(BuildContext context) {
    final delayMs = (index * 55).clamp(0, 280);
    final total = Duration(milliseconds: duration.inMilliseconds + delayMs);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Curves.easeOutCubic,
      builder: (_, t, child) {
        final start = delayMs / total.inMilliseconds;
        final local = ((t - start) / (1 - start)).clamp(0.0, 1.0);
        return Opacity(
          opacity: local,
          child: Transform.translate(
            offset: Offset(0, offsetY * (1 - local)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Crisp vector rosary/masbaha icon.
class KuMasbahaIcon extends StatelessWidget {
  final double size;
  final Color color;
  const KuMasbahaIcon({
    super.key,
    this.size = 30,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _MasbahaPainter(color),
    );
  }
}

class _MasbahaPainter extends CustomPainter {
  final Color color;
  _MasbahaPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.43;
    final r = size.width * 0.28;
    final beadR = size.width * 0.068;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    const n = 10;
    for (int i = 0; i < n; i++) {
      final ang = (i * 2 * math.pi / n) - math.pi / 2;
      final bx = cx + r * math.cos(ang);
      final by = cy + r * math.sin(ang);
      canvas.drawCircle(Offset(bx, by), beadR, paint);
    }

    final bottomY = cy + r + beadR * 1.4;
    final stemPaint = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.06
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx, cy + r),
      Offset(cx, bottomY + size.width * 0.13),
      stemPaint,
    );
    canvas.drawCircle(Offset(cx, bottomY), beadR * 0.9, paint);
  }

  @override
  bool shouldRepaint(covariant _MasbahaPainter old) => old.color != color;
}
