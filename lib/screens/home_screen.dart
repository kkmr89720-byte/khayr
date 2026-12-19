import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../core/ku_glass.dart';
import '../core/models.dart';
import 'adhkar_screen.dart';
import 'admin_screen.dart';
import 'student_panel.dart';
import 'teacher_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppState appState;
  const HomeScreen({super.key, required this.appState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _tab = 0; // 0 = student, 1 = adhkar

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
                          s.ramadanMode
                              ? 'assets/icon_ramadan.png'
                              : 'assets/icon.png',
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
                          leading: const Icon(Icons.link, size: 18),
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
          child: Column(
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
                            'assets/icon_ramadan.png',
                            width: 36,
                            height: 36,
                          ),
                        ),
                      )
                    : null,
              ),
              Expanded(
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
                          onChanged: (i) => setState(() => _tab = i),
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
                        child: _tab == 0
                            ? Column(
                                key: const ValueKey('student'),
                                children: [
                                  StudentPanel(appState: s),
                                  const SizedBox(height: 16),
                                  KuReveal(
                                    stagger: 2,
                                    child: _starsCard(s, textMain, textMuted),
                                  ),
                                ],
                              )
                            : const AdhkarPanel(key: ValueKey('adhkar')),
                      ),
                    ],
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
        final big = total * 0.64;
        final small = total - big;
        return Row(
          children: [
            _TabTile(
              width: index == 0 ? big : small,
              selected: index == 0,
              gradient: KuPalette.studentGradient(),
              shadow: KuPalette.btnStudentB,
              icon: Icons.search_rounded,
              label: 'الطالب',
              onTap: () => onChanged(0),
            ),
            const SizedBox(width: gap),
            _TabTile(
              width: index == 1 ? big : small,
              selected: index == 1,
              gradient: KuPalette.goldGradient,
              shadow: KuPalette.btnGoldB,
              icon: Icons.auto_awesome_rounded,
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
  final bool selected;
  final LinearGradient gradient;
  final Color shadow;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _TabTile({
    required this.width,
    required this.selected,
    required this.gradient,
    required this.shadow,
    required this.icon,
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
    child: Icon(icon, color: Colors.white, size: 22),
  );

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 460),
      curve: KuPalette.easeSnappy,
      width: width,
      height: 80,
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
                      clipBehavior: Clip.hardEdge,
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
