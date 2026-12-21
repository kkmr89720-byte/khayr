import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../core/ku_glass.dart';
import 'infographic_dialog.dart';
import '../core/models.dart';
import '../core/notifications_service.dart';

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
  final _ptSearchCtrl = TextEditingController();
  final _ptReasonCtrl = TextEditingController();
  final _ptAmountCtrl = TextEditingController(text: '5');
  bool _ptBusy = false;
  bool _infoYearly = false;
  int? _srvPingMs;
  bool _srvPinging = false;
  String _srvStatus = 'جاهز للفحص';

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 8, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    _monthCtrl.dispose();
    _ptSearchCtrl.dispose();
    _ptReasonCtrl.dispose();
    _ptAmountCtrl.dispose();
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return KuBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: isDark
              ? const Color(0xFF0F2739)
              : const Color(0xFF5B7691),
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text('الإدارة العامة', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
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
            indicatorWeight: 3,
            labelStyle: const TextStyle(fontWeight: FontWeight.w900),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
            tabs: const [
              Tab(text: 'الحلقات'),
              Tab(text: 'النقاط'),
              Tab(text: 'الإحصائيات'),
              Tab(text: 'المتميزون'),
              Tab(text: 'الإشعارات'),
              Tab(text: 'السيرفر'),
              Tab(text: 'التخزين'),
              Tab(text: 'التواصل'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            _buildCirclesTab(s),
            _buildPointsTab(s),
            _buildStatsTab(s),
            _buildDistinguishedTab(s),
            _buildNotifsAndSchedulesTab(s),
            _buildServerTab(s),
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
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: SwitchListTile(
            secondary: Icon(
              s.ramadanMode ? Icons.nights_stay : Icons.nights_stay_outlined,
              color: s.ramadanMode ? AppConfig.gold : null,
            ),
            title: const Text(
              'وضع رمضان (فوانيس + أيقونة رمضان)',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              s.ramadanMode ? 'مفعّل حالياً في الرئيسية' : 'غير مفعّل',
            ),
            value: s.ramadanMode,
            onChanged: (_) async {
              await s.toggleRamadan();
              if (mounted) setState(() {});
            },
          ),
        ),
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.notifications_active_rounded, color: AppConfig.gold),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تذكير أذكار الصباح والمساء',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('أذكار الصباح', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${s.adhkarMorningHour.toString().padLeft(2, '0')}:${s.adhkarMorningMinute.toString().padLeft(2, '0')}',
                  ),
                  value: s.adhkarMorningEnabled,
                  secondary: TextButton.icon(
                    icon: const Icon(Icons.schedule_rounded, size: 18),
                    label: const Text('الوقت'),
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: s.adhkarMorningHour,
                          minute: s.adhkarMorningMinute,
                        ),
                      );
                      if (picked != null) {
                        s.adhkarMorningHour = picked.hour;
                        s.adhkarMorningMinute = picked.minute;
                        await s.saveMetaAsAdmin();
                        await NotificationsService.syncAdhkarReminders(
                          morningEnabled: s.adhkarMorningEnabled,
                          morningHour: s.adhkarMorningHour,
                          morningMinute: s.adhkarMorningMinute,
                          eveningEnabled: s.adhkarEveningEnabled,
                          eveningHour: s.adhkarEveningHour,
                          eveningMinute: s.adhkarEveningMinute,
                        );
                        if (mounted) setState(() {});
                      }
                    },
                  ),
                  onChanged: (v) async {
                    s.adhkarMorningEnabled = v;
                    await s.saveMetaAsAdmin();
                    await NotificationsService.syncAdhkarReminders(
                      morningEnabled: s.adhkarMorningEnabled,
                      morningHour: s.adhkarMorningHour,
                      morningMinute: s.adhkarMorningMinute,
                      eveningEnabled: s.adhkarEveningEnabled,
                      eveningHour: s.adhkarEveningHour,
                      eveningMinute: s.adhkarEveningMinute,
                    );
                    if (mounted) setState(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('أذكار المساء', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${s.adhkarEveningHour.toString().padLeft(2, '0')}:${s.adhkarEveningMinute.toString().padLeft(2, '0')}',
                  ),
                  value: s.adhkarEveningEnabled,
                  secondary: TextButton.icon(
                    icon: const Icon(Icons.schedule_rounded, size: 18),
                    label: const Text('الوقت'),
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: s.adhkarEveningHour,
                          minute: s.adhkarEveningMinute,
                        ),
                      );
                      if (picked != null) {
                        s.adhkarEveningHour = picked.hour;
                        s.adhkarEveningMinute = picked.minute;
                        await s.saveMetaAsAdmin();
                        await NotificationsService.syncAdhkarReminders(
                          morningEnabled: s.adhkarMorningEnabled,
                          morningHour: s.adhkarMorningHour,
                          morningMinute: s.adhkarMorningMinute,
                          eveningEnabled: s.adhkarEveningEnabled,
                          eveningHour: s.adhkarEveningHour,
                          eveningMinute: s.adhkarEveningMinute,
                        );
                        if (mounted) setState(() {});
                      }
                    },
                  ),
                  onChanged: (v) async {
                    s.adhkarEveningEnabled = v;
                    await s.saveMetaAsAdmin();
                    await NotificationsService.syncAdhkarReminders(
                      morningEnabled: s.adhkarMorningEnabled,
                      morningHour: s.adhkarMorningHour,
                      morningMinute: s.adhkarMorningMinute,
                      eveningEnabled: s.adhkarEveningEnabled,
                      eveningHour: s.adhkarEveningHour,
                      eveningMinute: s.adhkarEveningMinute,
                    );
                    if (mounted) setState(() {});
                  },
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.notification_add_rounded, size: 18),
                    label: const Text('تجربة الإشعار خلال 10 ثوانٍ (للإدارة فقط)'),
                    onPressed: () async {
                      await NotificationsService.scheduleTestNotification10s();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تمت جدولة إشعار تجريبي — سيصل خلال 10 ثوانٍ'),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF5B7691)),
          onPressed: _createCircle,
          icon: const Icon(Icons.add),
          label: const Text('إضافة حلقة جديدة'),
        ),
        const SizedBox(height: 10),
        // Infographic top-5 row with Monthly / Yearly toggle
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'إنفوجرافيك أفضل 5 طلاب',
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                      ),
                    ),
                    ChoiceChip(
                      label: const Text('شهري'),
                      selected: !_infoYearly,
                      onSelected: (_) => setState(() => _infoYearly = false),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('سنوي'),
                      selected: _infoYearly,
                      onSelected: (_) => setState(() => _infoYearly = true),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF6E879D),
                  ),
                  onPressed: () => KuInfographicDialog.showTop5Global(
                    context,
                    circles: s.circles,
                    isYearly: _infoYearly,
                  ),
                  icon: const Icon(Icons.auto_graph_rounded, size: 18),
                  label: const Text('إنفوجرافيك أفضل 5 طلاب على مستوى الحلقات'),
                ),
              ],
            ),
          ),
        ),
        for (final c in s.circles)
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: c.isFemale
                            ? const Color(0xFF8E435A)
                            : const Color(0xFF5B7691),
                        child: const Icon(
                          Icons.menu_book_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${c.students.length} طالب · ${c.schedule.isEmpty ? "بدون موعد" : c.schedule}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF5B7083),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.auto_graph_rounded, color: Color(0xFF5B7691)),
                        tooltip: 'إنفوجرافيك أوائل الحلقة',
                        onPressed: () => KuInfographicDialog.showCircleTop(
                          context,
                          circle: c,
                          isYearly: _infoYearly,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.people_outline_rounded),
                        tooltip: 'إدارة وحذف طلاب الحلقة',
                        onPressed: () => _manageCircleStudentsDialog(s, c),
                      ),
                      IconButton(
                        icon: const Icon(Icons.swap_horiz_rounded),
                        tooltip: 'نقل طالب لحلقة أخرى',
                        onPressed: () => _transferStudentDialog(s, c),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'تعديل اسم الحلقة',
                        onPressed: () => _renameCircleDialog(s, c),
                      ),
                      IconButton(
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
                              _toast('تعذر الحذف: ${s.lastAdminError ?? "خطأ غير معروف"}');
                            }
                            if (mounted) setState(() {});
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }


  Future<void> _renameCircleDialog(AppState s, CircleModel c) async {
    final ctrl = TextEditingController(text: c.name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('تعديل اسم الحلقة'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textDirection: TextDirection.rtl,
          decoration: const InputDecoration(labelText: 'اسم الحلقة الجديد'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    final newName = ctrl.text.trim();
    if (ok == true && newName.isNotEmpty && newName != c.name) {
      c.name = newName;
      await s.saveCircleAsAdmin(c);
      if (mounted) setState(() {});
      _toast('تم تعديل اسم الحلقة إلى «$newName»');
    }
  }

  Future<void> _transferStudentDialog(AppState s, CircleModel fromCircle) async {
    if (fromCircle.students.isEmpty) {
      _toast('لا يوجد طلاب في هذه الحلقة للنقل');
      return;
    }
    final others = s.circles.where((x) => x.id != fromCircle.id).toList();
    if (others.isEmpty) {
      _toast('أضف حلقة أخرى أولاً لنقل الطلاب إليها');
      return;
    }
    StudentModel selectedStudent = fromCircle.students.first;
    CircleModel targetCircle = others.first;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('نقل طالب إلى حلقة أخرى'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<StudentModel>(
                value: selectedStudent,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'اختر الطالب'),
                items: fromCircle.students
                    .map((st) => DropdownMenuItem(
                          value: st,
                          child: Text(st.name),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setD(() => selectedStudent = v);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<CircleModel>(
                value: targetCircle,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'الحلقة الجديدة'),
                items: others
                    .map((tc) => DropdownMenuItem(
                          value: tc,
                          child: Text(tc.name),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setD(() => targetCircle = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('نقل الطالب'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      fromCircle.students.removeWhere((e) => e.id == selectedStudent.id);
      selectedStudent.circleId = targetCircle.id;
      targetCircle.students.add(selectedStudent);
      await s.saveCircleAsAdmin(fromCircle);
      await s.saveCircleAsAdmin(targetCircle);
      if (mounted) setState(() {});
      _toast('تم نقل «${selectedStudent.name}» إلى «${targetCircle.name}»');
    }
  }


  Future<void> _manageCircleStudentsDialog(AppState s, CircleModel c) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text('طلاب حلقة «${c.name}» (${c.students.length})'),
            content: c.students.isEmpty
                ? const Text('لا يوجد طلاب في هذه الحلقة.')
                : SizedBox(
                    width: double.maxFinite,
                    height: 320,
                    child: ListView.separated(
                      itemCount: c.students.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final st = c.students[i];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                          ),
                          title: Text(
                            st.name,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            'حضور ${st.attendancePercent}% · ${st.points} نقطة',
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.red,
                            ),
                            tooltip: 'حذف الطالب',
                            onPressed: () async {
                              final ok = await showDialog<bool>(
                                context: ctx,
                                builder: (cCtx) => AlertDialog(
                                  title: const Text('تأكيد حذف الطالب'),
                                  content: Text(
                                    'هل تريد حذف «${st.name}» نهائياً من الحلقة؟',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(cCtx, false),
                                      child: const Text('إلغاء'),
                                    ),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: Colors.red,
                                      ),
                                      onPressed: () =>
                                          Navigator.pop(cCtx, true),
                                      child: const Text('حذف'),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true) {
                                c.students.removeWhere((e) => e.id == st.id);
                                await s.saveCircleAsAdmin(c);
                                setD(() {});
                                if (mounted) setState(() {});
                                _toast('تم حذف «${st.name}»');
                              }
                            },
                          ),
                        );
                      },
                    ),
                  ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إغلاق'),
              ),
            ],
          ),
        ),
      ),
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

  // TAB 2: POINTS MANAGEMENT (restored from Web aPanelPoints)
  Future<void> _adjustPoints(
    AppState s,
    CircleModel circle,
    StudentModel st,
    int delta,
  ) async {
    if (_ptBusy) return;
    final reason = _ptReasonCtrl.text.trim().isEmpty
        ? (delta >= 0 ? 'مكافأة نقاط' : 'خصم نقاط')
        : _ptReasonCtrl.text.trim();
    final now = DateTime.now();
    final dateStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    setState(() => _ptBusy = true);
    final oldPoints = st.points;
    st.points = (st.points + delta) < 0 ? 0 : (st.points + delta);
    st.pointsHistory.add({
      'delta': delta,
      'reason': reason,
      'date': dateStr,
    });

    final err = await s.adjustPointsAsAdmin(
      circle: circle,
      student: st,
      delta: delta,
      reason: reason,
      dateStr: dateStr,
    );
    if (err != null) {
      st.points = oldPoints;
      if (st.pointsHistory.isNotEmpty) st.pointsHistory.removeLast();
      _toast(err);
    } else {
      _toast(
        delta >= 0
            ? 'تمت إضافة $delta نقطة لـ ${st.name}'
            : 'تم خصم ${delta.abs()} نقطة من ${st.name}',
      );
    }
    if (mounted) setState(() => _ptBusy = false);
  }

  Widget _buildPointsTab(AppState s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textMain = KuPalette.textMain(isDark);
    final textMuted = KuPalette.textMuted(isDark);
    final q = _ptSearchCtrl.text.trim().toLowerCase();
    final amt = int.tryParse(_ptAmountCtrl.text.trim()) ?? 5;
    final safeAmt = amt < 1 ? 1 : amt;

    final matches = <MapEntry<CircleModel, StudentModel>>[];
    for (final c in s.circles) {
      for (final st in c.students) {
        if (q.isEmpty || st.name.toLowerCase().contains(q)) {
          matches.add(MapEntry(c, st));
        }
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KuGlassCard(
          radius: 22,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'إدارة نقاط الطلاب',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: textMain,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _ptSearchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'ابحث باسم الطالب لإضافة أو خصم نقاط...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _ptReasonCtrl,
                      decoration: InputDecoration(
                        hintText: 'السبب (حفظ، انضباط...)',
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _ptAmountCtrl,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        hintText: 'العدد',
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (_ptBusy) const LinearProgressIndicator(minHeight: 3),
        if (matches.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Center(
              child: Text(
                'لا يوجد طلاب مطابقون',
                style: TextStyle(color: textMuted, fontSize: 13),
              ),
            ),
          )
        else
          for (final entry in matches)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: KuGlassCard(
                radius: 18,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.value.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              color: textMain,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${entry.key.name} · الرصيد: ${entry.value.points} نقطة',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: KuPalette.btnStudentB,
                      ),
                      onPressed: _ptBusy
                          ? null
                          : () => _adjustPoints(
                                s,
                                entry.key,
                                entry.value,
                                safeAmt,
                              ),
                      icon: const Icon(Icons.add_rounded, color: Colors.white),
                      tooltip: 'إضافة +$safeAmt',
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: AppConfig.femaleRose,
                      ),
                      onPressed: _ptBusy
                          ? null
                          : () => _adjustPoints(
                                s,
                                entry.key,
                                entry.value,
                                -safeAmt,
                              ),
                      icon:
                          const Icon(Icons.remove_rounded, color: Colors.white),
                      tooltip: 'خصم -$safeAmt',
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  // TAB 3: STATISTICS (restored from Web aPanelStats)
  Widget _buildStatsTab(AppState s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textMain = KuPalette.textMain(isDark);
    final textMuted = KuPalette.textMuted(isDark);

    int maleStudents = 0;
    int femaleStudents = 0;
    int maleCircles = 0;
    int femaleCircles = 0;
    int totalPoints = 0;
    double totalHifzPages = 0;
    int attSum = 0;
    int attCount = 0;

    for (final c in s.circles) {
      if (c.isFemale) {
        femaleCircles++;
        femaleStudents += c.students.length;
      } else {
        maleCircles++;
        maleStudents += c.students.length;
      }
      for (final st in c.students) {
        totalPoints += st.points;
        totalHifzPages += st.hifzPagesTotal;
        attSum += st.attendancePercent;
        attCount++;
      }
    }
    final totalStudents = maleStudents + femaleStudents;
    final avgAtt = attCount == 0 ? 0 : (attSum / attCount).round();

    Widget statTile(String label, String value, Color color) {
      return Expanded(
        child: KuGlassCard(
          radius: 18,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'إحصاء الحلقات والطلاب',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: textMain,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            statTile('طلاب ذكور', '$maleStudents', KuPalette.btnStudentB),
            const SizedBox(width: 8),
            statTile('طالبات إناث', '$femaleStudents', AppConfig.femaleRose),
            const SizedBox(width: 8),
            statTile('الإجمالي', '$totalStudents', KuPalette.btnGoldB),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            statTile('متوسط الحضور', '$avgAtt%', KuPalette.btnStudentB),
            const SizedBox(width: 8),
            statTile(
              'صفحات الحفظ',
              totalHifzPages.toStringAsFixed(1),
              KuPalette.btnGoldB,
            ),
            const SizedBox(width: 8),
            statTile('مجموع النقاط', '$totalPoints', AppConfig.primaryBlue),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            statTile('حلقات ذكور', '$maleCircles', KuPalette.btnStudentB),
            const SizedBox(width: 8),
            statTile('حلقات إناث', '$femaleCircles', AppConfig.femaleRose),
            const SizedBox(width: 8),
            statTile('كل الحلقات', '${s.circles.length}', textMain),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'تفصيل الحلقات',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: textMain,
          ),
        ),
        const SizedBox(height: 8),
        for (final c in s.circles)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KuGlassCard(
              radius: 18,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: c.isFemale
                        ? AppConfig.femaleRose
                        : KuPalette.btnStudentB,
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: textMain,
                          ),
                        ),
                        Text(
                          '${c.students.length} طالب · ${c.schedule.isEmpty ? "بدون موعد" : c.schedule}',
                          style: TextStyle(fontSize: 11.5, color: textMuted),
                        ),
                      ],
                    ),
                  ),
                  KuStatusPill(
                    text:
                        '${c.students.isEmpty ? 0 : (c.students.fold<int>(0, (a, st) => a + st.attendancePercent) / c.students.length).round()}%',
                    accent: c.isFemale
                        ? AppConfig.femaleRose
                        : KuPalette.btnStudentB,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  // TAB 6: SERVER HEALTH & SYNC (restored from Web aPanelServer)
  Future<void> _pingServer(AppState s) async {
    if (_srvPinging) return;
    setState(() {
      _srvPinging = true;
      _srvStatus = 'جاري الفحص...';
    });
    final sw = Stopwatch()..start();
    final ok = await s.pullAllAdminState();
    sw.stop();
    if (!mounted) return;
    setState(() {
      _srvPinging = false;
      _srvPingMs = sw.elapsedMilliseconds;
      _srvStatus = ok ? 'متصل وسليم' : 'تعذر الاتصال بالسيرفر';
    });
  }

  Widget _buildServerTab(AppState s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textMain = KuPalette.textMain(isDark);
    final textMuted = KuPalette.textMuted(isDark);
    int totalStudents = 0;
    int totalArchives = 0;
    for (final c in s.circles) {
      totalStudents += c.students.length;
      for (final st in c.students) {
        totalArchives += st.archives.length;
      }
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        KuGlassCard(
          radius: 22,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'صيانة وحالة السيرفر',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: textMain,
                    ),
                  ),
                  const Spacer(),
                  KuStatusPill(
                    text: _srvStatus,
                    accent: _srvStatus == 'متصل وسليم'
                        ? KuPalette.btnStudentB
                        : KuPalette.btnGoldB,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: KuGlassCard(
                      radius: 16,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        children: [
                          Text(
                            _srvPingMs == null ? '-- ms' : '$_srvPingMs ms',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: KuPalette.btnStudentB,
                            ),
                          ),
                          Text(
                            'زمن الاستجابة',
                            style: TextStyle(fontSize: 11, color: textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: KuGlassCard(
                      radius: 16,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        children: [
                          Text(
                            '${s.circles.length} / $totalStudents',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              color: KuPalette.btnGoldB,
                            ),
                          ),
                          Text(
                            'الحلقات / الطلاب',
                            style: TextStyle(fontSize: 11, color: textMuted),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'إجمالي السجلات المؤرشفة: $totalArchives سجل',
                style: TextStyle(fontSize: 12.5, color: textMuted),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _srvPinging ? null : () => _pingServer(s),
                  icon: const Icon(Icons.network_check_rounded),
                  label: Text(
                    _srvPinging
                        ? 'جاري فحص الاتصال...'
                        : 'فحص ومزامنة السيرفر الآن',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
