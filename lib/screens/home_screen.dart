import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../core/ku_glass.dart';
import '../core/models.dart';
import 'adhkar_screen.dart';
import 'admin_screen.dart';
import 'student_search_screen.dart';
import 'teacher_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppState appState;
  const HomeScreen({super.key, required this.appState});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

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
    final pinned = s.pinnedStudents;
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
      body: KuBackdrop(
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: s.refreshAll,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                // Floating Frosted Glass Header Bar with Stagger 0
                KuReveal(
                  stagger: 0,
                  child: KuGlassCard(
                    radius: 22,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        KuSquircleBtn(
                          icon: Icons.menu_rounded,
                          tooltip: 'القائمة',
                          onTap: () => _scaffoldKey.currentState?.openDrawer(),
                        ),
                        const SizedBox(width: 10),
                        KuSway(
                          active: s.ramadanMode,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.asset(
                              s.ramadanMode
                                  ? 'assets/icon_ramadan.png'
                                  : 'assets/icon.png',
                              width: 34,
                              height: 34,
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                s.ramadanMode
                                    ? 'رمضان مبارك · خير أمة'
                                    : AppConfig.appName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  color: textMain,
                                ),
                              ),
                              Text(
                                AppConfig.appSubtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        KuSquircleBtn(
                          icon: s.isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          tooltip: 'الوضع الليلي',
                          onTap: s.toggleDark,
                        ),
                        const SizedBox(width: 8),
                        KuSquircleBtn(
                          icon: Icons.notifications_outlined,
                          tooltip: 'الإشعارات',
                          showDot: s.hasUnreadNotif,
                          onTap: _showNotificationModal,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Primary Glossy Glass Action Tiles with Stagger 1
                KuReveal(
                  stagger: 1,
                  child: Row(
                    children: [
                      Expanded(
                        child: KuGlassGradientTile(
                          gradient: KuPalette.studentGradient(),
                          shadowColor: KuPalette.btnStudentB,
                          onTap: () => Navigator.push(
                            context,
                            kuGlassRoute(
                              StudentSearchScreen(appState: widget.appState),
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.42),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.search_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 11),
                              const Text(
                                'الطالب',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'بحث ومتابعة السجل',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: KuGlassGradientTile(
                          gradient: KuPalette.goldGradient,
                          shadowColor: KuPalette.btnGoldB,
                          onTap: () => Navigator.push(
                            context,
                            kuGlassRoute(const AdhkarScreen()),
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.24),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.auto_awesome_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 11),
                              const Text(
                                'أذكار',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'الصباح والمساء',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Pinned Students Section with Stagger 2
                if (pinned.isNotEmpty) ...[
                  KuReveal(
                    stagger: 2,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          Text(
                            'الطلاب المثبتون',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: textMain,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const KuStatusPill(
                            text: 'تذكير تلقائي قبل الحلقة بساعة',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (int idx = 0; idx < pinned.length; idx++)
                    KuReveal(
                      stagger: 3 + idx,
                      child: _PinnedStudentCard(
                        student: pinned[idx],
                        circle: s.findCircle(pinned[idx].circleId),
                        onTap: () => Navigator.push(
                          context,
                          kuGlassRoute(
                            StudentDetailScreen(
                              appState: widget.appState,
                              student: pinned[idx],
                              circle: s.findCircle(pinned[idx].circleId),
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                ],

                // Stars of the Month (Frosted Glass Card) with Stagger
                KuReveal(
                  stagger: 2 + (pinned.isNotEmpty ? pinned.length + 1 : 0),
                  child: KuGlassCard(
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
                                    color: KuPalette.btnStudentB.withValues(
                                      alpha: 0.32,
                                    ),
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
                                style: TextStyle(
                                  fontSize: 13,
                                  color: textMuted,
                                ),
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      ],
                    ),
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

class _PinnedStudentCard extends StatelessWidget {
  final StudentModel student;
  final CircleModel? circle;
  final VoidCallback onTap;

  const _PinnedStudentCard({
    required this.student,
    required this.circle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isFemale = circle?.isFemale ?? false;
    final accent = isFemale ? KuPalette.btnRoseB : KuPalette.btnStudentB;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return KuGlassCard(
      radius: 20,
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: KuPalette.studentGradient(isFemale: isFemale),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.person_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: KuPalette.textMain(isDark),
                  ),
                ),
                Text(
                  circle?.name ?? '',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: KuPalette.textMuted(isDark),
                  ),
                ),
              ],
            ),
          ),
          KuStatusPill(text: '${student.attendancePercent}%', accent: accent),
        ],
      ),
    );
  }
}
