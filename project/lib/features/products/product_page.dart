import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../domain/countries.dart';
import '../../domain/price_verdict.dart';
import '../../domain/text_utils.dart';
import '../../shared/app.dart';
import '../../shared/location.dart';
import '../transfer/transfer_actions.dart';
import 'linked_products.dart';
import 'price_edit_sheet.dart';
import 'product_form_page.dart';
import 'product_gallery.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

class ProductPage extends StatefulWidget {
  const ProductPage(this.id, 
      {super.key, this.price, this.store, this.storeCode, this.analyzedPhoto});
  final int id;

  /// قيم مقروءة من بطاقة الرف يراجعها المستخدم قبل الحفظ.
  final double? price;
  final String? store;

  /// كود داخلي يُربط بالمتجر المختار عند حفظ السعر.
  final String? storeCode;

  /// مسار الصورة التي حُللت، ويمكن إضافتها للمنتج.
  final String? analyzedPhoto;

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {
  final _form = GlobalKey<FormState>();
  late final _price = TextEditingController(
      text: widget.price == null ? '' : formatAmount(widget.price!));
  late final _store = TextEditingController(text: widget.store);
  final _storeFocus = FocusNode();
  late final _product = db.watchProduct(widget.id);
  late final _prices = db.watchPrices(widget.id);
  List<String> _stores = const [];
  bool _cheapestFirst = true;
  bool _saving = false;
  late String? _analyzedPhoto = widget.analyzedPhoto;

  @override
  void initState() {
    super.initState();
    _loadStores();
  }

  Future<void> _loadStores() async {
    final stores = await db.allStores();
    if (!mounted) return;
    setState(() => _stores = [for (final s in stores) s.name]);
    final suggested = await suggestStore(stores);
    if (mounted && _store.text.isEmpty) _store.text = suggested ?? '';
  }

  @override
  void dispose() {
    _price.dispose();
    _store.dispose();
    _storeFocus.dispose();
    super.dispose();
  }

  Future<void> _savePrice(List<PriceEntry> entries) async {
    if (_saving || !_form.currentState!.validate()) return;
    _saving = true;
    final amount = parsePrice(_price.text)!;
    final result = judgeAgainst(amount, entries, country.currency);
    await db.addPrice(
      productId: widget.id,
      amount: amount,
      currency: country.currency,
      store: _store.text.trim(),
      storeCode: widget.storeCode,
    );
    _saving = false;
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    setState(_price.clear);
    showMessage(context, result == null ? tr('تم حفظ السعر', 'Price saved') : tr('تم حفظ السعر: ${result.verdict.label}', 'Price saved: ${result.verdict.label}'));
    await _loadStores();
  }

  Future<void> _useAnalyzedPhoto({required bool main}) async {
    final path = _analyzedPhoto!;
    setState(() => _analyzedPhoto = null);
    final photo = await saveAnalyzedPhoto(path);
    if (photo == null) return;
    final store = (await db.allStores()).where((s) => s.name == _store.text.trim()).firstOrNull;
    await db.putGalleryPhoto(widget.id, photo, storeId: store?.id);
    if (main) await db.setMainPhoto(widget.id, photo);
  }

  Future<void> _deleteProduct(Product product) async {
    if (!await confirm(context, tr('حذف «${product.name}» وكل أسعاره؟', 'Delete “${product.name}” and all its prices?'), tr('حذف', 'Delete'))) return;
    if (!mounted) return;
    Navigator.pop(context);
    for (final photo in await db.deleteProduct(product.id)) {
      await deletePhoto(photo);
    }
  }

  /// الملف لمن عنده التطبيق، والنص يقرؤه أي شخص.
  Future<void> _share(Product product) async {
    final best = cheapest(await db.watchPrices(product.id).first, country.currency);
    if (!mounted) return;
    await shareProducts(context, {product.id},
        text: best == null
            ? product.name
            : tr('${product.name}: أرخص سعر ${formatAmount(best.price.amount)} '
                '${country.currencyName} في ${best.store} بتاريخ ${formatDate(best.price.createdAt)}', '${product.name}: lowest price ${formatAmount(best.price.amount)} ${country.currencyName} at ${best.store} on ${formatDate(best.price.createdAt)}'));
  }

  Future<void> _deletePrice(PriceEntry e) async {
    if (await confirm(context, tr('حذف السعر ${formatAmount(e.price.amount)} من ${e.store}؟', 'Delete the price ${formatAmount(e.price.amount)} from ${e.store}?'), tr('حذف', 'Delete'))) {
      await db.deletePrice(e.price.id);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _product,
        builder: (context, snapshot) {
          final product = snapshot.data;
          if (product == null) return Scaffold(appBar: AppBar());
          return Scaffold(
            appBar: AppBar(
              title: AppTitle(product.name),
              actions: [
                IconButton(
                  tooltip: tr('مشاركة', 'Share'),
                  icon: const Icon(Icons.share),
                  onPressed: () => _share(product),
                ),
                IconButton(
                  tooltip: tr('تعديل', 'Edit'),
                  icon: const Icon(Icons.edit),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute<void>(builder: (_) => ProductFormPage(product: product))),
                ),
                IconButton(
                  tooltip: tr('حذف', 'Delete'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteProduct(product),
                ),
              ],
            ),
            body: StreamBuilder(
              stream: _prices,
              builder: (_, prices) => !prices.hasData
                  ? const Center(child: CircularProgressIndicator())
                  : _body(product, prices.data!),
            ),
          );
        },
      );

  Widget _body(Product product, List<PriceEntry> entries) {
    final theme = Theme.of(context);
    final best = cheapest(entries, country.currency);
    final current = parsePrice(_price.text);
    final sorted = [...entries];
    if (_cheapestFirst) {
      // أسعار العملة الحالية أولًا، لأن المقارنة بين عملات مختلفة بلا معنى.
      int rank(PriceEntry e) => e.price.currency == country.currency ? 0 : 1;
      sorted.sort((a, b) {
        final byCurrency = rank(a).compareTo(rank(b));
        return byCurrency != 0 ? byCurrency : a.price.amount.compareTo(b.price.amount);
      });
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            SavedPhoto(product.photo, size: 96),
            const SizedBox(width: 16),
            Expanded(
              child: best == null
                  ? Text(tr('لا توجد أسعار مسجلة بعملة ${country.currencyName}', 'No prices recorded in ${country.currencyName}'))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('أرخص سعر مسجل', 'Lowest recorded price')),
                        Text('${formatAmount(best.price.amount)} ${country.currencyName}',
                            style: theme.textTheme.headlineSmall?.copyWith(
                                color: const Color(0xFF1B7F3B), fontWeight: FontWeight.bold)),
                        Text(tr('في ${best.store} بتاريخ ${formatDate(best.price.createdAt)}', 'At ${best.store} on ${formatDate(best.price.createdAt)}')),
                      ],
                    ),
            ),
          ],
        ),
        if (_analyzedPhoto != null)
          Card(
            margin: const EdgeInsets.only(top: 16),
            child: Column(
              children: [
                ListTile(
                  leading: Image.file(File(_analyzedPhoto!),
                      width: 56, height: 56, fit: BoxFit.cover, cacheWidth: 200),
                  title: Text(tr('إضافة الصورة المحللة للمنتج؟', 'Add the analysed photo to the product?')),
                  subtitle: Text(tr('مناسبة إذا كان المنتج ظاهرًا فيها.', 'Useful if the product is visible in it.')),
                ),
                OverflowBar(
                  children: [
                    TextButton(
                      onPressed: () => setState(() => _analyzedPhoto = null),
                      child: Text(tr('لا', 'No')),
                    ),
                    if (product.photo != null)
                      TextButton(
                        onPressed: () => _useAnalyzedPhoto(main: false),
                        child: Text(tr('للمعرض', 'To gallery')),
                      ),
                    TextButton(
                      onPressed: () => _useAnalyzedPhoto(main: true),
                      child: Text(tr('صورة أساسية', 'Main photo')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (product.description != null) ...[
          const SizedBox(height: 16),
          Text(product.description!),
        ],
        const SizedBox(height: 24),
        Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                    labelText: tr('كم سعره أمامك الآن؟', 'What is the price in front of you?'), suffixText: country.currencyName),
                validator: (v) => parsePrice(v!) == null ? tr('اكتب سعرًا صحيحًا', 'Enter a valid price') : null,
              ),
              if (current != null) _VerdictCard(current, entries, best),
              const SizedBox(height: 16),
              StoreField(controller: _store, focusNode: _storeFocus, stores: _stores),
              const SizedBox(height: 16),
              FilledButton(onPressed: () => _savePrice(entries), child: Text(tr('حفظ السعر', 'Save price'))),
            ],
          ),
        ),
        const SizedBox(height: 24),
        ProductGallery(product: product),
        const SizedBox(height: 24),
        LinkedProducts(productId: product.id),
        const SizedBox(height: 24),
        Text(tr('الأسعار المسجلة (${entries.length})', 'Recorded prices (${entries.length})'), style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: true, label: Text(tr('الأرخص', 'Cheapest'))),
            ButtonSegment(value: false, label: Text(tr('الأحدث', 'Newest'))),
          ],
          selected: {_cheapestFirst},
          onSelectionChanged: (v) => setState(() => _cheapestFirst = v.first),
        ),
        for (final e in sorted)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: SavedPhoto(e.storePhoto, size: 40, icon: Icons.storefront),
            title: Text('${formatAmount(e.price.amount)} ${currencyName(e.price.currency)}'),
            subtitle: Text('${e.store}${tr('،', ',')} ${formatDate(e.price.createdAt)}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: tr('تعديل السعر', 'Edit price'),
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () async {
                    await editPrice(context, e, _stores);
                    if (mounted) await _loadStores();
                  },
                ),
                IconButton(
                  tooltip: tr('حذف السعر', 'Delete price'),
                  icon: const Icon(Icons.close),
                  onPressed: () => _deletePrice(e),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _VerdictCard extends StatelessWidget {
  const _VerdictCard(this.amount, this.entries, this.best);
  final double amount;
  final List<PriceEntry> entries;
  final PriceEntry? best;

  @override
  Widget build(BuildContext context) {
    final result = judgeAgainst(amount, entries, country.currency);
    final color = switch (result?.verdict) {
      Verdict.excellent => const Color(0xFF1B7F3B),
      Verdict.low => const Color(0xFF3D7A2A),
      Verdict.fair => const Color(0xFF1F5FA8),
      Verdict.high => const Color(0xFFB04A00),
      Verdict.veryHigh => const Color(0xFFB3261E),
      null => const Color(0xFF5F6368),
    };
    final lines = <String>[];
    if (best != null) {
      final diff = amount - best!.price.amount;
      final text = formatAmount(diff.abs());
      lines.add(diff.abs() < 0.0005
          ? tr('يساوي أرخص سعر مسجل', 'Same as the lowest recorded price')
          : diff > 0
              ? tr('أغلى من أرخص سعر مسجل بـ $text', '$text more than the lowest recorded price')
              : tr('أرخص من كل الأسعار المسجلة بـ $text', '$text less than every recorded price'));
    }
    if (result != null) {
      lines.add(tr('السعر المعتاد ${formatAmount(result.median)}', 'Usual price ${formatAmount(result.median)}'));
      if (result.fewData) lines.add(tr('بيانات قليلة، يصبح الحكم أدق مع تسجيل أسعار أكثر', 'Little data so far. The verdict improves as you record more prices'));
    }
    return Card(
      color: color,
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(result?.verdict.label ?? tr('لا توجد أسعار حديثة للمقارنة', 'No recent prices to compare with'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            for (final l in lines)
              Text(l, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}
