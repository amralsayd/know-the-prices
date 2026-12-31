import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../domain/text_utils.dart';
import '../../shared/app.dart';
import 'transfer_actions.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

class ShareProductsPage extends StatefulWidget {
  const ShareProductsPage({super.key});

  @override
  State<ShareProductsPage> createState() => _ShareProductsPageState();
}

class _ShareProductsPageState extends State<ShareProductsPage> {
  late final _products = db.watchProducts(country.currency);
  final _selected = <int>{};
  String _search = '';
  bool _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    await shareProducts(context, {..._selected});
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _products,
        builder: (context, snapshot) {
          final shown = [
            for (final s in snapshot.data ?? const <ProductSummary>[])
              if (matchesSearch('${s.product.name}\n${categoryLabel(s.category ?? '')}', _search)) s,
          ];
          final ids = {for (final s in shown) s.product.id};
          final all = ids.isNotEmpty && _selected.containsAll(ids);
          return Scaffold(
            appBar: AppBar(title: AppTitle(tr('اختر المنتجات', 'Choose products'))),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  onPressed: _selected.isEmpty || _busy ? null : _share,
                  icon: const Icon(Icons.share),
                  label: Text(_busy ? tr('جارٍ التجهيز…', 'Preparing…') : tr('مشاركة (${_selected.length})', 'Share (${_selected.length})')),
                ),
              ),
            ),
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: InputDecoration(
                        hintText: tr('ابحث بالاسم أو التصنيف', 'Search by name or category'), prefixIcon: Icon(Icons.search)),
                  ),
                ),
                CheckboxListTile(
                  value: all,
                  title: Text(tr('تحديد كل الظاهر', 'Select all shown')),
                  onChanged: ids.isEmpty
                      ? null
                      : (_) => setState(
                          () => all ? _selected.removeAll(ids) : _selected.addAll(ids)),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(
                    children: [
                      for (final s in shown)
                        CheckboxListTile(
                          value: _selected.contains(s.product.id),
                          secondary: SavedPhoto(s.product.photo, size: 48),
                          title: Text(s.product.name),
                          subtitle: Text(s.min == null
                              ? tr('لا يوجد سعر', 'No price')
                              : tr('أرخص سعر ${formatAmount(s.min!)}', 'Lowest price ${formatAmount(s.min!)}')),
                          onChanged: (v) => setState(() => v!
                              ? _selected.add(s.product.id)
                              : _selected.remove(s.product.id)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
}
