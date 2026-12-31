import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'data/database.dart';
import 'domain/countries.dart';
import 'features/products/products_page.dart';
import 'features/setup/country_page.dart';
import 'features/addons/addon.dart';
import 'shared/app.dart';
import 'shared/app_language.dart';
import 'shared/brand.dart';
import 'domain/language.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final docs = await getApplicationDocumentsDirectory();
  photosDir = await Directory(p.join(docs.path, 'photos')).create(recursive: true);
  addonsDir = Directory(p.join((await getApplicationSupportDirectory()).path, 'addons'));
  languageFile = File(p.join(addonsDir.parent.path, 'language'));
  loadLanguage();
  db = AppDatabase();
  runApp(const KnowThePricesApp());
}

class KnowThePricesApp extends StatefulWidget {
  const KnowThePricesApp({super.key});

  @override
  State<KnowThePricesApp> createState() => _KnowThePricesAppState();
}

class _KnowThePricesAppState extends State<KnowThePricesApp> {
  late final _profile = db.watchProfile();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: appLanguage,
        // المفتاح يعيد بناء كل الشاشات باللغة الجديدة.
        builder: (_, language, _) => _app(ValueKey(language)),
      );

  Widget _app(Key key) => MaterialApp(
        key: key,
        title: tr('اعرف سعرها', 'Know the Prices'),
        debugShowCheckedModeBanner: false,
        locale: Locale(languageCode),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          colorSchemeSeed: const Color(0xFF1B7F3B),
          inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
        ),
        // شاشة الفتح تملأ الشاشة كلها، وما بعدها يُرفع مع النوافذ السفلية فوق شريط التنقل.
        builder: (context, child) => OpeningScreen(
          child: ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: SafeArea(top: false, minimum: const EdgeInsets.only(bottom: 8), child: child!),
          ),
        ),
        home: StreamBuilder(
          stream: _profile,
          builder: (_, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) return const Scaffold();
            final profile = snapshot.data;
            if (profile == null) return const CountryPage();
            country = countryByCode(profile.country);
            // المفتاح يعيد بناء القائمة بالعملة الجديدة عند تغيير الدولة.
            return ProductsPage(key: ValueKey(profile.country));
          },
        ),
      );
}
