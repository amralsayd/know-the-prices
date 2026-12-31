import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../domain/countries.dart';
import '../domain/text_utils.dart';
import 'database.dart';

const _app = 'know-the-prices';
const _format = 1;

/// الملف ليس من التطبيق أو تالف.
class InvalidFile implements Exception {}

/// الملف من نسخة أحدث من التطبيق.
class NewerFile implements Exception {}

class TransferFile {
  const TransferFile(this.data, this.photos);
  final Map<String, dynamic> data;
  final Map<String, Uint8List> photos;

  bool get isBackup => data['backup'] == true;
  int get productCount => (data['products'] as List).length;
  int get priceCount => (data['prices'] as List).length;
}

class ImportResult {
  const ImportResult(this.newProducts, this.newPrices);
  final int newProducts;
  final int newPrices;
}

int _seconds(DateTime d) => d.millisecondsSinceEpoch ~/ 1000;
DateTime _date(Object? seconds) => DateTime.fromMillisecondsSinceEpoch((seconds as int) * 1000);

/// يجهز ملفًا فيه البيانات والصور.
/// دون [productIds] تكون نسخة احتياطية كاملة، ومعها ملف مشاركة دون الملف الشخصي ومواقع المتاجر.
Future<Uint8List> exportFile(AppDatabase d, Directory photosDir, {Set<int>? productIds}) async {
  final backup = productIds == null;
  bool has(int id) => backup || productIds.contains(id);

  final products = [for (final x in await d.select(d.products).get()) if (has(x.id)) x];
  final prices = [for (final x in await d.select(d.prices).get()) if (has(x.productId)) x];
  final codes = [for (final x in await d.select(d.storeCodes).get()) if (has(x.productId)) x];
  final gallery = [for (final x in await d.select(d.productPhotos).get()) if (has(x.productId)) x];
  final links = [
    for (final x in await d.select(d.productLinks).get())
      if (has(x.productId) && has(x.linkedId)) x,
  ];
  final usedStores = {
    for (final x in prices) x.storeId,
    for (final x in codes) x.storeId,
    for (final x in gallery) ?x.storeId,
  };
  final stores = [
    for (final x in await d.allStores()) if (backup || usedStores.contains(x.id)) x,
  ];
  final categories = await d.watchCategories().first;
  final categoryNames = {for (final c in categories) c.id: c.name};
  final profile = backup ? await d.watchProfile().first : null;

  final json = jsonEncode({
    'app': _app,
    'format': _format,
    'backup': backup,
    if (profile != null)
      'profile': {
        'country': profile.country,
        'name': profile.name,
        'ageGroup': profile.ageGroup,
        'email': profile.email,
      },
    'categories': [
      for (final c in categories)
        if (backup || products.any((x) => x.categoryId == c.id)) c.name,
    ],
    'stores': [
      for (final s in stores)
        {
          'id': s.id,
          'name': s.name,
          'photo': s.photo,
          if (backup) 'latitude': s.latitude,
          if (backup) 'longitude': s.longitude,
        },
    ],
    'products': [
      for (final x in products)
        {
          'id': x.id,
          'name': x.name,
          'barcode': x.barcode,
          'category': categoryNames[x.categoryId],
          'photo': x.photo,
          'description': x.description,
          'updatedAt': _seconds(x.updatedAt),
        },
    ],
    'links': [
      for (final l in links) {'a': l.productId, 'b': l.linkedId, 'kind': l.kind.name},
    ],
    'codes': [
      for (final c in codes) {'store': c.storeId, 'code': c.code, 'product': c.productId},
    ],
    'photos': [
      for (final g in gallery)
        {
          'photo': g.photo,
          'product': g.productId,
          'store': g.storeId,
          'createdAt': _seconds(g.createdAt),
        },
    ],
    'prices': [
      for (final x in prices)
        {
          'product': x.productId,
          'store': x.storeId,
          'amount': x.amount,
          'currency': x.currency,
          'at': _seconds(x.createdAt),
        },
    ],
  });
  final names = {
    for (final x in products) ?x.photo,
    for (final g in gallery) g.photo,
    for (final s in stores) ?s.photo,
  };
  return _zip(json, names, photosDir.path);
}

// دالة مستقلة حتى لا تنتقل قاعدة البيانات مع الدالة الداخلية إلى العملية المنفصلة.
Future<Uint8List> _zip(String json, Set<String> names, String dir) => Isolate.run(() {
      final archive = Archive()..add(ArchiveFile.bytes('data.json', utf8.encode(json)));
      for (final name in names) {
        final file = File(p.join(dir, name));
        if (file.existsSync()) archive.add(ArchiveFile.bytes('photos/$name', file.readAsBytesSync()));
      }
      return ZipEncoder().encodeBytes(archive);
    });

final _photoName = RegExp(r'^[0-9]+\.jpg$');

Future<TransferFile> readTransferFile(Uint8List bytes) async {
  final TransferFile file;
  try {
    file = await Isolate.run(() {
      final archive = ZipDecoder().decodeBytes(bytes);
      final data = jsonDecode(utf8.decode(archive.find('data.json')!.readBytes()!));
      return TransferFile(data as Map<String, dynamic>, {
        // الاسم يُستخدم لكتابة ملف، فلا نقبل إلا أسماء صور التطبيق.
        for (final f in archive)
          if (f.isFile &&
              f.name.startsWith('photos/') &&
              _photoName.hasMatch(f.name.substring(7)))
            f.name.substring(7): f.readBytes()!,
      });
    });
    if (file.data['app'] != _app) throw InvalidFile();
    if ((file.data['format'] as int) > _format) throw NewerFile();
    // يتأكد من وجود القوائم قبل عرض محتوى الملف.
    file.productCount;
    file.priceCount;
  } on NewerFile {
    rethrow;
  } catch (_) {
    throw InvalidFile();
  }
  return file;
}

/// يدمج محتوى الملف مع الموجود. لا يحذف شيئًا ولا يغيّر قيمة موجودة، ولا يكرر سعرًا.
Future<ImportResult> importFile(AppDatabase d, Directory photosDir, TransferFile file) async {
  final written = <File>[];
  try {
    for (final MapEntry(key: name, value: bytes) in file.photos.entries) {
      final target = File(p.join(photosDir.path, name));
      if (await target.exists()) continue;
      written.add(target);
      await target.writeAsBytes(bytes);
    }
    return await d.transaction(() => _merge(d, file));
  } catch (e) {
    for (final f in written) {
      if (await f.exists()) await f.delete();
    }
    // قيمة ناقصة أو من نوع خاطئ داخل الملف.
    if (e is TypeError || e is ArgumentError) throw InvalidFile();
    rethrow;
  }
}

Future<ImportResult> _merge(AppDatabase d, TransferFile file) async {
  List<Map<String, dynamic>> rows(String key) =>
      (file.data[key] as List? ?? const []).cast<Map<String, dynamic>>();
  String? photo(Object? name) => file.photos.containsKey(name) ? name as String : null;

  final categories = {
    for (final c in await d.watchCategories().first) normalizeArabic(c.name): c.id,
  };
  for (final name in (file.data['categories'] as List? ?? const []).cast<String>()) {
    final key = normalizeArabic(name);
    if (categories.containsKey(key)) continue;
    await d.addCategory(name);
    categories[key] =
        (await (d.select(d.categories)..where((c) => c.name.equals(name))).getSingle()).id;
  }

  final savedStores = {for (final s in await d.allStores()) normalizeArabic(s.name): s};
  final storeIds = <int, int>{};
  for (final s in rows('stores')) {
    final name = s['name'] as String;
    final latitude = (s['latitude'] as num?)?.toDouble();
    final longitude = (s['longitude'] as num?)?.toDouble();
    final saved = savedStores[normalizeArabic(name)];
    if (saved == null) {
      storeIds[s['id'] as int] = await d.into(d.stores).insert(StoresCompanion.insert(
          name: name,
          photo: Value(photo(s['photo'])),
          latitude: Value(latitude),
          longitude: Value(longitude)));
      continue;
    }
    storeIds[s['id'] as int] = saved.id;
    await (d.update(d.stores)..where((x) => x.id.equals(saved.id))).write(StoresCompanion(
      photo: Value(saved.photo ?? photo(s['photo'])),
      latitude: Value(saved.latitude ?? latitude),
      longitude: Value(saved.latitude == null ? longitude : saved.longitude),
    ));
  }

  // كل منتج محفوظ يقابل منتجًا واحدًا من الملف: بالباركود أولًا، ثم بالاسم إذا لم يختلف الباركود.
  final free = await d.select(d.products).get();
  final products = rows('products');
  final matches = <int, Product>{};
  void match(bool Function(Product saved, Map<String, dynamic> row) same) {
    for (final row in products) {
      if (matches.containsKey(row['id'])) continue;
      final found = free.where((s) => same(s, row)).firstOrNull;
      if (found == null) continue;
      matches[row['id'] as int] = found;
      free.remove(found);
    }
  }

  // كود UPC من 12 رقمًا هو نفسه EAN-13 بصفر في أوله.
  String? code(Object? barcode) {
    final value = barcode as String?;
    return value != null && value.length == 12 ? '0$value' : value;
  }

  match((s, row) => s.barcode != null && code(s.barcode) == code(row['barcode']));
  match((s, row) =>
      (s.barcode == null || row['barcode'] == null) &&
      normalizeArabic(s.name) == normalizeArabic(row['name'] as String));

  final productIds = <int, int>{};
  for (final row in products) {
    final saved = matches[row['id']];
    final category =
        row['category'] == null ? null : categories[normalizeArabic(row['category'] as String)];
    final updatedAt = _date(row['updatedAt']);
    final mainPhoto = photo(row['photo']);
    if (saved == null) {
      productIds[row['id'] as int] = await d.into(d.products).insert(ProductsCompanion.insert(
          name: row['name'] as String,
          barcode: Value(row['barcode'] as String?),
          categoryId: Value(category),
          photo: Value(mainPhoto),
          description: Value(row['description'] as String?),
          updatedAt: updatedAt));
      continue;
    }
    productIds[row['id'] as int] = saved.id;
    await (d.update(d.products)..where((x) => x.id.equals(saved.id))).write(ProductsCompanion(
      barcode: Value(saved.barcode ?? row['barcode'] as String?),
      categoryId: Value(saved.categoryId ?? category),
      photo: Value(saved.photo ?? mainPhoto),
      description: Value(saved.description ?? row['description'] as String?),
      updatedAt: Value(updatedAt.isAfter(saved.updatedAt) ? updatedAt : saved.updatedAt),
    ));
    if (saved.photo != null && mainPhoto != null && saved.photo != mainPhoto) {
      await d.into(d.productPhotos).insert(
          ProductPhotosCompanion.insert(
              photo: mainPhoto, productId: saved.id, createdAt: updatedAt),
          mode: InsertMode.insertOrIgnore);
    }
  }

  for (final g in rows('photos')) {
    final name = photo(g['photo']);
    if (name == null) continue;
    await d.into(d.productPhotos).insert(
        ProductPhotosCompanion.insert(
            photo: name,
            productId: productIds[g['product']]!,
            storeId: Value(storeIds[g['store']]),
            createdAt: _date(g['createdAt'])),
        mode: InsertMode.insertOrIgnore);
  }
  for (final l in rows('links')) {
    final a = productIds[l['a']]!, b = productIds[l['b']]!;
    await d.into(d.productLinks).insert(
        ProductLinksCompanion.insert(
            productId: a < b ? a : b,
            linkedId: a < b ? b : a,
            kind: LinkKind.values.byName(l['kind'] as String)),
        mode: InsertMode.insertOrIgnore);
  }
  for (final c in rows('codes')) {
    await d.into(d.storeCodes).insert(
        StoreCodesCompanion.insert(
            storeId: storeIds[c['store']]!,
            code: c['code'] as String,
            productId: productIds[c['product']]!),
        mode: InsertMode.insertOrIgnore);
  }

  final savedPrices = {
    for (final x in await d.select(d.prices).get())
      (x.productId, x.storeId, x.amount, x.currency, _seconds(x.createdAt)),
  };
  var newPrices = 0;
  for (final x in rows('prices')) {
    final product = productIds[x['product']]!, store = storeIds[x['store']]!;
    final amount = (x['amount'] as num).toDouble();
    final currency = x['currency'] as String;
    if (amount <= 0) throw InvalidFile();
    if (savedPrices.contains((product, store, amount, currency, x['at'] as int))) continue;
    await d.into(d.prices).insert(PricesCompanion.insert(
        productId: product,
        storeId: store,
        amount: amount,
        currency: currency,
        createdAt: _date(x['at'])));
    newPrices++;
  }

  final profile = file.data['profile'] as Map<String, dynamic>?;
  if (profile != null &&
      countries.any((c) => c.code == profile['country']) &&
      await d.watchProfile().first == null) {
    await d.saveProfile(
      country: profile['country'] as String,
      name: profile['name'] as String?,
      ageGroup: profile['ageGroup'] as String?,
      email: profile['email'] as String?,
    );
  }
  return ImportResult(products.length - matches.length, newPrices);
}
