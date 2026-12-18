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
                              subtitle: Text(c?.name ?? ''),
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
                                  if (!mounted) return;
                                  setState(() {});
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        st.pinned
                                            ? 'تم تثبيت الطالب · سيتم تذكيرك قبل الحلقة بساعة'
                                            : 'تم إلغاء تثبيت الطالب',
                                      ),
                                    ),
                                  );
                                },
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => StudentDetailScreen(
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
  void _showArchives() {
    final archs = widget.student.archives;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('الأشهر المؤرشفة'),
        content: archs.isEmpty
            ? const Text('لا توجد أشهر مؤرشفة لهذا الطالب.')
            : SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: archs.length,
                  itemBuilder: (_, i) {
                    final a = archs[i];
                    return ListTile(
                      title: Text(
                        a.label,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'نسبة الحضور: ${a.attendancePercent}% · ${a.recitations.length} تسميع',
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
    final isFemale = widget.circle?.isFemale ?? false;
    final accent = isFemale ? AppConfig.femaleRose : AppConfig.primaryBlue;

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
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Stats Card
            Card(
              color: accent,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.circle?.name ?? '',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if ((widget.circle?.schedule ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'الموعد: ${widget.circle!.schedule}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _MiniStat('الحضور', '${st.attendancePercent}%'),
                        _MiniStat('الأجزاء', '${st.juzCount}'),
                        _MiniStat('النقاط', '${st.points}'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                        onPressed: _showArchives,
                        icon: const Icon(Icons.archive_outlined, size: 16),
                        label: const Text('الأشهر المؤرشفة'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Badges
            if (st.badges.isNotEmpty) ...[
              const Text(
                'الأوسمة',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: st.badges
                    .map(
                      (b) => Chip(
                        backgroundColor: AppConfig.gold.withValues(alpha: 0.16),
                        label: Text(
                          b,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppConfig.gold,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
            ],

            // Attendance Grid (Green strictly inside Attendance Grid!)
            const Text(
              'سجل الحضور',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: st.attGrid.length,
                  itemBuilder: (_, i) {
                    final code = st.attGrid[i];
                    Color bg;
                    Color fg = Colors.white;
                    if (code == 'p') {
                      bg = AppConfig.attPresent;
                    } else if (code == 'e') {
                      bg = AppConfig.attExcused;
                    } else if (code == 'a') {
                      bg = AppConfig.attAbsent;
                    } else {
                      bg = widget.appState.isDark
                          ? AppConfig.attUnmarkedDark
                          : AppConfig.attUnmarkedLight;
                      fg = widget.appState.isDark
                          ? Colors.white70
                          : AppConfig.deepNavy;
                    }
                    return Container(
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          color: fg,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Recitations
            const Text(
              'سجل التسميع',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 8),
            if (st.recitations.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      'لا يوجد تسميع مسجل حالياً',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
              )
            else
              for (final r in st.recitations)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: r.isJuz ? AppConfig.gold : accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'يوم ${r.dayNum}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    title: Text(
                      r.surah,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      [
                        r.type,
                        r.pages,
                        r.grade,
                        r.note,
                      ].where((e) => e.trim().isNotEmpty).join(' · '),
                    ),
                  ),
                ),
          ],
        ),
      ),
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
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
