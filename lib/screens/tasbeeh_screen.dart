import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/ku_widgets.dart';

enum TasbeehTheme { blue, gold, pink }

class _TasbeehColors {
  final String label;
  final Color beadDark;
  final Color beadMid;
  final Color beadLight;
  final Color bgTopLight;
  final Color bgBotLight;
  final Color bgTopDark;
  final Color bgBotDark;
  final Color accent;
  const _TasbeehColors({
    required this.label,
    required this.beadDark,
    required this.beadMid,
    required this.beadLight,
    required this.bgTopLight,
    required this.bgBotLight,
    required this.bgTopDark,
    required this.bgBotDark,
    required this.accent,
  });
}

const Map<TasbeehTheme, _TasbeehColors> _themes = {
  TasbeehTheme.blue: _TasbeehColors(
    label: 'أزرق',
    beadDark: Color(0xFF1A3A52),
    beadMid: Color(0xFF3E6F91),
    beadLight: Color(0xFF9AC5E0),
    bgTopLight: Color(0xFFDCE8F2),
    bgBotLight: Color(0xFFF3F7FA),
    bgTopDark: Color(0xFF0A1A26),
    bgBotDark: Color(0xFF142D40),
    accent: Color(0xFF38627F),
  ),
  TasbeehTheme.gold: _TasbeehColors(
    label: 'ذهبي',
    beadDark: Color(0xFF6B532B),
    beadMid: Color(0xFFB39356),
    beadLight: Color(0xFFF0D7A1),
    bgTopLight: Color(0xFFF3ECE0),
    bgBotLight: Color(0xFFFAF6EE),
    bgTopDark: Color(0xFF1B150B),
    bgBotDark: Color(0xFF2D2312),
    accent: Color(0xFFA98B52),
  ),
  TasbeehTheme.pink: _TasbeehColors(
    label: 'وردي',
    beadDark: Color(0xFF5A2135),
    beadMid: Color(0xFF9B4964),
    beadLight: Color(0xFFE5A4B8),
    bgTopLight: Color(0xFFF4E4EA),
    bgBotLight: Color(0xFFFCF6F8),
    bgTopDark: Color(0xFF1E0D14),
    bgBotDark: Color(0xFF331823),
    accent: Color(0xFF8E435A),
  ),
};

/// Lightweight 3D-shaded curved beads tasbeeh (zero image assets, GPU CustomPainter).
class TasbeehScreen extends StatefulWidget {
  final bool isDark;
  const TasbeehScreen({super.key, required this.isDark});

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _dhikrOptions = [
    'سبحان الله',
    'الحمد لله',
    'الله أكبر',
    'لا إله إلا الله',
    'سبحان الله وبحمده',
    'لا حَوْلَ وَلا قُوَّةَ إِلَّا بِاللهِ',
    'أستغفر الله العظيم',
    'اللهم صلِّ على محمد',
  ];

  int _dhikrIndex = 0;
  int _count = 0;
  int _target = 33; // 33, 100, or 0 (unlimited)
  TasbeehTheme _theme = TasbeehTheme.gold;

  late final AnimationController _slideCtrl;
  double _beadOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..addListener(() {
        setState(() {
          _beadOffset = 1.0 - Curves.easeOutCubic.transform(_slideCtrl.value);
        });
      });
    _loadSaved();
  }

  Future<void> _loadSaved() async {
    try {
      final sp = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _count = sp.getInt('ku_tasbeeh_count') ?? 0;
        _target = sp.getInt('ku_tasbeeh_target') ?? 33;
        _dhikrIndex = (sp.getInt('ku_tasbeeh_dhikr') ?? 0)
            .clamp(0, _dhikrOptions.length - 1);
        final tIdx = (sp.getInt('ku_tasbeeh_theme') ?? 1).clamp(0, 2);
        _theme = TasbeehTheme.values[tIdx];
      });
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setInt('ku_tasbeeh_count', _count);
      await sp.setInt('ku_tasbeeh_target', _target);
      await sp.setInt('ku_tasbeeh_dhikr', _dhikrIndex);
      await sp.setInt('ku_tasbeeh_theme', _theme.index);
    } catch (_) {}
  }

  void _step() {
    HapticFeedback.lightImpact();
    setState(() {
      _count++;
      if (_target > 0 && _count > _target) {
        _count = 1;
      }
      if (_target > 0 && _count == _target) {
        HapticFeedback.mediumImpact();
      }
    });
    _slideCtrl.forward(from: 0);
    _persist();
  }

  void _reset() {
    HapticFeedback.selectionClick();
    setState(() => _count = 0);
    _persist();
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _themes[_theme]!;
    final isDark = widget.isDark;
    final fg = isDark ? Colors.white : const Color(0xFF172734);
    final muted = isDark
        ? Colors.white.withValues(alpha: 0.62)
        : const Color(0xFF53697A);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [c.bgTopDark, c.bgBotDark]
                : [c.bgTopLight, c.bgBotLight],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.arrow_forward_ios_rounded, color: fg),
                      tooltip: 'رجوع',
                    ),
                    Expanded(
                      child: Text(
                        'المسبحة الإلكترونية',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: fg,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _reset,
                      icon: Icon(Icons.refresh_rounded, color: c.accent),
                      tooltip: 'تصفير العداد',
                    ),
                  ],
                ),
              ),

              // Theme switcher (Blue / Gold / Pink) with sliding pill
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
                child: KuSlidingTabs(
                  labels: const ['أزرق', 'ذهبي', 'وردي'],
                  selectedIndex: _theme.index,
                  activeColor: c.accent,
                  trackColor: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.white.withValues(alpha: 0.68),
                  inactiveTextColor: fg.withValues(alpha: 0.72),
                  onChanged: (i) {
                    setState(() => _theme = TasbeehTheme.values[i]);
                    _persist();
                  },
                ),
              ),

              const SizedBox(height: 10),

              // Dhikr selector
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _dhikrOptions.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final active = i == _dhikrIndex;
                    return GestureDetector(
                      onTap: () {
                        setState(() => _dhikrIndex = i);
                        _persist();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active
                              ? c.accent
                              : (isDark
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : Colors.white.withValues(alpha: 0.72)),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: active
                                ? c.accent
                                : Colors.white.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Text(
                          _dhikrOptions[i],
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : fg,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Interactive tap/swipe zone
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _step,
                  onHorizontalDragEnd: (_) => _step(),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Active dhikr card
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 26),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 18,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : Colors.white.withValues(alpha: 0.80),
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          _dhikrOptions[_dhikrIndex],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: fg,
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      // Big counter
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$_count',
                            style: TextStyle(
                              fontSize: 64,
                              fontWeight: FontWeight.w800,
                              color: c.accent,
                              height: 1,
                            ),
                          ),
                          if (_target > 0)
                            Text(
                              ' / $_target',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w700,
                                color: muted,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      // Curved 3D-shaded beads string (RepaintBoundary for 60fps on Android 9)
                      RepaintBoundary(
                        child: SizedBox(
                          height: 145,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _CurvedBeadsPainter(
                              offset: _beadOffset,
                              beadDark: c.beadDark,
                              beadMid: c.beadMid,
                              beadLight: c.beadLight,
                              cordColor: muted.withValues(alpha: 0.55),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'انقر على الشاشة أو اسحب للتسبيح',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Target selector
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 18),
                child: KuSlidingTabs(
                  labels: const ['33', '100', 'مفتوح'],
                  selectedIndex: _target == 33 ? 0 : (_target == 100 ? 1 : 2),
                  activeColor: c.accent,
                  trackColor: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.white.withValues(alpha: 0.68),
                  inactiveTextColor: fg.withValues(alpha: 0.72),
                  height: 42,
                  onChanged: (i) {
                    setState(() {
                      _target = i == 0 ? 33 : (i == 1 ? 100 : 0);
                      if (_target > 0 && _count > _target) _count = 0;
                    });
                    _persist();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurvedBeadsPainter extends CustomPainter {
  final double offset; // 0..1 animation progress
  final Color beadDark;
  final Color beadMid;
  final Color beadLight;
  final Color cordColor;

  const _CurvedBeadsPainter({
    required this.offset,
    required this.beadDark,
    required this.beadMid,
    required this.beadLight,
    required this.cordColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Gentle arc curve y(t)
    Offset arcPoint(double t) {
      final x = t * w;
      final curve = math.sin(t * math.pi);
      final y = h * 0.72 - curve * (h * 0.34);
      return Offset(x, y);
    }

    // Draw cord
    final cordPath = Path();
    cordPath.moveTo(0, arcPoint(0).dy);
    for (int i = 1; i <= 32; i++) {
      final pt = arcPoint(i / 32.0);
      cordPath.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(
      cordPath,
      Paint()
        ..color = cordColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );

    // Draw only 9 visible beads along the arc (super lightweight)
    const int count = 9;
    final double spacing = 1.0 / (count - 1);
    for (int i = -1; i <= count; i++) {
      final t = (i + offset * 0.9) * spacing;
      if (t < -0.08 || t > 1.08) continue;
      final pt = arcPoint(t.clamp(0.0, 1.0));
      final centerFocus = 1.0 - ((t - 0.5).abs() * 1.4).clamp(0.0, 0.55);
      final r = (size.shortestSide * 0.165) * (0.78 + centerFocus * 0.28);

      // Soft drop shadow
      canvas.drawCircle(
        pt + const Offset(0, 6),
        r * 0.92,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );

      // 3D glossy sphere gradient
      final rect = Rect.fromCircle(center: pt, radius: r);
      final beadPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.35),
          radius: 0.95,
          colors: [beadLight, beadMid, beadDark],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(rect);
      canvas.drawCircle(pt, r, beadPaint);

      // Specular glint
      canvas.drawCircle(
        pt + Offset(-r * 0.30, -r * 0.32),
        r * 0.20,
        Paint()..color = Colors.white.withValues(alpha: 0.72),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CurvedBeadsPainter old) =>
      old.offset != offset ||
      old.beadMid != beadMid ||
      old.beadDark != beadDark;
}
