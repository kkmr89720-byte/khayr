class RecitationEntry {
  int dayNum;
  String surah;
  String range;
  String type; // حفظ | مراجعة | تلاوة
  String grade;
  String pages;
  String note;
  String date;
  bool isJuz;

  RecitationEntry({
    required this.dayNum,
    required this.surah,
    this.range = '',
    this.type = 'حفظ',
    this.grade = 'ممتاز',
    this.pages = '',
    this.note = '',
    this.date = '',
    this.isJuz = false,
  });

  factory RecitationEntry.fromMap(int dayNum, Map<String, dynamic> m) {
    final t = (m['type'] ?? 'hifz').toString();
    final mappedType = t == 'review' || t == 'مراجعة'
        ? 'مراجعة'
        : (t == 'tilawa' || t == 'تلاوة' ? 'تلاوة' : 'حفظ');
    final txt = (m['text'] ?? m['surah'] ?? '').toString();
    final pg = (m['pages'] ?? m['range'] ?? '').toString();
    return RecitationEntry(
      dayNum: dayNum,
      surah: txt,
      range: pg,
      type: mappedType,
      grade: (m['grade'] ?? 'ممتاز').toString(),
      pages: pg,
      note: (m['note'] ?? '').toString(),
      date: (m['date'] ?? '').toString(),
      isJuz: txt.contains('سرد جزء') || pg == 'جزء كامل',
    );
  }

  Map<String, dynamic> toServerMap() {
    final t = type == 'مراجعة'
        ? 'review'
        : (type == 'تلاوة' ? 'tilawa' : 'hifz');
    return {
      'text': surah,
      'type': t,
      'grade': grade,
      'note': note,
      'pages': pages.isNotEmpty ? pages : range,
      'date': date,
    };
  }
}

/// Accepts "3", "2.5", "٣ صفحات". Ranges such as ayah numbers are ignored.
double parsePages(String raw) {
  var s = raw.trim();
  const ar = '٠١٢٣٤٥٦٧٨٩';
  for (var i = 0; i < 10; i++) {
    s = s.replaceAll(ar[i], '$i');
  }
  s = s.replaceAll('٫', '.');
  final m = RegExp(r'^(\d+(?:\.\d+)?)\s*(?:صفحة|صفحات|ص)?$').firstMatch(s);
  return m == null ? 0 : double.parse(m.group(1)!);
}

class ArchivedMonth {
  String key;
  String label;
  int daysCount;
  List<String> attGrid; // '', 'p', 'e', 'a'
  List<RecitationEntry> recitations;

  ArchivedMonth({
    required this.key,
    required this.label,
    required this.daysCount,
    required this.attGrid,
    required this.recitations,
  });

  int get attendancePercent {
    final marked = attGrid.where((e) => e.isNotEmpty).toList();
    if (marked.isEmpty) return 100;
    final present = marked.where((e) => e == 'p').length;
    return ((present / marked.length) * 100).round();
  }

  factory ArchivedMonth.fromServer(String key, Map<String, dynamic> m) {
    final days = ((m['daysCount'] ?? 12) as num).toInt().clamp(12, 30);
    final attRaw = (m['attendance'] is Map)
        ? Map<String, dynamic>.from(m['attendance'] as Map)
        : <String, dynamic>{};
    final grid = List<String>.generate(days, (i) {
      final v = (attRaw['${i + 1}'] ?? '').toString().toLowerCase();
      if (v == 'present' || v == 'p' || v == 'حاضر') return 'p';
      if (v == 'excused' || v == 'e' || v == 'بإذن' || v == 'اذن') return 'e';
      if (v == 'absent' || v == 'a' || v == 'غائب') return 'a';
      return '';
    });
    final recs = <RecitationEntry>[];
    final tasmiRaw = (m['tasmi'] is Map)
        ? Map<String, dynamic>.from(m['tasmi'] as Map)
        : <String, dynamic>{};
    tasmiRaw.forEach((dk, val) {
      if (val is Map) {
        final dNum = int.tryParse(dk) ?? 1;
        final items = val['items'];
        if (items is List &&
            items.whereType<Map>().map((e) => '${e['text']}').join('، ') ==
                '${val['text']}') {
          for (final it in items.whereType<Map>()) {
            recs.add(
              RecitationEntry.fromMap(dNum, Map<String, dynamic>.from(it)),
            );
          }
        } else {
          recs.add(
            RecitationEntry.fromMap(dNum, Map<String, dynamic>.from(val)),
          );
        }
      }
    });
    recs.sort((a, b) => a.dayNum.compareTo(b.dayNum));
    return ArchivedMonth(
      key: key,
      label: (m['label'] ?? key).toString(),
      daysCount: days,
      attGrid: grid,
      recitations: recs,
    );
  }

  Map<String, dynamic> toServerMap({bool archived = false}) {
    final att = <String, String>{};
    for (int i = 0; i < attGrid.length; i++) {
      final c = attGrid[i];
      att['${i + 1}'] = c == 'p'
          ? 'present'
          : (c == 'e' ? 'excused' : (c == 'a' ? 'absent' : 'none'));
    }
    final tasmi = <String, dynamic>{};
    final perDay = <String, List<Map<String, dynamic>>>{};
    for (final r in recitations) {
      final dk = '${r.dayNum}';
      perDay.putIfAbsent(dk, () => []).add(r.toServerMap());
      if (!tasmi.containsKey(dk)) {
        tasmi[dk] = r.toServerMap();
      } else {
        final prev = Map<String, dynamic>.from(tasmi[dk] as Map);
        prev['text'] = '${prev['text']}، ${r.surah}';
        if (r.note.isNotEmpty) {
          final pn = (prev['note'] ?? '').toString();
          prev['note'] = pn.isEmpty ? r.note : '$pn · ${r.note}';
        }
        tasmi[dk] = prev;
      }
    }
    // 'text' stays merged for older clients; 'items' keeps full details.
    perDay.forEach((dk, list) {
      if (list.length > 1) (tasmi[dk] as Map)['items'] = list;
    });
    return {
      'key': key,
      'label': label,
      'archived': archived,
      'daysCount': attGrid.length.clamp(12, 30),
      'attendance': att,
      'tasmi': tasmi,
    };
  }
}

class StudentModel {
  String id;
  String circleId;
  String name;
  String age;
  int juzCount;
  int points;
  List<String> badges;
  List<int> completedJuz;
  String activeMonthKey;
  List<String> attGrid;
  List<RecitationEntry> recitations;
  List<ArchivedMonth> archives;
  List<Map<String, dynamic>> pointsHistory;
  bool pinned;
  String activeLabel = '';
  Map<String, dynamic> extra = {};

  StudentModel({
    required this.id,
    required this.circleId,
    required this.name,
    this.age = '',
    this.juzCount = 0,
    this.points = 0,
    List<String>? badges,
    List<int>? completedJuz,
    this.activeMonthKey = '',
    List<String>? attGrid,
    List<RecitationEntry>? recitations,
    List<ArchivedMonth>? archives,
    List<Map<String, dynamic>>? pointsHistory,
    this.pinned = false,
  }) : badges = badges ?? [],
       completedJuz = completedJuz ?? [],
       attGrid = attGrid ?? List.filled(12, ''),
       recitations = recitations ?? [],
       archives = archives ?? [],
       pointsHistory = pointsHistory ?? [];

  int get attendancePercent {
    final marked = attGrid.where((e) => e.isNotEmpty).toList();
    if (marked.isEmpty) return 100;
    final p = marked.where((e) => e == 'p').length;
    return ((p / marked.length) * 100).round();
  }

  int get presentCount => attGrid.where((e) => e == 'p').length;
  int get absentCount => attGrid.where((e) => e == 'a').length;

  double get hifzPagesTotal {
    double sum = 0;
    for (final r in recitations) {
      if (r.type == 'حفظ') {
        sum += parsePages(r.pages);
      }
    }
    return sum;
  }

  factory StudentModel.fromServer(
    String circleId,
    Map<String, dynamic> raw, {
    bool pinned = false,
  }) {
    final monthsRaw = (raw['months'] is Map)
        ? Map<String, dynamic>.from(raw['months'] as Map)
        : <String, dynamic>{};
    final keys = monthsRaw.keys.toList();
    final now = DateTime.now();
    final defKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final ak =
        (raw['activeMonthKey'] != null &&
            monthsRaw.containsKey(raw['activeMonthKey'].toString()))
        ? raw['activeMonthKey'].toString()
        : (keys.isNotEmpty ? keys.last : defKey);

    ArchivedMonth active = ArchivedMonth(
      key: ak,
      label: ak,
      daysCount: 12,
      attGrid: List.filled(12, ''),
      recitations: [],
    );
    final archives = <ArchivedMonth>[];

    monthsRaw.forEach((mk, mv) {
      if (mv is Map) {
        final parsed = ArchivedMonth.fromServer(
          mk,
          Map<String, dynamic>.from(mv),
        );
        final isArch = mv['archived'] == true || mk != ak;
        if (mk == ak && mv['archived'] != true) {
          active = parsed;
        } else if (isArch) {
          archives.add(parsed);
        }
      }
    });

    final completedJuz = (raw['completedJuz'] is List)
        ? (raw['completedJuz'] as List)
              .map((e) => int.tryParse(e.toString()) ?? 0)
              .where((n) => n >= 1 && n <= 30)
              .toSet()
              .toList()
        : <int>[];
    final badges = (raw['badges'] is List)
        ? (raw['badges'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final ph = (raw['pointsHistory'] is List)
        ? (raw['pointsHistory'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
        : <Map<String, dynamic>>[];

    // An archived month must not share its key with the active one.
    var activeKey = ak;
    if (archives.any((a) => a.key == activeKey)) activeKey = '${ak}_new';

    final student = StudentModel(
      id: (raw['id'] ?? '').toString(),
      circleId: circleId,
      name: (raw['name'] ?? '').toString(),
      age: (raw['age'] ?? '').toString(),
      juzCount: ((raw['juzCount'] ?? raw['juz'] ?? 0) as num).toInt(),
      points: ((raw['points'] ?? 0) as num).toInt(),
      badges: badges,
      completedJuz: completedJuz,
      activeMonthKey: activeKey,
      attGrid: active.attGrid,
      recitations: active.recitations,
      archives: archives,
      pointsHistory: ph,
      pinned: pinned,
    );
    student.activeLabel = active.label;
    student.extra = Map<String, dynamic>.from(raw);
    return student;
  }

  Map<String, dynamic> toServerMap() {
    final months = <String, dynamic>{};
    final now = DateTime.now();
    final ak = activeMonthKey.isNotEmpty
        ? activeMonthKey
        : '${now.year}-${now.month.toString().padLeft(2, '0')}';
    months[ak] = ArchivedMonth(
      key: ak,
      label: activeLabel.isNotEmpty ? activeLabel : ak,
      daysCount: attGrid.length,
      attGrid: attGrid,
      recitations: recitations,
    ).toServerMap(archived: false);
    for (final arch in archives) {
      months[arch.key] = arch.toServerMap(archived: true);
    }
    return {
      ...extra,
      'id': id,
      'name': name,
      'age': age,
      'juzCount': juzCount,
      'points': points,
      'badges': badges,
      'completedJuz': completedJuz,
      'pointsHistory': pointsHistory,
      'activeMonthKey': ak,
      'months': months,
    };
  }
}

class CircleModel {
  String id;
  String name;
  String mosque;
  String teacher;
  String gender; // male | female
  String announcement;
  String schedule;
  List<int> scheduleDays; // 0=الأحد .. 6=السبت
  int? scheduleHour;
  int? scheduleMinute;
  List<StudentModel> students;
  Map<String, dynamic> extra = {};

  CircleModel({
    required this.id,
    required this.name,
    this.mosque = '',
    this.teacher = '',
    this.gender = 'male',
    this.announcement = '',
    this.schedule = '',
    List<int>? scheduleDays,
    this.scheduleHour,
    this.scheduleMinute,
    List<StudentModel>? students,
  }) : scheduleDays = scheduleDays ?? [],
       students = students ?? [];

  bool get isFemale => gender == 'female';

  factory CircleModel.fromServer(
    Map<String, dynamic> raw, {
    Set<String>? pinnedIds,
  }) {
    final cid = (raw['id'] ?? '').toString();
    final stuList = (raw['students'] is List)
        ? (raw['students'] as List).whereType<Map>().map((e) {
            final m = Map<String, dynamic>.from(e);
            final sid = (m['id'] ?? '').toString();
            return StudentModel.fromServer(
              cid,
              m,
              pinned: pinnedIds?.contains(sid) ?? false,
            );
          }).toList()
        : <StudentModel>[];

    final days = (raw['scheduleDays'] is List)
        ? (raw['scheduleDays'] as List)
              .map((e) => int.tryParse(e.toString()) ?? -1)
              .where((e) => e >= 0 && e <= 6)
              .toList()
        : <int>[];

    final circle = CircleModel(
      id: cid,
      name: (raw['name'] ?? '').toString(),
      mosque: (raw['mosque'] ?? '').toString(),
      teacher: (raw['teacher'] ?? '').toString(),
      gender: (raw['gender'] == 'female') ? 'female' : 'male',
      announcement: (raw['announcement'] ?? '').toString(),
      schedule: (raw['schedule'] ?? '').toString(),
      scheduleDays: days,
      scheduleHour: raw['scheduleHour'] is num
          ? (raw['scheduleHour'] as num).toInt()
          : null,
      scheduleMinute: raw['scheduleMinute'] is num
          ? (raw['scheduleMinute'] as num).toInt()
          : null,
      students: stuList,
    );
    circle.extra = Map<String, dynamic>.from(raw);
    return circle;
  }

  Map<String, dynamic> toServerMap() {
    return {
      ...extra,
      'id': id,
      'name': name,
      'mosque': mosque,
      'teacher': teacher,
      'gender': gender,
      'announcement': announcement,
      'schedule': schedule,
      'scheduleDays': scheduleDays,
      'scheduleHour': scheduleHour,
      'scheduleMinute': scheduleMinute,
      'students': students.map((s) => s.toServerMap()).toList(),
    };
  }
}

class SocialLink {
  String id;
  String platform;
  String label;
  String value;

  SocialLink({
    required this.id,
    required this.platform,
    required this.label,
    required this.value,
  });

  factory SocialLink.fromServer(Map<String, dynamic> m) {
    return SocialLink(
      id: (m['id'] ?? '').toString(),
      platform: (m['type'] ?? 'أخرى').toString(),
      label: (m['label'] ?? m['type'] ?? 'تواصل').toString(),
      value: (m['value'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toServerMap() => {
    'id': id,
    'type': platform,
    'label': label,
    'value': value,
  };
}

class AnnouncementObj {
  String type;
  String title;
  String body;
  String? circleId;

  AnnouncementObj({
    this.type = 'إعلان الحلقة',
    this.title = '',
    this.body = '',
    this.circleId,
  });
}
