import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../domain/barcode.dart';
import '../../domain/text_utils.dart';
import '../../shared/app.dart';
import '../about/about_page.dart';
import '../categories/categories_page.dart';
import '../photo_search/photo_search_page.dart';
import '../scan/scan_page.dart';
import '../shelf_label/label_page.dart';
import '../settings/settings_page.dart';
import '../stores/stores_page.dart';
import '../transfer/transfer_page.dart';
import '../voice/voice_input.dart';
import '../voice/voice_result_page.dart';
import 'product_form_page.dart';
import 'code_lookup.dart';
import 'product_page.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

/// تصفية «غير مصنف»، لأن null تعني كل التصنيفات.
const _uncategorized = -1;

class _ProductsPageState extends State<ProductsPage> {
  late final _products = db.watchProducts(country.currency);
  late final _categories = db.watchCategories();
  final _search = TextEditingController();
  int? _category;

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _scan() async {
    final code =
        await Navigator.push(context, MaterialPageRoute<ScannedCode>(builder: (_) => const ScanPage()));
    if (code == null || !mounted) return;
    final page = await pageForCode(context, code);
    if (page != null && mounted) _open(page);
  }

  /// الجملة التي فيها سعر تفتح التسجيل، واسم المنتج وحده بحث.
  Future<void> _speak() async {
    final said = await listenToSpeech(context, example: tr('حليب المراعي، أو: حليب المراعي بستة ريال من بنده', 'Almarai milk, or: Almarai milk for 6 riyals from Panda'));
    if (said == null) return;
    final spoken = await understand(said);
    if (!mounted) return;
    final all = await db.watchProducts(country.currency).first;
    final categories = await _categories.first;
    if (!mounted) return;
    String words(ProductSummary s) => '${s.product.name} ${s.product.description ?? ''}';
    // كلمة سُمعت خطأ لا تجد شيئًا في البحث العادي، فنعرض الأقرب نطقًا.
    if (spoken.price == null && all.any((s) => matchesSearch(words(s), spoken.name))) {
      setState(() {
        _search.text = spoken.name;
        _category = categories.where((c) => c.name == spoken.category).firstOrNull?.id;
      });
      return;
    }
    final scores = {for (final s in all) s: searchScore(words(s), spoken.name)};
    final matches = scores.keys.where((s) => scores[s]! >= 0.5).toList()
      ..sort((a, b) => scores[b]!.compareTo(scores[a]!));
    _open(VoiceResultPage(spoken: spoken, matches: matches.take(5).toList()));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(ProductSummary s) {
    final inCategory = _category == null ||
        (_category == _uncategorized
            ? s.product.categoryId == null
            : s.product.categoryId == _category);
    return inCategory &&
        matchesSearch('${s.product.name}\n${s.product.description ?? ''}', _search.text);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: AppTitle(tr('اعرف سعرها', 'Know the Prices')),
          actions: [
            IconButton(
              tooltip: tr('صوّر بطاقة السعر', 'Scan price label'),
              icon: const Icon(Icons.document_scanner_outlined),
              onPressed: () => _open(const LabelPage()),
            ),
            IconButton(
              tooltip: tr('البحث بصورة المنتج', 'Search by photo'),
              icon: const Icon(Icons.image_search),
              onPressed: () => _open(const PhotoSearchPage()),
            ),
            IconButton(
              tooltip: tr('إضافة منتج يدويًا', 'Add product manually'),
              icon: const Icon(Icons.add),
              onPressed: () => _open(const ProductFormPage()),
            ),
            PopupMenuButton<Widget>(
              onSelected: _open,
              itemBuilder: (_) => [
                PopupMenuItem(value: CategoriesPage(), child: Text(tr('التصنيفات', 'Categories'))),
                PopupMenuItem(value: StoresPage(), child: Text(tr('المتاجر', 'Stores'))),
                PopupMenuItem(value: TransferPage(), child: Text(tr('النسخ والمشاركة', 'Backup and sharing'))),
                PopupMenuItem(value: const SettingsPage(), child: Text(tr('الإعدادات', 'Settings'))),
                PopupMenuItem(value: AboutPage(), child: Text(tr('عن التطبيق', 'About'))),
              ],
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _scan,
          icon: const Icon(Icons.qr_code_scanner),
          label: Text(tr('صوّر الباركود', 'Scan barcode')),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: tr('ابحث باسم المنتج أو شرحه', 'Search by product name or description'),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_search.text.isNotEmpty)
                        IconButton(
                          tooltip: tr('مسح', 'Clear'),
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(_search.clear),
                        ),
                      IconButton(
                        tooltip: tr('بحث أو إضافة بالصوت', 'Search or add by voice'),
                        icon: const Icon(Icons.mic),
                        onPressed: _speak,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            StreamBuilder(
              stream: _categories,
              builder: (_, snapshot) {
                final list = snapshot.data ?? const <ProductCategory>[];
                // التصنيف المختار حُذف.
                if (snapshot.hasData &&
                    _category != null &&
                    _category != _uncategorized &&
                    list.every((c) => c.id != _category)) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) setState(() => _category = null);
                  });
                }
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      for (final (id, name) in [
                        (null, tr('الكل', 'All')),
                        for (final c in list) (c.id, categoryLabel(c.name)),
                        (_uncategorized, tr('غير مصنف', 'Uncategorized')),
                      ])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Text(name),
                            selected: _category == id,
                            onSelected: (_) => setState(() => _category = id),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
            Expanded(
              child: StreamBuilder(
                stream: _products,
                builder: (_, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final items = snapshot.data!.where(_matches).toList();
                  if (items.isEmpty) {
                    return Center(
                      child: Text(snapshot.data!.isEmpty
                          ? tr('لا توجد منتجات بعد. صوّر باركود أول منتج.', 'No products yet. Scan the barcode of your first product.')
                          : tr('لا توجد نتائج', 'No results')),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: items.length,
                    itemBuilder: (_, i) => _ProductTile(items[i], _open),
                  );
                },
              ),
            ),
          ],
        ),
      );
}

class _ProductTile extends StatelessWidget {
  const _ProductTile(this.item, this.open);
  final ProductSummary item;
  final void Function(Widget) open;

  @override
  Widget build(BuildContext context) {
    final p = item.product;
    return ListTile(
      leading: SavedPhoto(p.photo, size: 56),
      title: Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text(tr('${item.category ?? 'غير مصنف'}\nآخر تحديث ${formatDate(p.updatedAt)}', '${categoryLabel(item.category ?? 'Uncategorized')}\nUpdated ${formatDate(p.updatedAt)}')),
      isThreeLine: true,
      trailing: item.min == null
          ? Text(tr('لا يوجد سعر', 'No price'))
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(tr('الأقل ${formatAmount(item.min!)}', 'Low ${formatAmount(item.min!)}'),
                    style: const TextStyle(color: Color(0xFF1B7F3B), fontWeight: FontWeight.bold)),
                Text(tr('الأعلى ${formatAmount(item.max!)}', 'High ${formatAmount(item.max!)}')),
              ],
            ),
      onTap: () => open(ProductPage(p.id)),
    );
  }
}
