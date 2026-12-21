import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/ku_glass.dart';
import '../core/ku_widgets.dart';
import '../core/prayer_times.dart';

/// Glassify-inspired Home Screen Widget Studio.
/// Lets the user choose theme: شفاف (Transparent) | أبيض/أسود (Light/Dark) | بألوان التطبيق.
class WidgetConfigScreen extends StatefulWidget {
  final String studentName;
  final String todayRecitation;
  final int juzCount;
  final int points;
  final bool isFemale;

  const WidgetConfigScreen({
    super.key,
    this.studentName = 'اسم الطالب',
    this.todayRecitation = 'سورة النبأ (1 – 25)',
    this.juzCount = 0,
    this.points = 0,
    this.isFemale = false,
  });

  @override
  State<WidgetConfigScreen> createState() => _WidgetConfigScreenState();
}

class _WidgetConfigScreenState extends State<WidgetConfigScreen> {
  int _themeIdx = 2; // 0 = شفاف, 1 = أبيض/أسود, 2 = بألوان التطبيق
  int _selectedWidget = 0; // 0 = دفتر الطالب, 1 = أوقات الصلاة, 2 = اقتباسات أذكار
  KuSaveState _saveState = KuSaveState.idle;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final sp = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _themeIdx = sp.getInt('ku_widget_theme') ?? 2;
      _selectedWidget = sp.getInt('ku_widget_type') ?? 0;
    });
  }

  Future<void> _savePrefs() async {
    setState(() => _saveState = KuSaveState.loading);
    final sp = await SharedPreferences.getInstance();
    await sp.setInt('ku_widget_theme', _themeIdx);
    await sp.setInt('ku_widget_type', _selectedWidget);
    if (!mounted) return;
    setState(() => _saveState = KuSaveState.success);
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _saveState = KuSaveState.idle);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = widget.isFemale ? KuPalette.btnRoseA : KuPalette.slateHeader;
    final bg = _themeIdx == 0
        ? accent.withValues(alpha: 0.22)
        : (_themeIdx == 1
              ? (isDark ? const Color(0xFF121417) : Colors.white)
              : accent);
    final fg = _themeIdx == 1 && !isDark ? const Color(0xFF1F2D3D) : Colors.white;
    final subFg = fg.withValues(alpha: 0.78);
    final chipBg = _themeIdx == 1 && !isDark
        ? const Color(0xFFEFF3F6)
        : Colors.white.withValues(alpha: 0.16);

    final pt = DamascusPrayerTimes.forDate(DateTime.now());
    final nextInfo = pt.nextPrayer(DateTime.now());

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0E1822) : const Color(0xFFECF0F3),
      appBar: AppBar(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'تصميم الويدجت',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        children: [
          KuSlidingTabs(
            labels: const ['دفتر الطالب', 'أوقات الصلاة', 'أذكار'],
            selectedIndex: _selectedWidget,
            onChanged: (i) => setState(() => _selectedWidget = i),
            activeColor: accent,
            trackColor: isDark ? const Color(0xFF1C2B3A) : Colors.white,
            inactiveTextColor: isDark ? Colors.white70 : const Color(0xFF334A5E),
          ),
          const SizedBox(height: 14),
          KuSlidingTabs(
            labels: const ['شفاف', 'أبيض / أسود', 'ألوان التطبيق'],
            selectedIndex: _themeIdx,
            onChanged: (i) => setState(() => _themeIdx = i),
            activeColor: accent,
            trackColor: isDark ? const Color(0xFF1C2B3A) : Colors.white,
            inactiveTextColor: isDark ? Colors.white70 : const Color(0xFF334A5E),
            height: 42,
            fontSize: 12.5,
          ),
          const SizedBox(height: 22),

          // Live Preview Card over soft backdrop
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: isDark
                    ? const [Color(0xFF1D3247), Color(0xFF0E1822)]
                    : const [Color(0xFFCBD8E3), Color(0xFFE5DFD5)],
              ),
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(20),
                border: _themeIdx == 0
                    ? Border.all(color: Colors.white.withValues(alpha: 0.45))
                    : null,
              ),
              child: _selectedWidget == 0
                  ? _buildStudentNotebookWidget(fg, subFg, chipBg)
                  : (_selectedWidget == 1
                        ? _buildPrayerWidget(pt, nextInfo, fg, subFg, chipBg)
                        : _buildDhikrWidget(fg, subFg)),
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: KuSaveButton(
              label: 'حفظ إعدادات الويدجت',
              state: _saveState,
              onPressed: _savePrefs,
              color: accent,
              minWidth: 210,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentNotebookWidget(Color fg, Color subFg, Color chipBg) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: chipBg,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            widget.studentName,
            textAlign: TextAlign.center,
            style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: chipBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('تسميع اليوم', style: TextStyle(color: subFg, fontSize: 12)),
              Text(
                widget.todayRecitation,
                style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _miniStatBox('عدد الأجزاء', '${widget.juzCount} / 30', fg, subFg, chipBg),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _miniStatBox('عدد النقاط', '${widget.points}', fg, subFg, chipBg),
            ),
          ],
        ),
      ],
    );
  }

  Widget _miniStatBox(String lbl, String val, Color fg, Color subFg, Color chipBg) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: chipBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(val, style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(lbl, style: TextStyle(color: subFg, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildPrayerWidget(
    DamascusPrayerTimes pt,
    NextPrayerInfo next,
    Color fg,
    Color subFg,
    Color chipBg,
  ) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('دمشق', style: TextStyle(color: subFg, fontSize: 12)),
                Text(
                  next.formattedRemaining(),
                  style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            Text(
              next.name,
              style: TextStyle(color: fg, fontSize: 28, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final e in [
              ('الفجر', pt.fajr),
              ('الظهر', pt.dhuhr),
              ('العصر', pt.asr),
              ('المغرب', pt.maghrib),
              ('العشاء', pt.isha),
            ])
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: e.$1 == next.name ? chipBg : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Text(e.$1, style: TextStyle(color: subFg, fontSize: 10.5)),
                      Text(
                        DamascusPrayerTimes.formatHm(e.$2),
                        style: TextStyle(color: fg, fontSize: 10.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildDhikrWidget(Color fg, Color subFg) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        children: [
          Text(
            'بِسْمِ اللَّهِ الَّذِي لَا يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الْأَرْضِ وَلَا فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: fg,
              fontSize: 15.5,
              height: 1.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text('— أذكار الصباح والمساء —', style: TextStyle(color: subFg, fontSize: 11.5)),
        ],
      ),
    );
  }
}
