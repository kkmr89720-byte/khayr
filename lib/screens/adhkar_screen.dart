import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/ku_glass.dart';
import '../core/ku_widgets.dart';
import '../data/static_data.dart';
import 'tasbeeh_screen.dart';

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

/// Adhkar categories + full-card tap counters + liquid pill tabs.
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
  final Map<String, GlobalKey> _itemKeys = {};

  GlobalKey _keyFor(String k) => _itemKeys.putIfAbsent(k, () => GlobalKey());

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
    final activeIdx = cats.indexOf(_cat).clamp(0, cats.length - 1);

    int doneCount = 0;
    for (final e in items) {
      final target = (e.value['target'] as int?) ?? 1;
      if ((_counts[e.key] ?? 0) >= target) doneCount++;
    }

    return KuGlassCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        children: [
          // Sliding liquid pill category tabs (الكل / صباح / مساء)
          _LiquidTabs(
            labels: cats,
            activeIndex: activeIdx,
            isDark: isDark,
            textMain: textMain,
            onChanged: (i) => setState(() => _cat = cats[i]),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Text(
                  'اضغط في أي مكان على البطاقة للعد',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: KuPalette.textMuted(isDark),
                  ),
                ),
                const Spacer(),
                KuStatusPill(
                  text: 'المكتمل: $doneCount / ${items.length}',
                  accent: KuPalette.btnStudentB,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: KuGlassGradientTile(
                  gradient: KuPalette.roseGradient,
                  shadowColor: KuPalette.btnRoseB,
                  radius: 18,
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
                  onTap: () => setState(() {
                    for (final e in items) {
                      _counts.remove(e.key);
                    }
                  }),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.refresh_rounded, color: Colors.white, size: 17),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'تصفير الكل',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: KuGlassGradientTile(
                  gradient: KuPalette.goldGradient,
                  shadowColor: KuPalette.btnGoldB,
                  radius: 18,
                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
                  onTap: () => Navigator.push(
                    context,
                    kuGlassRoute(TasbeehScreen(isDark: isDark)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      KuMasbahaIcon(size: 18, color: Colors.white),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'المسبحة الإلكترونية',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: KuPalette.easeSnappy,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.03),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: Column(
              key: ValueKey('cat_$_cat'),
              children: [
                for (int i = 0; i < items.length; i++)
                  KeyedSubtree(
                    key: _keyFor(items[i].key),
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
                      onCount: () {
                        final k = items[i].key;
                        final target = (items[i].value['target'] as int?) ?? 1;
                        final cur = _counts[k] ?? 0;
                        // First tap expands the dhikr text so the user reads it
                        if (!_open.contains(k) && cur < target) {
                          HapticFeedback.selectionClick();
                          setState(() => _open.add(k));
                          return;
                        }
                        if (cur < target) {
                          final next = cur + 1;
                          if (next >= target) {
                            HapticFeedback.mediumImpact();
                            String? nextKey;
                            for (int j = i + 1; j < items.length; j++) {
                              final jk = items[j].key;
                              final jt = (items[j].value['target'] as int?) ?? 1;
                              if ((_counts[jk] ?? 0) < jt) {
                                nextKey = jk;
                                break;
                              }
                            }
                            setState(() {
                              _counts[k] = next;
                              _open.remove(k);
                              if (nextKey != null) _open.add(nextKey);
                            });
                            if (nextKey != null) {
                              final nk = nextKey;
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                final ctx = _itemKeys[nk]?.currentContext;
                                if (ctx != null) {
                                  Scrollable.ensureVisible(
                                    ctx,
                                    duration: const Duration(milliseconds: 350),
                                    curve: Curves.easeOutCubic,
                                    alignment: 0.15,
                                  );
                                }
                              });
                            }
                          } else {
                            HapticFeedback.selectionClick();
                            setState(() => _counts[k] = next);
                          }
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LiquidTabs extends StatelessWidget {
  final List<String> labels;
  final int activeIndex;
  final bool isDark;
  final Color textMain;
  final ValueChanged<int> onChanged;

  const _LiquidTabs({
    required this.labels,
    required this.activeIndex,
    required this.isDark,
    required this.textMain,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final count = labels.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth - 8;
        final itemW = count == 0 ? w : w / count;
        return Container(
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: KuPalette.glassChip(isDark),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 360),
                curve: KuPalette.easeSnappy,
                top: 0,
                bottom: 0,
                right: activeIndex * itemW,
                width: itemW,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: KuPalette.studentGradient(),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: KuPalette.btnStudentB.withValues(alpha: 0.32),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  for (int i = 0; i < count; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(i),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 240),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: i == activeIndex ? Colors.white : textMain,
                            ),
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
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
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 240),
        opacity: done ? 0.86 : 1.0,
        child: KuGlassGradientTile(
          gradient: done
              ? KuPalette.studentGradient()
              : (gold ? KuPalette.goldGradient : KuPalette.studentGradient()),
          shadowColor: done
              ? KuPalette.btnStudentB
              : (gold ? KuPalette.btnGoldB : KuPalette.btnStudentB),
          radius: 20,
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          // Full card tap increments counter (+1) anywhere on the card
          onTap: onCount,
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
                  AnimatedContainer(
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (done) ...[
                          Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: KuPalette.btnStudentB,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          '$count / $target',
                          style: TextStyle(
                            color: done ? KuPalette.btnStudentB : Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Dedicated expand/collapse button for reading the full dhikr
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onToggle,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: AnimatedRotation(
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
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: fill),
                duration: const Duration(milliseconds: 360),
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
                            color: Colors.white.withValues(alpha: 0.92),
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
                              height: 1.85,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
