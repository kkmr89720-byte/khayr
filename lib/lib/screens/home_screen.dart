import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_state.dart';
import '../core/config.dart';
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppConfig.gold.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                ann.type,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppConfig.gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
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
            onPressed: () => Navigator.pop(context),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  void _openTeacherGate() {
    final pinned = widget.appState.pinnedTeacherCircleIds;
    if (pinned.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TeacherScreen(
            appState: widget.appState,
            initialCircleId: pinned.first,
          ),
        ),
      );
      return;
    }
    final ctrl = TextEditingController();
    bool obscure = true;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text('دخول المعلم'),
          content: TextField(
            controller: ctrl,
            obscureText: obscure,
            decoration: InputDecoration(
              labelText: 'كلمة مرور الحلقة',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              suffixIcon: IconButton(
                icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setS(() => obscure = !obscure),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                final pw = ctrl.text.trim();
                if (pw.isEmpty) return;
                final cid = await widget.appState.loginTeacher(pw);
                if (!ctx.mounted) return;
                if (cid == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(widget.appState.lastError)),
                  );
                  return;
                }
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TeacherScreen(
                      appState: widget.appState,
                      initialCircleId: cid,
                    ),
                  ),
                );
              },
              child: const Text('دخول'),
            ),
          ],
        ),
      ),
    );
  }

  void _openAdminGate() {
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
        MaterialPageRoute(
          builder: (_) => AdminScreen(appState: widget.appState),
        ),
      );
      return;
    }
    final ctrl = TextEditingController();
    bool obscure = true;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text('دخول الإدارة العامة'),
          content: TextField(
            controller: ctrl,
            obscureText: obscure,
            decoration: InputDecoration(
              labelText: 'كلمة مرور المدير',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              suffixIcon: IconButton(
                icon: Icon(obscure ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setS(() => obscure = !obscure),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                final pw = ctrl.text.trim();
                if (pw.isEmpty) return;
                final ok = await widget.appState.loginAdmin(pw);
                if (!ctx.mounted) return;
                if (!ok) {
                  final lock = widget.appState.adminLockRemainingSec;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(widget.appState.lastError)),
                  );
                  return;
                }
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AdminScreen(appState: widget.appState),
                  ),
                );
              },
              child: const Text('دخول'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.appState;
    final pinned = s.pinnedStudents;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                s.ramadanMode ? 'assets/icon_ramadan.png' : 'assets/icon.png',
                width: 28,
                height: 28,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              s.ramadanMode ? 'رمضان مبارك · خير أمة' : AppConfig.appName,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: s.toggleDark,
            icon: Icon(s.isDark ? Icons.light_mode : Icons.dark_mode),
            tooltip: 'الوضع الليلي',
          ),
          Stack(
            children: [
              IconButton(
                onPressed: _showNotificationModal,
                icon: const Icon(Icons.notifications_outlined),
                tooltip: 'الإشعارات',
              ),
              if (s.hasUnreadNotif)
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: AppConfig.lightGold,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                color: AppConfig.primaryBlue,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.asset(
                        'assets/icon.png',
                        width: 56,
                        height: 56,
                      ),
                    ),
                    const SizedBox(height: 10),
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
              ListTile(
                leading: const Icon(Icons.school, color: AppConfig.primaryBlue),
                title: const Text(
                  'بوابة المعلم',
                  style: TextStyle(fontWeight: FontWeight.bold),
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
                leading: const Icon(
                  Icons.admin_panel_settings,
                  color: AppConfig.gold,
                ),
                title: const Text(
                  'الإدارة العامة',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _openAdminGate();
                },
              ),
              const Divider(),
              if (s.socialLinks.isNotEmpty)
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: [
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Text(
                          'تواصل معنا',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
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
      body: RefreshIndicator(
        onRefresh: s.refreshAll,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Primary Actions (Student & Adhkar)
            Row(
              children: [
                Expanded(
                  child: _BigHomeTile(
                    title: 'الطالب',
                    subtitle: 'بحث ومتابعة السجل',
                    icon: Icons.search_rounded,
                    color: AppConfig.primaryBlue,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            StudentSearchScreen(appState: widget.appState),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BigHomeTile(
                    title: 'أذكار',
                    subtitle: 'الصباح والمساء',
                    icon: Icons.auto_awesome_rounded,
                    color: AppConfig.gold,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AdhkarScreen()),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Pinned Students Section
            if (pinned.isNotEmpty) ...[
              const Text(
                'الطلاب المثبتون (تذكير تلقائي قبل الحلقة بساعة)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (final st in pinned)
                _PinnedStudentCard(
                  student: st,
                  circle: s.findCircle(st.circleId),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => StudentDetailScreen(
                        appState: widget.appState,
                        student: st,
                        circle: s.findCircle(st.circleId),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 14),
            ],

            // Stars of the Month (STRICTLY Admin-assigned)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppConfig.primaryBlue,
                            borderRadius: BorderRadius.circular(14),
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
                    const SizedBox(height: 12),
                    if (s.monthlyStars.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Center(
                          child: Text(
                            'لم يتم تعيين نجوم الشهر بعد من قِبل الإدارة.',
                            style: TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                        ),
                      )
                    else
                      for (final star in s.monthlyStars)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: AppConfig.gold,
                            radius: 16,
                            child: Icon(
                              Icons.star,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                          title: Text(
                            (star['name'] ?? '').toString(),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text((star['circle'] ?? '').toString()),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BigHomeTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _BigHomeTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.82),
                  fontSize: 11,
                ),
              ),
            ],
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
    final accent = (circle?.isFemale ?? false)
        ? AppConfig.femaleRose
        : AppConfig.primaryBlue;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: accent.withValues(alpha: 0.14),
          child: Icon(Icons.person, color: accent),
        ),
        title: Text(
          student.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(circle?.name ?? ''),
        trailing: Text(
          '${student.attendancePercent}%',
          style: TextStyle(fontWeight: FontWeight.w800, color: accent),
        ),
      ),
    );
  }
}
