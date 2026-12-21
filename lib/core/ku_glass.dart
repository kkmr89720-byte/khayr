import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

/// Khayr Ummah Glassmorphic Design System (v7)
/// Mirrors Web PWA styles.css tokens, floating blobs, staggered reveals,
/// snappy press feedback, custom route transitions, and animated 4-digit PIN boxes.
class KuPalette {
  // Light mode
  static const Color textLight = Color(0xFF142938);
  static const Color textMutedLight = Color(0xFF4A6375);
  static const Color bgLightA = Color(0xFFD9E6F0);
  static const Color bgLightB = Color(0xFFEDF3F7);
  static const Color bgLightC = Color(0xFFEAE1D3);

  // Dark mode
  static const Color textDark = Color(0xFFEEF4F8);
  static const Color textMutedDark = Color(0xFF9EB5C6);
  static const Color bgDarkA = Color(0xFF1B3144);
  static const Color bgDarkB = Color(0xFF0D1924);
  static const Color bgDarkC = Color(0xFF081018);

  // Ambient blurred blobs
  static const Color blobBlue = Color(0xFF5B7691);
  static const Color blobGold = Color(0xFF8C9FAE);
  static const Color blobSky = Color(0xFF8ED0EE);

  // Signature glossy gradient buttons
  static const Color btnStudentA = Color(0xFF5B7691);
  static const Color btnStudentB = Color(0xFF6E879D);
  static const Color btnGoldA = Color(0xFF70899F);
  static const Color btnGoldB = Color(0xFF5B7691);
  static const Color btnRoseA = Color(0xFF8E435A);
  static const Color btnRoseB = Color(0xFF7C3A50);
  // Exact calm slate-blue tokens (v18 — extracted from 144619/144620)
  static const Color slateHeader = Color(0xFF5B7691);
  static const Color slateHeaderMid = Color(0xFF637D96);
  static const Color slateCard = Color(0xFF6E879D);
  static const Color slateTab = Color(0xFF70899F);
  static const Color slateBadge = Color(0xFF8C9FAE);

  static const Curve easeSnappy = Cubic(0.22, 1.0, 0.36, 1.0);

  static Color textMain(bool isDark) => isDark ? textDark : textLight;
  static Color textMuted(bool isDark) =>
      isDark ? textMutedDark : textMutedLight;

  static Color glassSurface(bool isDark) => isDark
      ? const Color(0xFF101C28).withValues(alpha: 0.76)
      : Colors.white.withValues(alpha: 0.58);

  static Color glassChip(bool isDark) => isDark
      ? const Color(0xFF162636).withValues(alpha: 0.84)
      : Colors.white.withValues(alpha: 0.78);

  static Color glassBorder(bool isDark) => isDark
      ? const Color(0xFF8ED0EE).withValues(alpha: 0.18)
      : Colors.white.withValues(alpha: 0.78);

  static LinearGradient studentGradient({bool isFemale = false}) =>
      LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: isFemale
            ? const [btnRoseA, btnRoseB]
            : const [btnStudentA, btnStudentB],
      );

  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [btnGoldA, btnGoldB],
  );

  static const LinearGradient roseGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [btnRoseA, btnRoseB],
  );
}

/// Custom smooth Fade + Slide route transition matching the Web PWA feel.
Route<T> kuGlassRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 340),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, animation, __, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: KuPalette.easeSnappy,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.045),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Progressive staggered entrance animation matching `.ku-reveal`.
class KuReveal extends StatefulWidget {
  final Widget child;
  final int stagger;
  const KuReveal({super.key, required this.child, this.stagger = 0});

  @override
  State<KuReveal> createState() => _KuRevealState();
}

class _KuRevealState extends State<KuReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    final curved = CurvedAnimation(parent: _ctrl, curve: KuPalette.easeSnappy);
    _opacity = Tween<double>(begin: 0, end: 1).animate(curved);
    _scale = Tween<double>(begin: 0.982, end: 1).animate(curved);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(curved);

    final delayMs = widget.stagger * 52;
    if (delayMs == 0) {
      _ctrl.forward();
    } else {
      Future.delayed(Duration(milliseconds: delayMs), () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: ScaleTransition(scale: _scale, child: widget.child),
      ),
    );
  }
}

/// Subtle swaying motion matching `.ku-ramadan-motif` (`kuRamadanSway`).
class KuSway extends StatefulWidget {
  final Widget child;
  final bool active;
  const KuSway({super.key, required this.child, this.active = true});

  @override
  State<KuSway> createState() => _KuSwayState();
}

class _KuSwayState extends State<KuSway> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    if (widget.active) _ctrl.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant KuSway oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    } else if (!widget.active && _ctrl.isAnimating) {
      _ctrl.stop();
      _ctrl.value = 0.5;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final angle = (Curves.easeInOut.transform(_ctrl.value) - 0.5) * 0.14;
        return Transform.rotate(
          alignment: Alignment.topCenter,
          angle: angle,
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Full-screen gradient backdrop with 3 gently drifting ambient glow blobs
/// matching `.ku-blobs` and `@keyframes blobFloat` in the Web PWA.
class KuBackdrop extends StatefulWidget {
  final Widget child;
  final bool isFemale;

  const KuBackdrop({super.key, required this.child, this.isFemale = false});

  @override
  State<KuBackdrop> createState() => _KuBackdropState();
}

class _KuBackdropState extends State<KuBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final blobOpacity = isDark ? 0.24 : 0.44;

    return Stack(
      children: [
        // Base gradient
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: isDark
                  ? const RadialGradient(
                      center: Alignment(0.6, -0.8),
                      radius: 1.4,
                      colors: [
                        KuPalette.bgDarkA,
                        KuPalette.bgDarkB,
                        KuPalette.bgDarkC,
                      ],
                    )
                  : const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      stops: [0.0, 0.48, 1.0],
                      colors: [
                        KuPalette.bgLightA,
                        KuPalette.bgLightB,
                        KuPalette.bgLightC,
                      ],
                    ),
            ),
          ),
        ),
        // Floating animated glow blobs
        AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) {
            final t = Curves.easeInOut.transform(_ctrl.value);
            return Stack(
              children: [
                Positioned(
                  top: -70 + (t * 24),
                  right: -60 - (t * 18),
                  child: Transform.scale(
                    scale: 1.0 + (t * 0.08),
                    child: _GlowBlob(
                      size: 290,
                      color:
                          (widget.isFemale
                                  ? KuPalette.btnRoseA
                                  : KuPalette.blobBlue)
                              .withValues(alpha: blobOpacity),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 40 + ((1 - t) * 26),
                  left: -70 + (t * 20),
                  child: Transform.scale(
                    scale: 1.06 - (t * 0.07),
                    child: _GlowBlob(
                      size: 280,
                      color: KuPalette.blobGold.withValues(alpha: blobOpacity),
                    ),
                  ),
                ),
                Positioned(
                  top: 260 - (t * 20),
                  right: 40 + (math.sin(t * math.pi) * 18),
                  child: _GlowBlob(
                    size: 220,
                    color:
                        (widget.isFemale
                                ? KuPalette.btnRoseB
                                : KuPalette.blobSky)
                            .withValues(alpha: blobOpacity * 0.85),
                  ),
                ),
              ],
            );
          },
        ),
        // Foreground content
        Positioned.fill(child: widget.child),
      ],
    );
  }
}

class _GlowBlob extends StatelessWidget {
  final double size;
  final Color color;
  const _GlowBlob({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
          ),
        ),
      ),
    );
  }
}

/// Frosted glass card matching `.ku-glass`.
class KuGlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final bool blur;
  final VoidCallback? onTap;

  const KuGlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.radius = 22,
    this.blur = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final br = BorderRadius.circular(radius);

    Widget inner = Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: KuPalette.glassSurface(isDark),
        borderRadius: br,
        border: Border.all(color: KuPalette.glassBorder(isDark), width: 1),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.42)
                : const Color(0xFF0A1622).withValues(alpha: 0.14),
            blurRadius: 26,
            offset: const Offset(0, 10),
            spreadRadius: -10,
          ),
        ],
      ),
      child: child,
    );

    if (blur) {
      inner = ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: inner,
        ),
      );
    }

    if (onTap != null) {
      inner = Material(
        color: Colors.transparent,
        child: InkWell(onTap: onTap, borderRadius: br, child: inner),
      );
    }

    if (margin != null) {
      return Padding(padding: margin!, child: inner);
    }
    return inner;
  }
}

/// Glossy gradient button/tile with snappy scale-down bounce (`0.94`) on press.
class KuGlassGradientTile extends StatefulWidget {
  final LinearGradient gradient;
  final Color shadowColor;
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const KuGlassGradientTile({
    super.key,
    required this.gradient,
    required this.shadowColor,
    required this.child,
    this.radius = 24,
    this.padding = const EdgeInsets.symmetric(vertical: 22, horizontal: 14),
    this.onTap,
  });

  @override
  State<KuGlassGradientTile> createState() => _KuGlassGradientTileState();
}

class _KuGlassGradientTileState extends State<KuGlassGradientTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final br = BorderRadius.circular(widget.radius);
    return AnimatedScale(
      scale: _pressed ? 0.94 : 1.0,
      duration: const Duration(milliseconds: 140),
      curve: KuPalette.easeSnappy,
      child: Container(
        decoration: BoxDecoration(
          gradient: widget.gradient,
          borderRadius: br,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.44),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.shadowColor.withValues(
                alpha: _pressed ? 0.28 : 0.42,
              ),
              blurRadius: _pressed ? 14 : 22,
              offset: Offset(0, _pressed ? 5 : 10),
              spreadRadius: -8,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (v) => setState(() => _pressed = v),
            borderRadius: br,
            child: Padding(padding: widget.padding, child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// Translucent squircle header icon button (`36x36`, radius `11`) with press bounce.
class KuSquircleBtn extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color? color;
  final bool showDot;

  const KuSquircleBtn({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.color,
    this.showDot = false,
  });

  @override
  State<KuSquircleBtn> createState() => _KuSquircleBtnState();
}

class _KuSquircleBtnState extends State<KuSquircleBtn> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = widget.color ?? KuPalette.textMain(isDark);
    final btn = AnimatedScale(
      scale: _pressed ? 0.90 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: KuPalette.easeSnappy,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: isDark
                ? const Color(0xFF8ED0EE).withValues(alpha: 0.12)
                : Colors.white.withValues(alpha: 0.46),
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              onTap: widget.onTap,
              onHighlightChanged: (v) => setState(() => _pressed = v),
              borderRadius: BorderRadius.circular(11),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF8ED0EE).withValues(alpha: 0.26)
                        : Colors.white.withValues(alpha: 0.72),
                    width: 1,
                  ),
                ),
                child: Icon(widget.icon, size: 19, color: fg),
              ),
            ),
          ),
          if (widget.showDot)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: KuPalette.btnGoldA,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
    return widget.tooltip != null
        ? Tooltip(message: widget.tooltip!, child: btn)
        : btn;
  }
}

/// Pill badge matching `.ku-status-pill`.
class KuStatusPill extends StatelessWidget {
  final String text;
  final Color? accent;

  const KuStatusPill({super.key, required this.text, this.accent});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base =
        accent ?? (isDark ? const Color(0xFF8ED0EE) : KuPalette.btnStudentB);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
      decoration: BoxDecoration(
        color: base.withValues(alpha: isDark ? 0.18 : 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: base.withValues(alpha: 0.36), width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color:
              accent ??
              (isDark ? const Color(0xFF9EE0FF) : const Color(0xFF365A75)),
        ),
      ),
    );
  }
}

/// Animated 4-Digit Glass PIN Entry Dialog matching `.ku-pin-wrap` & `kuShake`.
/// Includes a safe fallback toggle for passwords longer than 4 digits or containing letters.
class KuPinDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final Color accent;
  final Future<String?> Function(String input) onVerify;

  const KuPinDialog({
    super.key,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onVerify,
  });

  @override
  State<KuPinDialog> createState() => _KuPinDialogState();
}

class _KuPinDialogState extends State<KuPinDialog>
    with SingleTickerProviderStateMixin {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();
  late final AnimationController _shakeCtrl;

  bool _useFullPassword = false;
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _ctrl.addListener(_onChanged);
  }

  void _onChanged() {
    if (!mounted) return;
    setState(() {
      if (_error != null) _error = null;
    });
    if (!_useFullPassword && _ctrl.text.length == 4 && !_busy) {
      _submit(_ctrl.text);
    }
  }

  Future<void> _submit(String raw) async {
    final val = raw.trim();
    if (val.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await widget.onVerify(val);
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _busy = false;
      _error = err;
    });
    _shakeCtrl.forward(from: 0);
    if (!_useFullPassword) {
      Future.delayed(const Duration(milliseconds: 280), () {
        if (mounted) _ctrl.clear();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onChanged);
    _ctrl.dispose();
    _focus.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textLen = _ctrl.text.length;

    return AlertDialog(
      title: Text(
        widget.title,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: KuPalette.textMuted(isDark),
            ),
          ),
          const SizedBox(height: 18),
          AnimatedBuilder(
            animation: _shakeCtrl,
            builder: (_, child) {
              final dx =
                  math.sin(_shakeCtrl.value * math.pi * 4) *
                  (1 - _shakeCtrl.value) *
                  10;
              return Transform.translate(offset: Offset(dx, 0), child: child);
            },
            child: _useFullPassword
                ? TextField(
                    controller: _ctrl,
                    autofocus: true,
                    obscureText: _obscure,
                    onSubmitted: _submit,
                    decoration: InputDecoration(
                      labelText: 'كلمة المرور',
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscure ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  )
                : GestureDetector(
                    onTap: () => _focus.requestFocus(),
                    child: SizedBox(
                      height: 64,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Opacity(
                            opacity: 0.01,
                            child: TextField(
                              controller: _ctrl,
                              focusNode: _focus,
                              autofocus: true,
                              maxLength: 4,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                counterText: '',
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(4, (i) {
                                final filled = i < textLen;
                                final active = i == textLen;
                                final hasErr = _error != null;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  curve: KuPalette.easeSnappy,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                  ),
                                  width: 52,
                                  height: 58,
                                  transform: Matrix4.identity()
                                    ..scale(filled ? 1.06 : 1.0)
                                    ..translate(
                                      0.0,
                                      active && !hasErr ? -2.0 : 0.0,
                                    ),
                                  decoration: BoxDecoration(
                                    color: hasErr
                                        ? const Color(0xFFF43F5E)
                                              .withValues(alpha: 0.14)
                                        : filled
                                        ? widget.accent.withValues(alpha: 0.16)
                                        : isDark
                                        ? const Color(0xFF101F2C)
                                              .withValues(alpha: 0.72)
                                        : Colors.white.withValues(alpha: 0.70),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      width: 1.5,
                                      color: hasErr
                                          ? const Color(0xFFF43F5E)
                                          : (filled || active)
                                          ? widget.accent
                                          : widget.accent.withValues(
                                              alpha: 0.32,
                                            ),
                                    ),
                                  ),
                                  child: Center(
                                    child: AnimatedScale(
                                      scale: filled ? 1.0 : 0.0,
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      curve: KuPalette.easeSnappy,
                                      child: Container(
                                        width: 13,
                                        height: 13,
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? KuPalette.blobSky
                                              : KuPalette.textLight,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
          if (_busy) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: widget.accent,
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFE11D48),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextButton(
            onPressed: () {
              setState(() {
                _useFullPassword = !_useFullPassword;
                _error = null;
                _ctrl.clear();
              });
            },
            child: Text(
              _useFullPassword
                  ? 'العودة لإدخال رمز PIN (4 أرقام)'
                  : 'استخدام كلمة مرور طويلة أو نصية',
              style: TextStyle(fontSize: 12, color: widget.accent),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('إلغاء'),
        ),
        if (_useFullPassword)
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: widget.accent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: _busy ? null : () => _submit(_ctrl.text),
            child: const Text('دخول'),
          ),
      ],
    );
  }
}

/// Full-width top bar: menu pill, optional centre widget, day/night switch, bell.
class KuTopBar extends StatelessWidget {
  final VoidCallback onMenu;
  final VoidCallback onBell;
  final VoidCallback onToggleDark;
  final bool isDark;
  final bool unread;
  final Widget? center;

  const KuTopBar({
    super.key,
    required this.onMenu,
    required this.onBell,
    required this.onToggleDark,
    required this.isDark,
    required this.unread,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 420),
      curve: KuPalette.easeSnappy,
      padding: EdgeInsets.fromLTRB(14, top + 10, 14, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? const [Color(0xFF2A475E), Color(0xFF1F3548)]
              : const [Color(0xFF4A7191), Color(0xFF65879E)],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: KuPalette.btnStudentB.withValues(alpha: 0.36),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          KuMenuPill(onTap: onMenu),
          Expanded(child: Center(child: center ?? const SizedBox.shrink())),
          KuDayNightToggle(isDark: isDark, onTap: onToggleDark),
          const SizedBox(width: 10),
          KuBell(active: unread, onTap: onBell),
        ],
      ),
    );
  }
}

/// Gold "القائمة" pill with press feedback.
class KuMenuPill extends StatefulWidget {
  final VoidCallback onTap;
  const KuMenuPill({super.key, required this.onTap});

  @override
  State<KuMenuPill> createState() => _KuMenuPillState();
}

class _KuMenuPillState extends State<KuMenuPill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.93 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: KuPalette.easeSnappy,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            gradient: KuPalette.goldGradient,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
            boxShadow: [
              BoxShadow(
                color: KuPalette.btnGoldB.withValues(alpha: 0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.menu_rounded, size: 18, color: Colors.white),
              SizedBox(width: 6),
              Text(
                'القائمة',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sliding sun / moon switch.
class KuDayNightToggle extends StatelessWidget {
  final bool isDark;
  final VoidCallback onTap;
  const KuDayNightToggle({
    super.key,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 360),
        curve: KuPalette.easeSnappy,
        width: 68,
        height: 36,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF0D1B28).withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.38)),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 360),
          curve: KuPalette.easeSnappy,
          alignment: isDark ? Alignment.centerLeft : Alignment.centerRight,
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isDark
                  ? const LinearGradient(
                      colors: [Color(0xFF9FB4C8), Color(0xFF5D7389)],
                    )
                  : KuPalette.goldGradient,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              transitionBuilder: (child, anim) => RotationTransition(
                turns: Tween<double>(begin: 0.75, end: 1.0).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: Icon(
                isDark ? Icons.nightlight_round : Icons.wb_sunny_rounded,
                key: ValueKey<bool>(isDark),
                size: 17,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outlined bell that rings every few seconds while there is something unread.
class KuBell extends StatefulWidget {
  final bool active;
  final VoidCallback onTap;
  const KuBell({super.key, required this.active, required this.onTap});

  @override
  State<KuBell> createState() => _KuBellState();
}

class _KuBellState extends State<KuBell> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    if (widget.active) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant KuBell old) {
    super.didUpdateWidget(old);
    if (widget.active && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.active && _c.isAnimating) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value;
        final angle = t < 0.22
            ? math.sin(t / 0.22 * math.pi * 5) * 0.32 * (1 - t / 0.22)
            : 0.0;
        return Transform.rotate(
          angle: angle,
          alignment: Alignment.topCenter,
          child: child,
        );
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.6),
                  width: 1.2,
                ),
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
            if (widget.active)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: KuPalette.btnGoldA,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
