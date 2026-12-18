import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../core/ku_glass.dart';
import '../core/models.dart';

class AdminScreen extends StatefulWidget {
  final AppState appState;
  const AdminScreen({super.key, required this.appState});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  String _starFilter = 'all';
  String _notifType = 'إعلان الحلقة';
  String? _notifTarget;
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  final _monthCtrl = TextEditingController();
  bool _resetAfter = true;

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _monthCtrl.dispose();
    super.dispose();
  }

  void _createCircle() {
    final nameCtrl = TextEditingController();
    final pwCtrl = TextEditingController();
    bool isFemale = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text('حلقة جديدة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'اسم الحلقة'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: pwCtrl,
                decoration: const InputDecoration(
                  labelText: 'كلمة مرور المعلم',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('حلقة إناث (لون وردي)'),
                value: isFemale,
                onChanged: (v) => setS(() => isFemale = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final pw = pwCtrl.text.trim();
                if (name.isEmpty) return;
                final c = CircleModel(
                  id: 'c${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  gender: isFemale ? 'female' : 'male',
                );
                widget.appState.circles.add(c);
                final saved = await widget.appState.saveCircleAsAdmin(c);
                if (!saved) {
                  await widget.appState.removeCircleLocal(c.id);
                  _toast('تعذر حفظ الحلقة على السيرفر، لم تُنشأ');
                } else if (pw.isNotEmpty) {
                  try {
                    await widget.appState.setCirclePasswordAdmin(c.id, pw);
                  } catch (_) {
                    _toast(
                      'أُنشئت الحلقة لكن تعذر حفظ كلمة المرور، أعد تعيينها',
                    );
                  }
                }
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                setState(() {});
              },
              child: const Text('إنشاء'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.appState;
    return KuBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('الإدارة العامة'),
          actions: [
            IconButton(
              onPressed: () {
                s.logoutAdmin();
                Navigator.pop(context);
              },
              icon: const Icon(Icons.logout),
              tooltip: 'خروج',
            ),
            IconButton(
              onPressed: s.toggleRamadan,
              icon: Icon(
                s.ramadanMode ? Icons.nights_stay : Icons.nights_stay_outlined,
                color: s.ramadanMode ? AppConfig.lightGold : Colors.white,
              ),
              tooltip: 'وضع رمضان',
            ),
            IconButton(
              onPressed: s.pullAllAdminState,
              icon: const Icon(Icons.sync),
              tooltip: 'تحديث من السيرفر',
            ),
          ],
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: AppConfig.lightGold,
            tabs: const [
              Tab(text: 'الحلقات'),
              Tab(text: 'الإشعارات'),
              Tab(text: 'المتميزون'),
              Tab(text: 'التخزين'),
              Tab(text: 'التواصل'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            _buildCirclesTab(s),
            _buildNotifsAndSchedulesTab(s),
            _buildDistinguishedTab(s),
            _buildStorageTab(s),
            _buildSocialTab(s),
          ],
        ),
      ),
    );
  }

  // TAB 1: CIRCLES
  Widget _buildCirclesTab(AppState s) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          onPressed: _createCircle,
          icon: const Icon(Icons.add),
          label: const Text('إضافة حلقة جديدة'),
        ),
        const SizedBox(height: 12),
        for (final c in s.circles)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: c.isFemale
                    ? AppConfig.femaleRose
                    : AppConfig.primaryBlue,
                child: Icon(
                  c.isFemale ? Icons.female : Icons.male,
                  color: Colors.white,
                ),
              ),
              title: Text(
                c.name,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                '${c.students.length} طالب · ${c.schedule.isEmpty ? "بدون موعد" : c.schedule}',
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('حذف الحلقة'),
                      content: Text('هل تريد حذف حلقة "${c.name}" نهائياً؟'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('إلغاء'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('حذف'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    if (!await s.deleteCircleAdmin(c.id)) {
                      _toast('تعذر الحذف، تحقق من الإنترنت');
                    }
                    if (mounted) setState(() {});
                  }
                },
              ),
            ),
          ),
      ],
    );
  }

  // TAB 2: NOTIFICATIONS & CIRCLE SCHEDULES (1-HOUR AUTO REMINDER)
  Widget _buildNotifsAndSchedulesTab(AppState s) {
    return StatefulBuilder(
      builder: (ctx, setS) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'إرسال إشعار من الإدارة',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _notifType,
                    decoration: const InputDecoration(labelText: 'نوع الإشعار'),
                    items:
                        ['إعلان الحلقة', 'إشعارات التطبيق', 'الصيانة', 'أخرى']
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                    onChanged: (v) => setS(() => _notifType = v!),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    value: _notifTarget,
                    decoration: const InputDecoration(labelText: 'الجمهور'),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('كل الحلقات'),
                      ),
                      ...s.circles.map(
                        (c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ),
                    ],
                    onChanged: (v) => setS(() => _notifTarget = v),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'عنوان الإشعار',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _bodyCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'تفاصيل الإشعار',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            final body = _bodyCtrl.text.trim();
                            if (body.isEmpty) return;
                            s.announcement = AnnouncementObj(
                              type: _notifType,
                              title: _titleCtrl.text.trim().isEmpty
                                  ? _notifType
                                  : _titleCtrl.text.trim(),
                              body: body,
                              circleId: _notifTarget,
                            );
                            final ok = await s.saveMetaAsAdmin();
                            _toast(
                              ok
                                  ? 'تم نشر الإشعار'
                                  : 'تعذر نشر الإشعار، تحقق من الإنترنت',
                            );
                            if (mounted) setState(() {});
                          },
                          child: const Text('إرسال'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () async {
                          s.announcement = null;
                          await s.saveMetaAsAdmin();
                          setState(() {});
                        },
                        child: const Text('مسح الحالي'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'مواعيد الحلقات (تذكير تلقائي قبل ساعة)',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          const SizedBox(height: 8),
          for (final c in s.circles) _ScheduleCard(circle: c, appState: s),
        ],
      ),
    );
  }

  // TAB 3: DISTINGUISHED STUDENTS (attendance + Hifz pages only)
  Widget _buildDistinguishedTab(AppState s) {
    final all = s.allStudents.where((st) {
      if (_starFilter == 'all') return true;
      final c = s.findCircle(st.circleId);
      return _starFilter == 'female'
          ? (c?.isFemale ?? false)
          : !(c?.isFemale ?? false);
    }).toList();

    all.sort((a, b) {
      final scoreA = a.presentCount * 2 + a.hifzPagesTotal;
      final scoreB = b.presentCount * 2 + b.hifzPagesTotal;
      return scoreB.compareTo(scoreA);
    });

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            ChoiceChip(
              label: const Text('الكل'),
              selected: _starFilter == 'all',
              onSelected: (_) => setState(() => _starFilter = 'all'),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('ذكور'),
              selected: _starFilter == 'male',
              onSelected: (_) => setState(() => _starFilter = 'male'),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('إناث'),
              selected: _starFilter == 'female',
              onSelected: (_) => setState(() => _starFilter = 'female'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (int i = 0; i < all.length; i++)
          Builder(
            builder: (_) {
              final st = all[i];
              final c = s.findCircle(st.circleId);
              final isStar = s.monthlyStars.any(
                (m) => m['id']?.toString() == st.id,
              );
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: i < 3
                        ? AppConfig.gold
                        : AppConfig.primaryBlue,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  title: Text(
                    st.name,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${c?.name ?? ""} · حضور: ${st.presentCount} · صفحات حفظ: ${st.hifzPagesTotal.toStringAsFixed(1)}',
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      isStar ? Icons.star : Icons.star_border,
                      color: AppConfig.gold,
                    ),
                    onPressed: () async {
                      if (isStar) {
                        s.monthlyStars.removeWhere(
                          (m) => m['id']?.toString() == st.id,
                        );
                      } else {
                        s.monthlyStars.add({
                          'id': st.id,
                          'name': st.name,
                          'circle': c?.name ?? '',
                        });
                      }
                      await s.saveMetaAsAdmin();
                      setState(() {});
                    },
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  // TAB 4: STORAGE & ARCHIVED MONTHS (Archive / Download JSON / Delete / Import JSON)
  Widget _buildStorageTab(AppState s) {
    final labels = <String, int>{};
    for (final st in s.allStudents) {
      for (final a in st.archives) {
        labels[a.label] = (labels[a.label] ?? 0) + 1;
      }
    }

    return StatefulBuilder(
      builder: (ctx, setS) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'أرشفة الشهر الحالي (لجميع الحلقات)',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _monthCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم الشهر (مثال: رجب 1448)',
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _resetAfter,
                    title: const Text('تصفير الحضور والتسميع لبدء شهر جديد'),
                    onChanged: (v) => setS(() => _resetAfter = v ?? true),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () async {
                            final now = DateTime.now();
                            final lbl = _monthCtrl.text.trim().isNotEmpty
                                ? _monthCtrl.text.trim()
                                : '${now.year}-${now.month.toString().padLeft(2, '0')}';
                            final ok = await s.archiveMonthAdmin(
                              lbl,
                              _resetAfter,
                            );
                            _toast(
                              ok
                                  ? 'تمت أرشفة الشهر \"$lbl\"'
                                  : 'تعذرت الأرشفة، تحقق من الإنترنت',
                            );
                            if (mounted) setState(() {});
                          },
                          icon: const Icon(Icons.archive),
                          label: const Text('أرشفة الشهر'),
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _importJson(s),
                    icon: const Icon(Icons.upload_file),
                    label: const Text('استرجاع نسخة مؤرشفة (JSON)'),
                  ),
                  TextButton.icon(
                    onPressed: () => _exportJson(s),
                    icon: const Icon(Icons.download),
                    label: const Text('حفظ نسخة احتياطية (JSON)'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'الأشهر المؤرشفة (${labels.length})',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final entry in labels.entries)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(
                  entry.key,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text('${entry.value} سجل طالب'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'تعديل اسم الشهر',
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppConfig.primaryBlue,
                      ),
                      onPressed: () => _renameArchive(s, entry.key),
                    ),
                    IconButton(
                      tooltip: 'حذف الشهر',
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () async {
                        if (!await s.deleteArchiveAdmin(entry.key)) {
                          _toast('تعذر الحذف، تحقق من الإنترنت');
                        }
                        if (mounted) setState(() {});
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _exportJson(AppState s) async {
    final now = DateTime.now();
    final lbl = _monthCtrl.text.trim().isNotEmpty
        ? _monthCtrl.text.trim()
        : '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final data = {
      'monthLabel': lbl,
      'records': [
        for (final st in s.allStudents)
          {
            'studentId': st.id,
            'studentName': st.name,
            'month': ArchivedMonth(
              key: 'exp',
              label: lbl,
              daysCount: st.attGrid.length,
              attGrid: st.attGrid,
              recitations: st.recitations,
            ).toServerMap(archived: true),
          },
      ],
    };
    try {
      final path = await FilePicker.platform.saveFile(
        fileName: 'khayr_ummah_${now.year}_${now.month}.json',
        bytes: utf8.encode(jsonEncode(data)),
      );
      if (path != null) _toast('تم التصدير');
    } catch (_) {
      _toast('تعذر التصدير');
    }
  }

  Future<void> _renameArchive(AppState s, String oldLabel) async {
    final ctrl = TextEditingController(text: oldLabel);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('تعديل اسم الشهر المؤرشف'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'الاسم الجديد للشهر'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (newName == null || newName.isEmpty || newName == oldLabel) return;
    final ok = await s.renameArchiveAdmin(oldLabel, newName);
    _toast(ok ? 'تم تعديل اسم الشهر إلى "$newName"' : 'تعذر تعديل اسم الشهر');
    if (mounted) setState(() {});
  }

  /// Imports old months as archives only; the active month is not touched.
  Future<void> _importJson(AppState s) async {
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      final bytes = picked?.files.single.bytes;
      if (bytes == null) return;
      final obj = jsonDecode(utf8.decode(bytes)) as Map;
      final lbl = (obj['monthLabel'] ?? 'مستورد').toString();
      final records = <Map<String, dynamic>>[];
      for (final rec in (obj['records'] as List).whereType<Map>()) {
        Map<String, dynamic> month;
        if (rec['month'] is Map) {
          month = Map<String, dynamic>.from(rec['month'] as Map);
        } else {
          final grid = rec['attGrid'] is List ? rec['attGrid'] as List : [];
          final recsList = rec['recitations'] is List
              ? rec['recitations'] as List
              : [];
          final tasmiMap = <String, dynamic>{};
          for (var i = 0; i < recsList.length; i++) {
            final r = recsList[i];
            if (r is Map) {
              final dNum = (r['dayNum'] ?? r['day'] ?? (i + 1)).toString();
              tasmiMap[dNum] = {
                'text': (r['surah'] ?? r['text'] ?? '').toString(),
                'type': (r['type'] ?? 'hifz').toString(),
                'grade': (r['grade'] ?? 'ممتاز').toString(),
                'pages': (r['pages'] ?? r['range'] ?? '').toString(),
                'note': (r['note'] ?? '').toString(),
                'date': (r['date'] ?? '').toString(),
              };
            }
          }
          month = {
            'daysCount': grid.length,
            'attendance': {
              for (var i = 0; i < grid.length; i++) '${i + 1}': grid[i],
            },
            'tasmi': tasmiMap,
          };
        }
        records.add({
          'studentId': rec['studentId']?.toString(),
          'studentName': rec['studentName']?.toString(),
          'month': month,
        });
      }
      final res = await s.importArchiveAdmin(lbl, records);
      if (res == null) {
        _toast('تعذر الاستيراد، تحقق من الإنترنت');
      } else {
        _toast(
          'استيراد \"$lbl\": ${res['matched']} طالب، '
          'تم تخطي ${res['skipped']}',
        );
      }
      if (mounted) setState(() {});
    } catch (_) {
      _toast('الملف غير صالح');
    }
  }

  // TAB 5: SOCIAL LINKS
  Widget _buildSocialTab(AppState s) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FilledButton.icon(
          onPressed: () {
            final lblCtrl = TextEditingController();
            final valCtrl = TextEditingController();
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('إضافة وسيلة تواصل'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: lblCtrl,
                      decoration: const InputDecoration(labelText: 'الاسم'),
                    ),
                    TextField(
                      controller: valCtrl,
                      decoration: const InputDecoration(
                        labelText: 'الرابط أو الرقم',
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
                    onPressed: () async {
                      s.socialLinks.add(
                        SocialLink(
                          id: 'soc_${DateTime.now().millisecondsSinceEpoch}',
                          platform: 'أخرى',
                          label: lblCtrl.text.trim(),
                          value: valCtrl.text.trim(),
                        ),
                      );
                      await s.saveMetaAsAdmin();
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      setState(() {});
                    },
                    child: const Text('حفظ'),
                  ),
                ],
              ),
            );
          },
          icon: const Icon(Icons.add_link),
          label: const Text('إضافة رابط تواصل'),
        ),
        const SizedBox(height: 12),
        for (final link in s.socialLinks)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(
                link.label,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(link.value),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                onPressed: () async {
                  s.socialLinks.removeWhere((x) => x.id == link.id);
                  await s.saveMetaAsAdmin();
                  setState(() {});
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _ScheduleCard extends StatefulWidget {
  final CircleModel circle;
  final AppState appState;
  const _ScheduleCard({required this.circle, required this.appState});

  @override
  State<_ScheduleCard> createState() => _ScheduleCardState();
}

class _ScheduleCardState extends State<_ScheduleCard> {
  late List<int> _days;
  TimeOfDay? _time;

  @override
  void initState() {
    super.initState();
    _days = List<int>.from(widget.circle.scheduleDays);
    if (widget.circle.scheduleHour != null) {
      _time = TimeOfDay(
        hour: widget.circle.scheduleHour!,
        minute: widget.circle.scheduleMinute ?? 0,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.circle.name,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                Text(
                  _time == null
                      ? 'بدون وقت'
                      : '${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppConfig.gold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: List.generate(7, (idx) {
                final active = _days.contains(idx);
                return FilterChip(
                  selected: active,
                  label: Text(
                    AppConfig.arabicWeekdays[idx],
                    style: const TextStyle(fontSize: 11),
                  ),
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _days.add(idx);
                      } else {
                        _days.remove(idx);
                      }
                    });
                  },
                );
              }),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime:
                          _time ?? const TimeOfDay(hour: 16, minute: 0),
                    );
                    if (picked != null) setState(() => _time = picked);
                  },
                  icon: const Icon(Icons.access_time, size: 16),
                  label: const Text('اختيار الوقت'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () async {
                    if (_time == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('اختر الوقت أولًا')),
                      );
                      return;
                    }
                    _days.sort();
                    widget.circle.scheduleDays = List.from(_days);
                    widget.circle.scheduleHour = _time!.hour;
                    widget.circle.scheduleMinute = _time!.minute;
                    final tStr =
                        '${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}';
                    final dStr = _days
                        .map((i) => AppConfig.arabicWeekdays[i])
                        .join('، ');
                    widget.circle.schedule = dStr.isEmpty
                        ? tStr
                        : '$dStr · $tStr';
                    await widget.appState.saveCircleAsAdmin(widget.circle);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'تم حفظ موعد ${widget.circle.name} (تذكير قبل ساعة)',
                        ),
                      ),
                    );
                  },
                  child: const Text('حفظ الموعد'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
