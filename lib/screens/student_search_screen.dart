import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../core/ku_glass.dart';
import '../core/models.dart';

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
  // 0 = المتابعة, 1 = النقاط
  int _section = 0;
  // 0 = الكل, 1 = حفظ, 2 = مراجعة, 3 = شارات
  int _filter = 0;

  void _openDayModal(int index, String status) {
    final st = widget.student;
    final statusLabel = status == 'p'
        ? 'حاضر'
        : status == 'e'
        ? 'معذور'
        : status == 'a'
        ? 'غائب'
        : 'غير مسجّل';
    final statusColor = status == 'p'
        ? AppConfig.attPresent
        : status == 'e'
        ? AppConfig.attExcused
        : status == 'a'
        ? AppConfig.attAbsent
        : KuPalette.btnStudentB;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Text(
              'اليوم ${index + 1}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'الطالب: ${st.name}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text('إجمالي أيام الحضور الحالي: ${st.presentCount}'),
            Text('إجمالي أيام الغياب الحالي: ${st.absentCount}'),
            Text('إجمالي النقاط: ${st.points} نقطة'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  void _openArchivesModal() {
    final archs = widget.student.archives;
    final isFemale = widget.circle?.isFemale ?? false;
    final borderColor = isFemale ? AppConfig.femaleRose : AppConfig.primaryBlue;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'الأشهر المؤرشفة',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: archs.isEmpty
            ? const Text('لا توجد أشهر مؤرشفة لهذا الطالب بعد.')
            : SizedBox(
                width: double.maxFinite,
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: archs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final a = archs[i];
                    // Colored border strictly on Archived Months modal buttons
                    return OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: borderColor, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.label,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'الحضور: ${a.attendancePercent}% · ${a.recitations.length} تسميع',
                                  style: const TextStyle(fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_left_rounded),
                        ],
                      ),
                    );
                  },
                ),
              ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.student;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFemale = widget.circle?.isFemale ?? false;
    final textMain = KuPalette.textMain(isDark);
    final textMuted = KuPalette.textMuted(isDark);
    final gradient = isFemale
        ? KuPalette.roseGradient
        : KuPalette.studentGradient();
    final accent = isFemale ? AppConfig.femaleRose : KuPalette.btnStudentB;

    return KuBackdrop(
      isFemale: isFemale,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: accent.withValues(alpha: 0.90),
          foregroundColor: Colors.white,
          title: Text(st.name),
          actions: [
            IconButton(
              icon: Icon(st.pinned ? Icons.push_pin : Icons.push_pin_outlined),
              tooltip: 'تثبيت الطالب للتذكير',
              onPressed: () async {
                await widget.appState.togglePinStudent(st);
                if (mounted) setState(() {});
              },
            ),
          ],
        ),
        body: Column(
          children: [
            // Top sliding liquid pill switcher: المتابعة / النقاط
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: _PillSwitcher(
                labels: const ['المتابعة', 'النقاط'],
                activeIndex: _section,
                isDark: isDark,
                textMain: textMain,
                gradient: gradient,
                shadowColor: accent,
                onChanged: (i) => setState(() => _section = i),
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: KuPalette.easeSnappy,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.03),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: _section == 0
                    ? _buildFollowTab(
                        st,
                        isDark,
                        isFemale,
                        textMain,
                        textMuted,
                        gradient,
                        accent,
                      )
                    : _buildPointsTab(
                        st,
                        isDark,
                        textMain,
                        textMuted,
                        gradient,
                        accent,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFollowTab(
    StudentModel st,
    bool isDark,
    bool isFemale,
    Color textMain,
    Color textMuted,
    LinearGradient gradient,
    Color accent,
  ) {
    final hifzList = st.recitations.where((r) => r.type == 'حفظ').toList();
    final revList = st.recitations.where((r) => r.type == 'مراجعة').toList();
    final allCount = st.recitations.length + st.badges.length;

    final List<RecitationEntry> shownRecs = _filter == 1
        ? hifzList
        : _filter == 2
        ? revList
        : _filter == 3
        ? <RecitationEntry>[]
        : st.recitations;

    return ListView(
      key: const ValueKey('follow'),
      padding: EdgeInsets.fromLTRB(
        16,
        6,
        16,
        28 + MediaQuery.of(context).padding.bottom,
      ),
      children: [
        // Hero glass stats card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.34),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.circle?.name ?? '',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if ((widget.circle?.schedule ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    'الموعد: ${widget.circle!.schedule}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _MiniStat('الحضور', '${st.attendancePercent}%'),
                  _MiniStat('الأجزاء', '${st.juzCount}'),
                  _MiniStat('النقاط', '${st.points}'),
                  _MiniStat('ح / غ', '${st.presentCount}/${st.absentCount}'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // 12-day Attendance Grid (Green strictly inside attendance grid!)
        KuGlassCard(
          radius: 22,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'سجل الحضور (الشهر الحالي)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: textMain,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _openArchivesModal,
                    icon: const Icon(Icons.history_rounded, size: 17),
                    label: Text(
                      'الأرشيف (${st.archives.length})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: st.attGrid.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 1.15,
                ),
                itemBuilder: (_, i) {
                  final v = st.attGrid[i];
                  Color bg;
                  Color fg = Colors.white;
                  if (v == 'p') {
                    bg = AppConfig.attPresent;
                  } else if (v == 'e') {
                    bg = AppConfig.attExcused;
                  } else if (v == 'a') {
                    bg = AppConfig.attAbsent;
                  } else {
                    bg = isDark
                        ? AppConfig.attUnmarkedDark
                        : AppConfig.attUnmarkedLight;
                    fg = textMuted;
                  }
                  return GestureDetector(
                    onTap: () => _openDayModal(i, v),
                    child: Container(
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Center(
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            color: fg,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                children: const [
                  _LegendDot(color: AppConfig.attPresent, label: 'حاضر'),
                  _LegendDot(color: AppConfig.attExcused, label: 'معذور'),
                  _LegendDot(color: AppConfig.attAbsent, label: 'غائب'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // 4-tab sliding liquid pill filter: الكل / حفظ / مراجعة / شارات
        _PillSwitcher(
          labels: [
            'الكل ($allCount)',
            'حفظ (${hifzList.length})',
            'مراجعة (${revList.length})',
            'شارات (${st.badges.length})',
          ],
          activeIndex: _filter,
          isDark: isDark,
          textMain: textMain,
          gradient: gradient,
          shadowColor: accent,
          onChanged: (i) => setState(() => _filter = i),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: KuPalette.easeSnappy,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.03),
                end: Offset.zero,
              ).animate(anim),
              child: child,
            ),
          ),
          child: Column(
            key: ValueKey('filter_$_filter'),
            children: [
              if (_filter == 3 || (_filter == 0 && st.badges.isNotEmpty))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final b in st.badges)
                        KuStatusPill(text: b, accent: KuPalette.btnGoldB),
                    ],
                  ),
                ),
              if (_filter == 3 && st.badges.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'لا توجد شارات بعد',
                      style: TextStyle(color: textMuted, fontSize: 13),
                    ),
                  ),
                ),
              if (_filter != 3 && shownRecs.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'لا توجد سجلات تسميع في هذا القسم حالياً',
                      style: TextStyle(color: textMuted, fontSize: 13),
                    ),
                  ),
                ),
              for (final r in shownRecs.reversed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: KuGlassCard(
                    radius: 18,
                    padding: const EdgeInsets.all(13),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: r.type == 'حفظ'
                                ? gradient
                                : KuPalette.goldGradient,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            r.type.isEmpty ? 'تسميع' : r.type,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.surah.isNotEmpty
                                    ? r.surah
                                    : (r.pages.isNotEmpty
                                          ? r.pages
                                          : 'جلسة تسميع'),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: textMain,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                [
                                  r.pages,
                                  r.grade,
                                  r.date,
                                  r.note,
                                ].where((e) => e.trim().isNotEmpty).join(' · '),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: textMuted,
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
      ],
    );
  }

  Widget _buildPointsTab(
    StudentModel st,
    bool isDark,
    Color textMain,
    Color textMuted,
    LinearGradient gradient,
    Color accent,
  ) {
    final hist = st.pointsHistory.reversed.toList();
    return Column(
      key: const ValueKey('points'),
      children: [
        // Overlapping balance card (matches spPanelPoints)
        Container(
          margin: const EdgeInsets.fromLTRB(26, 8, 26, 0),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF142738).withValues(alpha: 0.9)
                : Colors.white.withValues(alpha: 0.88),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
            border: Border.all(
              color: Colors.white.withValues(alpha: isDark ? 0.16 : 0.7),
            ),
          ),
          child: Center(
            child: TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: st.points),
              duration: const Duration(milliseconds: 700),
              curve: KuPalette.easeSnappy,
              builder: (_, val, __) => Text(
                '$val نقطة',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: accent,
                ),
              ),
            ),
          ),
        ),
        // Full-bleed rounded-top Blue/Rose sheet
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(30),
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.36),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: hist.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'لا يوجد سجل نقاط مسجّل بعد.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      18,
                      22,
                      18,
                      26 + MediaQuery.of(context).padding.bottom,
                    ),
                    itemCount: hist.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final h = hist[i];
                      final delta = (h['delta'] is num)
                          ? (h['delta'] as num).toInt()
                          : int.tryParse((h['delta'] ?? '0').toString()) ?? 0;
                      final reason = (h['reason'] ?? 'تعديل نقاط').toString();
                      final date = (h['date'] ?? '').toString();
                      final positive = delta >= 0;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.32),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    reason,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (date.isNotEmpty)
                                    Text(
                                      date,
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.78,
                                        ),
                                        fontSize: 11.5,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: positive
                                    ? Colors.white
                                    : KuPalette.btnRoseB,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                positive ? '+$delta' : '$delta',
                                style: TextStyle(
                                  color: positive ? accent : Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12.5,
                                ),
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
}

class _PillSwitcher extends StatelessWidget {
  final List<String> labels;
  final int activeIndex;
  final bool isDark;
  final Color textMain;
  final LinearGradient gradient;
  final Color shadowColor;
  final ValueChanged<int> onChanged;

  const _PillSwitcher({
    required this.labels,
    required this.activeIndex,
    required this.isDark,
    required this.textMain,
    required this.gradient,
    required this.shadowColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final count = labels.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth - 8;
        final itemW = count == 0 ? w : w / count;
        return Container(
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: KuPalette.glassChip(isDark),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 340),
                curve: KuPalette.easeSnappy,
                top: 0,
                bottom: 0,
                right: activeIndex * itemW,
                width: itemW,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: shadowColor.withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (int i = 0; i < count; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(i),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 220),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: i == activeIndex ? Colors.white : textMain,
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
                ],
              ),
            ],
          ),
        );
      },
    );
  }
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
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  const _MiniStat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.84),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
