import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../domain/text_utils.dart';
import '../../shared/app.dart';
import '../../shared/location.dart';
import '../../domain/barcode.dart';
import '../scan/scan_page.dart';
import '../voice/voice_input.dart';
import 'product_page.dart';
import 'product_picker.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

/// إضافة منتج جديد مع أول سعر، أو تعديل بيانات منتج موجود.
class ProductFormPage extends StatefulWidget {
  const ProductFormPage(
      {super.key,
      this.barcode,
      this.product,
      this.name,
      this.price,
      this.store,
      this.storeCode,
      this.analyzedPhoto,
      this.categoryName,
      this.fromLabel = false});
  final String? barcode;

  /// قيم مقروءة من بطاقة الرف يراجعها المستخدم قبل الحفظ.
  final String? name;
  final double? price;
  final String? store;
  final bool fromLabel;

  /// اسم تصنيف محفوظ ذُكر بالصوت.
  final String? categoryName;

  /// مسار الصورة التي حُللت، وتُقترح صورةً للمنتج الجديد.
  final String? analyzedPhoto;

  /// كود داخلي يُربط بالمتجر المختار عند الحفظ.
  final String? storeCode;
  final Product? product;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name ?? widget.name);
  late final _barcode = TextEditingController(text: widget.product?.barcode ?? widget.barcode);
  late final _description = TextEditingController(text: widget.product?.description);
  late final _price = TextEditingController(
      text: widget.price == null ? '' : formatAmount(widget.price!));
  late final _store = TextEditingController(text: widget.store);
  final _storeFocus = FocusNode();
  late final _categories = db.watchCategories();
  late int? _category = widget.product?.categoryId;
  late String? _photo = widget.product?.photo;
  List<String> _stores = const [];
  bool _saving = false;
  bool _photoSuggested = false;

  bool get _isNew => widget.product == null;

  @override
  void initState() {
    super.initState();
    if (_isNew) _loadStores();
    if (widget.categoryName != null) _selectCategory(widget.categoryName!);
    if (widget.analyzedPhoto != null) _suggestPhoto(widget.analyzedPhoto!);
  }

  Future<void> _selectCategory(String name) async {
    final found = (await db.watchCategories().first).where((c) => c.name == name).firstOrNull;
    if (found != null && mounted) setState(() => _category = found.id);
  }

  Future<void> _speak() async {
    final said = await listenToSpeech(context, example: tr('حليب المراعي بستة ريال من بنده', 'Almarai milk for 6 riyals from Panda'));
    if (said == null) return;
    final spoken = await understand(said);
    if (!mounted) return;
    if (spoken.name.isNotEmpty) _name.text = spoken.name;
    if (spoken.price != null) _price.text = formatAmount(spoken.price!);
    if (spoken.store != null) _store.text = spoken.store!;
    if (spoken.category != null) await _selectCategory(spoken.category!);
  }

  Future<void> _suggestPhoto(String path) async {
    final photo = await saveAnalyzedPhoto(path);
    if (photo == null) return;
    // المستخدم خرج أو اختار صورة أخرى قبل انتهاء التجهيز.
    if (!mounted || _photo != null) return deletePhoto(photo);
    setState(() {
      _photo = photo;
      _photoSuggested = true;
    });
  }

  Future<void> _editPhoto() async {
    final edited = await editPhoto(_photo!);
    if (edited != null && mounted) _setPhoto(edited);
  }

  void _setPhoto(String? photo) {
    // الصورة المحفوظة لمنتج موجود لا تتغير قبل الحفظ.
    if (_photo != widget.product?.photo) deletePhoto(_photo);
    setState(() {
      _photo = photo;
      _photoSuggested = false;
    });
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
    for (final c in [_name, _barcode, _description, _price, _store]) {
      c.dispose();
    }
    _storeFocus.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code =
        await Navigator.push(context, MaterialPageRoute<ScannedCode>(builder: (_) => const ScanPage()));
    if (code == null || !mounted) return;
    if (code.isGlobal) {
      _barcode.text = code.value;
    } else {
      showMessage(context, tr('هذا كود داخلي للمتجر. صوّر الباركود الموجود على المنتج نفسه.', 'This is the store\'s internal code. Scan the barcode on the product itself.'));
    }
  }

  /// المنتج محفوظ من قبل لكن الكود المقروء جديد عليه.
  Future<void> _useSaved() async {
    final all = await db.watchProducts(country.currency).first;
    if (!mounted) return;
    if (all.isEmpty) return showMessage(context, tr('لا توجد منتجات محفوظة بعد', 'No saved products yet'));
    final id = await pickProduct(context, [for (final s in all) s.product]);
    if (id == null) return;
    if (widget.barcode != null) await db.fillBarcode(id, widget.barcode!);
    if (!mounted) return;
    Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
            builder: (_) => ProductPage(id,
                price: parsePrice(_price.text),
                store: widget.store,
                storeCode: widget.storeCode,
                analyzedPhoto: widget.analyzedPhoto)));
  }

  String get _hint {
    if (widget.fromLabel) return tr('راجع البيانات المقروءة من البطاقة وصححها قبل الحفظ.', 'Check the details read from the label and correct them before saving.');
    if (widget.storeCode != null) {
      return tr('هذا كود داخلي للمتجر، وسيتعرف عليه التطبيق في المتجر نفسه بعد الحفظ.', 'This is the store\'s internal code. After saving, the app will recognise it in the same store.');
    }
    return tr('صوّر المنتج واكتب سعره ليتعرف عليه التطبيق المرة القادمة.', 'Take a photo of the product and enter its price, so the app recognises it next time.');
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final name = _name.text.trim();
    final code = westernDigits(_barcode.text.trim());
    final barcode = code.isEmpty ? null : code;
    final text = _description.text.trim();
    final description = text.isEmpty ? null : text;
    final navigator = Navigator.of(context);
    try {
      if (_isNew) {
        final id = await db.addProduct(
          name: name,
          barcode: barcode,
          categoryId: _category,
          photo: _photo,
          description: description,
          amount: parsePrice(_price.text)!,
          currency: country.currency,
          store: _store.text.trim(),
          storeCode: widget.storeCode,
        );
        navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => ProductPage(id)));
      } else {
        final old = widget.product!;
        await db.updateProduct(old.id,
            name: name,
            barcode: barcode,
            categoryId: _category,
            photo: _photo,
            description: description);
        if (old.photo != null && old.photo != _photo) {
          await db.replacePhoto(old.id, old.photo!, null);
          await deletePhoto(old.photo);
        }
        navigator.pop();
      }
    } on DuplicateBarcode {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, tr('هذا الباركود مسجل لمنتج آخر', 'This barcode belongs to another product'));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: AppTitle(_isNew ? tr('منتج جديد', 'New product') : tr('تعديل المنتج', 'Edit product'))),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_isNew &&
                  (widget.fromLabel || widget.barcode != null || widget.storeCode != null))
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: Text(tr('هذا المنتج غير مسجل', 'This product is not saved')),
                        subtitle: Text(_hint),
                      ),
                      TextButton(
                          onPressed: _useSaved, child: Text(tr('هو منتج محفوظ عندي، اختره', 'I already saved this product, choose it'))),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Center(child: SavedPhoto(_photo, size: 160)),
              PhotoButtons(
                cameraLabel: tr('صوّر المنتج', 'Photograph product'),
                onPhoto: _setPhoto,
              ),
              if (_photo != null)
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: _editPhoto,
                      icon: const Icon(Icons.crop),
                      label: Text(tr('قص الصورة', 'Crop photo')),
                    ),
                    TextButton.icon(
                      onPressed: () => _setPhoto(null),
                      icon: const Icon(Icons.hide_image_outlined),
                      label: Text(tr('إزالة الصورة', 'Remove photo')),
                    ),
                  ],
                ),
              if (_photoSuggested)
                Text(
                  tr('هذه هي الصورة التي حللها التطبيق. اتركها إذا كان المنتج ظاهرًا فيها، أو قصها أو أزلها.', 'This is the photo the app analysed. Keep it if the product is visible in it, or crop or remove it.'),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 8),
              if (_isNew) ...[
                OutlinedButton.icon(
                  onPressed: _speak,
                  icon: const Icon(Icons.mic),
                  label: Text(tr('املأ البيانات بالصوت', 'Fill in by voice')),
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: tr('اسم المنتج', 'Product name')),
                validator: (v) => v!.trim().isEmpty ? tr('اكتب اسم المنتج', 'Enter the product name') : null,
              ),
              const SizedBox(height: 16),
              StreamBuilder(
                stream: _categories,
                builder: (_, snapshot) => !snapshot.hasData
                    ? const SizedBox(height: 56)
                    : DropdownButtonFormField<int?>(isExpanded: true, 
                        key: ValueKey(_category),
                        initialValue: _category,
                        decoration: InputDecoration(labelText: tr('التصنيف', 'Category')),
                        items: [
                          DropdownMenuItem(value: null, child: Text(tr('غير مصنف', 'Uncategorized'))),
                          for (final c in snapshot.data!)
                            DropdownMenuItem(value: c.id, child: Text(categoryLabel(c.name))),
                        ],
                        onChanged: (v) => _category = v,
                      ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _barcode,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: tr('الباركود (اختياري)', 'Barcode (optional)'),
                  suffixIcon: IconButton(
                    tooltip: tr('صوّر الباركود', 'Scan barcode'),
                    icon: const Icon(Icons.qr_code_scanner),
                    onPressed: _scan,
                  ),
                ),
              ),
              if (_isNew) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration:
                      InputDecoration(labelText: tr('السعر', 'Price'), suffixText: country.currencyName),
                  validator: (v) => parsePrice(v!) == null ? tr('اكتب سعرًا صحيحًا', 'Enter a valid price') : null,
                ),
                const SizedBox(height: 16),
                StoreField(controller: _store, focusNode: _storeFocus, stores: _stores),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _description,
                minLines: 2,
                maxLines: 5,
                decoration: InputDecoration(
                    labelText: tr('شرح المنتج (اختياري)', 'Product description (optional)'), alignLabelWithHint: true),
              ),
              const SizedBox(height: 24),
              FilledButton(onPressed: _saving ? null : _save, child: Text(tr('حفظ', 'Save'))),
            ],
          ),
        ),
      );
}
