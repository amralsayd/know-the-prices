import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../data/transfer.dart';
import '../../shared/app.dart';
import 'share_products_page.dart';
import 'transfer_actions.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

/// النسخة الاحتياطية، ومشاركة المنتجات، وفتح ملف وصل من مستخدم آخر.
class TransferPage extends StatefulWidget {
  const TransferPage({super.key});

  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends State<TransferPage> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      debugPrint('backup failed: $e');
      if (mounted) showMessage(context, tr('تعذر حفظ النسخة الاحتياطية.', 'Could not save the backup.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final bytes = await exportFile(db, photosDir);
    final saved = await FilePicker.saveFile(
        fileName: transferFileName('backup'), bytes: bytes, mimeType: 'application/zip');
    if (saved != null && mounted) showMessage(context, tr('تم حفظ النسخة الاحتياطية.', 'Backup saved.'));
  }

  Future<void> _send() async =>
      shareFile(await exportFile(db, photosDir), transferFileName('backup'));

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(title: AppTitle(tr('النسخ والمشاركة', 'Backup and sharing'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          Text(tr('نسخة احتياطية', 'Backup'), style: title),
          const SizedBox(height: 8),
          Text(tr('ملف فيه كل منتجاتك وأسعارك وصورك ومتاجرك وبياناتك الشخصية. '
              'احفظه خارج الجوال، لأن حذف التطبيق يحذف بياناته. لا ترسله إلى غيرك.', 'A file with all your products, prices, photos, stores and personal details. Keep it outside your phone, because deleting the app deletes its data. Do not send it to other people.')),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : () => _run(_save),
            icon: const Icon(Icons.save_alt),
            label: Text(tr('حفظ في ملف', 'Save to a file')),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _run(_send),
            icon: const Icon(Icons.cloud_upload_outlined),
            label: Text(tr('إرسال إلى بريدي أو تخزيني السحابي', 'Send to my email or cloud storage')),
          ),
          const Divider(height: 48),
          Text(tr('مشاركة منتجات', 'Share products'), style: title),
          const SizedBox(height: 8),
          Text(tr('اختر منتجات وأرسلها لمستخدم آخر بأسعارها ومتاجرها وصورها. '
              'لا يحتوي الملف على بياناتك الشخصية ولا مواقع المتاجر على الخريطة.', 'Choose products and send them to another user with their prices, stores and photos. The file does not contain your personal details or the stores\' map locations.')),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy
                ? null
                : () => Navigator.push(context,
                    MaterialPageRoute<void>(builder: (_) => const ShareProductsPage())),
            icon: const Icon(Icons.share),
            label: Text(tr('اختيار المنتجات', 'Choose products')),
          ),
          const Divider(height: 48),
          Text(tr('فتح ملف', 'Open file'), style: title),
          const SizedBox(height: 8),
          Text(tr('نسخة احتياطية سابقة، أو منتجات وصلتك من مستخدم آخر. '
              'تُضاف إلى بياناتك دون حذف شيء.', 'An earlier backup, or products another user sent you. They are added to your data without deleting anything.')),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : () => _run(() => openTransferFile(context)),
            icon: const Icon(Icons.folder_open),
            label: Text(tr('فتح ملف', 'Open file')),
          ),
        ],
      ),
    );
  }
}
