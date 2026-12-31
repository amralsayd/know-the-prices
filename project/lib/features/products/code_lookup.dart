import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../domain/barcode.dart';
import '../../shared/app.dart';
import 'product_form_page.dart';
import 'product_page.dart';
import '../../domain/language.dart';

/// صفحة المنتج إذا كان الكود معروفًا، وإلا صفحة إضافة منتج. القيم الإضافية من بطاقة الرف.
/// تعيد null إذا ألغى المستخدم الاختيار بين أكثر من متجر.
Future<Widget?> pageForCode(BuildContext context, ScannedCode? code,
    {String? name, double? price, String? store, String? analyzedPhoto, bool fromLabel = false}) async {
  if (code != null) {
    final product = await db.findByBarcode(code.value);
    if (product != null) {
      return ProductPage(product.id, price: price, store: store, analyzedPhoto: analyzedPhoto);
    }
  }
  if (code != null && !code.isGlobal) {
    final matches = await db.findByStoreCode(code.value);
    final inStore = matches.where((m) => m.store == store);
    CodeMatch? match = inStore.firstOrNull ?? (matches.length == 1 ? matches.single : null);
    if (match == null && matches.length > 1) {
      if (!context.mounted) return null;
      match = await _askStore(context, matches);
      if (match == null) return null;
    }
    if (match != null) {
      return ProductPage(match.product.id,
          price: price, store: match.store, analyzedPhoto: analyzedPhoto);
    }
  }
  return ProductFormPage(
    barcode: code != null && code.isGlobal ? code.value : null,
    storeCode: code != null && !code.isGlobal ? code.value : null,
    name: name,
    price: price,
    store: store,
    analyzedPhoto: analyzedPhoto,
    fromLabel: fromLabel,
  );
}

/// الكود الداخلي نفسه قد يدل على منتجات مختلفة في متاجر مختلفة.
Future<CodeMatch?> _askStore(BuildContext context, List<CodeMatch> matches) => showDialog<CodeMatch>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('في أي متجر أنت؟', 'Which store are you in?')),
        children: [
          for (final m in matches)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, m),
              child: Text('${m.store}: ${m.product.name}'),
            ),
        ],
      ),
    );
