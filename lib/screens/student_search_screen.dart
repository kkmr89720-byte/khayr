import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../core/ku_glass.dart';
import '../core/ku_widgets.dart';
import 'widget_config_screen.dart';
import '../core/models.dart';
import '../core/quran_pages.dart';

class StudentSearchScreen extends StatefulWidget {
  final AppState appState;
  const StudentSearchScreen({super.key, required this.appState});

  @override
  State<StudentSearchScreen> createState() => _StudentSearchScreenState();
}

class _StudentSearchScreenState extends State<StudentSearchScreen> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  List<StudentModel> _results = [];
  bool _loading = false;

  void _onChanged(String val) {
    _debounce?.cancel();
    if (val.trim().length < 2) {
      setState(() => _results = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      setState(() => _loading = true);
      final found = await widget.appState.searchStudentsRemote(val);
      if (!mounted) return;
      setState(() {
        _results = found;
        _loading = false;
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KuBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('البحث عن طالب'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              TextField(
                controller: _ctrl,
                autofocus: true,
                onChanged: _onChanged,
                decoration: InputDecoration(
                  hintText: 'اكتب اسم الطالب (حرفين أو أكثر)...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (_loading) const LinearProgressIndicator(),
              Expanded(
                child: _results.isEmpty
                    ? Center(
                        child: Text(
                          _ctrl.text.trim().length < 2
                              ? 'ابحث باسم الطالب لعرض سجله'
                              : 'لا توجد نتائج مطابقة',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _results.length,
                        itemBuilder: (_, i) {
                          final st = _results[i];
                          final c = widget.appState.findCircle(st.circleId);
                          final accent = (c?.isFemale ?? false)
                              ? AppConfig.femaleRose
                              : AppConfig.primaryBlue;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: accent.withValues(alpha: 0.14),
                                child: Icon(Icons.person, color: accent),
                              ),
                              title: Text(
                                st.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              subtitle: Text(
                                '${c?.name ?? ''} · ${st.points} نقطة',
                              ),
                              trailing: IconButton(
                                icon: Icon(
                                  st.pinned
                                      ? Icons.push_pin
                                      : Icons.push_pin_outlined,
                                  color: st.pinned
                                      ? AppConfig.gold
                                      : Colors.grey,
                                ),
                                onPressed: () async {
                                  await widget.appState.togglePinStudent(st);
                                  if (mounted) setState(() {});
                                },
                              ),
                              onTap: () => Navigator.push(
                                context,
                                kuGlassRoute(
                                  StudentDetailScreen(
                                    appState: widget.appState,
                                    student: st,
                                    circle: c,
                                  ),
                                ),
                              ),
                            ),
                          );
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

class StudentDetailScreen extends StatefulWidget {
  final AppState appState;
  final StudentModel student;
  final CircleModel? circle;

  const StudentDetailScreen({
    super.key,
    required this.appState,
    required this.student,
    required this.circle,
  });

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  // 0 = المتابعة والحفظ, 1 = النقاط
  int _section = 0;
  // 0 = الكل, 1 = حفظ, 2 = مراجعة, 3 = تلاوة
  int _filter = 0;

  // Theme colors: Rose for female, Blue for male
  Color _themePrimary(bool isFemale, bool isDark) => isFemale
      ? (isDark ? const Color(0xFF7D3248) : const Color(0xFF9E4B63))
      : (isDark ? const Color(0xFF1A3A52) : const Color(0xFF2D5670));

  Color _themeCard(bool isFemale, bool isDark) => isFemale
      ? (isDark ? const Color(0xFF743045) : const Color(0xFF994A61))
      : (isDark ? const Color(0xFF21425B) : const Color(0xFF3E6A85));

  Color _themePillActive(bool isFemale) =>
      isFemale ? const Color(0xFF8C3B52) : const Color(0xFF16528A);

  // Day Achievement frosted popup (Matches 143477.jpg)
  void _openDayAchievementModal(int dayNum, {String initialType = 'حفظ'}) {
    final st = widget.student;
    final isFemale = widget.circle?.isFemale ?? false;
    final activePill = _themePillActive(isFemale);
    final dayRecs = st.recitations.where((r) => r.dayNum == dayNum).toList();
    String selType = initialType;

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final filtered = dayRecs.where((r) => r.type == selType).toList();
          final notes = filtered
              .map((r) => r.note.trim())
              .where((n) => n.isNotEmpty)
              .toList();

          return Directionality(
            textDirection: TextDirection.rtl,
            child: Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 18),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3E7EC).withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Header: Close X on left + Title centered
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Align(
                              alignment: Alignment.centerLeft,
                              child: GestureDetector(
                                onTap: () => Navigator.pop(ctx),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.08),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    size: 20,
                                    color: Color(0xFF142938),
                                  ),
                                ),
                              ),
                            ),
                            Text(
                              'إنجاز اليوم',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF142938),
                                decoration: TextDecoration.underline,
                                decorationColor: activePill.withValues(
                                  alpha: 0.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // 3-segment switcher: حفظ | مراجعة | تلاوة
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Row(
                            children: ['حفظ', 'مراجعة', 'تلاوة'].map((t) {
                              final active = selType == t;
                              return Expanded(
                                child: GestureDetector(
                                  onTap: () => setModal(() => selType = t),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? activePill
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: Text(
                                      t,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w900,
                                        color: active
                                            ? Colors.white
                                            : activePill,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Recitations list for selected type
                        if (filtered.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: const Text(
                              'لا يوجد تسجيل لهذا التصنيف في هذا اليوم.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF536878),
                              ),
                            ),
                          )
                        else
                          for (final r in filtered)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.85,
                                        ),
                                        borderRadius: BorderRadius.circular(24),
                                      ),
                                      child: Text(
                                        r.surah,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF142938),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 11,
                                    ),
                                    decoration: BoxDecoration(
                                      color: r.isJuz
                                          ? const Color(0xFFB08D57)
                                          : activePill,
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                    child: Text(
                                      r.grade.isNotEmpty ? r.grade : 'ممتاز',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                        const SizedBox(height: 8),

                        // Bottom Note card
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ملاحظة',
                                style: TextStyle(
                                  color: activePill,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                notes.isNotEmpty
                                    ? notes.join(' · ')
                                    : 'لا توجد ملاحظات مسجلة لهذا التصنيف.',
                                style: const TextStyle(
                                  color: Color(0xFF142938),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _openArchivesModal() {
    final archs = widget.student.archives;
    final isFemale = widget.circle?.isFemale ?? false;
    final borderColor = isFemale ? AppConfig.femaleRose : AppConfig.primaryBlue;

    showDialog(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'الأشهر المؤرشفة',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          content: archs.isEmpty
              ? const Text('لا توجد أشهر مؤرشفة لهذا الطالب حالياً.')
              : SizedBox(
                  width: double.maxFinite,
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: archs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final m = archs[i];
                      return OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          side: BorderSide(color: borderColor, width: 1.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () {},
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              m.label,
                              style: TextStyle(
                                color: borderColor,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              'حضور ${m.attendancePercent}%',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
          actions: [
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: borderColor),
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.student;
    final isFemale = widget.circle?.isFemale ?? false;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerColor = _themePrimary(isFemale, isDark);
    final cardColor = _themeCard(isFemale, isDark);
    final activePill = _themePillActive(isFemale);
    const goldColor = KuGlass.slateBadge;

    final hifzList = st.recitations.where((r) => r.type == 'حفظ').toList();
    final revList = st.recitations.where((r) => r.type == 'مراجعة').toList();
    final tilList = st.recitations.where((r) => r.type == 'تلاوة').toList();

    final visibleRecs = _filter == 0
        ? st.recitations
        : (_filter == 1 ? hifzList : (_filter == 2 ? revList : tilList));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: KuBackdrop(
        isFemale: isFemale,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Stack(
            children: [
              Column(
                children: [
                  // Curved Header matching 143471.jpg & 143472.jpg
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      MediaQuery.of(context).padding.top + 10,
                      16,
                      14,
                    ),
                    decoration: BoxDecoration(
                      color: headerColor,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(28),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFA98F6A),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.5),
                              ),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.menu_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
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
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () => widget.appState.toggleDark(),
                              child: Container(
                                width: 78,
                                height: 40,
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.22),
                                  ),
                                ),
                                child: AnimatedAlign(
                                  duration: const Duration(milliseconds: 220),
                                  alignment: isDark
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withValues(
                                        alpha: 0.16,
                                      ),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.6,
                                        ),
                                      ),
                                    ),
                                    child: Icon(
                                      isDark
                                          ? Icons.dark_mode_outlined
                                          : Icons.wb_sunny_outlined,
                                      color: Colors.amber.shade200,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.10),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.55),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.notifications_none_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Sliding + Scaling Top Pill Switcher: المتابعة والحفظ | النقاط | الأجزاء
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                    child: KuSlidingTabs(
                      labels: const ['المتابعة والحفظ', 'النقاط', 'الأجزاء'],
                      selectedIndex: _section.clamp(0, 2),
                      activeColor: cardColor,
                      trackColor: isDark
                          ? Colors.white.withValues(alpha: 0.10)
                          : Colors.white.withValues(alpha: 0.88),
                      inactiveTextColor: isDark
                          ? Colors.white.withValues(alpha: 0.80)
                          : const Color(0xFF142938),
                      height: 48,
                      fontSize: 13,
                      onChanged: (i) => setState(() => _section = i),
                    ),
                  ),

                  // Body switches between المتابعة والحفظ (143471/143473) and النقاط (143472)
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
                          child: child,
                        ),
                      ),
                      child: _section == 2
                          ? KeyedSubtree(
                              key: const ValueKey('juz'),
                              child: _buildJuzTab(st, cardColor, isDark),
                            )
                          : (_section == 1
                                ? KeyedSubtree(
                                    key: const ValueKey('pts'),
                                    child: _buildPointsTab(st, cardColor, activePill, isDark),
                                  )
                                : KeyedSubtree(
                                    key: const ValueKey('follow'),
                                    child: _buildFollowUpTab(
                                      st,
                            cardColor,
                            activePill,
                            goldColor,
                            isDark,
                            visibleRecs,
                            hifzList.length,
                            revList.length,
                            tilList.length,
                                            ),
                                  )),
                    ),
                  ),
                ],
              ),

              // Bottom Floating Notch Dock: ودجت | الرئيسية | رجوع
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: KuFloatingNotchDock(
                    activeIndex: 1,
                    isDark: isDark,
                    accentColor: isFemale ? KuGlass.femaleRose : KuGlass.slateHeader,
                    onWidgetTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => WidgetConfigScreen(appState: widget.appState),
                      ),
                    ),
                    onHomeTap: () => Navigator.of(
                      context,
                    ).popUntil((route) => route.isFirst),
                    onBackTap: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFollowUpTab(
    StudentModel st,
    Color cardColor,
    Color activePill,
    Color goldColor,
    bool isDark,
    List<RecitationEntry> visibleRecs,
    int hifzCnt,
    int revCnt,
    int tilCnt,
  ) {
    final ratio = (st.juzCount / 30.0).clamp(0.0, 1.0);
    final monthLabel = st.activeLabel.isNotEmpty
        ? st.activeLabel
        : 'الشهر الحالي';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
      children: [
        // Archived Months White Pill Bar (Matches 143471.jpg)
        GestureDetector(
          onTap: _openArchivesModal,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A2D3D) : Colors.white,
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: activePill,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            text: 'الأشهر المؤرشفة: ',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              color: isDark
                                  ? Colors.white
                                  : const Color(0xFF142938),
                            ),
                            children: [
                              TextSpan(
                                text: monthLabel,
                                style: TextStyle(
                                  color: activePill,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'تغيير ▾',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    color: isDark ? Colors.white70 : const Color(0xFF142938),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Hero Student Card (Matches 143471.jpg)
        Container(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                st.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.circle?.name ?? '',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.90),
                ),
              ),
              const SizedBox(height: 12),
              // Monthly summary: عدد الصفحات + الأجزاء المحفوظة بالشهر
              Builder(builder: (_) {
                double totalPages = 0;
                for (final r in st.recitations) {
                  if (r.isJuz) {
                    totalPages += 20;
                  } else {
                    final parsed = double.tryParse(
                      r.pages.replaceAll(RegExp(r'[^0-9.]'), ''),
                    );
                    if (parsed != null && parsed > 0) totalPages += parsed;
                  }
                }
                final juzSaved = totalPages > 0 ? (totalPages / 20.0) : 0.0;
                final todayNum = DateTime.now().day;
                double todayPages = 0;
                for (final r in st.recitations) {
                  if (r.dayNum == todayNum) {
                    if (r.isJuz) {
                      todayPages += 20;
                    } else {
                      final parsed = double.tryParse(
                        r.pages.replaceAll(RegExp(r'[^0-9.]'), ''),
                      );
                      if (parsed != null && parsed > 0) todayPages += parsed;
                    }
                  }
                }
                final pStr = totalPages == totalPages.roundToDouble()
                    ? '${totalPages.round()}'
                    : totalPages.toStringAsFixed(1);
                final jStr = juzSaved.toStringAsFixed(1);
                final tStr = todayPages == todayPages.roundToDouble()
                    ? '${todayPages.round()}'
                    : todayPages.toStringAsFixed(1);
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  pStr,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  'صفحات الشهر',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  jStr,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  'أجزاء الشهر',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  tStr,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  'صفحات اليوم',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.92),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              }),
              const SizedBox(height: 14),

              // Color-changing Pin Button (Gold -> White with red/accent text when pinned!)
              SizedBox(
                width: 240,
                height: 46,
                child: ElevatedButton(
                  onPressed: () async {
                    await widget.appState.togglePinStudent(st);
                    if (mounted) setState(() {});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: st.pinned ? Colors.white : goldColor,
                    foregroundColor: st.pinned
                        ? const Color(0xFFD93848)
                        : Colors.white,
                    elevation: 0,
                    shape: const StadiumBorder(),
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.70),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    st.pinned ? 'مثبّت (إلغاء التثبيت)' : 'تثبيت',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'تقدم الأجزاء المحفوظة',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    '${st.juzCount} / 30 جزء',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (_, c) => Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    Container(
                      height: 12,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      height: 12,
                      width: (c.maxWidth * ratio).clamp(16.0, c.maxWidth),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD7BC94),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.55),
                          width: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Attendance Grid Card (Matches 143471.jpg & 143473.jpg)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'سجل الحضور',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Row(
                    children: [
                      _LegendDot(
                        color: const Color(0xFF26D07C),
                        label: 'حاضر',
                      ),
                      const SizedBox(width: 8),
                      _LegendDot(
                        color: const Color(0xFFF59E0B),
                        label: 'بإذن',
                      ),
                      const SizedBox(width: 8),
                      _LegendDot(
                        color: const Color(0xFFFF6B81),
                        label: 'غائب',
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.05,
                ),
                itemCount: st.attGrid.length,
                itemBuilder: (_, i) {
                  final code = st.attGrid[i];
                  final dayNum = i + 1;
                  Color bg;
                  Color fg;
                  String sym;
                  if (code == 'p') {
                    bg = const Color(0xFF26D07C);
                    fg = const Color(0xFF0A3622);
                    sym = 'ح';
                  } else if (code == 'e') {
                    bg = const Color(0xFFF59E0B);
                    fg = const Color(0xFF422006);
                    sym = 'م';
                  } else if (code == 'a') {
                    bg = const Color(0xFFFF6B81);
                    fg = Colors.white;
                    sym = 'غ';
                  } else {
                    bg = const Color(0xFFE5E9EE);
                    fg = const Color(0xFF2B4154);
                    sym = '-';
                  }
                  return GestureDetector(
                    onTap: () => _openDayAchievementModal(dayNum),
                    child: Container(
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNum',
                            style: TextStyle(
                              color: fg,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            sym,
                            style: TextStyle(
                              color: fg,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 4-tab Filter Pill Bar: الكل | حفظ | مراجعة | تلاوة (Matches 143473.jpg)
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A2D3D) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              _FilterPill(
                label: 'الكل (${st.recitations.length})',
                active: _filter == 0,
                activeColor: activePill,
                onTap: () => setState(() => _filter = 0),
              ),
              _FilterPill(
                label: 'حفظ ($hifzCnt)',
                active: _filter == 1,
                activeColor: activePill,
                onTap: () => setState(() => _filter = 1),
              ),
              _FilterPill(
                label: 'مراجعة ($revCnt)',
                active: _filter == 2,
                activeColor: activePill,
                onTap: () => setState(() => _filter = 2),
              ),
              _FilterPill(
                label: 'تلاوة ($tilCnt)',
                active: _filter == 3,
                activeColor: activePill,
                onTap: () => setState(() => _filter = 3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Recitation Pill Rows (Matches 143473.jpg)
        for (final r in visibleRecs)
          GestureDetector(
            onTap: () => _openDayAchievementModal(
              r.dayNum,
              initialType: r.type,
            ),
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${r.dayNum}',
                      style: TextStyle(
                        color: activePill,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      r.surah,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      r.grade,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      r.isJuz ? 'سرد جزء' : r.type,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // Points Tab (Matches 143472.jpg)
  Widget _buildPointsTab(
    StudentModel st,
    Color cardColor,
    Color activePill,
    bool isDark,
  ) {
    final history = st.pointsHistory;
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 6, 0, 110),
      children: [
        // White overlapping balance card
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 26),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A2D3D) : Colors.white,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(30),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              '${st.points} نقطة',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : activePill,
              ),
            ),
          ),
        ),
        // Full-bleed colored history sheet below
        Container(
          constraints: const BoxConstraints(minHeight: 380),
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 40),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
          ),
          child: history.isEmpty
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 46,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(
                          Icons.monetization_on_outlined,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'لا يوجد نقاط إلى هذه اللحظة',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'ستظهر إشعارات إرسال وخصم النقاط هنا فور إضافتها من الإدارة.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (final h in history)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                (h['reason'] ?? h['note'] ?? 'تعديل نقاط')
                                    .toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              '${h['amount'] ?? h['delta'] ?? 0}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}


  Widget _buildJuzTab(StudentModel st, Color cardColor, bool isDark) {
    final completed = st.completedJuz.toSet();
    final totalDone = completed.isNotEmpty ? completed.length : st.juzCount.clamp(0, 30);
    final isWide = MediaQuery.of(context).size.width >= 680;
    final cols = isWide ? 6 : 5;
    const goldTop = Color(0xFFD4AC5B);
    const goldBot = Color(0xFFB38637);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        6,
        16,
        96 + MediaQuery.of(context).padding.bottom,
      ),
      children: [
        KuSlideUp(
          index: 0,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [goldTop, goldBot],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: goldBot.withValues(alpha: 0.30),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 30),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الأجزاء المتمّمة',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'تُلوَّن الأجزاء باللون الذهبي عند تسجيلها من المعلم',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                KuCountUp(
                  target: totalDone,
                  suffix: ' / 30',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        KuSlideUp(
          index: 1,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.white.withValues(alpha: 0.90),
              borderRadius: BorderRadius.circular(24),
            ),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.95,
              ),
              itemCount: 30,
              itemBuilder: (_, idx) {
                final num = idx + 1;
                final done = completed.contains(num);
                return Container(
                  decoration: BoxDecoration(
                    gradient: done
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFE3C06E), Color(0xFFB58632)],
                          )
                        : null,
                    color: done
                        ? null
                        : (isDark
                              ? Colors.white.withValues(alpha: 0.08)
                              : const Color(0xFFEDF1F5)),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: done
                          ? const Color(0xFFF6DF9F)
                          : Colors.transparent,
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$num',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: done
                              ? Colors.white
                              : (isDark ? Colors.white70 : const Color(0xFF2B4154)),
                        ),
                      ),
                      Text(
                        QuranPages.juzNames[idx].split(' ').first,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: done
                              ? Colors.white.withValues(alpha: 0.92)
                              : (isDark ? Colors.white54 : const Color(0xFF647888)),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }


class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              color: active ? Colors.white : const Color(0xFF142938),
            ),
          ),
        ),
      ),
    );
  }
}
