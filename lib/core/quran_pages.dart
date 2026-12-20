/// Offline Madinah Mushaf (604 pages) surah page & ayah lookup table.
/// Zero network needed; works identically on Android 9+ and web.
class SurahInfo {
  final int number;
  final String name;
  final String norm;
  final int startPage;
  final int endPage;
  final int ayahs;

  const SurahInfo(
    this.number,
    this.name,
    this.norm,
    this.startPage,
    this.endPage,
    this.ayahs,
  );

  int get pageCount => (endPage - startPage + 1);
}

class QuranPages {
  static String normalize(String input) {
    var s = input.trim();
    const arDigits = '٠١٢٣٤٥٦٧٨٩';
    for (var i = 0; i < 10; i++) {
      s = s.replaceAll(arDigits[i], '$i');
    }
    // Strip tashkeel & tatweel
    s = s.replaceAll(RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u0640]'), '');
    s = s
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي');
    s = s.replaceAll(RegExp(r'سوره\s+|سورة\s+'), '');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  static SurahInfo? findSurah(String raw) {
    final q = normalize(raw);
    if (q.isEmpty) return null;
    for (final s in surahs) {
      if (s.norm == q || s.norm == 'ال$q' || 'ال${s.norm}' == q) return s;
    }
    for (final s in surahs) {
      if (s.norm.contains(q) || q.contains(s.norm)) return s;
    }
    return null;
  }

  /// Smartly estimates page count from either:
  /// - Surah range text (e.g. "من الفاتحة حتى آل عمران" or "الفاتحة - البقرة")
  /// - Single surah + ayah number/range (e.g. surah="البقرة", range="1-20" or "25")
  /// Returns null when nothing can be estimated.
  static double? estimatePages({required String surahText, String rangeText = ''}) {
    final combined = normalize('$surahText $rangeText');
    if (combined.isEmpty) return null;

    // 1) Check for surah-to-surah range: "من X الى/حتى/- Y"
    final rangeSplit = RegExp(
      r'(?:من\s+)?(.+?)\s+(?:حتي|الى|الي|-|–|—)\s+(.+)',
    ).firstMatch(normalize(surahText));
    if (rangeSplit != null) {
      final a = findSurah(rangeSplit.group(1) ?? '');
      final b = findSurah(rangeSplit.group(2) ?? '');
      if (a != null && b != null) {
        final lo = a.startPage < b.startPage ? a.startPage : b.startPage;
        final hi = a.endPage > b.endPage ? a.endPage : b.endPage;
        return (hi - lo + 1).toDouble();
      }
    }

    // 2) Try finding two distinct surahs anywhere inside surahText
    final matched = <SurahInfo>[];
    for (final s in surahs) {
      if (s.norm.length >= 2 && combined.contains(s.norm)) {
        if (!matched.any((m) => m.number == s.number)) {
          matched.add(s);
        }
      }
    }
    if (matched.length >= 2 && rangeText.trim().isEmpty) {
      matched.sort((x, y) => x.number.compareTo(y.number));
      final first = matched.first;
      final last = matched.last;
      if (last.number > first.number && !RegExp(r'\d').hasMatch(normalize(surahText))) {
        return (last.endPage - first.startPage + 1).toDouble();
      }
    }

    // 3) Single surah + ayah numbers (if rangeText or surahText has digits)
    final single = findSurah(surahText);
    if (single != null) {
      final numSrc = normalize(rangeText.isNotEmpty ? rangeText : surahText);
      final nums = RegExp(r'\d+').allMatches(numSrc).map((m) => int.tryParse(m.group(0)!) ?? 0).where((n) => n > 0).toList();
      if (nums.length >= 2) {
        final fromAyah = nums[0].clamp(1, single.ayahs);
        final toAyah = nums[1].clamp(1, single.ayahs);
        final span = (toAyah - fromAyah).abs() + 1;
        final est = (span / single.ayahs) * single.pageCount;
        return (est * 2).round() / 2.0 == 0 ? 0.5 : (est * 2).round() / 2.0;
      } else if (nums.length == 1) {
        final n = nums[0].clamp(1, single.ayahs);
        // If user entered a single ayah count (e.g. "10" meaning 10 ayahs)
        final est = (n / single.ayahs) * single.pageCount;
        final rounded = (est * 2).round() / 2.0;
        return rounded < 0.5 ? 0.5 : rounded;
      } else {
        return single.pageCount.toDouble();
      }
    }

    // 4) Fallback: pure ayah count number with no surah
    final rawNums = RegExp(r'\d+').allMatches(combined).map((m) => int.tryParse(m.group(0)!) ?? 0).where((n) => n > 0).toList();
    if (rawNums.isNotEmpty) {
      final count = rawNums.length >= 2 ? (rawNums[1] - rawNums[0]).abs() + 1 : rawNums[0];
      final est = (count / 15.0);
      final rounded = (est * 2).round() / 2.0;
      return rounded < 0.5 ? 0.5 : rounded;
    }

    return null;
  }

  static String formatPages(double value) {
    if (value == value.roundToDouble()) return '${value.toInt()}';
    return value.toStringAsFixed(1);
  }

  static const List<SurahInfo> surahs = [
    SurahInfo(1, 'الفاتحة', 'الفاتحه', 1, 1, 7),
    SurahInfo(2, 'البقرة', 'البقره', 2, 49, 286),
    SurahInfo(3, 'آل عمران', 'ال عمران', 50, 76, 200),
    SurahInfo(4, 'النساء', 'النساء', 77, 106, 176),
    SurahInfo(5, 'المائدة', 'المايده', 106, 127, 120),
    SurahInfo(6, 'الأنعام', 'الانعام', 128, 150, 165),
    SurahInfo(7, 'الأعراف', 'الاعراف', 151, 176, 206),
    SurahInfo(8, 'الأنفال', 'الانفال', 177, 186, 75),
    SurahInfo(9, 'التوبة', 'التوبه', 187, 207, 129),
    SurahInfo(10, 'يونس', 'يونس', 208, 221, 109),
    SurahInfo(11, 'هود', 'هود', 221, 235, 123),
    SurahInfo(12, 'يوسف', 'يوسف', 235, 248, 111),
    SurahInfo(13, 'الرعد', 'الرعد', 249, 255, 43),
    SurahInfo(14, 'إبراهيم', 'ابراهيم', 255, 261, 52),
    SurahInfo(15, 'الحجر', 'الحجر', 262, 267, 99),
    SurahInfo(16, 'النحل', 'النحل', 267, 281, 128),
    SurahInfo(17, 'الإسراء', 'الاسراء', 282, 293, 111),
    SurahInfo(18, 'الكهف', 'الكهف', 293, 304, 110),
    SurahInfo(19, 'مريم', 'مريم', 305, 312, 98),
    SurahInfo(20, 'طه', 'طه', 312, 321, 135),
    SurahInfo(21, 'الأنبياء', 'الانبياء', 322, 331, 112),
    SurahInfo(22, 'الحج', 'الحج', 332, 341, 78),
    SurahInfo(23, 'المؤمنون', 'المومنون', 342, 349, 118),
    SurahInfo(24, 'النور', 'النور', 350, 359, 64),
    SurahInfo(25, 'الفرقان', 'الفرقان', 359, 366, 77),
    SurahInfo(26, 'الشعراء', 'الشعراء', 367, 376, 227),
    SurahInfo(27, 'النمل', 'النمل', 377, 385, 93),
    SurahInfo(28, 'القصص', 'القصص', 385, 396, 88),
    SurahInfo(29, 'العنكبوت', 'العنكبوت', 396, 404, 69),
    SurahInfo(30, 'الروم', 'الروم', 404, 410, 60),
    SurahInfo(31, 'لقمان', 'لقمان', 411, 414, 34),
    SurahInfo(32, 'السجدة', 'السجده', 415, 417, 30),
    SurahInfo(33, 'الأحزاب', 'الاحزاب', 418, 427, 73),
    SurahInfo(34, 'سبأ', 'سبا', 428, 434, 54),
    SurahInfo(35, 'فاطر', 'فاطر', 434, 440, 45),
    SurahInfo(36, 'يس', 'يس', 440, 445, 83),
    SurahInfo(37, 'الصافات', 'الصافات', 446, 452, 182),
    SurahInfo(38, 'ص', 'ص', 453, 458, 88),
    SurahInfo(39, 'الزمر', 'الزمر', 458, 467, 75),
    SurahInfo(40, 'غافر', 'غافر', 467, 476, 85),
    SurahInfo(41, 'فصلت', 'فصلت', 477, 482, 54),
    SurahInfo(42, 'الشورى', 'الشوري', 483, 489, 53),
    SurahInfo(43, 'الزخرف', 'الزخرف', 489, 495, 89),
    SurahInfo(44, 'الدخان', 'الدخان', 496, 498, 59),
    SurahInfo(45, 'الجاثية', 'الجاثيه', 499, 502, 37),
    SurahInfo(46, 'الأحقاف', 'الاحقاف', 502, 506, 35),
    SurahInfo(47, 'محمد', 'محمد', 507, 510, 38),
    SurahInfo(48, 'الفتح', 'الفتح', 511, 515, 29),
    SurahInfo(49, 'الحجرات', 'الحجرات', 515, 517, 18),
    SurahInfo(50, 'ق', 'ق', 518, 520, 45),
    SurahInfo(51, 'الذاريات', 'الذاريات', 520, 523, 60),
    SurahInfo(52, 'الطور', 'الطور', 523, 525, 49),
    SurahInfo(53, 'النجم', 'النجم', 526, 528, 62),
    SurahInfo(54, 'القمر', 'القمر', 528, 531, 55),
    SurahInfo(55, 'الرحمن', 'الرحمن', 531, 534, 78),
    SurahInfo(56, 'الواقعة', 'الواقعه', 534, 537, 96),
    SurahInfo(57, 'الحديد', 'الحديد', 537, 541, 29),
    SurahInfo(58, 'المجادلة', 'المجادله', 542, 545, 22),
    SurahInfo(59, 'الحشر', 'الحشر', 545, 548, 24),
    SurahInfo(60, 'الممتحنة', 'الممتحنه', 549, 551, 13),
    SurahInfo(61, 'الصف', 'الصف', 551, 552, 14),
    SurahInfo(62, 'الجمعة', 'الجمعه', 553, 554, 11),
    SurahInfo(63, 'المنافقون', 'المنافقون', 554, 555, 11),
    SurahInfo(64, 'التغابن', 'التغابن', 556, 557, 18),
    SurahInfo(65, 'الطلاق', 'الطلاق', 558, 559, 12),
    SurahInfo(66, 'التحريم', 'التحريم', 560, 561, 12),
    SurahInfo(67, 'الملك', 'الملك', 562, 564, 30),
    SurahInfo(68, 'القلم', 'القلم', 564, 566, 52),
    SurahInfo(69, 'الحاقة', 'الحاقه', 566, 568, 52),
    SurahInfo(70, 'المعارج', 'المعارج', 568, 570, 44),
    SurahInfo(71, 'نوح', 'نوح', 570, 571, 28),
    SurahInfo(72, 'الجن', 'الجن', 572, 573, 28),
    SurahInfo(73, 'المزمل', 'المزمل', 574, 575, 20),
    SurahInfo(74, 'المدثر', 'المدثر', 575, 577, 56),
    SurahInfo(75, 'القيامة', 'القيامه', 577, 578, 40),
    SurahInfo(76, 'الإنسان', 'الانسان', 578, 580, 31),
    SurahInfo(77, 'المرسلات', 'المرسلات', 580, 581, 50),
    SurahInfo(78, 'النبأ', 'النبا', 582, 583, 40),
    SurahInfo(79, 'النازعات', 'النازعات', 583, 584, 46),
    SurahInfo(80, 'عبس', 'عبس', 585, 585, 42),
    SurahInfo(81, 'التكوير', 'التكوير', 586, 586, 29),
    SurahInfo(82, 'الانفطار', 'الانفطار', 587, 587, 19),
    SurahInfo(83, 'المطففين', 'المطففين', 587, 589, 36),
    SurahInfo(84, 'الانشقاق', 'الانشقاق', 589, 589, 25),
    SurahInfo(85, 'البروج', 'البروج', 590, 590, 22),
    SurahInfo(86, 'الطارق', 'الطارق', 591, 591, 17),
    SurahInfo(87, 'الأعلى', 'الاعلي', 591, 592, 19),
    SurahInfo(88, 'الغاشية', 'الغاشيه', 592, 592, 26),
    SurahInfo(89, 'الفجر', 'الفجر', 593, 594, 30),
    SurahInfo(90, 'البلد', 'البلد', 594, 594, 20),
    SurahInfo(91, 'الشمس', 'الشمس', 595, 595, 15),
    SurahInfo(92, 'الليل', 'الليل', 595, 596, 21),
    SurahInfo(93, 'الضحى', 'الضحي', 596, 596, 11),
    SurahInfo(94, 'الشرح', 'الشرح', 596, 596, 8),
    SurahInfo(95, 'التين', 'التين', 597, 597, 8),
    SurahInfo(96, 'العلق', 'العلق', 597, 597, 19),
    SurahInfo(97, 'القدر', 'القدر', 598, 598, 5),
    SurahInfo(98, 'البينة', 'البينه', 598, 599, 8),
    SurahInfo(99, 'الزلزلة', 'الزلزله', 599, 599, 8),
    SurahInfo(100, 'العاديات', 'العاديات', 599, 600, 11),
    SurahInfo(101, 'القارعة', 'القارعه', 600, 600, 11),
    SurahInfo(102, 'التكاثر', 'التكاثر', 600, 600, 8),
    SurahInfo(103, 'العصر', 'العصر', 601, 601, 3),
    SurahInfo(104, 'الهمزة', 'الهمزه', 601, 601, 9),
    SurahInfo(105, 'الفيل', 'الفيل', 601, 601, 5),
    SurahInfo(106, 'قريش', 'قريش', 602, 602, 4),
    SurahInfo(107, 'الماعون', 'الماعون', 602, 602, 7),
    SurahInfo(108, 'الكوثر', 'الكوثر', 602, 602, 3),
    SurahInfo(109, 'الكافرون', 'الكافرون', 603, 603, 6),
    SurahInfo(110, 'النصر', 'النصر', 603, 603, 3),
    SurahInfo(111, 'المسد', 'المسد', 603, 603, 5),
    SurahInfo(112, 'الإخلاص', 'الاخلاص', 604, 604, 4),
    SurahInfo(113, 'الفلق', 'الفلق', 604, 604, 5),
    SurahInfo(114, 'الناس', 'الناس', 604, 604, 6),
  ];

  static const List<String> juzNames = [
    'الأول',
    'الثاني',
    'الثالث',
    'الرابع',
    'الخامس',
    'السادس',
    'السابع',
    'الثامن',
    'التاسع',
    'العاشر',
    'الحادي عشر',
    'الثاني عشر',
    'الثالث عشر',
    'الرابع عشر',
    'الخامس عشر',
    'السادس عشر',
    'السابع عشر',
    'الثامن عشر',
    'التاسع عشر',
    'العشرون',
    'الحادي والعشرون',
    'الثاني والعشرون',
    'الثالث والعشرون',
    'الرابع والعشرون',
    'الخامس والعشرون',
    'السادس والعشرون',
    'السابع والعشرون',
    'الثامن والعشرون',
    'التاسع والعشرون',
    'الثلاثون (عم)',
  ];
}
