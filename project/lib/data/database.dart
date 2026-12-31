import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../domain/language.dart';
import '../domain/price_verdict.dart';

part 'database.g.dart';

@DataClassName('ProductCategory')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
  IntColumn get position => integer()();
}

class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get barcode => text().nullable().unique()();

  /// القيمة null تعني «غير مصنف».
  IntColumn get categoryId => integer().nullable().references(Categories, #id)();

  /// اسم ملف داخل مجلد الصور، وليس مسارًا كاملًا.
  TextColumn get photo => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get description => text().nullable()();
}

enum LinkKind {
  size('حجم مختلف', 'Different size'),
  flavor('طعم مختلف', 'Different flavour'),
  other('منتج مرتبط', 'Related product');

  const LinkKind(this._arabic, this._english);
  final String _arabic, _english;
  String get label => tr(_arabic, _english);
}

/// صف واحد لكل زوج، والرقم الأصغر دائمًا في [productId].
class ProductLinks extends Table {
  @ReferenceName('linksAsFirst')
  IntColumn get productId => integer().references(Products, #id)();
  @ReferenceName('linksAsSecond')
  IntColumn get linkedId => integer().references(Products, #id)();
  TextColumn get kind => textEnum<LinkKind>()();

  @override
  Set<Column> get primaryKey => {productId, linkedId};
}

class Stores extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
  TextColumn get photo => text().nullable()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
}

class Prices extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get storeId => integer().references(Stores, #id)();
  RealColumn get amount => real()();
  TextColumn get currency => text()();
  DateTimeColumn get createdAt => dateTime()();
}

/// كود داخلي يخص متجرًا واحدًا، ويدل على منتج محفوظ.
class StoreCodes extends Table {
  IntColumn get storeId => integer().references(Stores, #id)();
  TextColumn get code => text()();
  IntColumn get productId => integer().references(Products, #id)();

  @override
  Set<Column> get primaryKey => {storeId, code};
}

/// معرض صور المنتج. الصورة الأساسية يشير إليها [Products.photo] وقد لا يكون لها صف هنا.
class ProductPhotos extends Table {
  TextColumn get photo => text()();
  IntColumn get productId => integer().references(Products, #id)();
  IntColumn get storeId => integer().nullable().references(Stores, #id)();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {photo};
}

/// بصمة كل صورة منتج، تُحسب مرة واحدة وتُستخدم في البحث بالصورة.
class PhotoVectors extends Table {
  TextColumn get photo => text()();
  BlobColumn get vector => blob()();

  @override
  Set<Column> get primaryKey => {photo};
}

/// صف واحد فقط، رقمه 1.
class Profiles extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get country => text()();
  TextColumn get name => text().nullable()();
  TextColumn get ageGroup => text().nullable()();
  TextColumn get email => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class ProductSummary {
  const ProductSummary(this.product, this.category, this.min, this.max);
  final Product product;
  final String? category;
  final double? min;
  final double? max;
}

class LinkedProduct {
  const LinkedProduct(this.product, this.kind, this.min);
  final Product product;
  final LinkKind kind;
  final double? min;
}

class PriceEntry {
  const PriceEntry(this.price, this.store, this.storePhoto);
  final Price price;
  final String store;
  final String? storePhoto;
}

class GalleryPhoto {
  const GalleryPhoto(this.photo, this.store);
  final String photo;
  final Store? store;
}

class CodeMatch {
  const CodeMatch(this.product, this.store);
  final Product product;
  final String store;
}

class DuplicateBarcode implements Exception {}

const defaultCategories = [
  'بقالة', 'ألبان وأجبان', 'خضار وفواكه', 'لحوم ودواجن وأسماك', 'مخبوزات', //
  'مشروبات', 'حلويات وتسالي', 'منظفات', 'عناية شخصية', 'مستلزمات أطفال',
  'صيدلية', 'إلكترونيات', 'أدوات منزلية', 'ملابس',
];

@DriftDatabase(tables: [Categories, Products, ProductLinks, Stores, StoreCodes, ProductPhotos, PhotoVectors, Prices, Profiles])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'know_the_prices'));

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await batch((b) => b.insertAll(categories, [
                for (final (i, name) in defaultCategories.indexed)
                  CategoriesCompanion.insert(name: name, position: i),
              ]));
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(stores, stores.photo);
            await m.addColumn(stores, stores.latitude);
            await m.addColumn(stores, stores.longitude);
            await m.addColumn(profiles, profiles.name);
            await m.addColumn(profiles, profiles.ageGroup);
            await m.addColumn(profiles, profiles.email);
          }
          if (from < 3) {
            await m.addColumn(products, products.description);
            await m.createTable(productLinks);
          }
          if (from < 4) await m.createTable(storeCodes);
          if (from < 5) await m.createTable(productPhotos);
          if (from < 6) await m.createTable(photoVectors);
        },
        beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
      );

  // الدولة
  Stream<Profile?> watchProfile() => select(profiles).watchSingleOrNull();

  Future<void> setCountry(String code) => into(profiles)
      .insertOnConflictUpdate(ProfilesCompanion.insert(id: const Value(1), country: code));

  Future<void> saveProfile({
    required String country,
    String? name,
    String? ageGroup,
    String? email,
  }) =>
      into(profiles).insertOnConflictUpdate(ProfilesCompanion.insert(
        id: const Value(1),
        country: country,
        name: Value(name),
        ageGroup: Value(ageGroup),
        email: Value(email),
      ));

  // التصنيفات
  Stream<List<ProductCategory>> watchCategories() =>
      (select(categories)..orderBy([(c) => OrderingTerm(expression: c.position)])).watch();

  Future<bool> categoryExists(String name, {int? exceptId}) async {
    final found =
        await (select(categories)..where((c) => c.name.equals(name))).getSingleOrNull();
    return found != null && found.id != exceptId;
  }

  Future<void> addCategory(String name) async {
    final max = categories.position.max();
    final last = await (selectOnly(categories)..addColumns([max])).map((r) => r.read(max)).getSingle();
    await into(categories)
        .insert(CategoriesCompanion.insert(name: name, position: (last ?? -1) + 1));
  }

  Future<void> renameCategory(int id, String name) =>
      (update(categories)..where((c) => c.id.equals(id))).write(CategoriesCompanion(name: Value(name)));

  /// ينقل منتجات التصنيف إلى «غير مصنف» ثم يحذفه.
  Future<void> deleteCategory(int id) => transaction(() async {
        await (update(products)..where((p) => p.categoryId.equals(id)))
            .write(const ProductsCompanion(categoryId: Value(null)));
        await (delete(categories)..where((c) => c.id.equals(id))).go();
      });

  // المنتجات
  Stream<List<ProductSummary>> watchProducts(String currency) {
    final sameCurrency = prices.currency.equals(currency);
    final min = prices.amount.min(filter: sameCurrency);
    final max = prices.amount.max(filter: sameCurrency);
    final query = select(products).join([
      leftOuterJoin(categories, categories.id.equalsExp(products.categoryId)),
      leftOuterJoin(prices, prices.productId.equalsExp(products.id), useColumns: false),
    ])
      ..addColumns([min, max])
      ..groupBy([products.id])
      ..orderBy([OrderingTerm.desc(products.updatedAt), OrderingTerm.desc(products.id)]);
    return query
        .map((r) => ProductSummary(r.readTable(products), r.readTableOrNull(categories)?.name,
            r.read(min), r.read(max)))
        .watch();
  }

  Stream<Product?> watchProduct(int id) =>
      (select(products)..where((p) => p.id.equals(id))).watchSingleOrNull();

  /// كود UPC من 12 رقمًا هو نفسه EAN-13 بصفر في أوله، فنبحث بالشكلين.
  Future<Product?> findByBarcode(String barcode) => (select(products)
        ..where((p) => p.barcode.isIn([
              barcode,
              if (barcode.length == 12) '0$barcode',
              if (barcode.length == 13 && barcode.startsWith('0')) barcode.substring(1),
            ]))
        ..limit(1))
      .getSingleOrNull();

  Future<List<CodeMatch>> findByStoreCode(String code) => (select(storeCodes).join([
        innerJoin(products, products.id.equalsExp(storeCodes.productId)),
        innerJoin(stores, stores.id.equalsExp(storeCodes.storeId)),
      ])
            ..where(storeCodes.code.equals(code)))
          .map((r) => CodeMatch(r.readTable(products), r.readTable(stores).name))
          .get();

  /// يضيف الباركود لمنتج محفوظ دون باركود.
  Future<void> fillBarcode(int id, String barcode) async {
    if (await findByBarcode(barcode) != null) return;
    await (update(products)..where((p) => p.id.equals(id) & p.barcode.isNull()))
        .write(ProductsCompanion(barcode: Value(barcode)));
  }

  Future<void> _checkBarcode(String? barcode, {int? exceptId}) async {
    if (barcode == null) return;
    final found = await findByBarcode(barcode);
    if (found != null && found.id != exceptId) throw DuplicateBarcode();
  }

  Future<int> addProduct({
    required String name,
    String? barcode,
    int? categoryId,
    String? photo,
    String? description,
    required double amount,
    required String currency,
    required String store,
    String? storeCode,
  }) =>
      transaction(() async {
        await _checkBarcode(barcode);
        final id = await into(products).insert(ProductsCompanion.insert(
          name: name,
          barcode: Value(barcode),
          categoryId: Value(categoryId),
          photo: Value(photo),
          description: Value(description),
          updatedAt: DateTime.now(),
        ));
        await addPrice(
            productId: id,
            amount: amount,
            currency: currency,
            store: store,
            storeCode: storeCode);
        return id;
      });

  Future<void> updateProduct(int id,
          {required String name,
          String? barcode,
          int? categoryId,
          String? photo,
          String? description}) =>
      transaction(() async {
        await _checkBarcode(barcode, exceptId: id);
        await (update(products)..where((p) => p.id.equals(id))).write(ProductsCompanion(
          name: Value(name),
          barcode: Value(barcode),
          categoryId: Value(categoryId),
          photo: Value(photo),
          description: Value(description),
          updatedAt: Value(DateTime.now()),
        ));
      });

  // معرض الصور
  Stream<List<GalleryPhoto>> watchGallery(int productId) => (select(productPhotos)
            .join([leftOuterJoin(stores, stores.id.equalsExp(productPhotos.storeId))])
          ..where(productPhotos.productId.equals(productId))
          ..orderBy([OrderingTerm.desc(productPhotos.createdAt)]))
      .map((r) => GalleryPhoto(r.readTable(productPhotos).photo, r.readTableOrNull(stores)))
      .watch();

  /// كل صور المنتجات، الأساسية والمعرض، مع رقم المنتج.
  Future<Map<String, int>> allProductPhotos() async => {
        for (final g in await select(productPhotos).get()) g.photo: g.productId,
        for (final p in await select(products).get()) ?p.photo: p.id,
      };

  Future<Map<String, Uint8List>> photoVectorMap() async =>
      {for (final v in await select(photoVectors).get()) v.photo: v.vector};

  Future<void> savePhotoVector(String photo, Uint8List vector) => into(photoVectors)
      .insertOnConflictUpdate(PhotoVectorsCompanion.insert(photo: photo, vector: vector));

  Future<void> deletePhotoVectors(Iterable<String> photos) =>
      (delete(photoVectors)..where((v) => v.photo.isIn(photos))).go();

  /// يضيف صورة للمعرض أو يغير متجرها إن كانت فيه.
  Future<void> putGalleryPhoto(int productId, String photo, {int? storeId}) =>
      into(productPhotos).insert(
          ProductPhotosCompanion.insert(
              photo: photo,
              productId: productId,
              storeId: Value(storeId),
              createdAt: DateTime.now()),
          onConflict: DoUpdate((_) => ProductPhotosCompanion(storeId: Value(storeId))));

  /// يغير الصورة الأساسية ويبقي القديمة في المعرض.
  Future<void> setMainPhoto(int productId, String photo) => transaction(() async {
        final old = (await (select(products)..where((p) => p.id.equals(productId))).getSingle()).photo;
        for (final name in [?old, photo]) {
          await into(productPhotos).insert(
              ProductPhotosCompanion.insert(
                  photo: name, productId: productId, createdAt: DateTime.now()),
              mode: InsertMode.insertOrIgnore);
        }
        await (update(products)..where((p) => p.id.equals(productId)))
            .write(ProductsCompanion(photo: Value(photo)));
      });

  /// يستبدل ملف صورة بعد تحريرها، أو يزيلها إذا كانت [edited] فارغة.
  Future<void> replacePhoto(int productId, String photo, String? edited) => transaction(() async {
        await (update(products)..where((p) => p.id.equals(productId) & p.photo.equals(photo)))
            .write(ProductsCompanion(photo: Value(edited)));
        final row = productPhotos.photo.equals(photo);
        edited == null
            ? await (delete(productPhotos)..where((_) => row)).go()
            : await (update(productPhotos)..where((_) => row))
                .write(ProductPhotosCompanion(photo: Value(edited)));
      });

  /// يعيد أسماء ملفات صور المنتج المحذوف ليحذفها المستدعي.
  Future<Set<String>> deleteProduct(int id) => transaction(() async {
        final product = await (select(products)..where((p) => p.id.equals(id))).getSingle();
        final gallery = await (select(productPhotos)..where((p) => p.productId.equals(id))).get();
        await (delete(productPhotos)..where((p) => p.productId.equals(id))).go();
        await (delete(productLinks)
              ..where((l) => l.productId.equals(id) | l.linkedId.equals(id)))
            .go();
        await (delete(storeCodes)..where((c) => c.productId.equals(id))).go();
        await (delete(prices)..where((p) => p.productId.equals(id))).go();
        await (delete(products)..where((p) => p.id.equals(id))).go();
        return {?product.photo, for (final g in gallery) g.photo};
      });

  // ربط المنتجات
  Future<void> linkProducts(int a, int b, LinkKind kind) =>
      into(productLinks).insertOnConflictUpdate(ProductLinksCompanion.insert(
          productId: a < b ? a : b, linkedId: a < b ? b : a, kind: kind));

  Future<void> unlinkProducts(int a, int b) => (delete(productLinks)
        ..where((l) => l.productId.equals(a < b ? a : b) & l.linkedId.equals(a < b ? b : a)))
      .go();

  Stream<List<LinkedProduct>> watchLinks(int id, String currency) {
    final min = prices.amount.min(filter: prices.currency.equals(currency));
    final query = select(products).join([
      innerJoin(
          productLinks,
          (productLinks.productId.equals(id) & productLinks.linkedId.equalsExp(products.id)) |
              (productLinks.linkedId.equals(id) & productLinks.productId.equalsExp(products.id))),
      leftOuterJoin(prices, prices.productId.equalsExp(products.id), useColumns: false),
    ])
      ..addColumns([min])
      ..groupBy([products.id])
      ..orderBy([OrderingTerm(expression: products.name)]);
    return query
        .map((r) =>
            LinkedProduct(r.readTable(products), r.readTable(productLinks).kind, r.read(min)))
        .watch();
  }

  // الأسعار والمتاجر
  /// رقم المتجر، ويضيفه إن لم يكن محفوظًا.
  Future<int> _storeId(String name) async {
    final existing = await (select(stores)..where((s) => s.name.equals(name))).getSingleOrNull();
    return existing?.id ?? await into(stores).insert(StoresCompanion.insert(name: name));
  }

  Future<void> addPrice({
    required int productId,
    required double amount,
    required String currency,
    required String store,
    String? storeCode,
    DateTime? at,
  }) =>
      transaction(() async {
        final storeId = await _storeId(store);
        await into(prices).insert(PricesCompanion.insert(
          productId: productId,
          storeId: storeId,
          amount: amount,
          currency: currency,
          createdAt: at ?? DateTime.now(),
        ));
        if (storeCode != null) {
          await into(storeCodes).insertOnConflictUpdate(StoreCodesCompanion.insert(
              storeId: storeId, code: storeCode, productId: productId));
        }
        await (update(products)..where((p) => p.id.equals(productId)))
            .write(ProductsCompanion(updatedAt: Value(DateTime.now())));
      });

  /// يصحح سعرًا مسجلًا مع بقاء تاريخه وعملته.
  Future<void> updatePrice(int id, {required double amount, required String store}) =>
      transaction(() async {
        final storeId = await _storeId(store);
        await (update(prices)..where((p) => p.id.equals(id)))
            .write(PricesCompanion(amount: Value(amount), storeId: Value(storeId)));
      });

  Future<void> deletePrice(int id) => (delete(prices)..where((p) => p.id.equals(id))).go();

  /// الأحدث أولًا.
  Stream<List<PriceEntry>> watchPrices(int productId) {
    final query = select(prices).join([innerJoin(stores, stores.id.equalsExp(prices.storeId))])
      ..where(prices.productId.equals(productId))
      ..orderBy([OrderingTerm.desc(prices.createdAt), OrderingTerm.desc(prices.id)]);
    return query.map((r) {
      final store = r.readTable(stores);
      return PriceEntry(r.readTable(prices), store.name, store.photo);
    }).watch();
  }

  SimpleSelectStatement<$StoresTable, Store> _storesByName() =>
      select(stores)..orderBy([(s) => OrderingTerm(expression: s.name)]);

  Stream<List<Store>> watchStores() => _storesByName().watch();

  Future<List<Store>> allStores() => _storesByName().get();

  Future<bool> storeExists(String name, {int? exceptId}) async {
    final found = await (select(stores)..where((s) => s.name.equals(name))).getSingleOrNull();
    return found != null && found.id != exceptId;
  }

  /// يضيف متجرًا عندما تكون [id] فارغة، وإلا يحدّث بياناته.
  Future<void> saveStore(
      {int? id, required String name, String? photo, double? latitude, double? longitude}) async {
    final row = StoresCompanion(
      name: Value(name),
      photo: Value(photo),
      latitude: Value(latitude),
      longitude: Value(longitude),
    );
    if (id == null) {
      await into(stores).insert(row);
    } else {
      await (update(stores)..where((s) => s.id.equals(id))).write(row);
    }
  }

  /// يعيد false ولا يحذف إذا كانت للمتجر أسعار مسجلة.
  Future<bool> deleteStore(int id) => transaction(() async {
        final used = await (select(prices)
              ..where((p) => p.storeId.equals(id))
              ..limit(1))
            .getSingleOrNull();
        if (used != null) return false;
        await (delete(storeCodes)..where((c) => c.storeId.equals(id))).go();
        await (update(productPhotos)..where((p) => p.storeId.equals(id)))
            .write(const ProductPhotosCompanion(storeId: Value(null)));
        await (delete(stores)..where((s) => s.id.equals(id))).go();
        return true;
      });

  Future<String?> lastStore() async {
    final query = select(prices).join([innerJoin(stores, stores.id.equalsExp(prices.storeId))])
      ..orderBy([OrderingTerm.desc(prices.id)])
      ..limit(1);
    return (await query.getSingleOrNull())?.readTable(stores).name;
  }
}

/// أرخص سعر مسجل بالعملة المطلوبة.
PriceEntry? cheapest(List<PriceEntry> entries, String currency) {
  final same = entries.where((e) => e.price.currency == currency);
  if (same.isEmpty) return null;
  return same.reduce((a, b) => b.price.amount < a.price.amount ? b : a);
}

VerdictResult? judgeAgainst(double amount, List<PriceEntry> entries, String currency) {
  final from = DateTime.now().subtract(verdictWindow);
  return judgePrice(amount, [
    for (final e in entries)
      if (e.price.currency == currency && e.price.createdAt.isAfter(from)) e.price.amount,
  ]);
}
