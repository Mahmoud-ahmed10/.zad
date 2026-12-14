import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/ui_helpers.dart';
import '../data/duas_data.dart';
import '../services/storage_service.dart';
import '../widgets/common.dart';
import 'ayah_search_screen.dart' show normalizeArabic;
import 'package:get/get.dart';

/// الأدعية: عامة (قرآنية ونبوية) وأدعية المواقف، مع بحث ومفضلة.
class DuasScreen extends StatefulWidget {
  const DuasScreen({super.key});

  @override
  State<DuasScreen> createState() => _DuasScreenState();
}

class _DuasScreenState extends State<DuasScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  final _search = TextEditingController();
  final _fav = <String>{};
  String _q = '';
  DuaGroup? _group; // تصفية أدعية المواقف

  StorageService get _st => Get.find<StorageService>();

  @override
  void initState() {
    super.initState();
    _fav.addAll(_st.prefs.getStringList('fav_duas') ?? []);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  void _toggleFav(String id) {
    setState(() {
      if (!_fav.remove(id)) _fav.add(id);
    });
    _st.prefs.setStringList('fav_duas', _fav.toList());
  }

  bool _match(DuaItem d) {
    if (_q.isEmpty) return true;
    final q = normalizeArabic(_q);
    return normalizeArabic(d.title).contains(q) || normalizeArabic(d.text).contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Scaffold(
      appBar: AppBar(
        title: const Text('الأدعية'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [Tab(text: 'عامة'), Tab(text: 'المواقف'), Tab(text: 'المفضلة')],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'ابحث في الأدعية',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _q.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          setState(() => _q = '');
                        },
                      ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _list(DuasData.all.where((d) => !d.isSituational && _match(d)).toList(), z),
                Column(
                  children: [
                    SizedBox(
                      height: 46,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        children: [
                          _chip('الكل', _group == null, () => setState(() => _group = null), z),
                          for (final g in DuaGroup.values.where((g) => g != DuaGroup.general))
                            _chip(g.label, _group == g, () => setState(() => _group = g), z),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _list(
                          DuasData.all
                              .where((d) => d.isSituational && (_group == null || d.group == _group) && _match(d))
                              .toList(),
                          z),
                    ),
                  ],
                ),
                _list(DuasData.all.where((d) => _fav.contains(d.id) && _match(d)).toList(), z,
                    empty: 'لم تضف أدعية للمفضلة بعد. اضغط النجمة على أي دعاء.'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback onTap, ZColors z) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(label: Text(label), selected: on, onSelected: (_) => onTap()),
    );
  }

  Widget _list(List<DuaItem> items, ZColors z, {String empty = 'لا توجد نتائج.'}) {
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(empty, textAlign: TextAlign.center, style: TextStyle(color: z.subtext)),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
      itemCount: items.length,
      itemBuilder: (ctx, i) => _DuaCard(
        items[i],
        fav: _fav.contains(items[i].id),
        onFav: () => _toggleFav(items[i].id),
      ),
    );
  }
}

class _DuaCard extends StatelessWidget {
  final DuaItem d;
  final bool fav;
  final VoidCallback onFav;
  const _DuaCard(this.d, {required this.fav, required this.onFav});

  @override
  Widget build(BuildContext context) {
    final z = context.z;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ZCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(d.title,
                      style: const TextStyle(
                          color: AppColors.gold, fontWeight: FontWeight.w900, fontSize: 14.5)),
                ),
                IconButton(
                  tooltip: 'المفضلة',
                  visualDensity: VisualDensity.compact,
                  onPressed: onFav,
                  icon: Icon(fav ? Icons.star_rounded : Icons.star_border_rounded,
                      color: fav ? AppColors.gold : z.subtext),
                ),
                IconButton(
                  tooltip: 'نسخ',
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: '${d.text}\n\n— ${d.source}'));
                    toast('تم النسخ', 'نُسخ الدعاء.');
                  },
                  icon: Icon(Icons.copy_rounded, size: 20, color: z.subtext),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              d.text,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: ZTheme.quranStyle(context, size: 20).copyWith(height: 2.0),
            ),
            if (d.note != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.gold.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(d.note!,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, height: 1.7, color: z.subtext)),
              ),
            ],
            const SizedBox(height: 8),
            Text('المصدر: ${d.source}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5, color: z.subtext)),
          ],
        ),
      ),
    );
  }
}
