import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../core/ku_glass.dart';
import '../core/ku_widgets.dart';
import '../core/models.dart';

/// Displays an offline shareable Infographic PNG card (`RepaintBoundary` -> PNG)
/// for either a single circle's leaders or the top 5 students across all circles.
class KuInfographicDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final List<_RankRow> rows;
  final Color accent;

  const KuInfographicDialog({
    super.key,
    required this.title,
    required this.subtitle,
    required this.rows,
    required this.accent,
  });

  static Future<void> showCircleTop(
    BuildContext context, {
    required CircleModel circle,
    required bool isYearly,
  }) {
    final sorted = [...circle.students]..sort((a, b) => b.points.compareTo(a.points));
    final top = sorted.take(10).toList();
    final rows = top.map((st) {
      final totalPages = st.recitations.fold<num>(
        0,
        (acc, r) => acc + (r.pages ?? 0),
      );
      final totalDays = st.attendance.length;
      final presentDays = st.attendance.values
          .where((v) => v == 'h' || v == 'ح' || v == 'present')
          .length;
      final commitPct = totalDays == 0 ? 0 : ((presentDays * 100) / totalDays).round();
      final juzDone = st.completedJuz.isNotEmpty ? st.completedJuz.length : st.juzCount;
      final hifzPct = ((juzDone / 30) * 100).round().clamp(0, 100);
      return _RankRow(
        name: st.name,
        circleName: circle.name,
        hifzPct: hifzPct,
        juzCount: juzDone,
        commitPct: commitPct,
        pages: totalPages,
        points: st.points,
      );
    }).toList();

    return showDialog(
      context: context,
      builder: (_) => KuInfographicDialog(
        title: 'أوائل حلقة ${circle.name}',
        subtitle: isYearly ? 'التقرير السنوي' : 'التقرير الشهري',
        rows: rows,
        accent: circle.isFemale ? KuPalette.btnRoseA : KuPalette.slateHeader,
      ),
    );
  }

  static Future<void> showTop5Global(
    BuildContext context, {
    required List<CircleModel> circles,
    required bool isYearly,
  }) {
    final all = <_RankRow>[];
    for (final c in circles) {
      for (final st in c.students) {
        final totalPages = st.recitations.fold<num>(
          0,
          (acc, r) => acc + (r.pages ?? 0),
        );
        final totalDays = st.attendance.length;
        final presentDays = st.attendance.values
            .where((v) => v == 'h' || v == 'ح' || v == 'present')
            .length;
        final commitPct = totalDays == 0 ? 0 : ((presentDays * 100) / totalDays).round();
        final juzDone = st.completedJuz.isNotEmpty ? st.completedJuz.length : st.juzCount;
        final hifzPct = ((juzDone / 30) * 100).round().clamp(0, 100);
        all.add(
          _RankRow(
            name: st.name,
            circleName: c.name,
            hifzPct: hifzPct,
            juzCount: juzDone,
            commitPct: commitPct,
            pages: totalPages,
            points: st.points,
          ),
        );
      }
    }
    all.sort((a, b) => b.points.compareTo(a.points));
    return showDialog(
      context: context,
      builder: (_) => KuInfographicDialog(
        title: 'أفضل 5 طلاب على مستوى الحلقات',
        subtitle: isYearly ? 'التقرير السنوي' : 'التقرير الشهري',
        rows: all.take(5).toList(),
        accent: KuPalette.slateHeader,
      ),
    );
  }

  @override
  State<KuInfographicDialog> createState() => _KuInfographicDialogState();
}

class _RankRow {
  final String name;
  final String circleName;
  final int hifzPct;
  final int juzCount;
  final int commitPct;
  final num pages;
  final int points;

  const _RankRow({
    required this.name,
    required this.circleName,
    required this.hifzPct,
    required this.juzCount,
    required this.commitPct,
    required this.pages,
    required this.points,
  });
}

class _KuInfographicDialogState extends State<KuInfographicDialog> {
  final GlobalKey _captureKey = GlobalKey();
  KuSaveState _saveState = KuSaveState.idle;
  String? _statusMsg;

  Future<void> _exportPng() async {
    setState(() {
      _saveState = KuSaveState.loading;
      _statusMsg = null;
    });
    try {
      final boundary =
          _captureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('تعذر التقاط الصورة');
      final img = await boundary.toImage(pixelRatio: 2.5);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw Exception('تعذر تحويل الصورة إلى PNG');
      if (!mounted) return;
      setState(() {
        _saveState = KuSaveState.success;
        _statusMsg =
            'تم تجهيز صورة الإنفوجرافيك (${(data.lengthInBytes / 1024).round()} KB)';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saveState = KuSaveState.idle;
        _statusMsg = 'خطأ: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(14),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 680),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF3F6F9),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: RepaintBoundary(
                    key: _captureKey,
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: widget.accent,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'جمعية خير أمة لتحفيظ القرآن الكريم',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                widget.subtitle,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (widget.rows.isEmpty)
                            const Padding(
                              padding: EdgeInsets.all(20),
                              child: Text(
                                'لا توجد بيانات طلاب حالياً',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white),
                              ),
                            )
                          else
                            for (int i = 0; i < widget.rows.length; i++)
                              _buildRankCard(i + 1, widget.rows[i]),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_statusMsg != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    _statusMsg!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2E526B),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    KuSaveButton(
                      label: 'تصدير صورة PNG',
                      state: _saveState,
                      onPressed: _exportPng,
                      color: widget.accent,
                      minWidth: 165,
                    ),
                    const SizedBox(width: 10),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('إغلاق'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRankCard(int rank, _RankRow r) {
    final pagesTxt = r.pages == r.pages.roundToDouble()
        ? r.pages.toInt().toString()
        : r.pages.toStringAsFixed(1);
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: widget.accent.withValues(alpha: 0.14),
            child: Text(
              '$rank',
              style: TextStyle(
                color: widget.accent,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: Color(0xFF1F2D3D),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'حفظ ${r.hifzPct}% · ${r.juzCount} جزء · التزام ${r.commitPct}% · $pagesTxt ص',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF526476),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: widget.accent,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              '${r.points}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
