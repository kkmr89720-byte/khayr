import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../core/ku_glass.dart';
import '../core/ku_widgets.dart';
import '../core/models.dart';
import '../core/prayer_times.dart';
import 'adhkar_screen.dart';
import 'admin_screen.dart';
import 'student_panel.dart';
import 'teacher_screen.dart';
import 'widget_config_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppState appState;
  const HomeScreen({super.key, required this.appState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _tab = -1; // -1 = resting (both equal), 0 = student, 1 = adhkar
  Timer? _prayerTimer;
  late DamascusPrayerResult _prayers;

  @override
  void initState() {
    super.initState();
    _prayers = DamascusPrayerTimes.calculate(DateTime.now());
    // Lightweight 1-minute refresh (zero battery impact on Android 9+)
    _prayerTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() => _prayers = DamascusPrayerTimes.calculate(DateTime.now()));
      }
    });
  }

  @override
  void dispose() {
    _prayerTimer?.cancel();
    super.dispose();
  }

  void _showNotificationModal() {
    final ann = widget.appState.visibleAnnouncement;
    if (ann == null || ann.body.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('لا توجد إشعارات حالياً')));
      return;
    }
    widget.appState.markNotifSeen();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(
          children: [KuStatusPill(text: ann.type, accent: KuPalette.btnGoldB)],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (ann.title.isNotEmpty)
              Text(
                ann.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            const SizedBox(height: 8),
            Text(ann.body, style: const TextStyle(fontSize: 14, height: 1.5)),
          ],
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: KuPalette.btnStudentB,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  Future<void> _openTeacherGate() async {
    final pinned = widget.appState.pinnedTeacherCircleIds;
    if (pinned.isNotEmpty) {
      Navigator.push(
        context,
        kuGlassRoute(
          TeacherScreen(
            appState: widget.appState,
            initialCircleId: pinned.first,
          ),
        ),
      );
      return;
    }

    String? loggedCircleId;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => KuPinDialog(
        title: 'دخول المعلم',
        subtitle: 'أدخل رمز الحلقة المكوّن من 4 أرقام',
        accent: KuPalette.btnStudentB,
        onVerify: (pw) async {
          final cid = await widget.appState.loginTeacher(pw);
          if (cid == null) {
            return widget.appState.lastError.isNotEmpty
                ? widget.appState.lastError
                : 'رمز الحلقة غير صحيح';
          }
          loggedCircleId = cid;
          return null;
        },
      ),
    );

    if (ok == true && loggedCircleId != null && mounted) {
      Navigator.push(
        context,
        kuGlassRoute(
          TeacherScreen(
            appState: widget.appState,
            initialCircleId: loggedCircleId!,
          ),
        ),
      );
    }
  }

  Future<void> _openAdminGate() async {
    if (widget.appState.adminLockRemainingSec > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'الدخول مقفل مؤقتاً، حاول بعد ${widget.appState.adminLockRemainingSec} ثانية',
          ),
        ),
      );
      return;
    }
    if (widget.appState.directorPassHash != null) {
      Navigator.push(
        context,
        kuGlassRoute(AdminScreen(appState: widget.appState)),
      );
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => KuPinDialog(
        title: 'دخول الإدارة العامة',
        subtitle: 'أدخل رمز المدير للمتابعة',
        accent: KuPalette.btnGoldB,
        onVerify: (pw) async {
          final res = await widget.appState.loginAdmin(pw);
          if (!res) {
            return widget.appState.lastError.isNotEmpty
                ? widget.appState.lastError
                : 'رمز المدير غير صحيح';
          }
          return null;
        },
      ),
    );

    if (ok == true && mounted) {
      Navigator.push(
        context,
        kuGlassRoute(AdminScreen(appState: widget.appState)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.appState;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textMain = KuPalette.textMain(isDark);
    final textMuted = KuPalette.textMuted(isDark);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.transparent,
      drawer: Drawer(
        backgroundColor: isDark
            ? const Color(0xFF0E1B28)
            : const Color(0xFFF3F7FA),
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: KuPalette.studentGradient(),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KuSway(
                      active: s.ramadanMode,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.asset(
                          'assets/icon.png',
                          width: 56,
                          height: 56,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      AppConfig.appName,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      AppConfig.appSubtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: KuPalette.btnStudentA.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: KuPalette.btnStudentB,
                    size: 20,
                  ),
                ),
                title: const Text(
                  'بوابة المعلم',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: s.pinnedTeacherCircleIds.isNotEmpty
                    ? const Text('حلقة مثبتة · دخول مباشر')
                    : null,
                onTap: () {
                  Navigator.pop(context);
                  _openTeacherGate();
                },
              ),
              ListTile(
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: KuPalette.btnGoldA.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: KuPalette.btnGoldB,
                    size: 20,
                  ),
                ),
                title: const Text(
                  'الإدارة العامة',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _openAdminGate();
                },
              ),
              const Divider(indent: 16, endIndent: 16),
              if (s.socialLinks.isNotEmpty)
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Text(
                          'تواصل معنا',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: textMuted,
                          ),
                        ),
                      ),
                      for (final link in s.socialLinks)
                        ListTile(
                          dense: true,
                          leading: _socialPlatformBadge(link.label, link.value),
                          title: Text(link.label),
                          onTap: () async {
                            final safe = AppConfig.formatSafeUrl(link.value);
                            if (safe.isEmpty) return;
                            final uri = Uri.parse(safe);
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            }
                          },
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: KuBackdrop(
          child: Stack(
            children: [
              Column(
                children: [
              KuTopBar(
                isDark: s.isDark,
                unread: s.hasUnreadNotif,
                onMenu: () => _scaffoldKey.currentState?.openDrawer(),
                onBell: _showNotificationModal,
                onToggleDark: s.toggleDark,
                center: s.ramadanMode
                    ? KuSway(
                        active: true,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/icon.png',
                            width: 36,
                            height: 36,
                          ),
                        ),
                      )
                    : null,
              ),
              // Collapsible Damascus prayer times panel (visible ONLY on home resting state)
              AnimatedSize(
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _tab == -1
                    ? _DamascusPrayerBanner(
                        prayers: _prayers,
                        isDark: s.isDark,
                        ramadan: s.ramadanMode,
                      )
                    : const SizedBox(width: double.infinity, height: 0),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 740),
                    child: RefreshIndicator(
                      onRefresh: s.refreshAll,
                      child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      18,
                      16,
                      28 + MediaQuery.of(context).padding.bottom,
                    ),
                    children: [
                      KuReveal(
                        stagger: 1,
                        child: _HomeTabs(
                          index: _tab,
                          onChanged: (i) => setState(() => _tab = (_tab == i ? -1 : i)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 380),
                        switchInCurve: KuPalette.easeSnappy,
                        switchOutCurve: Curves.easeIn,
                        layoutBuilder: (current, previous) => Stack(
                          alignment: Alignment.topCenter,
                          children: [...previous, if (current != null) current],
                        ),
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.04),
                              end: Offset.zero,
                            ).animate(anim),
                            child: child,
                          ),
                        ),
                        child: _tab == -1
                            ? KuReveal(
                                key: const ValueKey('stars'),
                                stagger: 2,
                                child: _starsCard(s, textMain, textMuted),
                              )
                            : (_tab == 0
                                ? StudentPanel(
                                    key: const ValueKey('student'),
                                    appState: s,
                                  )
                                : const AdhkarPanel(key: ValueKey('adhkar'))),
                      ),
                    ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
              if (s.ramadanMode) const _RamadanLanternsOverlay(),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: KuFloatingNotchDock(
                    activeIndex: 1,
                    isDark: isDark,
                    accentColor: KuGlass.slateHeader,
                    onWidgetTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => WidgetConfigScreen(appState: s),
                      ),
                    ),
                    onHomeTap: () {
                      if (_tab != -1) setState(() => _tab = -1);
                    },
                    onBackTap: () {
                      if (_tab != -1) {
                        setState(() => _tab = -1);
                      } else if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _starsCard(AppState s, Color textMain, Color textMuted) {
    return KuGlassCard(
      radius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: KuPalette.studentGradient(),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: KuPalette.btnStudentB.withValues(alpha: 0.32),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Text(
                  'نجوم الشهر',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (s.monthlyStars.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Text(
                  'لم يتم تعيين نجوم الشهر بعد من قِبل الإدارة.',
                  style: TextStyle(fontSize: 13, color: textMuted),
                ),
              ),
            )
          else
            for (final star in s.monthlyStars)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        gradient: KuPalette.goldGradient,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.star_rounded,
                        size: 19,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            (star['name'] ?? '').toString(),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: textMain,
                            ),
                          ),
                          Text(
                            (star['circle'] ?? '').toString(),
                            style: TextStyle(fontSize: 11.5, color: textMuted),
                          ),
                        ],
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

/// Two tiles; the selected one grows and the other collapses.
class _HomeTabs extends StatelessWidget {
  final int index;
  final ValueChanged<int> onChanged;
  const _HomeTabs({required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        const gap = 12.0;
        final total = c.maxWidth - gap;
        final equal = total * 0.5;
        final big = total * 0.68;
        final small = total - big;
        final w0 = index == -1 ? equal : (index == 0 ? big : small);
        final w1 = index == -1 ? equal : (index == 1 ? big : small);
        final h = index == -1 ? 124.0 : 78.0;
        return Row(
          children: [
            _TabTile(
              width: w0,
              height: h,
              selected: index == 0,
              gradient: KuPalette.studentGradient(),
              shadow: KuPalette.btnStudentB,
              icon: Icons.search_rounded,
              label: 'الطالب',
              onTap: () => onChanged(0),
            ),
            const SizedBox(width: gap),
            _TabTile(
              width: w1,
              height: h,
              selected: index == 1,
              gradient: KuPalette.goldGradient,
              shadow: KuPalette.btnGoldB,
              icon: Icons.grain_rounded,
              customIcon: const KuMasbahaIcon(size: 26, color: Colors.white),
              label: 'أذكار',
              onTap: () => onChanged(1),
            ),
          ],
        );
      },
    );
  }
}

class _TabTile extends StatelessWidget {
  final double width;
  final double height;
  final bool selected;
  final LinearGradient gradient;
  final Color shadow;
  final IconData icon;
  final Widget? customIcon;
  final String label;
  final VoidCallback onTap;

  const _TabTile({
    required this.width,
    this.height = 80,
    required this.selected,
    required this.gradient,
    required this.shadow,
    required this.icon,
    this.customIcon,
    required this.label,
    required this.onTap,
  });

  Widget _iconBox() => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.22),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.white.withValues(alpha: 0.42)),
    ),
    child: Center(child: customIcon ?? Icon(icon, color: Colors.white, size: 23)),
  );

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 460),
      curve: KuPalette.easeSnappy,
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: shadow.withValues(alpha: selected ? 0.38 : 0.2),
            blurRadius: selected ? 18 : 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: selected
                ? Padding(
                    key: const ValueKey('wide'),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        _iconBox(),
                        Expanded(
                          child: Center(
                            child: Text(
                              label,
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                          child: const Icon(
                            Icons.north_east_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : Column(
                    key: const ValueKey('compact'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: Colors.white, size: 24),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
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


/// Four gently swaying Ramadan lanterns (2 right, 2 left, staggered heights).
/// Shown ONLY on the Home Screen when Ramadan mode is enabled.
class _RamadanLanternsOverlay extends StatefulWidget {
  const _RamadanLanternsOverlay();

  @override
  State<_RamadanLanternsOverlay> createState() =>
      _RamadanLanternsOverlayState();
}

class _RamadanLanternsOverlayState extends State<_RamadanLanternsOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _buildLantern({
    required double cordHeight,
    required double size,
    required double phase,
  }) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final angle = math.sin((_ctrl.value * math.pi) + phase) * 0.11;
        return Transform.rotate(
          alignment: Alignment.topCenter,
          angle: angle,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 1.8,
                height: cordHeight,
                color: const Color(0xFFD4AF37).withValues(alpha: 0.85),
              ),
              CustomPaint(
                size: Size(size, size * 1.45),
                painter: _LanternPainter(),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final topOffset = MediaQuery.of(context).padding.top + 62;
    return Positioned(
      top: topOffset,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Right side in RTL: 2 lanterns (one high, one low)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLantern(cordHeight: 16, size: 22, phase: 0.0),
                  const SizedBox(width: 8),
                  _buildLantern(cordHeight: 42, size: 18, phase: 1.2),
                ],
              ),
              // Left side in RTL: 2 lanterns (one low, one high)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLantern(cordHeight: 42, size: 18, phase: 0.7),
                  const SizedBox(width: 8),
                  _buildLantern(cordHeight: 16, size: 22, phase: 1.9),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final gold = Paint()..color = const Color(0xFFD4AF37);
    final glow = Paint()
      ..color = const Color(0xFFFFD54F).withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    final glass = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF3C4), Color(0xFFE0B153)],
      ).createShader(Rect.fromLTWH(w * 0.2, h * 0.28, w * 0.6, h * 0.45));

    // Soft glow
    canvas.drawCircle(Offset(w / 2, h * 0.5), w * 0.48, glow);
    // Top cap
    final cap = Path()
      ..moveTo(w * 0.5, 0)
      ..lineTo(w * 0.82, h * 0.26)
      ..lineTo(w * 0.18, h * 0.26)
      ..close();
    canvas.drawPath(cap, gold);
    // Body
    final body = Path()
      ..moveTo(w * 0.18, h * 0.26)
      ..lineTo(w * 0.82, h * 0.26)
      ..lineTo(w * 0.68, h * 0.76)
      ..lineTo(w * 0.32, h * 0.76)
      ..close();
    canvas.drawPath(body, glass);
    // Outline
    canvas.drawPath(
      body,
      Paint()
        ..color = const Color(0xFF9C7624)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    // Bottom base
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.26, h * 0.76, w * 0.48, h * 0.10),
        const Radius.circular(3),
      ),
      gold,
    );
    // Bottom tip
    final tip = Path()
      ..moveTo(w * 0.38, h * 0.86)
      ..lineTo(w * 0.62, h * 0.86)
      ..lineTo(w * 0.50, h)
      ..close();
    canvas.drawPath(tip, gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


Widget _socialPlatformBadge(String label, String url) {
  final s = '${label.toLowerCase()} ${url.toLowerCase()}';
  IconData icon = Icons.language_rounded;
  Color color = KuPalette.btnStudentB;

  if (s.contains('facebook') || s.contains('fb.com') || s.contains('فيس')) {
    icon = Icons.facebook_rounded;
    color = const Color(0xFF1877F2);
  } else if (s.contains('whatsapp') || s.contains('wa.me') || s.contains('واتس')) {
    icon = Icons.chat_rounded;
    color = const Color(0xFF25D366);
  } else if (s.contains('instagram') || s.contains('instagr.am') || s.contains('انست') || s.contains('إنست')) {
    icon = Icons.camera_alt_rounded;
    color = const Color(0xFFE4405F);
  } else if (s.contains('youtube') || s.contains('youtu.be') || s.contains('يوتيوب')) {
    icon = Icons.play_circle_fill_rounded;
    color = const Color(0xFFFF0000);
  } else if (s.contains('telegram') || s.contains('t.me') || s.contains('تيل')) {
    icon = Icons.send_rounded;
    color = const Color(0xFF229ED9);
  } else if (s.contains('tiktok') || s.contains('تيك')) {
    icon = Icons.music_note_rounded;
    color = const Color(0xFF111827);
  } else if (s.contains('twitter') || s.contains('x.com') || s.contains('تويتر')) {
    icon = Icons.alternate_email_rounded;
    color = const Color(0xFF1F2937);
  } else if (s.contains('tel:') || s.contains('هاتف') || s.contains('اتصال')) {
    icon = Icons.phone_rounded;
    color = const Color(0xFF0D9488);
  } else if (s.contains('mailto:') || s.contains('بريد') || s.contains('ايميل') || s.contains('إيميل')) {
    icon = Icons.email_rounded;
    color = const Color(0xFF475569);
  }

  return Container(
    width: 32,
    height: 32,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icon, color: color, size: 18),
  );
}


/// Offline Damascus prayer times banner matching reference 144234.jpg.
class _DamascusPrayerBanner extends StatelessWidget {
  final DamascusPrayerResult prayers;
  final bool isDark;
  final bool ramadan;

  const _DamascusPrayerBanner({
    required this.prayers,
    required this.isDark,
    required this.ramadan,
  });

  @override
  Widget build(BuildContext context) {
    final topColor = isDark
        ? const Color(0xFF0E2436)
        : (ramadan ? const Color(0xFF284B66) : const Color(0xFF335C78));
    final botColor = isDark
        ? const Color(0xFF17364F)
        : (ramadan ? const Color(0xFF376385) : const Color(0xFF3E6C8C));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topColor, botColor],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF16324A).withValues(alpha: 0.24),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.20),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header row: mosque icon + title on right, countdown pill on left
                Row(
                  children: [
                    const Icon(
                      Icons.mosque_rounded,
                      color: Color(0xFFE0B86B),
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'أوقات الصلاة – دمشق',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'القادمة: ${prayers.nextPrayer.name} بعد ${prayers.remainingText}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Thin golden progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: prayers.progress,
                    minHeight: 4,
                    backgroundColor: Colors.white.withValues(alpha: 0.20),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFE0B86B)),
                  ),
                ),
                const SizedBox(height: 10),
                // 5 prayer cards
                Row(
                  children: List.generate(prayers.entries.length, (i) {
                    final e = prayers.entries[i];
                    final isNext = i == prayers.nextIndex;
                    return Expanded(
                      child: Container(
                        margin: EdgeInsets.only(left: i == 4 ? 0 : 6),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isNext
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              e.name,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isNext
                                    ? const Color(0xFF1F3B52)
                                    : Colors.white.withValues(alpha: 0.90),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              e.formatted12,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: isNext
                                    ? const Color(0xFFB38637)
                                    : Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
