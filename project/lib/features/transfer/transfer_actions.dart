import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/transfer.dart';
import '../../shared/app.dart';
import '../../domain/language.dart';

/// اسم بحروف إنجليزية لأن بعض التطبيقات تفسد الأسماء العربية عند الإرسال.
String transferFileName(String kind) {
  final now = DateTime.now().toIso8601String().substring(0, 16).replaceAll(':', '');
  return 'know-the-prices-$kind-$now.zip';
}

/// يفتح قائمة المشاركة في الجوال، والمستخدم يختار التطبيق والمستلم.
Future<void> shareFile(Uint8List bytes, String name, {String? text}) async {
  final dir = Directory(p.join((await getTemporaryDirectory()).path, 'export'));
  if (await dir.exists()) await dir.delete(recursive: true);
  await dir.create(recursive: true);
  final file = await File(p.join(dir.path, name)).writeAsBytes(bytes);
  await SharePlus.instance
      .share(ShareParams(files: [XFile(file.path, mimeType: 'application/zip')], text: text));
}

/// مشاركة منتجات مختارة مع أسعارها وصورها.
Future<void> shareProducts(BuildContext context, Set<int> ids, {String? text}) async {
  try {
    final bytes = await exportFile(db, photosDir, productIds: ids);
    await shareFile(bytes, transferFileName('products'),
        text: text ?? tr('منتجات وأسعار من تطبيق «اعرف سعرها». افتح التطبيق ثم «النسخ والمشاركة» ثم «فتح ملف».', 'Products and prices from the “Know the Prices” app. Open the app, then “Backup and sharing”, then “Open file”.'));
  } catch (e) {
    debugPrint('share failed: $e');
    if (context.mounted) showMessage(context, tr('تعذر تجهيز ملف المشاركة.', 'Could not prepare the file to share.'));
  }
}

/// يختار ملفًا ويعرض محتواه، ثم يدمجه بعد موافقة المستخدم.
Future<void> openTransferFile(BuildContext context) async {
  String message;
  try {
    // تطبيقات المحادثة قد تغيّر نوع الملف، فلا نحصر الاختيار في zip.
    final picked = await FilePicker.pickFile();
    if (picked == null) return;
    final file = await readTransferFile(await picked.readAsBytes());
    await FilePicker.clearTemporaryFiles();
    if (!context.mounted) return;
    final ok = await confirm(
        context,
        tr('${file.isBackup ? 'نسخة احتياطية' : 'منتجات مشاركة'} فيها ${file.productCount} منتج '
        'و${file.priceCount} سعر.\n\n'
        'ستُضاف إلى بياناتك، ولن يُحذف شيء منها. '
        'المنتج الموجود عندك بالباركود نفسه أو الاسم نفسه تُضاف الأسعار إليه.', '${file.isBackup ? 'This backup' : 'This shared file'} has ${file.productCount} products and ${file.priceCount} prices.\n\nThey will be added to your data, and nothing will be deleted. If you already have a product with the same barcode or name, the prices are added to it.'),
        tr('إضافة', 'Add'));
    if (!ok) return;
    final result = await importFile(db, photosDir, file);
    message = result.newProducts == 0 && result.newPrices == 0
        ? tr('كل ما في الملف موجود عندك.', 'You already have everything in this file.')
        : tr('تمت إضافة ${result.newProducts} منتج و${result.newPrices} سعر.', 'Added ${result.newProducts} products and ${result.newPrices} prices.');
  } on NewerFile {
    message = tr('الملف من نسخة أحدث. حدّث التطبيق ثم حاول.', 'This file is from a newer version. Update the app and try again.');
  } on InvalidFile {
    message = tr('هذا الملف ليس من تطبيق «اعرف سعرها» أو أنه تالف.', 'This file is not from the “Know the Prices” app, or it is damaged.');
  } catch (e, stack) {
    debugPrint('import failed: $e\n$stack');
    message = tr('تعذر فتح الملف، ولم يتغير شيء في بياناتك.', 'Could not open the file. Nothing in your data has changed.');
  }
  if (context.mounted) showMessage(context, message);
}
