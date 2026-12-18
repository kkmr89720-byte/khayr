import 'package:flutter/material.dart';

import '../core/config.dart';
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

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppConfig.gold,
        title: const Text('الأذكار'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: cats.map((c) {
                final active = c == _cat;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      selected: active,
                      label: Text(
                        c,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      selectedColor: AppConfig.gold,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : null,
                        fontSize: 12,
                      ),
                      onSelected: (_) => setState(() => _cat = c),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: items.length,
              itemBuilder: (_, i) {
                final it = items[i];
                final key = '${_cat}_$i';
                final target = (it['target'] as int?) ?? 1;
                final cur = _counts[key] ?? 0;
                final done = cur >= target;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      if (cur < target) setState(() => _counts[key] = cur + 1);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                (it['title'] ?? '').toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: done
                                      ? AppConfig.attPresent
                                      : AppConfig.gold,
                                  borderRadius: BorderRadius.circular(12),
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
                          const SizedBox(height: 8),
                          Text(
                            (it['text'] ?? '').toString(),
                            style: const TextStyle(fontSize: 15, height: 1.7),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
