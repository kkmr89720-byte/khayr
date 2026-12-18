import 'package:flutter/material.dart';

import '../core/ku_glass.dart';
import '../data/static_data.dart';

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  String _cat = 'الصباح';
  final Map<String, int> _counts = {};

  @override
  Widget build(BuildContext context) {
    final cats = StaticData.adhkar.keys.toList();
    final items = StaticData.adhkar[_cat] ?? [];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textMain = KuPalette.textMain(isDark);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: KuBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              // Floating Glass Header
              KuReveal(
                stagger: 0,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: KuGlassCard(
                    radius: 20,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        KuSquircleBtn(
                          icon: Icons.arrow_back_rounded,
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'الأذكار',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const KuStatusPill(
                          text: 'تسبيح يومي',
                          accent: KuPalette.btnGoldB,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Glass Category Pills
              KuReveal(
                stagger: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: cats.map((c) {
                      final active = c == _cat;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: active
                              ? KuGlassGradientTile(
                                  gradient: KuPalette.goldGradient,
                                  shadowColor: KuPalette.btnGoldB,
                                  radius: 14,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 6,
                                  ),
                                  onTap: () => setState(() => _cat = c),
                                  child: Center(
                                    child: Text(
                                      c,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                )
                              : KuGlassCard(
                                  radius: 14,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 6,
                                  ),
                                  onTap: () => setState(() => _cat = c),
                                  child: Center(
                                    child: Text(
                                      c,
                                      style: TextStyle(
                                        color: textMain,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              // Animated Glass Dhikr Cards
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final it = items[i];
                    final key = '${_cat}_$i';
                    final target = (it['target'] as int?) ?? 1;
                    final cur = _counts[key] ?? 0;
                    final done = cur >= target;

                    return KuReveal(
                      stagger: 2 + i,
                      child: KuGlassCard(
                        radius: 22,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(16),
                        onTap: () {
                          if (cur < target) {
                            setState(() => _counts[key] = cur + 1);
                          }
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    (it['title'] ?? '').toString(),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                      color: textMain,
                                    ),
                                  ),
                                ),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 240),
                                  curve: KuPalette.easeSnappy,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: done
                                        ? KuPalette.studentGradient()
                                        : KuPalette.goldGradient,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '$cur / $target',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              (it['text'] ?? '').toString(),
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.75,
                                color: textMain,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
