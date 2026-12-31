// يرسم صور صفحات التطبيق لملف README ببيانات تجريبية، دون جوال.
// التشغيل من مجلد المشروع، ويحتاج خط Noto Sans Arabic على الجهاز:
// docker compose run --rm -v /usr/share/fonts/truetype/noto:/fonts:ro -v $PWD/docs/screenshots:/shots flutter flutter test tool/screenshots.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:know_the_prices/data/database.dart';
import 'package:know_the_prices/domain/language.dart';
import 'package:know_the_prices/features/addons/addon.dart';
import 'package:know_the_prices/main.dart';
import 'package:know_the_prices/shared/app.dart';
import 'package:know_the_prices/shared/app_language.dart';

// للقطات متجر Google Play أضف: -e STORE=1، فتصبح 1080×1920 دون إطار.
final _store = Platform.environment['STORE'] == '1';
final _ratio = _store ? 2.5 : 2.0;
final _corner = BorderRadius.circular(_store ? 0 : 28);

final _frame = GlobalKey();

Future<void> _loadFonts() async {
  final sdk = File(Platform.resolvedExecutable).parent.path.split('/bin/cache/').first;
  final material = '$sdk/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    return loader.load();
  }

  await load('Roboto', [for (final w in ['Regular', 'Medium', 'Bold']) '$material/Roboto-$w.ttf']);
  await load('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
  await load('Arabic', [for (final w in ['Regular', 'Bold']) '/fonts/NotoSansArabic-$w.ttf']);
}

Future<void> _fill() async {
  await db.setCountry('SA');
  final categories = {for (final c in await db.watchCategories().first) c.name: c.id};
  // متاجر وأسعار غير حقيقية.
  final stores = [tr('سوق الحي', 'Corner Market'), tr('أسواق النخلة', 'Palm Stores'), tr('متجر الوادي', 'Valley Shop')];
  for (final (photo, name, category, amounts) in [
    ('soap', tr('سائل غسيل 3 لتر', 'Laundry liquid 3 L'), 'منظفات', [31.95, 27.5]),
    ('dates', tr('تمر سكري 1 كيلو', 'Sukkari dates 1 kg'), 'بقالة', [24.0, 18.95]),
    ('cheese', tr('جبنة بيضاء 500 جرام', 'White cheese 500 g'), 'ألبان وأجبان', [14.5, 11.95, 13.0]),
    ('coffee', tr('قهوة عربية 250 جرام', 'Arabic coffee 250 g'), 'مشروبات', [22.0, 19.5]),
    ('rice', tr('أرز بسمتي 5 كيلو', 'Basmati rice 5 kg'), 'بقالة', [49.95, 39.99, 45.0]),
    ('milk', tr('حليب طازج 2 لتر', 'Fresh milk 2 L'), 'ألبان وأجبان', [11.5, 9.95]),
    ('oil', tr('زيت زيتون بكر 500 مل', 'Extra virgin olive oil 500 ml'), 'بقالة', [32.5, 29.95, 35.0]),
  ]) {
    final id = await db.addProduct(
        name: name,
        photo: '$photo.png',
        categoryId: categories[category],
        amount: amounts.first,
        currency: 'SAR',
        store: stores.first);
    for (var i = 1; i < amounts.length; i++) {
      await db.addPrice(
          productId: id,
          amount: amounts[i],
          currency: 'SAR',
          store: stores[i],
          at: DateTime.now().subtract(Duration(days: 9 * i)));
    }
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(_loadFonts);

  for (final language in ['en', 'ar']) {
    testWidgets('screenshots $language', (tester) async {
      debugDisableShadows = false;
      languageCode = appLanguage.value = language;
      photosDir = Directory('tool/screenshots');
      addonsDir = Directory.systemTemp;
      db = AppDatabase(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
      await tester.runAsync(_fill);
      tester.view
        ..devicePixelRatio = _ratio
        ..physicalSize = _store ? const Size(1080, 1920) : const Size(780, 1600);
      addTearDown(tester.view.reset);

      Future<void> settle() => tester.pumpAndSettle(
          const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 10));

      Future<void> shoot(String name) async {
        // الصور تُقرأ من القرص خارج وقت الاختبار.
        for (var i = 0; i < 12; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
          await tester.pump();
        }
        await tester.runAsync(() async {
          final boundary = _frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: _ratio);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('/shots/$name-$language.png').writeAsBytesSync(png!.buffer.asUint8List());
        });
      }

      await tester.pumpWidget(const KnowThePricesApp());
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      // التطبيق نفسه، مع خط عربي لأن بيئة الاختبار لا تستخدم خطوط النظام.
      await tester.pumpWidget(RepaintBoundary(
        key: _frame,
        child: Container(
          foregroundDecoration: _store
              ? null
              : BoxDecoration(
                  border: Border.all(color: const Color(0xFFB8BDB9), width: 2),
                  borderRadius: _corner),
          child: ClipRRect(
            borderRadius: _corner,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: app.locale,
              supportedLocales: app.supportedLocales,
              localizationsDelegates: app.localizationsDelegates,
              theme: app.theme!.copyWith(
                  textTheme: app.theme!.textTheme.apply(fontFamilyFallback: ['Arabic'])),
              builder: app.builder,
              home: app.home,
            ),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      await shoot('opening');
      await settle();
      await shoot('products');

      await tester.tap(find.text(tr('زيت زيتون بكر 500 مل', 'Extra virgin olive oil 500 ml')));
      await settle();
      await tester.enterText(find.byType(TextFormField).first, '22.50');
      FocusManager.instance.primaryFocus?.unfocus();
      await settle();
      await shoot('price-check');
      await tester.tap(find.byType(BackButton));
      await settle();

      await tester.tap(find.byType(PopupMenuButton<Widget>));
      await settle();
      await tester.tap(find.text(tr('الإعدادات', 'Settings')));
      await settle();
      await shoot('settings');

      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(db.close);
      debugDisableShadows = true;
    });
  }
}
