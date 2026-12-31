import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain/text_utils.dart';
import '../../shared/app.dart';
import '../addons/addon.dart';
import '../addons/addon_sheet.dart';
import '../products/product_form_page.dart';
import '../products/product_page.dart';
import '../shelf_label/label_reader.dart';
import 'photo_search.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

/// البحث عن منتج محفوظ بصورته، أو بصورته في مجلة إعلانات.
class PhotoSearchPage extends StatefulWidget {
  const PhotoSearchPage({super.key});

  @override
  State<PhotoSearchPage> createState() => _PhotoSearchPageState();
}

class _PhotoSearchPageState extends State<PhotoSearchPage> {
  late final _categories = db.watchCategories();
  int? _category;
  String? _photo;

  /// الصورة قبل القص، لاختيار منتج آخر من صفحة المجلة نفسها.
  String? _original;
  final _store = TextEditingController();
  final _storeFocus = FocusNode();
  List<String> _stores = const [];
  String? _status;
  PhotoResult? _results;

  @override
  void initState() {
    super.initState();
    // تجهيز النماذج أثناء التصوير، والخطأ يظهر عند البحث.
    if (photoAddon.isReady) loadPhotoModel().ignore();
    loadOcrEngine().ignore();
    db.allStores().then((stores) {
      if (mounted) setState(() => _stores = [for (final s in stores) s.name]);
    });
  }

  @override
  void dispose() {
    _store.dispose();
    _storeFocus.dispose();
    super.dispose();
  }

  bool _asked = false;

  /// يُسأل المستخدم مرة في كل زيارة، والرفض لا يمنع البحث بالنص.
  Future<void> _offerAddon() async {
    if (_asked) return;
    _asked = true;
    await ensureAddon(context, photoAddon);
    if (mounted) setState(() {});
  }

  Future<void> _pick(ImageSource source) async {
    await _offerAddon();
    try {
      // صفحة المجلة فيها منتجات صغيرة كثيرة، فنحتفظ بدقة عالية قبل القص.
      final file = await ImagePicker().pickImage(source: source, maxWidth: 4000, maxHeight: 4000);
      if (file == null || !mounted) return;
      _original = file.path;
      await _select();
    } catch (e) {
      debugPrint('photo pick failed: $e');
      if (mounted) showMessage(context, tr('تعذر التقاط الصورة. تأكد من السماح باستخدام الكاميرا.', 'Could not take the photo. Make sure the camera is allowed.'));
    }
  }

  Future<void> _select() async {
    final cropped =
        await cropPhoto(_original!, title: tr('حدد المنتج وسعره', 'Select the product and its price'), maxSize: 1600);
    if (cropped == null || !mounted) return;
    _photo = cropped;
    await _search();
  }

  Future<void> _search() async {
    final photo = _photo;
    if (photo == null || _status != null) return;
    setState(() {
      _results = null;
      _status = tr('جارٍ البحث…', 'Searching…');
    });
    try {
      final all = await db.watchProducts(country.currency).first;
      final results = await searchByPhoto(
        photo,
        [
          for (final s in all)
            if (_category == null || s.product.categoryId == _category) s,
        ],
        onProgress: (done, total) {
          if (!mounted) return;
          setState(() => _status =
              done < total ? tr('تجهيز صور منتجاتك لأول مرة: $done من $total', 'Preparing your product photos for the first time: $done of $total') : tr('جارٍ البحث…', 'Searching…'));
        },
      );
      if (mounted) setState(() => _results = results);
    } catch (e, stack) {
      debugPrint('photo search failed: $e\n$stack');
      if (mounted) showMessage(context, tr('حدث خطأ أثناء البحث. حاول مرة أخرى.', 'Something went wrong while searching. Try again.'));
    } finally {
      if (mounted) setState(() => _status = null);
    }
  }

  /// يُقرأ عند الفتح لأن المستخدم قد يكتبه بعد ظهور النتائج.
  String? get _storeName => _store.text.trim().isEmpty ? null : _store.text.trim();

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final results = _results?.products;
    final info = _results?.info;
    final busy = _status != null;
    return Scaffold(
      appBar: AppBar(title: AppTitle(tr('البحث بصورة المنتج', 'Search by photo'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            tr('صوّر المنتج أو صفحة من مجلة إعلانات، ثم حدد بالإطار منتجًا واحدًا مع اسمه وسعره. '
            'البحث داخل منتجاتك المحفوظة.', 'Take a photo of the product or a flyer page, then frame a single product with its name and price. The search covers your saved products.'),
          ),
          if (!photoAddon.isReady)
            Card(
              margin: const EdgeInsets.only(top: 12),
              child: ListTile(
                leading: const Icon(Icons.download),
                title: Text(tr('البحث الآن بالنص المكتوب في الصورة فقط', 'Currently searching only by the text written in the photo')),
                subtitle: Text(tr('للبحث بشكل المنتج حمّل ${megabytes(photoAddon.bytes)}', 'To search by product look, download ${megabytes(photoAddon.bytes)}')),
                onTap: () {
                  _asked = false;
                  _offerAddon();
                },
              ),
            ),
          const SizedBox(height: 16),
          StreamBuilder(
            stream: _categories,
            builder: (_, snapshot) => !snapshot.hasData
                ? const SizedBox(height: 56)
                : DropdownButtonFormField<int?>(isExpanded: true, 
                    initialValue: _category,
                    decoration: InputDecoration(labelText: tr('البحث في', 'Search in')),
                    items: [
                      DropdownMenuItem(value: null, child: Text(tr('كل التصنيفات', 'All categories'))),
                      for (final c in snapshot.data!)
                        DropdownMenuItem(value: c.id, child: Text(categoryLabel(c.name))),
                    ],
                    onChanged: busy
                        ? null
                        : (v) {
                            _category = v;
                            _search();
                          },
                  ),
          ),
          const SizedBox(height: 16),
          StoreField(
              controller: _store,
              focusNode: _storeFocus,
              stores: _stores,
              label: tr('متجر المجلة أو الصورة (اختياري)', 'Store of the flyer or photo (optional)')),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: busy ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera),
                  label: Text(tr('صوّر', 'Take photo')),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: busy ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library),
                  label: Text(tr('من المعرض', 'From gallery')),
                ),
              ),
            ],
          ),
          if (_photo != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Image.file(File(_photo!), height: 160, cacheHeight: 480),
            ),
          if (_original != null && !busy)
            TextButton.icon(
              onPressed: _select,
              icon: const Icon(Icons.crop),
              label: Text(tr('حدد منتجًا آخر من الصورة نفسها', 'Select another product from the same photo')),
            ),
          if (busy) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 8),
            Text(_status!, textAlign: TextAlign.center),
          ],
          if (results != null) ...[
            const SizedBox(height: 24),
            if (info!.name != null || info.price != null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.text_snippet_outlined),
                  title: Text(info.name ?? tr('الاسم غير واضح', 'Name is unclear')),
                  subtitle: Text(info.price == null
                      ? tr('السعر غير واضح، اكتبه بنفسك', 'Price is unclear, type it yourself')
                      : tr('السعر المقروء ${formatAmount(info.price!)}، راجعه قبل الحفظ', 'Price read: ${formatAmount(info.price!)}. Check it before saving')),
                ),
              ),
            Text(results.isEmpty ? tr('لا توجد منتجات مشابهة محفوظة', 'No similar saved products') : tr('أقرب المنتجات، اختر الصحيح', 'Closest products, choose the right one'),
                style: Theme.of(context).textTheme.titleMedium),
            for (final s in results)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: SavedPhoto(s.product.photo, size: 56),
                title: Text(s.product.name),
                subtitle: Text(
                    s.min == null ? tr('لا يوجد سعر', 'No price') : tr('أرخص سعر ${formatAmount(s.min!)}', 'Lowest price ${formatAmount(s.min!)}')),
                onTap: () => _open(ProductPage(s.product.id,
                    price: info.price, store: _storeName, analyzedPhoto: _photo)),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _open(ProductFormPage(
                  name: info.name,
                  price: info.price,
                  store: _storeName,
                  analyzedPhoto: _photo,
                  fromLabel: info.name != null || info.price != null)),
              icon: const Icon(Icons.add),
              label: Text(tr('ليس بينها، أضفه منتجًا جديدًا', 'None of these, add it as a new product')),
            ),
          ],
        ],
      ),
    );
  }
}
