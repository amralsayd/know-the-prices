import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shared/app.dart';
import 'addon.dart';
import '../../domain/language.dart';

/// ما الملف الذي سيُحمّل، ومن طوّره، ومن أين يأتي.
class AddonDetails extends StatelessWidget {
  const AddonDetails(this.addon, {super.key});
  final Addon addon;

  Future<void> _open(BuildContext context, String url) async {
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('link failed: $e');
    }
    if (!opened && context.mounted) showMessage(context, tr('تعذر فتح الرابط. انسخه وافتحه في المتصفح.', 'Could not open the link. Copy it and open it in your browser.'));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget row(String label, String value, {bool latin = false}) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: text.labelMedium),
              Text(value, textDirection: latin ? TextDirection.ltr : null),
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('معلومات الملف ومصدره', 'File details and source'), style: text.titleSmall),
        row(tr('اسم الملف', 'File name'), addon.sourceName, latin: true),
        row(tr('ما هو', 'What it is'), addon.about),
        row(tr('المطوّر', 'Developer'), addon.developer),
        row(tr('الرخصة', 'License'), addon.license),
        row(tr('يُحمّل من', 'Downloaded from'), tr('موقع Hugging Face، وهو موقع عام لنشر نماذج الذكاء الاصطناعي', 'Hugging Face, a public website for publishing AI models')),
        row(tr('المكتبة التي تشغّله', 'Library that runs it'), addon.library),
        const SizedBox(height: 8),
        for (final (label, url) in addon.links)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: const Icon(Icons.open_in_new),
            title: Text(label),
            subtitle: Text(url,
                textDirection: TextDirection.ltr, maxLines: 2, overflow: TextOverflow.ellipsis),
            onTap: () => _open(context, url),
            trailing: IconButton(
              tooltip: tr('نسخ الرابط', 'Copy link'),
              icon: const Icon(Icons.copy),
              onPressed: () => Clipboard.setData(ClipboardData(text: url)),
            ),
          ),
        row(tr('بصمة الملف (SHA-256)، ويتأكد التطبيق من مطابقتها بعد التحميل', 'File fingerprint (SHA-256), which the app verifies after downloading'), addon.sha256, latin: true),
        const SizedBox(height: 8),
        Text(tr('التحميل لا يرسل شيئًا من بياناتك. يظهر للموقع عنوان الإنترنت الخاص بك كأي تحميل.', 'The download sends none of your data. The website sees your internet address, as with any download.')),
      ],
    );
  }
}
