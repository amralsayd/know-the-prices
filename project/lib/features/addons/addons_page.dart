import 'package:flutter/material.dart';

import '../../shared/app.dart';
import '../photo_search/photo_search.dart';
import 'addon.dart';
import 'addon_details.dart';
import 'addon_sheet.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

/// تحميل الخصائص الاختيارية أو حذفها لتوفير المساحة.
class AddonsPage extends StatefulWidget {
  const AddonsPage({super.key});

  @override
  State<AddonsPage> createState() => _AddonsPageState();
}

class _AddonsPageState extends State<AddonsPage> {
  Future<void> _download(Addon addon) async {
    await ensureAddon(context, addon);
    if (mounted) setState(() {});
  }

  Future<void> _remove(Addon addon) async {
    final ok = await confirm(
        context,
        tr('حذف «${addon.title}» لتوفير ${megabytes(addon.bytes)}؟\n'
        'منتجاتك وأسعارك لن تتأثر، ويمكنك تحميلها مرة أخرى.', 'Delete “${addon.title}” to free ${megabytes(addon.bytes)}?\nYour products and prices are not affected, and you can download it again.'),
        tr('حذف', 'Delete'));
    if (!ok) return;
    if (addon.fileName == photoAddon.fileName) unloadPhotoModel();
    await addon.remove();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: AppTitle(tr('الخصائص الإضافية', 'Extra features'))),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(tr('خصائص اختيارية تُحمّل مرة واحدة بموافقتك، ثم تعمل دون إنترنت.', 'Optional features, downloaded once with your approval. They then work offline.')),
            for (final addon in addons)
              Card(
                margin: const EdgeInsets.only(top: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(addon.title, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(addon.purpose),
                      const SizedBox(height: 8),
                      Text(addon.isReady
                          ? tr('محمّلة، وتشغل ${megabytes(addon.bytes)}', 'Downloaded, using ${megabytes(addon.bytes)}')
                          : tr('غير محمّلة، وحجمها ${megabytes(addon.bytes)}', 'Not downloaded, size ${megabytes(addon.bytes)}')),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        shape: const Border(),
                        title: Text(tr('معلومات الملف ومصدره', 'File details and source')),
                        children: [AddonDetails(addon)],
                      ),
                      const SizedBox(height: 8),
                      addon.isReady
                          ? OutlinedButton.icon(
                              onPressed: () => _remove(addon),
                              icon: const Icon(Icons.delete_outline),
                              label: Text(tr('حذف', 'Delete')),
                            )
                          : FilledButton.icon(
                              onPressed: () => _download(addon),
                              icon: const Icon(Icons.download),
                              label: Text(tr('تحميل', 'Download')),
                            ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
}
