import 'dart:ui';
import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../core/ku_glass.dart';
import '../core/models.dart';
import '../core/quran_pages.dart';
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
  bool _loading = true;
  bool _searchOpen = false;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _activeCid = widget.initialCircleId;
    _load(_activeCid);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load(String id) async {
    setState(() {
      _activeCid = id;
      _loading = true;
    });
    await widget.appState.pullTeacherCircle(id);
    if (mounted) setState(() => _loading = false);
  }

  CircleModel? get _circle => widget.appState.findCircle(_activeCid);

  int _circleAvgAttendance(CircleModel c) {
    if (c.students.isEmpty) return 100;
    final sum = c.students.fold<int>(0, (acc, s) => acc + s.attendancePercent);
    return (sum / c.students.length).round();
  }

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

  Future<void> _logout() async {
    final dirty = widget.appState.dirtyCircleIds.contains(_activeCid);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('إلغاء تثبيت الحلقة'),
        content: Text(
          dirty
              ? 'توجد تعديلات لم تُرفع وستُحذف. هل تريد المتابعة؟'
              : 'هل تريد إلغاء تثبيت هذه الحلقة والخروج منها؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE53953),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('إلغاء التثبيت'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.appState.logoutTeacher(_activeCid);
    if (mounted) Navigator.pop(context);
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
          textDirection: TextDirection.rtl,
          decoration: InputDecoration(
            labelText: 'اسم الطالب الكامل',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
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

  void _addStudentsBulk() {
    final c = _circle;
    if (c == null) return;
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('إضافة مجموعة طلاب'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'اكتب اسم كل طالب في سطر مستقل:',
              style: TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              maxLines: 6,
              autofocus: true,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(
                hintText: 'محمد أحمد\nخالد عمر\nيوسف سعيد',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final lines = ctrl.text
                  .split(RegExp(r'[\r\n]+'))
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              if (lines.isEmpty) return;
              final base = DateTime.now().millisecondsSinceEpoch;
              setState(() {
                for (int i = 0; i < lines.length; i++) {
                  c.students.add(
                    StudentModel(
                      id: 'st_${base}_$i',
                      circleId: c.id,
                      name: lines[i],
                    ),
                  );
                }
              });
              Navigator.pop(ctx);
              _save();
            },
            child: const Text('إضافة الكل'),
          ),
        ],
      ),
    );
  }

  void _renameStudent(StudentModel st) {
    final ctrl = TextEditingController(text: st.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('تعديل اسم الطالب'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textDirection: TextDirection.rtl,
          decoration: InputDecoration(
            labelText: 'الاسم الجديد',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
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
              setState(() => st.name = name);
              Navigator.pop(ctx);
              _save();
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _deleteStudent(StudentModel st) {
    final c = _circle;
    if (c == null) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('حذف طالب'),
        content: Text('هل تريد حذف «${st.name}» من الحلقة؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF2385A),
            ),
            onPressed: () {
              setState(() => c.students.removeWhere((e) => e.id == st.id));
              Navigator.pop(ctx);
              _save();
            },
            child: const Text('حذف'),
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
          decoration: InputDecoration(
            labelText: 'كلمة مرور الحلقة',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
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
              await _load(cid);
            },
            child: const Text('دخول وتثبيت'),
          ),
        ],
      ),
    );
  }

  void _openMenuSheet() {
    final c = _circle;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF162A3A)
              : Colors.white,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'القائمة',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: const Icon(Icons.cloud_upload_outlined),
              title: const Text('حفظ ومزامنة مع السيرفر'),
              onTap: () {
                Navigator.pop(ctx);
                _save();
              },
            ),
            ListTile(
              leading: const Icon(Icons.refresh_rounded),
              title: const Text('تحديث بيانات الحلقة'),
              onTap: () {
                Navigator.pop(ctx);
                _load(_activeCid);
              },
            ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline),
              title: const Text('تثبيت حلقة أخرى'),
              onTap: () {
                Navigator.pop(ctx);
                _pinAnotherCircle();
              },
            ),
            if (widget.appState.pinnedTeacherCircleIds.length > 1) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: widget.appState.pinnedTeacherCircleIds.map((id) {
                  final cm = widget.appState.findCircle(id);
                  return ChoiceChip(
                    selected: id == _activeCid,
                    label: Text(cm?.name ?? id),
                    onSelected: (_) {
                      Navigator.pop(ctx);
                      _load(id);
                    },
                  );
                }).toList(),
              ),
            ],
            if (c != null)
              ListTile(
                leading: const Icon(Icons.logout, color: Color(0xFFE53953)),
                title: const Text(
                  'إلغاء تثبيت الحلقة',
                  style: TextStyle(color: Color(0xFFE53953)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _logout();
                },
              ),
          ],
        ),
      ),
    );
  }

  void _openStudentEditor(StudentModel st) {
    final c = _circle;
    if (c == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _TeacherStudentDetailScreen(
          appState: widget.appState,
          student: st,
          circle: c,
          onSave: _save,
          onAutoSave: () => _save(silent: true),
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = _circle;
    final isFemale = c?.isFemale ?? false;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerColor = isFemale
        ? const Color(0xFF7D3248)
        : const Color(0xFF2D5670);
    final heroColor = isFemale
        ? const Color(0xFF9C5B6E).withValues(alpha: isDark ? 0.88 : 0.82)
        : const Color(0xFF6B8A9E).withValues(alpha: isDark ? 0.82 : 0.85);
    const goldColor = Color(0xFFB39871);
    final slateBtnColor = isFemale
        ? const Color(0xFF8C5365)
        : const Color(0xFF698699);

    final students = (c?.students ?? [])
        .where(
          (s) =>
              _searchQuery.isEmpty ||
              s.name.toLowerCase().contains(_searchQuery.toLowerCase()),
        )
        .toList();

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
                  _TeacherTopHeader(
                    color: headerColor,
                    isDark: isDark,
                    onMenuTap: _openMenuSheet,
                    onBellTap: _saving ? null : _save,
                    onToggleTheme: () => widget.appState.toggleDark(),
                    saving: _saving,
                  ),
                  Expanded(
                    child: _loading
                        ? const Center(child: CircularProgressIndicator())
                        : c == null
                        ? const Center(
                            child: Text('تعذر تحميل الحلقة، تحقق من الإنترنت'),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(18, 18, 18, 110),
                            children: [
                              // Pinned circle switcher if > 1 circle
                              if (widget
                                      .appState
                                      .pinnedTeacherCircleIds
                                      .length >
                                  1)
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Row(
                                    children: widget
                                        .appState
                                        .pinnedTeacherCircleIds
                                        .map((id) {
                                          final cm = widget.appState.findCircle(
                                            id,
                                          );
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              left: 8,
                                            ),
                                            child: ChoiceChip(
                                              selected: id == _activeCid,
                                              label: Text(cm?.name ?? id),
                                              onSelected: (_) => _load(id),
                                            ),
                                          );
                                        })
                                        .toList(),
                                  ),
                                ),

                              // Hero Circle Card
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 22,
                                  vertical: 22,
                                ),
                                decoration: BoxDecoration(
                                  color: heroColor,
                                  borderRadius: BorderRadius.circular(30),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.10,
                                      ),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      c.name,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '${c.students.length} طالب · حضور ${_circleAvgAttendance(c)}%',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white.withValues(
                                          alpha: 0.92,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 46,
                                      child: ElevatedButton(
                                        onPressed: _logout,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.white,
                                          foregroundColor: const Color(
                                            0xFFD93848,
                                          ),
                                          elevation: 0,
                                          shape: const StadiumBorder(),
                                        ),
                                        child: const Text(
                                          'إلغاء التثبيت',
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 46,
                                      child: ElevatedButton(
                                        onPressed: _pinAnotherCircle,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: goldColor,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: const StadiumBorder(),
                                        ),
                                        child: const Text(
                                          '+',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Two action buttons: إضافة طالب | مجموعة طلاب
                              Row(
                                children: [
                                  Expanded(
                                    child: SizedBox(
                                      height: 46,
                                      child: ElevatedButton(
                                        onPressed: _addStudent,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: goldColor,
                                          foregroundColor: Colors.white,
                                          elevation: 2,
                                          shadowColor: Colors.black26,
                                          shape: const StadiumBorder(),
                                        ),
                                        child: const Text(
                                          'إضافة طالب',
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: SizedBox(
                                      height: 46,
                                      child: ElevatedButton(
                                        onPressed: _addStudentsBulk,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: slateBtnColor,
                                          foregroundColor: Colors.white,
                                          elevation: 2,
                                          shadowColor: Colors.black26,
                                          shape: const StadiumBorder(),
                                        ),
                                        child: const Text(
                                          'مجموعة طلاب',
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 18),

                              // Overlapping Search Circle + White Students Card
                              Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.topCenter,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(top: 28),
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      44,
                                      14,
                                      18,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(
                                              0xFF1A2D3D,
                                            ).withValues(alpha: 0.88)
                                          : Colors.white.withValues(
                                              alpha: 0.88,
                                            ),
                                      borderRadius: BorderRadius.circular(30),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.06,
                                          ),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      children: [
                                        if (_searchOpen) ...[
                                          TextField(
                                            controller: _searchCtrl,
                                            autofocus: true,
                                            textDirection: TextDirection.rtl,
                                            onChanged: (v) => setState(
                                              () => _searchQuery = v.trim(),
                                            ),
                                            decoration: InputDecoration(
                                              hintText: 'ابحث عن اسم الطالب...',
                                              filled: true,
                                              fillColor: isDark
                                                  ? const Color(0xFF0F202D)
                                                  : const Color(0xFFF3F6F9),
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 10,
                                                  ),
                                              suffixIcon: IconButton(
                                                icon: const Icon(Icons.close),
                                                onPressed: () {
                                                  _searchCtrl.clear();
                                                  setState(() {
                                                    _searchQuery = '';
                                                    _searchOpen = false;
                                                  });
                                                },
                                              ),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(24),
                                                borderSide: BorderSide.none,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                        ],
                                        if (students.isEmpty)
                                          const Padding(
                                            padding: EdgeInsets.all(24),
                                            child: Text(
                                              'لا يوجد طلاب مطابقون',
                                              style: TextStyle(
                                                color: Colors.black54,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          )
                                        else
                                          for (final st in students)
                                            _StudentPillRow(
                                              student: st,
                                              isFemale: isFemale,
                                              isDark: isDark,
                                              onTap: () =>
                                                  _openStudentEditor(st),
                                              onEdit: () => _renameStudent(st),
                                              onDelete: () =>
                                                  _deleteStudent(st),
                                            ),
                                      ],
                                    ),
                                  ),
                                  // Centered circular search button
                                  Positioned(
                                    top: 0,
                                    child: GestureDetector(
                                      onTap: () => setState(
                                        () => _searchOpen = !_searchOpen,
                                      ),
                                      child: Container(
                                        width: 58,
                                        height: 58,
                                        decoration: BoxDecoration(
                                          color: slateBtnColor,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white.withValues(
                                              alpha: 0.75,
                                            ),
                                            width: 4,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.14,
                                              ),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.search_rounded,
                                          color: Colors.white,
                                          size: 26,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ],
              ),

              // Floating Home Button at Bottom Center
              Positioned(
                bottom: 22,
                left: 0,
                right: 0,
                child: Center(
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: slateBtnColor.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.home_outlined,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeacherTopHeader extends StatelessWidget {
  final Color color;
  final bool isDark;
  final VoidCallback onMenuTap;
  final VoidCallback? onBellTap;
  final VoidCallback onToggleTheme;
  final bool saving;

  const _TeacherTopHeader({
    required this.color,
    required this.isDark,
    required this.onMenuTap,
    required this.onBellTap,
    required this.onToggleTheme,
    this.saving = false,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Right: Menu pill button
          GestureDetector(
            onTap: onMenuTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFA98F6A),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.5),
                  width: 1,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.menu_rounded, color: Colors.white, size: 18),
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

          // Left: Theme Toggle + Bell/Sync circle
          Row(
            children: [
              GestureDetector(
                onTap: onToggleTheme,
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
                        color: Colors.white.withValues(alpha: 0.16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.6),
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
                onTap: onBellTap,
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
                  child: saving
                      ? const Padding(
                          padding: EdgeInsets.all(11),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(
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
    );
  }
}

class _StudentPillRow extends StatelessWidget {
  final StudentModel student;
  final bool isFemale;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _StudentPillRow({
    required this.student,
    required this.isFemale,
    required this.isDark,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final editBg = isFemale ? const Color(0xFF8C3B52) : const Color(0xFF16528A);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF213647) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : const Color(0xFFE4ECF2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                // Student Name (Right in RTL)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Text(
                      student.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? Colors.white
                            : const Color(0xFF142938),
                      ),
                    ),
                  ),
                ),
                // Edit Circle Button
                GestureDetector(
                  onTap: onEdit,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: editBg,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.edit_outlined,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Delete Circle Button
                GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      color: Color(0xFFF2385A),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: Colors.white,
                      size: 17,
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

// =============================================================================
// SCREEN 2: Teacher Student Detail Screen (Matches 143468.jpg)
// =============================================================================
class _TeacherStudentDetailScreen extends StatefulWidget {
  final AppState appState;
  final StudentModel student;
  final CircleModel circle;
  final Future<void> Function() onSave;
  final Future<void> Function() onAutoSave;

  const _TeacherStudentDetailScreen({
    required this.appState,
    required this.student,
    required this.circle,
    required this.onSave,
    required this.onAutoSave,
  });

  @override
  State<_TeacherStudentDetailScreen> createState() =>
      _TeacherStudentDetailScreenState();
}

class _TeacherStudentDetailScreenState
    extends State<_TeacherStudentDetailScreen> {
  int? _draggingDayIdx;

  void _deleteDay(int idx) {
    if (widget.student.attGrid.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يجب إبقاء يوم واحد على الأقل')),
      );
      return;
    }
    final removedDay = idx + 1;
    setState(() {
      widget.student.attGrid.removeAt(idx);
      widget.student.recitations.removeWhere((r) => r.dayNum == removedDay);
      for (final r in widget.student.recitations) {
        if (r.dayNum > removedDay) r.dayNum -= 1;
      }
    });
    widget.onAutoSave();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم حذف اليوم $removedDay بنجاح')),
    );
  }

  void _cycleAtt(int idx) {
    setState(() {
      final cur = widget.student.attGrid[idx];
      widget.student.attGrid[idx] = cur == ''
          ? 'p'
          : (cur == 'p' ? 'e' : (cur == 'e' ? 'a' : ''));
    });
    widget.onAutoSave();
  }

  void _addDay() {
    if (widget.student.attGrid.length >= 30) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الحد الأقصى هو 30 يوماً في الشهر')),
      );
      return;
    }
    setState(() => widget.student.attGrid.add(''));
    widget.onAutoSave();
  }

  List<RecitationEntry> _recsForDay(int dayNum) =>
      widget.student.recitations.where((r) => r.dayNum == dayNum).toList();

  void _onRecitationDayTap(int dayNum) {
    final recs = _recsForDay(dayNum);
    if (recs.isEmpty) {
      _showAddOrEditRecitationModal(dayNum: dayNum);
    } else {
      _showDaySummaryModal(dayNum);
    }
  }

  void _showAddBadgeDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('إضافة وسام'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textDirection: TextDirection.rtl,
          decoration: InputDecoration(
            labelText: 'اسم الوسام',
            hintText: 'مثال: حافظ جزء عمّ',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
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
            child: const Text('منح الوسام'),
          ),
        ],
      ),
    );
  }

  void _showArchivesModal() {
    final archives = widget.student.archives;
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          title: const Text(
            'الأشهر المؤرشفة',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          content: archives.isEmpty
              ? const Text('لا توجد أشهر مؤرشفة لهذا الطالب بعد.')
              : SizedBox(
                  width: double.maxFinite,
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: archives.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final m = archives[i];
                      final borderColor = widget.circle.isFemale
                          ? AppConfig.femaleRose
                          : AppConfig.primaryBlue;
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
                                fontWeight: FontWeight.w800,
                                color: borderColor,
                              ),
                            ),
                            Text(
                              'حضور ${m.attendancePercent}% · ${m.recitations.length} تسميع',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
  }

  // SCREEN 4: Day Recitations Summary Modal (Matches 143470.jpg)
  void _showDaySummaryModal(int dayNum) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final recs = _recsForDay(dayNum);
          final accent = widget.circle.isFemale
              ? const Color(0xFF8C3B52)
              : const Color(0xFF16528A);
          return Directionality(
            textDirection: TextDirection.rtl,
            child: Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 18),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3E7EC).withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'تسميع اليوم $dayNum',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF142938),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${widget.student.name} · ${recs.length} سورة',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF536878),
                                  ),
                                ),
                              ],
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pop(ctx),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.5),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: Color(0xFF142938),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        for (final r in recs)
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: r.isJuz
                                                  ? const Color(0xFFB08D57)
                                                  : accent,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            child: Text(
                                              r.isJuz ? 'سرد جزء' : r.type,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              r.surah,
                                              style: const TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w900,
                                                color: Color(0xFF142938),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        r.note.isNotEmpty
                                            ? '${r.grade} · ${r.note}'
                                            : r.grade,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF5C6E7C),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    _showAddOrEditRecitationModal(
                                      dayNum: dayNum,
                                      existing: r,
                                    );
                                  },
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: accent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.edit_outlined,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () {
                                    setState(
                                      () =>
                                          widget.student.recitations.remove(r),
                                    );
                                    setModal(() {});
                                    widget.onAutoSave();
                                    if (_recsForDay(dayNum).isEmpty) {
                                      Navigator.pop(ctx);
                                    }
                                  },
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFF2385A),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      color: Colors.white,
                                      size: 17,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _showAddOrEditRecitationModal(dayNum: dayNum);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFBFA57E),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: const StadiumBorder(),
                              side: const BorderSide(
                                color: Colors.white70,
                                width: 1,
                              ),
                            ),
                            child: const Text(
                              '+ إضافة سورة لهذا اليوم',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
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

  // SCREEN 3: Add / Edit Recitation Modal (Matches 143469.jpg)
  void _showAddOrEditRecitationModal({
    required int dayNum,
    RecitationEntry? existing,
  }) {
    String type = existing?.type ?? 'حفظ';
    String grade = existing?.grade ?? 'ممتاز';
    bool isJuz = existing?.isJuz ?? false;
    int selectedJuz = 30;
    bool isMultiSurah = false;
    String fromSurahName = '';
    String toSurahName = '';

    final surahCtrl = TextEditingController(
      text: existing != null ? existing.surah : '',
    );
    final fromCtrl = TextEditingController();
    final toCtrl = TextEditingController();
    final pagesCtrl = TextEditingController(text: existing?.pages ?? '');
    final noteCtrl = TextEditingController(text: existing?.note ?? '');

    void autoEstimatePages() {
      if (isJuz) return;
      final rTxt = (fromCtrl.text.trim().isNotEmpty && toCtrl.text.trim().isNotEmpty)
          ? '${fromCtrl.text.trim()}-${toCtrl.text.trim()}'
          : (fromCtrl.text.trim().isNotEmpty ? fromCtrl.text.trim() : toCtrl.text.trim());
      final est = QuranPages.estimatePages(
        surahText: surahCtrl.text,
        rangeText: rTxt,
      );
      if (est != null && est > 0) {
        pagesCtrl.text = QuranPages.formatPages(est);
      }
    }

    surahCtrl.addListener(autoEstimatePages);
    fromCtrl.addListener(autoEstimatePages);
    toCtrl.addListener(autoEstimatePages);

    final primaryBlue = widget.circle.isFemale
        ? KuGlass.femaleRose
        : KuGlass.slateHeader;

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          void saveEntry({required bool closeAfter}) {
            final surahText = surahCtrl.text.trim();
            final fromTxt = fromCtrl.text.trim();
            final toTxt = toCtrl.text.trim();
            final pgTxt = pagesCtrl.text.trim();

            String finalText = surahText;
            if (isJuz) {
              finalText = surahText.isNotEmpty
                  ? 'سرد جزء ($surahText)'
                  : 'سرد جزء كامل';
            } else if (finalText.isEmpty &&
                (fromTxt.isNotEmpty || toTxt.isNotEmpty)) {
              finalText = 'من $fromTxt إلى $toTxt'.trim();
            } else if (finalText.isNotEmpty &&
                (fromTxt.isNotEmpty || toTxt.isNotEmpty)) {
              finalText =
                  '$finalText (${fromTxt.isNotEmpty ? "من $fromTxt" : ""}${toTxt.isNotEmpty ? " إلى $toTxt" : ""})'
                      .trim();
            }
            if (finalText.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('اختر السورة أو اكتب النطاق أولاً')),
              );
              return;
            }

            setState(() {
              if (existing != null) {
                existing.surah = finalText;
                existing.type = type;
                existing.grade = grade;
                existing.pages = isJuz ? '20' : pgTxt;
                existing.range = isJuz ? 'جزء كامل' : pgTxt;
                existing.note = noteCtrl.text.trim();
                existing.isJuz = isJuz;
              } else {
                widget.student.recitations.add(
                  RecitationEntry(
                    dayNum: dayNum,
                    surah: finalText,
                    range: isJuz ? 'جزء كامل' : pgTxt,
                    pages: isJuz ? '20' : pgTxt,
                    type: type,
                    grade: grade,
                    note: noteCtrl.text.trim(),
                    isJuz: isJuz,
                  ),
                );
              }
            });
            widget.onAutoSave();
            if (closeAfter) {
              Navigator.pop(ctx);
            } else {
              // Reset fields for another surah on the same day
              surahCtrl.clear();
              fromCtrl.clear();
              toCtrl.clear();
              pagesCtrl.clear();
              noteCtrl.clear();
              setModal(() => isJuz = false);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('تمت الإضافة! يمكنك إضافة سورة أخرى')),
              );
            }
          }

          Future<void> pickSurah() async {
            final searchCtrl = TextEditingController();
            final picked = await showModalBottomSheet<String>(
              context: ctx,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (sCtx) => StatefulBuilder(
                builder: (sCtx, setS) {
                  final q = searchCtrl.text.trim();
                  final list = StaticData.surahs
                      .where((s) => q.isEmpty || s.contains(q))
                      .toList();
                  return Directionality(
                    textDirection: TextDirection.rtl,
                    child: Container(
                      height: MediaQuery.of(sCtx).size.height * 0.65,
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                      ),
                      child: Column(
                        children: [
                          TextField(
                            controller: searchCtrl,
                            autofocus: true,
                            textDirection: TextDirection.rtl,
                            onChanged: (_) => setS(() {}),
                            decoration: InputDecoration(
                              hintText: 'ابحث من 114 سورة...',
                              prefixIcon: const Icon(Icons.search),
                              filled: true,
                              fillColor: const Color(0xFFF1F5F8),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(24),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: ListView.builder(
                              itemCount: list.length,
                              itemBuilder: (_, i) => ListTile(
                                title: Text(
                                  list[i],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                onTap: () => Navigator.pop(sCtx, list[i]),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
            if (picked != null) {
              setModal(() => surahCtrl.text = picked);
            }
          }

          return Directionality(
            textDirection: TextDirection.rtl,
            child: Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3E7EC).withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Header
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
                                      color: Colors.black.withValues(
                                        alpha: 0.08,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                              Column(
                                children: [
                                  Text(
                                    widget.student.name,
                                    style: const TextStyle(
                                      fontSize: 17.5,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF142938),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    widget.circle.name,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF6B7B88),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // 3-segment type switcher: حفظ | مراجعة | تلاوة
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: Row(
                              children: ['حفظ', 'مراجعة', 'تلاوة'].map((t) {
                                final active = type == t;
                                return Expanded(
                                  child: GestureDetector(
                                    onTap: () => setModal(() => type = t),
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? primaryBlue
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(24),
                                      ),
                                      child: Text(
                                        t,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13.5,
                                          color: active
                                              ? Colors.white
                                              : const Color(0xFF142938),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Surah search pill
                          GestureDetector(
                            onTap: pickSurah,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(28),
                              ),
                              child: Text(
                                surahCtrl.text.isEmpty
                                    ? 'اسم السورة (بحث من 114 سورة)...'
                                    : surahCtrl.text,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: surahCtrl.text.isEmpty
                                      ? const Color(0xFF5D707E)
                                      : const Color(0xFF142938),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // 3 blue pill inputs: من | إلى | عدد الصفحات
                          Row(
                            children: [
                              Expanded(
                                child: _BluePillField(
                                  controller: fromCtrl,
                                  hint: 'من',
                                  bg: primaryBlue,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _BluePillField(
                                  controller: toCtrl,
                                  hint: 'إلى',
                                  bg: primaryBlue,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _BluePillField(
                                  controller: pagesCtrl,
                                  hint: 'عدد الصفحات',
                                  bg: primaryBlue,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Full Juz & Multi-Surah toggle buttons
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setModal(() {
                                    isJuz = !isJuz;
                                    if (isJuz) {
                                      isMultiSurah = false;
                                      surahCtrl.text = 'جزء $selectedJuz';
                                      pagesCtrl.text = '20';
                                    } else {
                                      if (surahCtrl.text.startsWith('جزء ')) {
                                        surahCtrl.clear();
                                      }
                                      if (pagesCtrl.text == '20') {
                                        pagesCtrl.clear();
                                      }
                                    }
                                  }),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isJuz
                                          ? primaryBlue
                                          : Colors.black.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Text(
                                      'تسميع جزء كامل',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setModal(() {
                                    isMultiSurah = !isMultiSurah;
                                    if (isMultiSurah) {
                                      isJuz = false;
                                    }
                                  }),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isMultiSurah
                                          ? primaryBlue
                                          : Colors.black.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Text(
                                      'أكثر من سورة',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (isJuz) ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<int>(
                                  value: selectedJuz,
                                  isExpanded: true,
                                  items: List.generate(
                                    30,
                                    (idx) => DropdownMenuItem(
                                      value: idx + 1,
                                      child: Text(
                                        'الجزء ${idx + 1} (20 صفحة)',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF142938),
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                  onChanged: (v) {
                                    if (v == null) return;
                                    setModal(() {
                                      selectedJuz = v;
                                      surahCtrl.text = 'جزء $v';
                                      pagesCtrl.text = '20';
                                    });
                                  },
                                ),
                              ),
                            ),
                          ],
                          if (isMultiSurah) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () async {
                                      final qCtrl = TextEditingController();
                                      final p = await showModalBottomSheet<String>(
                                        context: ctx,
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        builder: (sCtx) => StatefulBuilder(
                                          builder: (sCtx, setS) {
                                            final q = qCtrl.text.trim();
                                            final list = QuranPages.surahs
                                                .where((sr) => q.isEmpty || sr.name.contains(q) || sr.norm.contains(QuranPages.normalize(q)))
                                                .toList();
                                            return Container(
                                              height: MediaQuery.of(sCtx).size.height * 0.65,
                                              decoration: const BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                                              ),
                                              padding: const EdgeInsets.all(14),
                                              child: Column(
                                                children: [
                                                  const Text('من سورة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF142938))),
                                                  const SizedBox(height: 8),
                                                  TextField(
                                                    controller: qCtrl,
                                                    onChanged: (_) => setS(() {}),
                                                    decoration: InputDecoration(
                                                      hintText: 'ابحث عن السورة...',
                                                      filled: true,
                                                      fillColor: const Color(0xFFF1F5F8),
                                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Expanded(
                                                    child: ListView.builder(
                                                      itemCount: list.length,
                                                      itemBuilder: (_, i) => ListTile(
                                                        title: Text(list[i].name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                                        onTap: () => Navigator.pop(sCtx, list[i].name),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      );
                                      if (p != null) {
                                        setModal(() {
                                          fromSurahName = p;
                                          if (toSurahName.isNotEmpty) {
                                            final expr = 'من $fromSurahName إلى $toSurahName';
                                            surahCtrl.text = expr;
                                            final est = QuranPages.estimatePages(surahText: expr);
                                            if (est != null && est > 0) {
                                              pagesCtrl.text = QuranPages.formatPages(est);
                                            }
                                          } else {
                                            surahCtrl.text = fromSurahName;
                                          }
                                        });
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        fromSurahName.isEmpty ? 'من سورة...' : 'من: $fromSurahName',
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF142938)),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () async {
                                      final qCtrl = TextEditingController();
                                      final p = await showModalBottomSheet<String>(
                                        context: ctx,
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        builder: (sCtx) => StatefulBuilder(
                                          builder: (sCtx, setS) {
                                            final q = qCtrl.text.trim();
                                            final list = QuranPages.surahs
                                                .where((sr) => q.isEmpty || sr.name.contains(q) || sr.norm.contains(QuranPages.normalize(q)))
                                                .toList();
                                            return Container(
                                              height: MediaQuery.of(sCtx).size.height * 0.65,
                                              decoration: const BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                                              ),
                                              padding: const EdgeInsets.all(14),
                                              child: Column(
                                                children: [
                                                  const Text('إلى سورة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Color(0xFF142938))),
                                                  const SizedBox(height: 8),
                                                  TextField(
                                                    controller: qCtrl,
                                                    onChanged: (_) => setS(() {}),
                                                    decoration: InputDecoration(
                                                      hintText: 'ابحث عن السورة...',
                                                      filled: true,
                                                      fillColor: const Color(0xFFF1F5F8),
                                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Expanded(
                                                    child: ListView.builder(
                                                      itemCount: list.length,
                                                      itemBuilder: (_, i) => ListTile(
                                                        title: Text(list[i].name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                                        onTap: () => Navigator.pop(sCtx, list[i].name),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      );
                                      if (p != null) {
                                        setModal(() {
                                          toSurahName = p;
                                          if (fromSurahName.isNotEmpty) {
                                            final expr = 'من $fromSurahName إلى $toSurahName';
                                            surahCtrl.text = expr;
                                            final est = QuranPages.estimatePages(surahText: expr);
                                            if (est != null && est > 0) {
                                              pagesCtrl.text = QuranPages.formatPages(est);
                                            }
                                          } else {
                                            surahCtrl.text = toSurahName;
                                          }
                                        });
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        toSurahName.isEmpty ? 'إلى سورة...' : 'إلى: $toSurahName',
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF142938)),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 12),

                          // 4-segment grades row: ممتاز | جيد جداً | جيد | مقبول
                          Row(
                            children: ['ممتاز', 'جيد جداً', 'جيد', 'مقبول']
                                .map((g) {
                                  final active = grade == g;
                                  return Expanded(
                                    child: GestureDetector(
                                      onTap: () => setModal(() => grade = g),
                                      child: Container(
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 3,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 9,
                                        ),
                                        decoration: BoxDecoration(
                                          color: active
                                              ? primaryBlue
                                              : Colors.black.withValues(
                                                  alpha: 0.12,
                                                ),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Text(
                                          g,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: active
                                                ? Colors.white
                                                : const Color(0xFF142938),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                })
                                .toList(),
                          ),
                          const SizedBox(height: 12),

                          // Note input pill
                          TextField(
                            controller: noteCtrl,
                            textDirection: TextDirection.rtl,
                            decoration: InputDecoration(
                              hintText: 'ملاحظة للمعلم أو ولي الأمر...',
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(28),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Dual bottom circular buttons: Checkmark (save & close) + Plus (save & add another)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              GestureDetector(
                                onTap: () => saveEntry(closeAfter: true),
                                child: Container(
                                  width: 58,
                                  height: 58,
                                  decoration: BoxDecoration(
                                    color: primaryBlue,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: primaryBlue.withValues(
                                          alpha: 0.35,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 5),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                              ),
                              if (existing == null) ...[
                                const SizedBox(width: 22),
                                GestureDetector(
                                  onTap: () => saveEntry(closeAfter: false),
                                  child: Container(
                                    width: 58,
                                    height: 58,
                                    decoration: BoxDecoration(
                                      color: primaryBlue,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: primaryBlue.withValues(
                                            alpha: 0.35,
                                          ),
                                          blurRadius: 12,
                                          offset: const Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.add_rounded,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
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

  @override
  Widget build(BuildContext context) {
    final st = widget.student;
    final isFemale = widget.circle.isFemale;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerColor = isFemale
        ? const Color(0xFF7D3248)
        : const Color(0xFF2D5670);
    final heroColor = isFemale
        ? const Color(0xFF9C5B6E).withValues(alpha: isDark ? 0.88 : 0.82)
        : const Color(0xFF6B8A9E).withValues(alpha: isDark ? 0.82 : 0.85);
    const goldColor = Color(0xFFB39871);
    const recGoldFill = Color(0xFF9E8255);

    final totalDays = st.attGrid.length;
    final recordedDays = List.generate(
      totalDays,
      (i) => _recsForDay(i + 1).isNotEmpty,
    ).where((e) => e).length;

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
                  _TeacherTopHeader(
                    color: headerColor,
                    isDark: isDark,
                    onMenuTap: () => widget.onSave(),
                    onBellTap: () => widget.onSave(),
                    onToggleTheme: () => widget.appState.toggleDark(),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                      children: [
                        // Hero Student Card
                        Container(
                          padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                          decoration: BoxDecoration(
                            color: heroColor,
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
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      st.name,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => Navigator.pop(context),
                                    child: Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.22,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.arrow_forward_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),

                              // Juz progress header + +/- buttons
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'تقدم الأجزاء',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      _SmallCircleBtn(
                                        icon: Icons.remove,
                                        bg: Colors.white.withValues(
                                          alpha: 0.25,
                                        ),
                                        onTap: () {
                                          if (st.juzCount > 0) {
                                            setState(() => st.juzCount--);
                                            widget.onAutoSave();
                                          }
                                        },
                                      ),
                                      InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: () => _openJuzPickerDialog(st),
                                        child: Container(
                                          margin: const EdgeInsets.symmetric(horizontal: 8),
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFD4AC5B).withValues(alpha: 0.28),
                                            borderRadius: BorderRadius.circular(14),
                                            border: Border.all(
                                              color: const Color(0xFFE3C06E),
                                              width: 1,
                                            ),
                                          ),
                                          child: Text(
                                            '${st.completedJuz.isNotEmpty ? st.completedJuz.length : st.juzCount} / 30 جزء',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w900,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ),
                                      _SmallCircleBtn(
                                        icon: Icons.add,
                                        bg: goldColor,
                                        onTap: () {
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

                              // Horizontal progress bar with gold knob
                              LayoutBuilder(
                                builder: (_, c) {
                                  final ratio = (st.juzCount / 30.0).clamp(
                                    0.0,
                                    1.0,
                                  );
                                  return Stack(
                                    alignment: Alignment.centerRight,
                                    children: [
                                      Container(
                                        height: 12,
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF4F6675),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                      AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 220,
                                        ),
                                        height: 12,
                                        width: (c.maxWidth * ratio).clamp(
                                          14.0,
                                          c.maxWidth,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE0C08B),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 18),

                              // Two action buttons: إضافة وسام | الأشهر المؤرشفة
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  ElevatedButton(
                                    onPressed: _showAddBadgeDialog,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: goldColor,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                    child: const Text(
                                      'إضافة\nوسام',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13.5,
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                                  ElevatedButton(
                                    onPressed: _showArchivesModal,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: const Color(0xFF142938),
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                    child: const Text(
                                      'الأشهر\nالمؤرشفة',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13.5,
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'عرض الشهر الحالي (قابل للتعديل)',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white.withValues(alpha: 0.90),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Attendance Grid Card (Matches 143468.jpg)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(
                                    0xFF1A2D3D,
                                  ).withValues(alpha: 0.88)
                                : Colors.white.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'سجل الحضور',
                                    style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE7F0F6),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                        child: Text(
                                          '${st.attendancePercent}%',
                                          style: const TextStyle(
                                            color: Color(0xFF16528A),
                                            fontWeight: FontWeight.w900,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      GestureDetector(
                                        onTap: _addDay,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: goldColor,
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          child: const Text(
                                            '+ يوم',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w900,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 6,
                                      mainAxisSpacing: 8,
                                      crossAxisSpacing: 8,
                                      childAspectRatio: 1.05,
                                    ),
                                itemCount: totalDays,
                                itemBuilder: (_, i) {
                                  final code = st.attGrid[i];
                                  Color bg;
                                  Color fg;
                                  String label;
                                  if (code == 'p') {
                                    bg = const Color(0xFF26D07C);
                                    fg = const Color(0xFF0A3622);
                                    label = 'ح';
                                  } else if (code == 'e') {
                                    bg = const Color(0xFFF59E0B);
                                    fg = const Color(0xFF422006);
                                    label = 'م';
                                  } else if (code == 'a') {
                                    bg = const Color(0xFFEF4444);
                                    fg = Colors.white;
                                    label = 'غ';
                                  } else {
                                    bg = isDark
                                        ? const Color(0xFF2A3E4E)
                                        : const Color(0xFFE7ECF1);
                                    fg = isDark
                                        ? Colors.white54
                                        : Colors.white;
                                    label = '-';
                                  }
                                  final cell = Container(
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          '${i + 1}',
                                          style: TextStyle(
                                            color: fg,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          label,
                                          style: TextStyle(
                                            color: fg,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                  return LongPressDraggable<int>(
                                    data: i,
                                    onDragStarted: () =>
                                        setState(() => _draggingDayIdx = i),
                                    onDragEnd: (_) =>
                                        setState(() => _draggingDayIdx = null),
                                    onDraggableCanceled: (_, __) =>
                                        setState(() => _draggingDayIdx = null),
                                    feedback: Material(
                                      color: Colors.transparent,
                                      child: Opacity(
                                        opacity: 0.90,
                                        child: SizedBox(
                                          width: 56,
                                          height: 54,
                                          child: cell,
                                        ),
                                      ),
                                    ),
                                    childWhenDragging: Opacity(
                                      opacity: 0.25,
                                      child: cell,
                                    ),
                                    child: GestureDetector(
                                      onTap: () => _cycleAtt(i),
                                      child: cell,
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'اضغط لتغيير الحالة · اضغط مطوّلاً واسحب أي يوم لحذفه',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? Colors.white70
                                      : const Color(0xFF2C3E50),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Recitation Days Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'أيام التسميع',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '$totalDays يوم · $recordedDays مسجّل',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF34495E),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Recitation Days Grid Container (Matches 143468.jpg)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(
                                    0xFF1A2D3D,
                                  ).withValues(alpha: 0.88)
                                : Colors.white.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 6,
                                  mainAxisSpacing: 10,
                                  crossAxisSpacing: 8,
                                  childAspectRatio: 0.92,
                                ),
                            itemCount: totalDays,
                            itemBuilder: (_, i) {
                              final dayNum = i + 1;
                              final recs = _recsForDay(dayNum);
                              final hasRec = recs.isNotEmpty;
                              return GestureDetector(
                                onTap: () => _onRecitationDayTap(dayNum),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: hasRec
                                        ? recGoldFill
                                        : (isDark
                                              ? const Color(0xFF233849)
                                              : Colors.white),
                                    borderRadius: BorderRadius.circular(18),
                                    border: hasRec
                                        ? null
                                        : Border.all(
                                            color: isDark
                                                ? Colors.white12
                                                : const Color(0xFFCED8E0),
                                          ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '$dayNum',
                                        style: TextStyle(
                                          color: hasRec
                                              ? Colors.white
                                              : (isDark
                                                    ? Colors.white
                                                    : const Color(0xFF142938)),
                                          fontWeight: FontWeight.w900,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        hasRec ? '${recs.length} س' : 'فارغ',
                                        style: TextStyle(
                                          color: hasRec
                                              ? Colors.white.withValues(
                                                  alpha: 0.92,
                                                )
                                              : (isDark
                                                    ? Colors.white54
                                                    : const Color(0xFF6B7B88)),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Floating Home Button OR Drag-to-Trash Drop Zone when dragging a day
              Positioned(
                bottom: 22,
                left: 0,
                right: 0,
                child: Center(
                  child: _draggingDayIdx == null
                      ? GestureDetector(
                          onTap: () => Navigator.of(
                            context,
                          ).popUntil((route) => route.isFirst),
                          child: Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF698699,
                              ).withValues(alpha: 0.90),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.18),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.home_outlined,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                        )
                      : DragTarget<int>(
                          onAcceptWithDetails: (details) {
                            _deleteDay(details.data);
                            setState(() => _draggingDayIdx = null);
                          },
                          builder: (_, candidateData, __) {
                            final hovering = candidateData.isNotEmpty;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: EdgeInsets.symmetric(
                                horizontal: hovering ? 30 : 24,
                                vertical: hovering ? 18 : 14,
                              ),
                              decoration: BoxDecoration(
                                color: hovering
                                    ? const Color(0xFFD92638)
                                    : const Color(0xFFF2385A),
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFFF2385A,
                                    ).withValues(alpha: hovering ? 0.55 : 0.35),
                                    blurRadius: hovering ? 24 : 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    hovering
                                        ? Icons.delete_forever_rounded
                                        : Icons.delete_outline_rounded,
                                    color: Colors.white,
                                    size: hovering ? 28 : 24,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    hovering
                                        ? 'أفلت الآن لحذف اليوم'
                                        : 'أفلت هنا للحذف',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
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
          ),
        ),
      ),
    );
  }
}


  void _openJuzPickerDialog(StudentModel st) {
    final selected = st.completedJuz.toSet();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: Color(0xFFB58632)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'الأجزاء المتمّمة (${selected.length} / 30)',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 340,
            child: GridView.builder(
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.95,
              ),
              itemCount: 30,
              itemBuilder: (_, idx) {
                final num = idx + 1;
                final done = selected.contains(num);
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setDlg(() {
                    if (done) {
                      selected.remove(num);
                    } else {
                      selected.add(num);
                    }
                  }),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: done
                          ? const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFE3C06E), Color(0xFFB58632)],
                            )
                          : null,
                      color: done ? null : const Color(0xFFEDF1F5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: done ? const Color(0xFFF6DF9F) : Colors.transparent,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$num',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: done ? Colors.white : const Color(0xFF2B4154),
                          ),
                        ),
                        Text(
                          QuranPages.juzNames[idx].split(' ').first,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: done ? Colors.white : const Color(0xFF647888),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB58632),
              ),
              onPressed: () {
                setState(() {
                  st.completedJuz = selected.toList()..sort();
                  st.juzCount = st.completedJuz.length;
                });
                widget.onAutoSave();
                Navigator.pop(ctx);
              },
              child: const Text('حفظ الأجزاء'),
            ),
          ],
        ),
      ),
    );
  }


class _SmallCircleBtn extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final VoidCallback onTap;

  const _SmallCircleBtn({
    required this.icon,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 17),
      ),
    );
  }
}

class _BluePillField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final Color bg;
  final TextInputType? keyboardType;

  const _BluePillField({
    required this.controller,
    required this.hint,
    required this.bg,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(24),
      ),
      child: TextField(
        controller: controller,
        textAlign: TextAlign.center,
        keyboardType: keyboardType,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: Colors.white.withValues(alpha: 0.90),
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 11,
          ),
        ),
      ),
    );
  }
}
