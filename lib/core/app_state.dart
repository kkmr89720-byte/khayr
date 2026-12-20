import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'notifications_service.dart';
import 'ramadan_icon_service.dart';
import 'supabase_api.dart';

class AppState extends ChangeNotifier {
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  bool isDark = false;
  bool ramadanMode = false;
  bool adhkarMorningEnabled = true;
  int adhkarMorningHour = 6;
  int adhkarMorningMinute = 30;
  bool adhkarEveningEnabled = true;
  int adhkarEveningHour = 17;
  int adhkarEveningMinute = 0;
  bool isLoading = false;
  String syncLabel = 'غير متزامن';

  List<CircleModel> circles = [];
  List<SocialLink> socialLinks = [];
  List<Map<String, dynamic>> monthlyStars = [];
  AnnouncementObj? announcement;
  Map<String, dynamic> _rawMeta = {};

  // Local pins & auth
  Set<String> pinnedStudentIds = {};
  List<String> pinnedTeacherCircleIds = [];
  Map<String, String> teacherPasswords = {};
  String? directorPassHash;
  bool adminLoaded = false; // full data fetched; required before admin writes
  String lastError = '';

  // Circles with unsaved local edits
  Set<String> dirtyCircleIds = {};
  final Map<String, int> _revision = {};
  Future<void> _saveQueue = Future.value();

  // Public search data, kept apart from the full circles
  final Map<String, CircleModel> publicCircles = {};
  Map<String, Map<String, dynamic>> pinnedData = {};
  final Map<String, Map<String, dynamic>> _searchData = {};
  String _lastNotified = '';

  // Admin 3-attempt / 5-minute lockout
  int adminFailCount = 0;
  int adminLockUntilMs = 0;

  // Notification read tracking
  String lastSeenNotifKey = '';

  String get activeNotifKey {
    final a = visibleAnnouncement;
    if (a == null || a.body.trim().isEmpty) return '';
    return '${a.type}|${a.title}|${a.body}';
  }

  bool get hasUnreadNotif =>
      activeNotifKey.isNotEmpty && activeNotifKey != lastSeenNotifKey;

  Set<String> get myCircleIds => {
    ...pinnedStudents.map((s) => s.circleId),
    ...pinnedTeacherCircleIds,
  };

  AnnouncementObj? get visibleAnnouncement {
    final a = announcement;
    if (a == null) return null;
    final target = a.circleId;
    if (target == null || target.isEmpty || myCircleIds.contains(target)) {
      return a;
    }
    return null;
  }

  int get adminLockRemainingSec {
    final diff = adminLockUntilMs - DateTime.now().millisecondsSinceEpoch;
    return diff > 0 ? (diff / 1000).ceil() : 0;
  }

  List<StudentModel> get allStudents {
    final out = <StudentModel>[];
    for (final c in circles) {
      out.addAll(c.students);
    }
    return out;
  }

  List<StudentModel> get pinnedStudents {
    final full = {for (final s in allStudents) s.id: s};
    final out = <StudentModel>[];
    for (final id in pinnedStudentIds) {
      var st = full[id];
      final data = pinnedData[id];
      if (st == null && data != null) {
        st = StudentModel.fromServer(
          '${data['circle']['id']}',
          Map<String, dynamic>.from(data['student'] as Map),
          pinned: true,
        );
      }
      if (st != null) out.add(st);
    }
    return out;
  }

  CircleModel? findCircle(String id) {
    for (final c in circles) {
      if (c.id == id) return c;
    }
    return publicCircles[id];
  }

  Future<void> init() async {
    final sp = await SharedPreferences.getInstance();
    isDark = sp.getBool('ku_dark') ?? false;
    ramadanMode = sp.getBool('ku_ramadan') ?? false;
    lastSeenNotifKey = sp.getString('ku_seen_notif') ?? '';
    adminFailCount = sp.getInt('ku_admin_fail') ?? 0;
    adminLockUntilMs = sp.getInt('ku_admin_lock') ?? 0;

    pinnedStudentIds = (sp.getStringList('ku_pinned_students') ?? []).toSet();
    pinnedTeacherCircleIds =
        sp.getStringList('ku_pinned_teacher_circles') ?? [];

    // Encrypted teacher password storage (auto-migrates legacy plaintext key)
    String? pwRaw;
    try {
      pwRaw = await _secureStorage.read(key: 'ku_teacher_pwds');
    } catch (_) {}
    final legacyPw = sp.getString('ku_teacher_pwds');
    if ((pwRaw == null || pwRaw.isEmpty) &&
        legacyPw != null &&
        legacyPw.isNotEmpty) {
      pwRaw = legacyPw;
      try {
        await _secureStorage.write(key: 'ku_teacher_pwds', value: legacyPw);
        await sp.remove('ku_teacher_pwds');
      } catch (_) {}
    }
    if (pwRaw != null && pwRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(pwRaw);
        if (decoded is Map) {
          teacherPasswords = decoded.map(
            (k, v) => MapEntry(k.toString(), v.toString()),
          );
        }
      } catch (_) {}
    }

    final cacheRaw = sp.getString('ku_cached_circles');
    if (cacheRaw != null && cacheRaw.isNotEmpty) {
      try {
        final list = jsonDecode(cacheRaw);
        if (list is List) {
          circles = list
              .whereType<Map>()
              .map(
                (e) => CircleModel.fromServer(
                  Map<String, dynamic>.from(e),
                  pinnedIds: pinnedStudentIds,
                ),
              )
              .toList();
        }
      } catch (_) {}
    }

    try {
      final p = jsonDecode(sp.getString('ku_pinned_data') ?? '{}') as Map;
      pinnedData = p.map(
        (k, v) => MapEntry('$k', Map<String, dynamic>.from(v as Map)),
      );
      for (final d in pinnedData.values) {
        _rememberCircle(Map<String, dynamic>.from(d['circle'] as Map));
      }
    } catch (_) {}

    // Older versions mixed partial search results into the cached circles.
    // Keep full copies only for teacher circles.
    for (final c in circles) {
      if (pinnedTeacherCircleIds.contains(c.id)) continue;
      for (final st in c.students) {
        if (!pinnedStudentIds.contains(st.id)) continue;
        pinnedData[st.id] = {
          'circle': {...c.toServerMap(), 'students': []},
          'student': st.toServerMap(),
        };
      }
      publicCircles[c.id] = CircleModel.fromServer({
        ...c.toServerMap(),
        'students': [],
      });
    }
    circles.removeWhere((c) => !pinnedTeacherCircleIds.contains(c.id));

    dirtyCircleIds = (sp.getStringList('ku_dirty') ?? []).toSet();
    _lastNotified = sp.getString('ku_notified') ?? '';
    notifyListeners();
  }

  /// Network work, run after the first screen is shown.
  Future<void> startSync() async {
    try {
      await NotificationsService.init();
    } catch (_) {}
    await refreshAll();
  }

  Future<void> refreshAll() async {
    for (final cid in dirtyCircleIds.toList()) {
      await pullTeacherCircle(cid); // retries the pending upload
    }
    await refreshPublicMeta();
    await _refreshPinned();
    await _notifyIfNew();
    await _rescheduleReminders();
  }

  void _rememberCircle(Map<String, dynamic> raw) {
    final c = CircleModel.fromServer({...raw, 'students': []});
    if (c.id.isNotEmpty) publicCircles[c.id] = c;
  }

  Future<void> _refreshPinned() async {
    for (final id in pinnedData.keys.toList()) {
      try {
        final name = '${(pinnedData[id]!['student'] as Map)['name']}';
        await searchStudentsRemote(name);
      } catch (_) {}
    }
  }

  Future<void> _notifyIfNew() async {
    if (!hasUnreadNotif || activeNotifKey == _lastNotified) return;
    final a = visibleAnnouncement!;
    try {
      await NotificationsService.showInstantNotification(
        a.title.isEmpty ? a.type : a.title,
        a.body,
      );
      _lastNotified = activeNotifKey;
      await _saveLocal();
    } catch (_) {}
  }

  Future<void> _saveLocal() async {
    final sp = await SharedPreferences.getInstance();
    await sp.setBool('ku_dark', isDark);
    await sp.setBool('ku_ramadan', ramadanMode);
    await sp.setBool('ku_adh_m_en', adhkarMorningEnabled);
    await sp.setInt('ku_adh_m_h', adhkarMorningHour);
    await sp.setInt('ku_adh_m_m', adhkarMorningMinute);
    await sp.setBool('ku_adh_e_en', adhkarEveningEnabled);
    await sp.setInt('ku_adh_e_h', adhkarEveningHour);
    await sp.setInt('ku_adh_e_m', adhkarEveningMinute);
    await sp.setString('ku_seen_notif', lastSeenNotifKey);
    await sp.setInt('ku_admin_fail', adminFailCount);
    await sp.setInt('ku_admin_lock', adminLockUntilMs);
    await sp.setStringList('ku_pinned_students', pinnedStudentIds.toList());
    await sp.setStringList('ku_pinned_teacher_circles', pinnedTeacherCircleIds);
    await sp.setStringList('ku_dirty', dirtyCircleIds.toList());
    await sp.setString('ku_notified', _lastNotified);
    await sp.setString('ku_pinned_data', jsonEncode(pinnedData));
    try {
      await _secureStorage.write(
        key: 'ku_teacher_pwds',
        value: jsonEncode(teacherPasswords),
      );
      await sp.remove('ku_teacher_pwds');
    } catch (_) {}
    await sp.setString(
      'ku_cached_circles',
      jsonEncode(circles.map((c) => c.toServerMap()).toList()),
    );
  }

  Future<void> _rescheduleReminders() async {
    final all = <String, CircleModel>{...publicCircles};
    for (final c in circles) {
      all[c.id] = c;
    }
    try {
      await NotificationsService.syncCircleReminders(
        all.values.toList(),
        myCircleIds,
      );
      await NotificationsService.syncAdhkarReminders(
        morningEnabled: adhkarMorningEnabled,
        morningHour: adhkarMorningHour,
        morningMinute: adhkarMorningMinute,
        eveningEnabled: adhkarEveningEnabled,
        eveningHour: adhkarEveningHour,
        eveningMinute: adhkarEveningMinute,
      );
    } catch (_) {}
  }

  Future<void> toggleDark() async {
    isDark = !isDark;
    await _saveLocal();
    notifyListeners();
  }

  Future<void> toggleRamadan() async {
    ramadanMode = !ramadanMode;
    await _saveLocal();
    notifyListeners();
    await RamadanIconService.applyRamadanIcon(ramadanMode);
  }

  Future<void> markNotifSeen() async {
    lastSeenNotifKey = activeNotifKey;
    await _saveLocal();
    notifyListeners();
  }

  Future<void> togglePinStudent(StudentModel s) async {
    if (pinnedStudentIds.contains(s.id)) {
      pinnedStudentIds.remove(s.id);
      pinnedData.remove(s.id);
      s.pinned = false;
    } else {
      pinnedStudentIds.add(s.id);
      s.pinned = true;
      final data = _searchData[s.id];
      final c = findCircle(s.circleId);
      pinnedData[s.id] =
          data ??
          {
            'circle': {...?c?.toServerMap(), 'students': []},
            'student': s.toServerMap(),
          };
      try {
        await NotificationsService.requestPermission();
      } catch (_) {}
    }
    await _saveLocal();
    await _rescheduleReminders();
    notifyListeners();
  }

  Future<void> refreshPublicMeta() async {
    try {
      final meta = await SupabaseApi.getPublicMeta();
      _rawMeta = meta;
      if (meta['contacts'] is List) {
        socialLinks = (meta['contacts'] as List)
            .whereType<Map>()
            .map((e) => SocialLink.fromServer(Map<String, dynamic>.from(e)))
            .toList();
      }
      if (meta['monthlyStars'] is List) {
        monthlyStars = (meta['monthlyStars'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      final ga = (meta['generalAnnouncement'] ?? '').toString().trim();
      final ao = meta['announcementObj'];
      if (ao is Map) {
        announcement = AnnouncementObj(
          type: (ao['type'] ?? 'إعلان الحلقة').toString(),
          title: (ao['title'] ?? '').toString(),
          body: (ao['body'] ?? ga).toString(),
          circleId: ao['circleId']?.toString(),
        );
      } else if (ga.isNotEmpty) {
        announcement = AnnouncementObj(
          type: 'إعلان الحلقة',
          title: 'إعلان الجمعية',
          body: ga,
        );
      } else {
        announcement = null;
      }
      final ar = meta['adhkarReminders'];
      if (ar is Map) {
        adhkarMorningEnabled = ar['morningEnabled'] != false;
        adhkarMorningHour = ((ar['morningHour'] ?? 6) as num).toInt().clamp(0, 23);
        adhkarMorningMinute = ((ar['morningMinute'] ?? 30) as num).toInt().clamp(0, 59);
        adhkarEveningEnabled = ar['eveningEnabled'] != false;
        adhkarEveningHour = ((ar['eveningHour'] ?? 17) as num).toInt().clamp(0, 23);
        adhkarEveningMinute = ((ar['eveningMinute'] ?? 0) as num).toInt().clamp(0, 59);
        _rescheduleReminders();
      }
      syncLabel = 'متزامن';
      notifyListeners();
    } catch (_) {
      syncLabel = 'وضع أوفلاين';
      notifyListeners();
    }
  }

  Future<List<StudentModel>> searchStudentsRemote(String query) async {
    if (query.trim().length < 2) return [];
    try {
      final rows = await SupabaseApi.searchStudents(query);
      final found = <StudentModel>[];
      for (final r in rows) {
        final cRaw = r['circle'];
        final sRaw = r['student'];
        if (cRaw is Map && sRaw is Map) {
          final cMap = Map<String, dynamic>.from(cRaw);
          final cid = (cMap['id'] ?? '').toString();
          final sMap = Map<String, dynamic>.from(sRaw);
          final sid = (sMap['id'] ?? '').toString();
          final stu = StudentModel.fromServer(
            cid,
            sMap,
            pinned: pinnedStudentIds.contains(sid),
          );
          found.add(stu);
          _rememberCircle(cMap);
          final data = {
            'circle': {...cMap, 'students': []},
            'student': sMap,
          };
          _searchData[sid] = data;
          if (pinnedStudentIds.contains(sid)) pinnedData[sid] = data;
        }
      }
      await _saveLocal();
      notifyListeners();
      return found;
    } catch (_) {
      final q = query.trim().toLowerCase();
      return allStudents
          .where((s) => s.name.toLowerCase().contains(q))
          .toList();
    }
  }

  // Teacher Login & Save
  Future<String?> loginTeacher(String password) async {
    final pw = password.trim();
    lastError = 'كلمة المرور غير صحيحة';
    if (pw.isEmpty) return null;
    try {
      final cid = await SupabaseApi.verifyTeacherLogin(pw);
      if (cid == null || cid.isEmpty) return null;
      teacherPasswords[cid] = pw;
      if (!pinnedTeacherCircleIds.contains(cid)) {
        pinnedTeacherCircleIds.add(cid);
      }
      await pullTeacherCircle(cid);
      await _saveLocal();
      await _rescheduleReminders();
      return cid;
    } catch (_) {
      lastError = 'تعذر الاتصال بالسيرفر، تحقق من الإنترنت';
      return null;
    }
  }

  Future<void> logoutTeacher(String cid) async {
    teacherPasswords.remove(cid);
    pinnedTeacherCircleIds.remove(cid);
    dirtyCircleIds.remove(cid);
    circles.removeWhere((c) => c.id == cid);
    await _saveLocal();
    await _rescheduleReminders();
    notifyListeners();
  }

  Future<bool> pullTeacherCircle(String cid) async {
    final pw = teacherPasswords[cid];
    if (pw == null || pw.isEmpty) return false;
    await _saveQueue;
    // Upload pending edits first; never overwrite them.
    if (dirtyCircleIds.contains(cid)) {
      final local = findCircle(cid);
      if (local != null) return saveTeacherCircle(local);
    }
    try {
      final rev = _revision[cid] ?? 0;
      final data = await SupabaseApi.teacherGetCircle(pw);
      if (data == null || rev != (_revision[cid] ?? 0)) return false;
      final built = CircleModel.fromServer(data, pinnedIds: pinnedStudentIds);
      final i = circles.indexWhere((c) => c.id == built.id);
      if (i >= 0) {
        circles[i] = built;
      } else {
        circles.add(built);
      }
      await _saveLocal();
      await _rescheduleReminders();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Saves are queued so an older upload cannot land after a newer one.
  Future<bool> saveTeacherCircle(CircleModel circle) {
    dirtyCircleIds.add(circle.id);
    final rev = (_revision[circle.id] ?? 0) + 1;
    _revision[circle.id] = rev;
    final stored = _saveLocal(); // persist now, even if uploads are queued
    final result = _saveQueue.then((_) async {
      await stored;
      if (_revision[circle.id] != rev) return false; // newer save queued
      return _upload(circle, rev);
    });
    _saveQueue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<bool> _upload(CircleModel circle, int rev) async {
    var ok = false;
    final pw = teacherPasswords[circle.id];
    if (pw != null && pw.isNotEmpty) {
      try {
        await SupabaseApi.teacherSaveCircle(
          circleId: circle.id,
          password: pw,
          data: circle.toServerMap(),
        );
        ok = true;
      } catch (_) {}
    }
    if (ok && _revision[circle.id] == rev) {
      dirtyCircleIds.remove(circle.id);
      syncLabel = 'تم الحفظ على السيرفر';
      await _saveLocal();
    }
    notifyListeners();
    return ok;
  }

  // Admin Login & Full State Management
  Future<bool> loginAdmin(String password) async {
    if (adminLockRemainingSec > 0) {
      lastError = 'الدخول مقفل مؤقتاً، حاول بعد ${adminLockRemainingSec} ثانية';
      return false;
    }
    final hash = SupabaseApi.sha256Hex(password);
    bool ok;
    try {
      ok = await SupabaseApi.verifyDirectorPassword(hash);
    } catch (_) {
      // A network failure is not a wrong password.
      lastError = 'تعذر الاتصال بالسيرفر، تحقق من الإنترنت';
      return false;
    }
    if (ok) {
      adminFailCount = 0;
      adminLockUntilMs = 0;
      directorPassHash = hash;
      await _saveLocal();
      if (await pullAllAdminState()) return true;
      logoutAdmin();
      lastError = 'تعذر تحميل بيانات الإدارة، حاول مرة أخرى';
      return false;
    }
    lastError = 'كلمة المرور غير صحيحة';
    adminFailCount++;
    if (adminFailCount >= 3) {
      adminLockUntilMs =
          DateTime.now().millisecondsSinceEpoch + (5 * 60 * 1000);
      adminFailCount = 0;
      lastError = 'تم قفل الدخول 5 دقائق بسبب 3 محاولات خاطئة';
    }
    await _saveLocal();
    notifyListeners();
    return false;
  }

  Future<void> removeCircleLocal(String id) async {
    circles.removeWhere((c) => c.id == id);
    dirtyCircleIds.remove(id);
    await _saveLocal();
    notifyListeners();
  }

  void logoutAdmin() {
    directorPassHash = null;
    adminLoaded = false;
    circles.removeWhere((c) => !pinnedTeacherCircleIds.contains(c.id));
    _saveLocal();
    notifyListeners();
  }

  Future<bool> pullAllAdminState() async {
    if (directorPassHash == null) return false;
    isLoading = true;
    notifyListeners();
    try {
      final rows = await SupabaseApi.adminGetAllState(directorPassHash!);
      final circleMap = <String, Map<String, dynamic>>{};
      for (final row in rows) {
        final id = (row['id'] ?? '').toString();
        final data = row['data'];
        if (data is! Map) continue;
        final dMap = Map<String, dynamic>.from(data);
        if (id == 'meta_v12') {
          _rawMeta = dMap;
        } else if (id.startsWith('circle_')) {
          if (dMap['deleted'] == true) {
            circleMap.remove((dMap['id'] ?? id.substring(7)).toString());
          } else {
            circleMap[(dMap['id'] ?? id.substring(7)).toString()] = dMap;
          }
        }
      }
      final order = (_rawMeta['circleOrder'] is List)
          ? (_rawMeta['circleOrder'] as List).map((e) => e.toString()).toList()
          : <String>[];
      final ordered = <CircleModel>[];
      for (final cid in order) {
        if (circleMap.containsKey(cid)) {
          ordered.add(
            CircleModel.fromServer(
              circleMap.remove(cid)!,
              pinnedIds: pinnedStudentIds,
            ),
          );
        }
      }
      for (final rem in circleMap.values) {
        ordered.add(CircleModel.fromServer(rem, pinnedIds: pinnedStudentIds));
      }
      for (var i = 0; i < ordered.length; i++) {
        final id = ordered[i].id;
        final local = circles.where((c) => c.id == id);
        if (dirtyCircleIds.contains(id) && local.isNotEmpty) {
          ordered[i] = local.first;
        }
      }
      circles = ordered;
      adminLoaded = true;
      await refreshPublicMeta();
      await _saveLocal();
      await _rescheduleReminders();
      isLoading = false;
      syncLabel = 'متزامن (الإدارة)';
      notifyListeners();
      return true;
    } catch (_) {
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveCircleAsAdmin(CircleModel circle) async {
    await _saveLocal();
    if (directorPassHash == null || !adminLoaded) return false;
    try {
      await SupabaseApi.adminSaveState(
        hash: directorPassHash!,
        id: 'circle_${circle.id}',
        data: circle.toServerMap(),
      );
      if (!await saveMetaAsAdmin()) return false;
      dirtyCircleIds.remove(circle.id);
      syncLabel = 'تم الحفظ على السيرفر';
      await _saveLocal();
      await _rescheduleReminders();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> saveMetaAsAdmin() async {
    if (directorPassHash == null || !adminLoaded) return false;
    final meta = Map<String, dynamic>.from(_rawMeta);
    meta['circleOrder'] = circles.map((c) => c.id).toList();
    meta['contacts'] = socialLinks.map((e) => e.toServerMap()).toList();
    meta['monthlyStars'] = monthlyStars;
    meta['adhkarReminders'] = {
      'morningEnabled': adhkarMorningEnabled,
      'morningHour': adhkarMorningHour,
      'morningMinute': adhkarMorningMinute,
      'eveningEnabled': adhkarEveningEnabled,
      'eveningHour': adhkarEveningHour,
      'eveningMinute': adhkarEveningMinute,
    };
    meta['generalAnnouncement'] = announcement?.body ?? '';
    if (announcement != null) {
      meta['announcementObj'] = {
        'type': announcement!.type,
        'title': announcement!.title,
        'body': announcement!.body,
        'circleId': announcement!.circleId,
      };
    } else {
      meta.remove('announcementObj');
    }
    _rawMeta = meta;
    try {
      await SupabaseApi.adminSaveState(
        hash: directorPassHash!,
        id: 'meta_v12',
        data: meta,
      );
      await _saveLocal();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> setCirclePasswordAdmin(String circleId, String newPw) async {
    if (directorPassHash == null || newPw.trim().isEmpty) return;
    await SupabaseApi.setCirclePassword(
      hash: directorPassHash!,
      circleId: circleId,
      newPassword: newPw.trim(),
    );
  }

  Future<bool> archiveMonthAdmin(String label, bool reset) async {
    if (directorPassHash == null || !adminLoaded) return false;
    try {
      await SupabaseApi.adminArchiveMonth(
        hash: directorPassHash!,
        label: label,
        reset: reset,
      );
    } catch (_) {
      return false;
    }
    return pullAllAdminState();
  }

  Future<Map<String, dynamic>?> importArchiveAdmin(
    String label,
    List<Map<String, dynamic>> records,
  ) async {
    if (directorPassHash == null || !adminLoaded) return null;
    try {
      final res = await SupabaseApi.adminImportArchive(
        hash: directorPassHash!,
        label: label,
        records: records,
      );
      await pullAllAdminState();
      return res;
    } catch (_) {
      return null;
    }
  }

  /// Runs on the server, so the director never rewrites students.
  Future<bool> renameArchiveAdmin(String oldLabel, String newLabel) async {
    final trimmed = newLabel.trim();
    if (directorPassHash == null || !adminLoaded || trimmed.isEmpty) {
      return false;
    }
    try {
      await SupabaseApi.adminRenameArchive(
        hash: directorPassHash!,
        oldLabel: oldLabel,
        newLabel: trimmed,
      );
    } catch (_) {
      return false;
    }
    return pullAllAdminState();
  }

  Future<bool> adjustPointsAdmin(
    String circleId,
    StudentModel st,
    int delta,
    String reason,
  ) async {
    if (directorPassHash == null || !adminLoaded) return false;
    try {
      final res = await SupabaseApi.adminAdjustPoints(
        hash: directorPassHash!,
        circleId: circleId,
        studentId: st.id,
        delta: delta,
        reason: reason,
      );
      final p = res['points'];
      final fallback = st.points + delta;
      st.points = p is num ? p.toInt() : (fallback < 0 ? 0 : fallback);
      final now = DateTime.now();
      st.pointsHistory.add({
        'delta': delta,
        'reason': reason.isEmpty
            ? (delta >= 0 ? 'مكافأة نقاط' : 'خصم نقاط')
            : reason,
        'date':
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
      });
      await _saveLocal();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteArchiveAdmin(String label) async {
    if (directorPassHash == null || !adminLoaded) return false;
    try {
      await SupabaseApi.adminDeleteArchive(
        hash: directorPassHash!,
        label: label,
      );
    } catch (_) {
      return false;
    }
    return pullAllAdminState();
  }

  Future<bool> deleteCircleAdmin(String circleId) async {
    if (directorPassHash == null || !adminLoaded) return false;
    try {
      await SupabaseApi.adminDeleteRow(
        hash: directorPassHash!,
        id: 'circle_$circleId',
      );
    } catch (_) {
      return false;
    }
    circles.removeWhere((c) => c.id == circleId);
    publicCircles.remove(circleId);
    pinnedTeacherCircleIds.remove(circleId);
    dirtyCircleIds.remove(circleId);
    await saveMetaAsAdmin();
    await _saveLocal();
    await _rescheduleReminders();
    notifyListeners();
    return true;
  }
}
