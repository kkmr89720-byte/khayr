import 'package:flutter/material.dart';

/// Smooth sliding pill tab bar used across the entire app (matching morning/evening adhkar slide).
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
        border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 1),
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
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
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
                        color: activeColor.withValues(alpha: 0.30),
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
                        child: AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 200),
                          style: TextStyle(
                            fontFamily: 'ThmanyahSans',
                            fontSize: fontSize,
                            fontWeight: FontWeight.w700,
                            color: active ? activeTextColor : inactiveTextColor,
                          ),
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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

/// Fast animated counter from 0 to [target] (used exclusively on Student Detail).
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

/// Crisp vector rosary/masbaha icon matching the user's reference screenshot (143944.jpg).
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
    final paint = Paint()..color = color..style = PaintingStyle.fill;

    // 10 crisp circular beads around ring
    const n = 10;
    for (int i = 0; i < n; i++) {
      final ang = (i * 2 * 3.14159265 / n) - 3.14159265 / 2;
      final bx = cx + r * _cos(ang);
      final by = cy + r * _sin(ang);
      canvas.drawCircle(Offset(bx, by), beadR, paint);
    }

    // Bottom imam bead + tiny tassel
    final bottomY = cy + r + beadR * 1.4;
    final stemPaint = Paint()
      ..color = color
      ..strokeWidth = size.width * 0.06
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, cy + r), Offset(cx, bottomY + size.width * 0.13), stemPaint);
    canvas.drawCircle(Offset(cx, bottomY), beadR * 0.9, paint);
  }

  double _cos(double x) {
    // Taylor-free via Dart math isn't needed if we import dart:math, keep exact
    return _mathCos(x);
  }

  double _sin(double x) => _mathSin(x);

  static double _mathCos(double x) {
    x = x % (2 * 3.141592653589793);
    double sum = 1, term = 1;
    for (int i = 1; i <= 6; i++) {
      term *= -x * x / ((2 * i - 1) * (2 * i));
      sum += term;
    }
    return sum;
  }

  static double _mathSin(double x) {
    x = x % (2 * 3.141592653589793);
    double sum = x, term = x;
    for (int i = 1; i <= 6; i++) {
      term *= -x * x / ((2 * i) * (2 * i + 1));
      sum += term;
    }
    return sum;
  }

  @override
  bool shouldRepaint(covariant _MasbahaPainter old) => old.color != color;
}
