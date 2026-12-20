import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/ku_glass.dart';
import '../core/models.dart';
import 'student_search_screen.dart';

/// Expanding circular search pill + results (or pinned children) inside home screen.
class StudentPanel extends StatefulWidget {
  final AppState appState;
  const StudentPanel({super.key, required this.appState});

  @override
  State<StudentPanel> createState() => _StudentPanelState();
}

class _StudentPanelState extends State<StudentPanel> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  List<StudentModel> _results = [];
  bool _loading = false;
  bool _expanded = false;
  int _seq = 0;

  void _expand() {
    setState(() => _expanded = true);
    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted && _expanded) _focus.requestFocus();
    });
  }

  void _collapse() {
    _debounce?.cancel();
    _ctrl.clear();
    _focus.unfocus();
    setState(() {
      _expanded = false;
      _results = [];
      _loading = false;
    });
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    final q = v.trim();
    final my = ++_seq;
    if (q.length < 2) {
      setState(() {
        _results = [];
        _loading = false;
      });
      return;
    }
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      if (!mounted || my != _seq) return;
      setState(() => _loading = true);
      final found = await widget.appState.searchStudentsRemote(q);
      if (!mounted || my != _seq) return;
      setState(() {
        _results = found;
        _loading = false;
      });
    });
  }

  void _open(StudentModel st) {
    Navigator.push(
      context,
      kuGlassRoute(
        StudentDetailScreen(
          appState: widget.appState,
          student: st,
          circle: widget.appState.findCircle(st.circleId),
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textMain = KuPalette.textMain(isDark);
    final textMuted = KuPalette.textMuted(isDark);
    final q = _ctrl.text.trim();
    final searching = q.length >= 2;
    final list = searching ? _results : widget.appState.pinnedStudents;

    return Column(
      children: [
        // Expanding round search button -> pill bar (exact Web searchPill behavior)
        Center(
          child: LayoutBuilder(
            builder: (context, c) => GestureDetector(
              onTap: _expanded ? null : _expand,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 420),
                curve: KuPalette.easeSnappy,
                width: _expanded ? c.maxWidth : 54,
                height: 54,
                padding: EdgeInsets.symmetric(horizontal: _expanded ? 14 : 0),
                decoration: BoxDecoration(
                  gradient: KuPalette.studentGradient(),
                  borderRadius: BorderRadius.circular(27),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.42),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: KuPalette.btnStudentB.withValues(alpha: 0.36),
                      blurRadius: _expanded ? 18 : 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: _expanded
                    ? Row(
                        children: [
                          const Icon(
                            Icons.search_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _ctrl,
                              focusNode: _focus,
                              onChanged: _onChanged,
                              cursorColor: Colors.white,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                              decoration: InputDecoration(
                                isCollapsed: true,
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                hintText: 'ابحث باسم الطالب...',
                                hintStyle: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: _collapse,
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.22),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.4),
                                ),
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                          ),
                        ],
                      )
                    : const Center(
                        child: Icon(
                          Icons.search_rounded,
                          color: Colors.white,
                          size: 25,
                        ),
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        KuGlassCard(
          radius: 28,
          padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 320),
            curve: KuPalette.easeSnappy,
            alignment: Alignment.topCenter,
            child: Column(
              children: [
                Text(
                  searching ? 'نتائج البحث' : 'الأبناء المثبتون',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: textMain,
                  ),
                ),
                if (!searching && list.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  const KuStatusPill(text: 'تذكير تلقائي قبل الحلقة بساعة'),
                ],
                const SizedBox(height: 12),
                if (_loading)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: const LinearProgressIndicator(minHeight: 3),
                    ),
                  ),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(
                      searching
                          ? (_loading ? '' : 'لا توجد نتائج مطابقة')
                          : 'اضغط على زر البحث بالأعلى للبحث باسم الطالب وعرض سجله وتثبيته',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: textMuted),
                    ),
                  )
                else
                  for (int i = 0; i < list.length; i++)
                    KuReveal(
                      key: ValueKey('${searching ? 's' : 'p'}_${list[i].id}'),
                      stagger: i > 8 ? 8 : i,
                      child: _ResultCard(
                        student: list[i],
                        circle: widget.appState.findCircle(list[i].circleId),
                        onTap: () => _open(list[i]),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  final StudentModel student;
  final CircleModel? circle;
  final VoidCallback onTap;

  const _ResultCard({
    required this.student,
    required this.circle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isFemale = circle?.isFemale ?? false;
    final pct = student.attendancePercent;
    final filled = (pct / 20).round().clamp(0, 5);
    final sub = '${circle?.name ?? ''} · ${student.juzCount} أجزاء';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: KuGlassGradientTile(
        gradient: isFemale
            ? KuPalette.roseGradient
            : KuPalette.studentGradient(),
        shadowColor: isFemale ? KuPalette.btnRoseB : KuPalette.btnStudentB,
        radius: 20,
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        onTap: onTap,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                // Points pill (restored!)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: KuPalette.btnGoldA.withValues(alpha: 0.34),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    '${student.points} نقطة',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    '$pct%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 30,
                  height: 30,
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
            const SizedBox(height: 11),
            Row(
              children: [
                for (int i = 0; i < 5; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(
                          begin: 0,
                          end: i < filled ? 1.0 : 0.0,
                        ),
                        duration: Duration(milliseconds: 450 + i * 110),
                        curve: KuPalette.easeSnappy,
                        builder: (context, v, _) => ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: SizedBox(
                            height: 6,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ColoredBox(
                                  color: Colors.white.withValues(alpha: 0.26),
                                ),
                                FractionallySizedBox(
                                  alignment: Alignment.centerRight,
                                  widthFactor: v,
                                  child: const ColoredBox(
                                    color: Color(0xFFA8DCF5),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
