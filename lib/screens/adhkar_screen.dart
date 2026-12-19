import 'package:flutter/material.dart';

import '../core/ku_glass.dart';
import '../data/static_data.dart';

/// Standalone page (kept for direct navigation).
class AdhkarScreen extends StatelessWidget {
  const AdhkarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return KuBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('الأذكار'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: const [AdhkarPanel()],
        ),
      ),
    );
  }
}

/// Adhkar categories + counters, embedded in the home screen.
class AdhkarPanel extends StatefulWidget {
  const AdhkarPanel({super.key});

  @override
  State<AdhkarPanel> createState() => _AdhkarPanelState();
}

class _AdhkarPanelState extends State<AdhkarPanel> {
  static const _all = 'الكل';
  String _cat = _all;
  final Map<String, int> _counts = {};
  final Set<String> _open = {};

  List<MapEntry<String, Map<String, dynamic>>> _items() {
    final out = <MapEntry<String, Map<String, dynamic>>>[];
    StaticData.adhkar.forEach((cat, list) {
      if (_cat != _all && _cat != cat) return;
      for (int i = 0; i < list.length; i++) {
        out.add(MapEntry('${cat}_$i', list[i]));
      }
    });
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textMain = KuPalette.textMain(isDark);
    final cats = [_all, ...StaticData.adhkar.keys];
    final items = _items();

    return KuGlassCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        children: [
          // Category switch
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: KuPalette.glassChip(isDark),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                for (final c in cats)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _cat = c),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 280),
                        curve: KuPalette.easeSnappy,
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          gradient: c == _cat
                              ? KuPalette.studentGradient()
                              : null,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 280),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: c == _cat ? Colors.white : textMain,
                            ),
                            child: Text(c),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          KuGlassGradientTile(
            gradient: KuPalette.roseGradient,
            shadowColor: KuPalette.btnRoseB,
            radius: 18,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
            onTap: () => setState(() {
              for (final e in items) {
                _counts.remove(e.key);
              }
            }),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.refresh_rounded, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text(
                  'تصفير جميع الأذكار',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < items.length; i++)
            KuReveal(
              key: ValueKey('${_cat}_${items[i].key}'),
              stagger: i > 8 ? 8 : i,
              child: _DhikrCard(
                title: (items[i].value['title'] ?? '').toString(),
                text: (items[i].value['text'] ?? '').toString(),
                target: (items[i].value['target'] as int?) ?? 1,
                count: _counts[items[i].key] ?? 0,
                gold: i.isOdd,
                open: _open.contains(items[i].key),
                onToggle: () => setState(() {
                  final k = items[i].key;
                  if (!_open.remove(k)) _open.add(k);
                }),
                onCount: () => setState(() {
                  final k = items[i].key;
                  final target = (items[i].value['target'] as int?) ?? 1;
                  final cur = _counts[k] ?? 0;
                  if (cur < target) _counts[k] = cur + 1;
                }),
              ),
            ),
        ],
      ),
    );
  }
}

class _DhikrCard extends StatelessWidget {
  final String title;
  final String text;
  final int target;
  final int count;
  final bool gold;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onCount;

  const _DhikrCard({
    required this.title,
    required this.text,
    required this.target,
    required this.count,
    required this.gold,
    required this.open,
    required this.onToggle,
    required this.onCount,
  });

  @override
  Widget build(BuildContext context) {
    final done = count >= target;
    final fill = target <= 0 ? 0.0 : (count / target).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: KuGlassGradientTile(
        gradient: gold ? KuPalette.goldGradient : KuPalette.studentGradient(),
        shadowColor: gold ? KuPalette.btnGoldB : KuPalette.btnStudentB,
        radius: 20,
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        onTap: onToggle,
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: onCount,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: KuPalette.easeSnappy,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: done
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      '$count / $target',
                      style: TextStyle(
                        color: done
                            ? (gold
                                  ? KuPalette.btnGoldB
                                  : KuPalette.btnStudentB)
                            : Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedRotation(
                  turns: open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 280),
                  curve: KuPalette.easeSnappy,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.4),
                      ),
                    ),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: fill),
              duration: const Duration(milliseconds: 420),
              curve: KuPalette.easeSnappy,
              builder: (context, v, _) => ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 6,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: Colors.white.withValues(alpha: 0.26)),
                      FractionallySizedBox(
                        alignment: Alignment.centerRight,
                        widthFactor: v,
                        child: ColoredBox(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 320),
              curve: KuPalette.easeSnappy,
              alignment: Alignment.topCenter,
              child: open
                  ? Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: SizedBox(
                        width: double.infinity,
                        child: Text(
                          text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            height: 1.8,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}
