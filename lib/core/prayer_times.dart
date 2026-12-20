import 'dart:math' as math;

class PrayerTimeEntry {
  final String name;
  final DateTime time;
  const PrayerTimeEntry(this.name, this.time);

  String get formatted12 {
    final h12 = time.hour % 12 == 0 ? 12 : time.hour % 12;
    return '${h12.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

class DamascusPrayerResult {
  final List<PrayerTimeEntry> entries; // الفجر، الظهر، العصر، المغرب، العشاء
  final int nextIndex;
  final Duration timeUntilNext;
  final double progress; // 0..1 between previous and next prayer

  const DamascusPrayerResult({
    required this.entries,
    required this.nextIndex,
    required this.timeUntilNext,
    required this.progress,
  });

  PrayerTimeEntry get nextPrayer => entries[nextIndex];

  String get remainingText {
    final totalMin = timeUntilNext.inMinutes.clamp(1, 1440);
    final h = totalMin ~/ 60;
    final m = totalMin % 60;
    if (h == 0) return '$m د';
    return '$h س $m د';
  }
}

/// Pure offline astronomical calculation for Damascus, Syria (33.5138 N, 36.2765 E, UTC+3).
class DamascusPrayerTimes {
  static const double _lat = 33.5138;
  static const double _lon = 36.2765;
  static const double _tz = 3.0; // Syria UTC+3
  static const double _fajrAngle = 18.0;
  static const double _ishaAngle = 17.0;

  static DamascusPrayerResult calculate(DateTime now) {
    final today = _forDate(now.year, now.month, now.day);
    int nextIdx = -1;
    for (int i = 0; i < today.length; i++) {
      if (today[i].time.isAfter(now)) {
        nextIdx = i;
        break;
      }
    }

    DateTime prevTime;
    DateTime nextTime;
    if (nextIdx == -1) {
      // Next prayer is tomorrow's Fajr
      final tomorrow = _forDate(now.year, now.month, now.day + 1);
      nextIdx = 0;
      prevTime = today.last.time;
      nextTime = tomorrow.first.time;
    } else if (nextIdx == 0) {
      final yesterday = _forDate(now.year, now.month, now.day - 1);
      prevTime = yesterday.last.time;
      nextTime = today[0].time;
    } else {
      prevTime = today[nextIdx - 1].time;
      nextTime = today[nextIdx].time;
    }

    final totalSpan = nextTime.difference(prevTime).inSeconds.clamp(1, 86400);
    final elapsed = now.difference(prevTime).inSeconds.clamp(0, totalSpan);
    final rem = nextTime.difference(now);

    return DamascusPrayerResult(
      entries: today,
      nextIndex: nextIdx,
      timeUntilNext: rem.isNegative ? Duration.zero : rem,
      progress: (elapsed / totalSpan).clamp(0.0, 1.0),
    );
  }

  static List<PrayerTimeEntry> _forDate(int y, int m, int d) {
    final date = DateTime(y, m, d);
    final jd = _julianDay(date.year, date.month, date.day);
    final dDays = jd - 2451545.0;

    final g = _fixAngle(357.529 + 0.98560028 * dDays);
    final q = _fixAngle(280.459 + 0.98564736 * dDays);
    final l = _fixAngle(
      q + 1.915 * _sinD(g) + 0.020 * _sinD(2 * g),
    );
    final e = 23.439 - 0.00000036 * dDays;
    final ra = _fixHour(_atan2D(_cosD(e) * _sinD(l), _cosD(l)) / 15.0);
    final eqT = q / 15.0 - ra;
    final decl = _asinD(_sinD(e) * _sinD(l));

    final dhuhr = 12.0 + _tz - _lon / 15.0 - eqT;
    final fajr = dhuhr - _hourAngle(_fajrAngle, decl);
    final sunset = dhuhr + _hourAngle(0.833, decl);
    final asr = dhuhr + _asrAngle(1.0, decl);
    final maghrib = sunset;
    final isha = dhuhr + _hourAngle(_ishaAngle, decl);

    DateTime toDt(double hours) {
      final norm = _fixHour(hours);
      final h = norm.floor();
      final min = ((norm - h) * 60).round();
      if (min == 60) return DateTime(date.year, date.month, date.day, (h + 1) % 24, 0);
      return DateTime(date.year, date.month, date.day, h, min);
    }

    return [
      PrayerTimeEntry('الفجر', toDt(fajr)),
      PrayerTimeEntry('الظهر', toDt(dhuhr)),
      PrayerTimeEntry('العصر', toDt(asr)),
      PrayerTimeEntry('المغرب', toDt(maghrib)),
      PrayerTimeEntry('العشاء', toDt(isha)),
    ];
  }

  static double _hourAngle(double angle, double decl) {
    final num = -_sinD(angle) - _sinD(_lat) * _sinD(decl);
    final den = _cosD(_lat) * _cosD(decl);
    final cosH = (num / den).clamp(-1.0, 1.0);
    return _acosD(cosH) / 15.0;
  }

  static double _asrAngle(double factor, double decl) {
    final a = _acotD(factor + _tanD((_lat - decl).abs()));
    return _hourAngle(-a, decl);
  }

  static double _julianDay(int y, int m, int d) {
    if (m <= 2) {
      y -= 1;
      m += 12;
    }
    final a = (y / 100).floor();
    final b = 2 - a + (a / 4).floor();
    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        d +
        b -
        1524.5;
  }

  static double _degToRad(double d) => d * math.pi / 180.0;
  static double _radToDeg(double r) => r * 180.0 / math.pi;
  static double _sinD(double d) => math.sin(_degToRad(d));
  static double _cosD(double d) => math.cos(_degToRad(d));
  static double _tanD(double d) => math.tan(_degToRad(d));
  static double _asinD(double x) => _radToDeg(math.asin(x.clamp(-1.0, 1.0)));
  static double _acosD(double x) => _radToDeg(math.acos(x.clamp(-1.0, 1.0)));
  static double _atan2D(double y, double x) => _radToDeg(math.atan2(y, x));
  static double _acotD(double x) => _radToDeg(math.atan(1.0 / x));
  static double _fixAngle(double a) => a - 360.0 * (a / 360.0).floor();
  static double _fixHour(double h) => h - 24.0 * (h / 24.0).floor();
}
