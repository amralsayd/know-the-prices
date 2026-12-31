import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_the_prices/data/database.dart';
import 'package:know_the_prices/data/transfer.dart';
import 'package:know_the_prices/domain/barcode.dart';
import 'package:know_the_prices/domain/countries.dart';
import 'package:know_the_prices/domain/language.dart';
import 'package:know_the_prices/domain/price_verdict.dart';
import 'package:know_the_prices/domain/text_utils.dart';
import 'package:know_the_prices/domain/voice_parser.dart';
import 'package:know_the_prices/features/about/about_page.dart';
import 'package:know_the_prices/features/addons/addon.dart';
import 'package:know_the_prices/features/addons/addon_sheet.dart';
import 'package:know_the_prices/features/about/release_notes.dart';
import 'package:know_the_prices/features/permissions/permissions_page.dart';
import 'package:know_the_prices/features/photo_search/photo_matcher.dart';
import 'package:know_the_prices/features/profile/profile_page.dart';
import 'package:know_the_prices/features/shelf_label/digit_heights.dart';
import 'package:know_the_prices/features/shelf_label/label_parser.dart';
import 'package:know_the_prices/features/shelf_label/ocr_engine.dart';
import 'package:know_the_prices/features/stores/nearby_stores.dart';
import 'package:know_the_prices/main.dart';
import 'package:know_the_prices/shared/app.dart';
import 'package:know_the_prices/shared/app_language.dart';
import 'package:know_the_prices/shared/brand.dart';
import 'package:know_the_prices/shared/location.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('الحكم على السعر عند حدود النسب', () {
    Verdict? v(double p) => judgePrice(p, [90, 100, 110])?.verdict;
    expect(v(80), Verdict.excellent);
    expect(v(94), Verdict.low);
    expect(v(95), Verdict.fair);
    expect(v(105), Verdict.fair);
    expect(v(120), Verdict.high);
    expect(v(121), Verdict.veryHigh);
    expect(judgePrice(10, []), isNull);
  });

  test('قراءة السعر بالأرقام العربية والغربية', () {
    expect(parsePrice('١٢٫٥٠'), 12.5);
    expect(parsePrice('12.5'), 12.5);
    expect(parsePrice('0'), isNull);
    expect(parsePrice('abc'), isNull);
  });

  test('الحفظ والمقارنة وحذف التصنيف', () async {
    final d = AppDatabase(NativeDatabase.memory());
    addTearDown(d.close);
    final category = (await d.watchCategories().first)[1];
    final id = await d.addProduct(
        name: 'حليب', barcode: '628', categoryId: category.id, amount: 6, currency: 'SAR', store: 'بنده');
    await d.addPrice(productId: id, amount: 5, currency: 'SAR', store: 'التميمي');
    await d.addPrice(productId: id, amount: 1, currency: 'KWD', store: 'بنده');
    expect((await d.findByBarcode('628'))!.id, id);
    final best = cheapest(await d.watchPrices(id).first, 'SAR')!;
    expect((best.price.amount, best.store), (5, 'التميمي'));
    await expectLater(
        d.addProduct(name: 'آخر', barcode: '628', amount: 1, currency: 'SAR', store: 'بنده'),
        throwsA(isA<DuplicateBarcode>()));
    // تصحيح سعر قُرئ خطأ، مع بقاء تاريخه.
    await d.addPrice(
        productId: id, amount: 650, currency: 'SAR', store: 'بنده', at: DateTime(2026, 12, 1));
    final wrong =
        (await d.watchPrices(id).first).firstWhere((e) => e.price.amount == 650).price;
    await d.updatePrice(wrong.id, amount: 5.5, store: 'العثيم');
    final fixed = (await d.watchPrices(id).first).firstWhere((e) => e.price.id == wrong.id);
    expect((fixed.price.amount, fixed.store, fixed.price.createdAt),
        (5.5, 'العثيم', DateTime(2026, 12, 1)));
    await d.deleteCategory(category.id);
    final item = (await d.watchProducts('SAR').first).single;
    expect((item.min, item.max, item.category), (5, 6, null));
  });

  test('الترقية من نسخة 0.1 تحافظ على البيانات', () async {
    final d = AppDatabase(NativeDatabase.memory(setup: (raw) {
      raw.execute(File('test/fixtures/schema_v1.sql').readAsStringSync());
      raw.execute('''
        INSERT INTO profiles VALUES (1, 'SA');
        INSERT INTO categories VALUES (1, 'بقالة', 0);
        INSERT INTO stores VALUES (1, 'بنده');
        INSERT INTO products VALUES (1, 'حليب', '628', 1, 'a.jpg', 1798460000);
        INSERT INTO prices VALUES (1, 1, 1, 6.5, 'SAR', 1798460000);
        PRAGMA user_version = 1;
      ''');
    }));
    addTearDown(d.close);
    final item = (await d.watchProducts('SAR').first).single;
    expect((item.product.name, item.product.photo, item.min), ('حليب', 'a.jpg', 6.5));
    expect((await d.watchProfile().first)!.country, 'SA');

    await d.saveStore(id: 1, name: 'بنده العليا', latitude: 24.7, longitude: 46.6);
    expect((await d.watchPrices(1).first).single.store, 'بنده العليا');
    expect(await d.deleteStore(1), isFalse);
    final stores = await d.allStores();
    expect(nearestStore(stores, 24.701, 46.6)?.name, 'بنده العليا');
    expect(nearestStore(stores, 24.8, 46.6), isNull);
    final big = await d.addProduct(
        name: 'حليب كبير', description: 'عبوة عائلية', amount: 11, currency: 'SAR', store: 'بنده');
    await d.linkProducts(big, 1, LinkKind.size);
    await d.linkProducts(1, big, LinkKind.size);
    final fromSmall = (await d.watchLinks(1, 'SAR').first).single;
    final fromBig = (await d.watchLinks(big, 'SAR').first).single;
    expect((fromSmall.product.description, fromSmall.min), ('عبوة عائلية', 11));
    expect((fromBig.product.name, fromBig.min), ('حليب', 6.5));
    await d.deleteProduct(big);
    expect(await d.watchLinks(1, 'SAR').first, isEmpty);

    await d.saveProfile(country: 'SA', name: 'سالم', ageGroup: '25 - 34');
    expect((await d.watchProfile().first)!.name, 'سالم');
  });

  test('التفرقة بين الباركود العالمي والكود الداخلي', () {
    for (final code in ['6287019070345', '6287035160129', '8410104080181', '036000291452', '96385074']) {
      expect(isGlobalBarcode(code), isTrue, reason: code);
    }
    // رقم تحقق خاطئ، وكود ميزان داخلي، وكود قصير، وحروف.
    for (final code in ['6287019070346', '2012345678900', '646293', 'AB12345678901']) {
      expect(isGlobalBarcode(code), isFalse, reason: code);
    }
  });

  test('الكود الداخلي يدل على المنتج بعد حفظه', () async {
    final d = AppDatabase(NativeDatabase.memory());
    addTearDown(d.close);
    final id = await d.addProduct(
        name: 'أرز', amount: 50, currency: 'SAR', store: 'العثيم', storeCode: '646293');
    final match = (await d.findByStoreCode('646293')).single;
    expect((match.product.id, match.store), (id, 'العثيم'));
    await d.fillBarcode(id, '036000291452');
    expect((await d.findByBarcode('0036000291452'))!.id, id);
    await d.deleteProduct(id);
    expect(await d.findByStoreCode('646293'), isEmpty);
  });

  test('حفظ الصورة المحللة للمنتج', () async {
    photosDir = await Directory.systemTemp.createTemp('photos');
    final d = AppDatabase(NativeDatabase.memory());
    addTearDown(d.close);
    addTearDown(() => photosDir.delete(recursive: true));
    final photo = await saveAnalyzedPhoto('test/fixtures/labels/IMG_20261228_155556.jpg');
    expect(File('${photosDir.path}/$photo').lengthSync(), greaterThan(1000));
    final id = await d.addProduct(name: 'سخان', amount: 152, currency: 'SAR', store: 'بنده');
    await d.setMainPhoto(id, photo!);
    expect((await d.watchProduct(id).first)!.photo, photo);
    final store = (await d.allStores()).single;
    await d.putGalleryPhoto(id, 'b.jpg', storeId: store.id);
    await d.setMainPhoto(id, 'b.jpg');
    Future<Map<String, String?>> gallery() async =>
        {for (final g in await d.watchGallery(id).first) g.photo: g.store?.name};
    expect(await gallery(), {photo: null, 'b.jpg': 'بنده'});
    await d.replacePhoto(id, 'b.jpg', 'c.jpg');
    expect((await d.watchProduct(id).first)!.photo, 'c.jpg');
    expect(await gallery(), {photo: null, 'c.jpg': 'بنده'});
    expect(await d.deleteProduct(id), {photo, 'c.jpg'});
  });

  test('ترتيب نتائج البحث بالصورة', () async {
    final d = AppDatabase(NativeDatabase.memory());
    addTearDown(d.close);
    final milk = await d.addProduct(
        name: 'حليب المراعي', photo: 'm.jpg', amount: 6, currency: 'SAR', store: 'بنده');
    final rice = await d.addProduct(
        name: 'أرز بسمتي', photo: 'r.jpg', amount: 50, currency: 'SAR', store: 'بنده');
    await d.putGalleryPhoto(rice, 'r2.jpg');
    expect(await d.allProductPhotos(), {'m.jpg': milk, 'r.jpg': rice, 'r2.jpg': rice});
    await d.savePhotoVector('m.jpg', vectorToBytes(Float32List.fromList([0.6, 0.8])));
    await d.savePhotoVector('r.jpg', vectorToBytes(Float32List.fromList([0, 1])));
    await d.savePhotoVector('r2.jpg', vectorToBytes(Float32List.fromList([1, 0])));
    final photos = await d.allProductPhotos();
    final vectors = await d.photoVectorMap();
    final query = Float32List.fromList([0.8, 0.6]);
    // أفضل صورة لكل منتج هي التي تحسب.
    expect(rankProducts(query, photos, vectors, const {}).first, milk);
    // النص المقروء يرجح عند تقارب الشكل.
    final names = {milk: 'حليب المراعي', rice: 'أرز بسمتي'};
    expect(rankProducts(query, photos, vectors, names, text: 'ارز بسمتى فاخر').first, rice);
    // منتج دون صورة يظهر بنص الإعلان فقط، ولا يظهر دونه.
    final withTea = {...names, 99: 'شاي ليبتون'};
    expect(rankProducts(query, photos, vectors, withTea, text: 'شاي ليبتون 100 كيس'), contains(99));
    expect(rankProducts(query, photos, vectors, withTea, text: 'ارز بسمتي'), isNot(contains(99)));
  });

  group('النسخ والمشاركة', () {
    late Directory from, to;
    late AppDatabase a, b;
    late int milk, rice;
    setUp(() async {
      from = Directory.systemTemp.createTempSync();
      to = Directory.systemTemp.createTempSync();
      a = AppDatabase(NativeDatabase.memory());
      b = AppDatabase(NativeDatabase.memory());
      for (final name in ['1.jpg', '2.jpg']) {
        File('${from.path}/$name').writeAsStringSync(name);
      }
      await a.saveProfile(country: 'SA', name: 'سارة', email: 's@example.com');
      await a.addCategory('قهوة');
      final coffee = (await a.watchCategories().first).last.id;
      await a.saveStore(name: 'بنده', latitude: 24.5, longitude: 46.5);
      milk = await a.addProduct(
          name: 'حليب', barcode: '012345678905', categoryId: coffee, photo: '1.jpg',
          description: 'طازج', amount: 6.5, currency: 'SAR', store: 'بنده', storeCode: '77');
      await a.addPrice(productId: milk, amount: 5, currency: 'SAR', store: 'العثيم');
      await a.putGalleryPhoto(milk, '2.jpg', storeId: (await a.allStores()).last.id);
      rice = await a.addProduct(name: 'أرز', amount: 50, currency: 'SAR', store: 'التميمي');
      await a.linkProducts(milk, rice, LinkKind.other);
    });
    tearDown(() async {
      await a.close();
      await b.close();
      from.deleteSync(recursive: true);
      to.deleteSync(recursive: true);
    });

    test('النسخة الاحتياطية تعود كاملة ولا تتكرر', () async {
      final file = await readTransferFile(await exportFile(a, from));
      expect((file.isBackup, file.productCount, file.priceCount), (true, 2, 3));
      final first = await importFile(b, to, file);
      expect((first.newProducts, first.newPrices), (2, 3));
      // محتوى القاعدتين متطابق، بما فيه الصور والروابط والأكواد والملف الشخصي.
      final (sent, received) = (
        file.data,
        (await readTransferFile(await exportFile(b, to))).data,
      );
      // أرقام المتاجر الداخلية تتغير، فنقارن بأسمائها.
      List<Object?> plain(Map<String, dynamic> data, String key) {
        if (key == 'profile') return [data[key]];
        final names = {for (final s in data['stores'] as List) s['id']: s['name']};
        return [
          for (final row in data[key] as List)
            row is Map && row.containsKey('store') ? {...row, 'store': names[row['store']]} : row,
        ];
      }

      for (final key in ['profile', 'categories', 'links', 'codes', 'photos', 'prices', 'products']) {
        expect(plain(received, key), plain(sent, key), reason: key);
        expect(plain(sent, key), isNotEmpty, reason: key);
      }
      final store = (await b.allStores()).firstWhere((s) => s.name == 'بنده');
      expect((store.latitude, store.longitude), (24.5, 46.5));
      expect(File('${to.path}/2.jpg').readAsStringSync(), '2.jpg');
      final again = await importFile(b, to, file);
      expect((again.newProducts, again.newPrices), (0, 0));
      expect(await b.watchProducts('SAR').first, hasLength(2));
    });

    test('المشاركة تدمج المنتج المختار دون بيانات شخصية', () async {
      await b.setCountry('EG');
      final mine = await b.addProduct(
          name: 'حليبي', barcode: '0012345678905', amount: 7, currency: 'SAR', store: 'بنده');
      final file = await readTransferFile(await exportFile(a, from, productIds: {milk}));
      final text = jsonEncode(file.data);
      expect((file.isBackup, file.productCount), (false, 1));
      for (final secret in ['سارة', 'example.com', '24.5', 'أرز', 'التميمي']) {
        expect(text, isNot(contains(secret)));
      }
      final result = await importFile(b, to, file);
      expect((result.newProducts, result.newPrices), (0, 2));
      final item = (await b.watchProducts('SAR').first).single;
      expect((item.product.id, item.product.name, item.product.description, item.min, item.max),
          (mine, 'حليبي', 'طازج', 5, 7));
      expect((await b.watchProfile().first)!.country, 'EG');
    });

    test('الملف الغريب أو التالف لا يغير شيئًا', () async {
      await expectLater(
          readTransferFile(Uint8List.fromList([1, 2, 3])), throwsA(isA<InvalidFile>()));
      Uint8List zip(Map<String, dynamic> data) => ZipEncoder().encodeBytes(Archive()
        ..add(ArchiveFile.bytes('data.json', utf8.encode(jsonEncode(data))))
        ..add(ArchiveFile.bytes('photos/../9.jpg', [1]))
        ..add(ArchiveFile.bytes('photos/9.jpg', [1])));
      final data = (await readTransferFile(await exportFile(a, from))).data;
      await expectLater(
          readTransferFile(zip({...data, 'format': 2})), throwsA(isA<NewerFile>()));
      (data['prices'] as List).last['amount'] = 'x';
      final broken = await readTransferFile(zip(data));
      expect(broken.photos.keys, ['9.jpg']);
      await expectLater(importFile(b, to, broken), throwsA(isA<InvalidFile>()));
      expect(await b.watchProducts('SAR').first, isEmpty);
      expect(await b.watchProfile().first, isNull);
      expect(to.listSync(), isEmpty);
    });
  });

  test('فهم الجمل المنطوقة', () {
    (String, double?, String?, String?) say(String text) {
      final s = parseSpoken(text,
          findStore: (t) => matchStore(t, ['بنده', 'أسواق العثيم']), categories: defaultCategories);
      return (s.name, s.price, s.store, s.category);
    }

    expect(say('حليب المراعي ستة ريال'), ('حليب المراعي', 6, null, null));
    expect(say('حليب المراعي بستة ريال ونص من بنده'), ('حليب المراعي', 6.5, 'بنده', null));
    expect(say('زيت 2 لتر 35'), ('زيت 2 لتر', 35, null, null));
    expect(say('أرز 5 كيلو بتسعة وثلاثين ريال و 99 هللة في العثيم'),
        ('أرز 5 كيلو', 39.99, 'أسواق العثيم', null));
    expect(say('سجل مكواة بمية وخمسة وعشرين جنيه من محل الأمانة'),
        ('مكواة', 125, 'محل الأمانة', null));
    expect(say('جبنة ٦٫٧٥ ريال'), ('جبنة', 6.75, null, null));
    expect(say('ابحث عن حليب المراعي'), ('حليب المراعي', null, null, null));
    expect(say('كم سعر أرز بسمتي 10 كيلو'), ('أرز بسمتي 10 كيلو', null, null, null));
    expect(say('جبنة قسم ألبان وأجبان'), ('جبنة', null, null, 'ألبان وأجبان'));
    // كلمتان لعدد واحد، وأخطاء محرك الصوت الشائعة كما ظهرت في القياس.
    expect(say('بيض طازج بخمسة عشر ريال'), ('بيض طازج', 15, null, null));
    expect(say('سخان مئة وخمسة عشر ريال'), ('سخان', 115, null, null));
    expect(say('شاي ليبتون بأربعة عشر ريال وخمسة وتسعين هلت؟'), ('شاي ليبتون', 14.95, null, null));
    expect(say('مكرونة قودي بأربعة ريال ونس.'), ('مكرونة قودي', 4.5, null, null));
    expect(say('معجون أسنان بثمانية عشر جوني'), ('معجون أسنان', 18, null, null));
    expect(searchScore('جبنة بوك', 'جبنة بوكا'), 1);
    expect(searchScore('زيت زيتون عافية', 'عصير برتقال'), 0);
    expect(matchesSearch('حليب طازج من المراعي', 'مراعي حليب'), isTrue);
  });

  test('فهم الجمل الإنجليزية', () {
    (String, double?, String?, String?) say(String text) {
      final s = parseSpoken(text,
          findStore: (t) => matchStore(t, ['Panda', 'Al Othaim']),
          categories: ['Dairy and cheese', 'Drinks']);
      return (s.name, s.price, s.store, s.category);
    }

    expect(say('Almarai milk for six and a half riyals from Panda.'),
        ('Almarai milk', 6.5, 'Panda', null));
    expect(say('Add oil 2 liters for twenty-two riyals at Al Othaim'),
        ('oil 2 liters', 22, 'Al Othaim', null));
    expect(say('Rice 5 kg, 39 riyals and 99 halalas'), ('Rice 5 kg', 39.99, null, null));
    expect(say('Cheese six riyals and a half'), ('Cheese', 6.5, null, null));
    expect(say('Cheese SAR 6.75'), ('Cheese', 6.75, null, null));
    expect(say(r'Tea for $3.20'), ('Tea', 3.2, null, null));
    expect(say('Iron one hundred and twenty five pounds from City Shop'),
        ('Iron', 125, 'City Shop', null));
    expect(say('Seven Up for five'), ('Seven Up', 5, null, null));
    expect(say('Seven Up five riyals'), ('Seven Up', 5, null, null));
    expect(say('Search for Almarai milk'), ('Almarai milk', null, null, null));
    expect(say('Cheese category dairy and cheese'), ('Cheese', null, null, 'Dairy and cheese'));
  });

  test('استخراج بيانات البطاقة', () {
    const lines = [
      OcrLine('عرض خاص', 0.9, 200, 20, 200, 90),
      OcrLine('ارز صنوايت 5ك', 0.9, 200, 100, 200, 60),
      OcrLine('39', 0.99, 150, 300, 200, 290),
      OcrLine('.99', 0.97, 320, 360, 120, 170),
      OcrLine('52.99', 0.98, 300, 500, 150, 119),
      OcrLine('Othalm', 0.9, 300, 30, 60, 40),
    ];
    final info = parseLabel(lines, ['بنده', 'أسواق العثيم']);
    expect((info.name, info.price, info.store), ('ارز صنوايت 5ك', 39.99, 'أسواق العثيم'));
    expect(findPrice([const OcrLine('1', 0.51, 0, 0, 90, 240)]), isNull);
    // السعر الكبير لم يُقرأ، فلا نأخذ السعر القديم بدلًا منه.
    expect(
        findPrice(const [OcrLine('', 0, 200, 300, 300, 330), OcrLine('54.00', 1, 100, 100, 150, 85)]),
        isNull);
    expect(visualToLogical('5.4 زرا'), 'ارز 5.4');
  });

  test('الهللات الأصغر تُفصل حتى لو ضاعت نقطتها', () {
    // كل خانة مستطيل: بداية أفقية وعرض وارتفاع، والأرقام داكنة أو فاتحة.
    bool tail(int digits, List<(int, int, int)> bars, {double ink = -1}) {
      final data = Float32List(3 * 100 * 48)..fillRange(0, 3 * 100 * 48, -ink);
      for (final (left, width, height) in bars) {
        for (var i = 0; i < 3 * width * height; i++) {
          final plane = i ~/ (width * height), n = i % (width * height);
          data[plane * 4800 + (6 + n ~/ width) * 100 + left + n % width] = ink;
        }
      }
      return hasSmallTail(data, 100, 90, 48, digits);
    }

    expect(tail(4, [(5, 14, 32), (22, 14, 32), (42, 9, 19), (54, 9, 19)]), isTrue);
    expect(tail(4, [(5, 30, 32), (42, 20, 19)], ink: 1), isTrue, reason: 'خانات ملتصقة');
    expect(tail(4, [(5, 14, 32), (22, 14, 32), (39, 14, 32), (56, 14, 32)]), isFalse);
    expect(tail(3, [(5, 14, 32), (22, 14, 32), (39, 14, 32), (60, 14, 18)]), isFalse,
        reason: 'رمز عملة صغير');
    expect(findPrice(const [OcrLine('2250', 0.98, 0, 0, 223, 149, smallTail: true)])!.value, 22.5);
    expect(findPrice(const [OcrLine('2250', 0.98, 0, 0, 223, 149)])!.value, 2250);
  });

  group('الخصائص الإضافية', () {
    final content = List.generate(1000, (i) => i % 256);
    final addon = Addon(
        title: 'خاصية', purpose: '', fileName: 'x.bin', url: 'https://example.com/x',
        bytes: 1000, sha256: sha256.convert(content).toString(),
        about: '', developer: '', license: '', library: '', links: const []);
    setUp(() => addonsDir = Directory.systemTemp.createTempSync());
    tearDown(() => addonsDir.deleteSync(recursive: true));

    test('التحميل يكمل من حيث توقف ويرفض الملف التالف', () async {
      final ranges = <String?>[];
      http.Client server(List<int> data, {int? stopAt}) => MockClient.streaming((request, _) async {
            final range = request.headers['range'];
            ranges.add(range);
            final from = range == null ? 0 : int.parse(range.split(RegExp('[=-]'))[1]);
            return http.StreamedResponse(
                Stream.value(data.sublist(from, stopAt)), range == null ? 200 : 206);
          });
      await expectLater(
          addon.download(server(content, stopAt: 400), (_) {}), throwsA(isA<IOException>()));
      expect((addon.isReady, addon.partialBytes), (false, 400));
      await addon.download(server(content), (_) {});
      expect(ranges, [null, 'bytes=400-']);
      expect(addon.file.readAsBytesSync(), content);
      await addon.remove();
      await expectLater(addon.download(server(List.filled(1000, 7)), (_) {}),
          throwsA(isA<IOException>()));
      expect((addon.isReady, addon.partialBytes), (false, 0));
    });

    testWidgets('حجم التحميل يظهر قبل البدء والرفض لا يحمّل شيئًا', (tester) async {
      bool? ready;
      await tester.pumpWidget(MaterialApp(
          home: Builder(
              builder: (context) => TextButton(
                  onPressed: () async => ready = await ensureAddon(context, voiceAddon),
                  child: const Text('صوت')))));
      await tester.tap(find.text('صوت'));
      await tester.pumpAndSettle();
      expect(find.text('حجم التحميل: 60 ميجابايت'), findsOneWidget);
      expect(find.text('تحميل (60 ميجابايت)'), findsOneWidget);
      // المصدر والرخصة والروابط ظاهرة قبل الموافقة.
      for (final shown in ['ggml-base-q5_1.bin', voiceAddon.developer, voiceAddon.license]) {
        expect(find.text(shown), findsOneWidget);
      }
      for (final addon in addons) {
        expect(addon.links.first.$2.replaceFirst('/blob/', '/resolve/'), addon.url);
      }
      for (final (label, url) in voiceAddon.links) {
        expect(find.text(label), findsOneWidget);
        expect(find.text(url), findsOneWidget);
      }
      await tester.tap(find.text('ليس الآن'));
      await tester.pumpAndSettle();
      expect(ready, isFalse);
      expect(addonsDir.listSync(), isEmpty);
    });
  });

  test('قراءة متاجر الخريطة', () {
    final stores = parseOverpass('{"elements":[{"lat":1.5,"lon":2,"tags":{"name":"أ"}},'
        '{"center":{"lat":3,"lon":4},"tags":{"name":"B","name:ar":"ب"}},{"lat":1,"lon":1}]}');
    expect([for (final s in stores) (s.name, s.latitude)], [('أ', 1.5), ('ب', 3.0)]);
  });

  testWidgets('صفحة عن التطبيق تعرض النسخة الحالية وتحديثاتها', (tester) async {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(r'^version: ([^+\s]+)', multiLine: true).firstMatch(pubspec)![1]!;
    expect(releases.first.version, version, reason: 'أضف تحديثات النسخة إلى release_notes.dart');
    PackageInfo.setMockInitialValues(
        appName: '',
        packageName: '',
        version: version,
        buildNumber: '1',
        buildSignature: '',
        installTime: DateTime(2026, 12, 1),
        updateTime: DateTime(2026, 12, 5));
    await tester.pumpWidget(const MaterialApp(home: AboutPage()));
    await tester.pumpAndSettle();
    expect(find.text(version), findsOneWidget);
    expect(find.text('5/12/2026'), findsOneWidget);
    expect(find.text('1/12/2026'), findsOneWidget);
    expect(find.text(releases.first.changes.first), findsOneWidget);
  });

  testWidgets('صفحة الصلاحيات تعرض الحالة وتمنح وتحيل الإزالة للإعدادات', (tester) async {
    // أرقام المكتبة: الكاميرا 1 والميكروفون 7، والحالة 0 مرفوضة و1 ممنوحة.
    final status = {1: 1};
    var settings = 0;
    const channel = MethodChannel('flutter.baseflow.com/permissions/methods');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'checkPermissionStatus':
          return status[call.arguments] ?? 0;
        case 'requestPermissions':
          return {for (final id in call.arguments as List) id: status[id as int] = 1};
        case 'openAppSettings':
          settings++;
          return true;
      }
      return null;
    });
    await tester.pumpWidget(const MaterialApp(home: PermissionsPage()));
    await tester.pumpAndSettle();
    expect(find.text('الكاميرا: مسموحة'), findsOneWidget);
    expect(find.text('الميكروفون: غير مسموحة'), findsOneWidget);
    await tester.tap(find.text('الميكروفون: غير مسموحة'));
    await tester.pumpAndSettle();
    expect(find.text('الميكروفون: مسموحة'), findsOneWidget);
    await tester.tap(find.text('الكاميرا: مسموحة'));
    await tester.pumpAndSettle();
    expect(settings, 0);
    await tester.tap(find.text('فتح الإعدادات'));
    await tester.pumpAndSettle();
    expect(settings, 1);
    // العودة من الإعدادات بعد الإزالة تحدّث الحالة.
    status[1] = 0;
    for (final state in [
      AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, //
      AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('الكاميرا: غير مسموحة'), findsOneWidget);
  });

  testWidgets('فئة عمرية محذوفة تُعرض غير محدد ولا توقف الصفحة', (tester) async {
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    await tester.runAsync(() => db.saveProfile(country: 'SA', name: 'سالم', ageGroup: 'أقل من 18'));
    await tester.pumpWidget(const MaterialApp(home: ProfilePage()));
    // القراءة من قاعدة البيانات تتم خارج وقت الاختبار.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
    expect(find.text('سالم'), findsOneWidget);
    expect(find.text('غير محدد'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
  });

  testWidgets('السيناريو: اختيار الدولة ثم إضافة منتج ثم الحكم على سعر جديد', (tester) async {
    photosDir = Directory.systemTemp;
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
    // شريط تنقل بارتفاع 48 أسفل الشاشة، ولا يجوز أن يغطي أي زر.
    tester.view.padding = tester.view.viewPadding =
        FakeViewPadding(bottom: 48 * tester.view.devicePixelRatio);
    addTearDown(tester.view.reset);
    final limit = tester.view.physicalSize.height / tester.view.devicePixelRatio - 48;
    await tester.pumpWidget(const KnowThePricesApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('السعودية'));
    await tester.tap(find.text('السعودية'));
    await tester.pumpAndSettle();

    expect(tester.getRect(find.byType(FloatingActionButton)).bottom, lessThanOrEqualTo(limit));
    await tester.tap(find.byTooltip('إضافة منتج يدويًا'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'اسم المنتج'), 'حليب');
    await tester.scrollUntilVisible(find.text('حفظ'), 200, scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.widgetWithText(TextFormField, 'السعر'), '٦');
    await tester.enterText(find.widgetWithText(TextFormField, 'المتجر'), 'بنده');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('حفظ'));
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('أرخص سعر مسجل'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'كم سعره أمامك الآن؟'), '4.5');
    await tester.pumpAndSettle();
    expect(find.text(Verdict.excellent.label), findsOneWidget);

    // تصحيح السعر المسجل من صفحة المنتج يغير المقارنة.
    await tester.scrollUntilVisible(find.byTooltip('تعديل السعر'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.byTooltip('تعديل السعر'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('تعديل السعر'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'السعر الصحيح'), '4.5');
    expect(tester.getRect(find.widgetWithText(FilledButton, 'حفظ التعديل')).bottom,
        lessThanOrEqualTo(limit));
    await tester.tap(find.text('حفظ التعديل'));
    await tester.pumpAndSettle();
    expect(find.text('حفظ التعديل'), findsNothing);
    expect(find.text('السعر المعتاد 4.50'), findsOneWidget);
    expect(find.text(Verdict.fair.label), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
  });

  testWidgets('النسخة الإنجليزية: لا يظهر نص عربي في الصفحات الرئيسية', (tester) async {
    final temp = Directory.systemTemp.createTempSync();
    photosDir = temp;
    addonsDir = Directory('${temp.path}/addons');
    languageFile = File('${temp.path}/language');
    addTearDown(() {
      setLanguage('ar');
      temp.deleteSync(recursive: true);
    });
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/permissions/methods'), (_) async => 0);
    PackageInfo.setMockInitialValues(
        appName: '', packageName: '', version: '1', buildNumber: '1', buildSignature: '');
    db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));

    final arabic = RegExp('[\u0600-\u06FF]');
    void noArabic(String page) {
      final shown = [
        for (final t in tester.widgetList<RichText>(find.byType(RichText))) t.text.toPlainText(),
        for (final t in tester.widgetList<Tooltip>(find.byType(Tooltip))) t.message ?? '',
      ].where((t) => arabic.hasMatch(t) && t != 'العربية');
      expect(shown, isEmpty, reason: page);
    }

    await tester.pumpWidget(const KnowThePricesApp());
    // الشعار الكبير أول ما يظهر.
    expect(tester.widget<AppLogo>(find.byType(AppLogo)).size, greaterThan(150));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(languageFile.readAsStringSync(), 'en');
    noArabic('country');
    await tester.ensureVisible(find.text('Saudi Arabia'));
    await tester.tap(find.text('Saudi Arabia'));
    await tester.pumpAndSettle();
    noArabic('products');

    await tester.tap(find.byTooltip('Add product manually'));
    await tester.pumpAndSettle();
    noArabic('form');
    await tester.enterText(find.widgetWithText(TextFormField, 'Product name'), 'Milk');
    await tester.scrollUntilVisible(find.text('Save'), 200, scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.widgetWithText(TextFormField, 'Price'), '6');
    await tester.enterText(find.widgetWithText(TextFormField, 'Store'), 'Panda');
    await tester.pumpAndSettle();
    noArabic('form end');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '4.5');
    await tester.pumpAndSettle();
    expect(find.text('Bargain, excellent price'), findsOneWidget);
    noArabic('product');
    await tester.scrollUntilVisible(find.byTooltip('Edit price'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.textContaining('Panda, '), findsOneWidget);
    noArabic('recorded prices');
    await tester.pageBack();
    await tester.pumpAndSettle();
    noArabic('products with item');

    Future<void> visit(List<String> path) async {
      await tester.tap(find.byType(PopupMenuButton<Widget>));
      await tester.pumpAndSettle();
      noArabic('menu');
      for (final step in path) {
        await tester.tap(find.text(step).last);
        await tester.pumpAndSettle();
      }
      // الشعار المصغر بجانب عنوان كل صفحة.
      expect(find.descendant(of: find.byType(AppBar), matching: find.byType(AppLogo)), findsOneWidget,
          reason: '$path');
      noArabic('$path');
      for (final _ in path) {
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    }

    for (final path in [
      ['Categories'], ['Stores'], ['Backup and sharing'], ['About'], ['Settings'], //
      ['Settings', 'My details'], ['Settings', 'Extra features'], ['Settings', 'Permissions'],
      ['Settings', 'Privacy policy'],
    ]) {
      await visit(path);
    }

    // العودة إلى العربية من الإعدادات.
    await tester.tap(find.byType(PopupMenuButton<Widget>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(find.text('Milk'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
  });

  test('كل نص معروض له ترجمة إنجليزية', () {
    languageCode = 'en';
    addTearDown(() => languageCode = 'ar');
    final arabic = RegExp('[\u0600-\u06FF]');
    for (final text in [
      for (final c in countries) ...[c.name, c.currencyName, c.spokenCurrency],
      for (final v in Verdict.values) v.label,
      for (final k in LinkKind.values) k.label,
      for (final c in defaultCategories) categoryLabel(c),
      for (final r in releases) ...r.changes,
      for (final a in addons) ...[a.title, a.purpose, a.about, a.developer, a.license, a.library],
    ]) {
      expect(arabic.hasMatch(text), isFalse, reason: text);
    }
  });
}
