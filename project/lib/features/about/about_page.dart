import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../domain/text_utils.dart';
import 'release_notes.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: AppTitle(tr('عن التطبيق', 'About'))),
        body: FutureBuilder(
          future: PackageInfo.fromPlatform(),
          builder: (context, snapshot) {
            final info = snapshot.data;
            if (info == null) return const SizedBox();
            final current = releases.where((r) => r.version == info.version).firstOrNull;
            final text = Theme.of(context).textTheme;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Center(child: AppLogo(size: 120)),
                const SizedBox(height: 8),
                Text(tr('اعرف سعرها', 'Know the Prices'), textAlign: TextAlign.center, style: text.headlineSmall),
                Text(tr('منتجاتك وأسعارك وصورك محفوظة على جوالك فقط.', 'Your products, prices and photos are stored on your phone only.'), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                _row(tr('النسخة', 'Version'), info.version),
                if (current != null) _row(tr('تاريخ الإصدار', 'Release date'), current.date),
                if (info.updateTime != null)
                  _row(tr('تاريخ تحميل هذه النسخة', 'This version installed on'), formatDate(info.updateTime!)),
                if (info.installTime != null)
                  _row(tr('أول تحميل للتطبيق', 'App first installed on'), formatDate(info.installTime!)),
                const Divider(height: 32),
                Text(tr('آخر التحديثات', 'What\'s new'), style: text.titleLarge),
                for (final r in releases) ...[
                  const SizedBox(height: 16),
                  Text(tr('النسخة ${r.version}، ${r.date}', 'Version ${r.version}, ${r.date}'), style: text.titleMedium),
                  for (final change in r.changes)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [const Text('•  '), Expanded(child: Text(change))],
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      );

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      );
}
