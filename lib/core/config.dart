import 'package:flutter/material.dart';

class AppConfig {
  static const String appName = 'جمعية خير أمة';
  static const String appSubtitle = 'لتحفيظ القرآن الكريم';

  // Connected to the locked-down Supabase backend (SECURITY DEFINER RPCs only)
  static const String supabaseUrl = 'https://qnzmgybtysahnlfzhozz.supabase.co';
  static const String supabasePublishableKey =
      'sb_publishable_6bIOMApXiu-l74eYXRkjSw_qTPZHFlg';

  // Official palette (Male Blue + Gold, Female Rose)
  static const Color primaryBlue = Color(0xFF19548A);
  static const Color lightBlue = Color(0xFF4383AC);
  static const Color deepNavy = Color(0xFF0D2238);
  static const Color darkSurface = Color(0xFF102A43);
  static const Color gold = Color(0xFF9A7336);
  static const Color lightGold = Color(0xFFC8A46B);
  static const Color femaleRose = Color(0xFF8C3B52);
  static const Color femaleRoseLight = Color(0xFFA84E68);

  // Attendance grid colors (Green strictly inside attendance grid)
  static const Color attPresent = Color(0xFF16A34A);
  static const Color attExcused = Color(0xFFD97706);
  static const Color attAbsent = Color(0xFFDC2626);
  static const Color attUnmarkedLight = Color(0xFFE2E8F0);
  static const Color attUnmarkedDark = Color(0xFF28415A);

  static const List<String> arabicWeekdays = [
    'الأحد',
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
  ];

  static String formatSafeUrl(String raw) {
    final u = raw.trim();
    if (u.startsWith('https://') ||
        u.startsWith('http://') ||
        u.startsWith('tel:') ||
        u.startsWith('mailto:')) {
      return u;
    }
    return '';
  }
}
