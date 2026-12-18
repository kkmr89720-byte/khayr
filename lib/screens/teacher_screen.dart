import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../core/ku_glass.dart';
import '../core/models.dart';
import '../data/static_data.dart';

class TeacherScreen extends StatefulWidget {
  final AppState appState;
  final String initialCircleId;

  const TeacherScreen({
    super.key,
    required this.appState,
    required this.initialCircleId,
  });

  @override
  State<TeacherScreen> createState() => _TeacherScreenState();
}

class _TeacherScreenState extends State<TeacherScreen> {
  late String _activeCid;
  bool _saving = false;
  bool _loading = true; // no editing until the first sync ends

  @override
  void initState() {
    super.initState();
    _activeCid = widget.initialCircleId;
    _load(_activeCid);
  }

  Future<void> _load(String id) async {
    setState(() {
      _activeCid = id;
      _loading = true;
    });
    await widget.appState.pullTeacherCircle(id);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _logout() async {
    final dirty = widget.appState.dirtyCircleIds.contains(_activeCid);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خروج من الحلقة'),
        content: Text(
          dirty
              ? 'توجد تعديلات لم تُرفع وستُحذف. هل تريد الخروج؟'
              : 'هل تريد الخروج وإلغاء تثبيت الحلقة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.appState.logoutTeacher(_activeCid);
    if (mounted) Navigator.pop(context);
  }

  CircleModel? get _circle => widget.appState.findCircle(_activeCid);

  Future<void> _save({bool silent = false}) async {
    final c = _circle;
    if (c == null || !mounted) return;
    setState(() => _saving = true);
    final ok = await widget.appState.saveTeacherCircle(c);
    if (!mounted) return;
    setState(() => _saving = false);
    if (silent) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'تم حفظ بيانات الحلقة على السيرفر'
              : 'محفوظ على الجهاز، وسيُرفع عند المزامنة التالية',
        ),
      ),
    );
  }

  void _addStudent() {
    final c = _circle;
    if (c == null) return;
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('إضافة طالب جديد'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'اسم الطالب'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              setState(() {
                c.students.add(
                  StudentModel(
                    id: 'st_${DateTime.now().millisecondsSinceEpoch}',
                    circleId: c.id,
                    name: name,
                  ),
                );
              });
              Navigator.pop(ctx);
              _save();
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  void _pinAnotherCircle() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('دخول وتثبيت حلقة أخرى'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'كلمة مرور الحلقة'),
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
              setState(() => _activeCid = cid);
              Navigator.pop(ctx);
            },
            child: const Text('دخول وتثبيت'),
          ),
        ],
      ),
    );
  }

  void _openStudentEditor(StudentModel st) {
    final c = _circle;
    if (c == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _TeacherStudentEditor(
          student: st,
          circle: c,
          onSave: _save,
          onAutoSave: () => _save(silent: true),
        ),
      ),
    ).then((_) => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    final c = _circle;
    final isFemale = c?.isFemale ?? false;
    final accent = isFemale ? AppConfig.femaleRose : AppConfig.primaryBlue;

    return KuBackdrop(
      isFemale: isFemale,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: accent.withValues(alpha: 0.90),
          foregroundColor: Colors.white,
          title: Text(c?.name ?? 'بوابة المعلم'),
          actions: [
            IconButton(
              onPressed: _logout,
              icon: const Icon(Icons.logout),
              tooltip: 'خروج من الحلقة',
            ),
            IconButton(
              onPressed: _pinAnotherCircle,
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'تثبيت حلقة أخرى',
            ),
            IconButton(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.cloud_upload_outlined),
              tooltip: 'حفظ ومزامنة',
            ),
          ],
        ),
        floatingActionButton: c == null || _loading
            ? null
            : FloatingActionButton.extended(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                onPressed: _addStudent,
                icon: const Icon(Icons.person_add),
                label: const Text('طالب جديد'),
              ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : c == null
            ? const Center(child: Text('تعذر تحميل الحلقة، تحقق من الإنترنت'))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (widget.appState.pinnedTeacherCircleIds.length > 1)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: widget.appState.pinnedTeacherCircleIds.map((
                          id,
                        ) {
                          final cm = widget.appState.findCircle(id);
                          return Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: ChoiceChip(
                              selected: id == _activeCid,
                              label: Text(cm?.name ?? id),
                              onSelected: (_) => _load(id),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  Text(
                    'عدد الطلاب: ${c.students.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (c.students.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('لا يوجد طلاب في هذه الحلقة بعد'),
                        ),
                      ),
                    )
                  else
                    for (final st in c.students)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: accent.withValues(alpha: 0.14),
                            child: Text(
                              '${st.attendancePercent}%',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: accent,
                              ),
                            ),
                          ),
                          title: Text(
                            st.name,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            'الأجزاء: ${st.juzCount} · التسميع: ${st.recitations.length}',
                          ),
                          trailing: const Icon(Icons.chevron_left),
                          onTap: () => _openStudentEditor(st),
                        ),
                      ),
                  const SizedBox(height: 70),
                ],
              ),
      ),
    );
  }
}

class _TeacherStudentEditor extends StatefulWidget {
  final StudentModel student;
  final CircleModel circle;
  final Future<void> Function() onSave;
  final Future<void> Function() onAutoSave;

  const _TeacherStudentEditor({
    required this.student,
    required this.circle,
    required this.onSave,
    required this.onAutoSave,
  });

  @override
  State<_TeacherStudentEditor> createState() => _TeacherStudentEditorState();
}

class _TeacherStudentEditorState extends State<_TeacherStudentEditor> {
  void _cycleAtt(int idx) {
    setState(() {
      final cur = widget.student.attGrid[idx];
      widget.student.attGrid[idx] = cur == ''
          ? 'p'
          : (cur == 'p' ? 'e' : (cur == 'e' ? 'a' : ''));
    });
    widget.onAutoSave();
  }

  void _addRecitation() {
    String surah = StaticData.surahs.first;
    String type = 'حفظ';
    String grade = 'ممتاز';
    int dayNum = 1;
    final pagesCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool isJuz = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text('إضافة تسميع'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: dayNum,
                  decoration: const InputDecoration(labelText: 'اليوم'),
                  items: List.generate(
                    widget.student.attGrid.length,
                    (i) => DropdownMenuItem(
                      value: i + 1,
                      child: Text('اليوم ${i + 1}'),
                    ),
                  ),
                  onChanged: (v) => setS(() => dayNum = v ?? 1),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'النوع'),
                  items: ['حفظ', 'مراجعة', 'تلاوة']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setS(() => type = v ?? 'حفظ'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: surah,
                  decoration: const InputDecoration(labelText: 'السورة'),
                  items: StaticData.surahs
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setS(() => surah = v ?? surah),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('سرد جزء كامل (ذهبي)'),
                  value: isJuz,
                  onChanged: (v) => setS(() => isJuz = v),
                ),
                TextField(
                  controller: pagesCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'عدد الصفحات'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: grade,
                  decoration: const InputDecoration(labelText: 'التقييم'),
                  items: ['ممتاز', 'جيد جداً', 'جيد', 'يحتاج مراجعة']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) => setS(() => grade = v ?? 'ممتاز'),
                ),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(labelText: 'ملاحظة'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                setState(() {
                  widget.student.recitations.add(
                    RecitationEntry(
                      dayNum: dayNum,
                      surah: isJuz ? 'سرد جزء ($surah)' : surah,
                      range: isJuz ? 'جزء كامل' : pagesCtrl.text.trim(),
                      pages: pagesCtrl.text.trim(),
                      type: type,
                      grade: grade,
                      note: noteCtrl.text.trim(),
                      isJuz: isJuz,
                    ),
                  );
                });
                Navigator.pop(ctx);
                widget.onSave();
              },
              child: const Text('حفظ التسميع'),
            ),
          ],
        ),
      ),
    );
  }

  void _addBadge() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('منح وسام'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'اسم الوسام'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final b = ctrl.text.trim();
              if (b.isEmpty) return;
              setState(() {
                if (!widget.student.badges.contains(b)) {
                  widget.student.badges.add(b);
                }
              });
              Navigator.pop(ctx);
              widget.onSave();
            },
            child: const Text('منح'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.student;
    final accent = widget.circle.isFemale
        ? AppConfig.femaleRose
        : AppConfig.primaryBlue;

    return KuBackdrop(
      isFemale: widget.circle.isFemale,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: accent.withValues(alpha: 0.90),
          foregroundColor: Colors.white,
          title: Text(st.name),
          actions: [
            IconButton(icon: const Icon(Icons.save), onPressed: widget.onSave),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: accent),
                    onPressed: _addRecitation,
                    icon: const Icon(Icons.menu_book),
                    label: const Text('إضافة تسميع'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: _addBadge,
                  icon: const Icon(Icons.workspace_premium),
                  label: const Text('وسام'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'الأجزاء المحفوظة',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline),
                      onPressed: () {
                        if (st.juzCount > 0) {
                          setState(() => st.juzCount--);
                          widget.onAutoSave();
                        }
                      },
                    ),
                    Text(
                      '${st.juzCount}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: () {
                        if (st.juzCount < 30) {
                          setState(() => st.juzCount++);
                          widget.onAutoSave();
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'سجل الحضور (اضغط للتبديل: فارغ ← حاضر ← بإذن ← غائب)',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
            ),
            const SizedBox(height: 8),
            GridView.builder(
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
                  bg = AppConfig.attUnmarkedLight;
                  fg = AppConfig.deepNavy;
                }
                return InkWell(
                  onTap: () => _cycleAtt(i),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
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
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            const Text(
              'التسميعات المسجلة',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < st.recitations.length; i++)
              Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: st.recitations[i].isJuz
                        ? AppConfig.gold
                        : accent,
                    radius: 16,
                    child: Text(
                      '${st.recitations[i].dayNum}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    st.recitations[i].surah,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${st.recitations[i].type} · ${st.recitations[i].grade}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () {
                      setState(() => st.recitations.removeAt(i));
                      widget.onSave();
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
