import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/language.dart';
import '../../shared/app.dart';
import '../../shared/brand.dart';
import 'privacy_policy.dart';

/// النص محفوظ داخل التطبيق، فيُقرأ دون إنترنت.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  Future<void> _open(BuildContext context, String url) async {
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('open link failed: $e');
    }
    if (!opened && context.mounted) {
      showMessage(context, tr('تعذر فتح الرابط.', 'Could not open the link.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: AppTitle(privacyTitle)),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(privacyDate, style: text.bodySmall),
              for (final (title, paragraphs) in privacySections) ...[
                const SizedBox(height: 20),
                Text(title, style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                for (final paragraph in paragraphs)
                  Padding(padding: const EdgeInsets.only(top: 8), child: Text(paragraph)),
              ],
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: () => _open(context, privacyUrl),
                icon: const Icon(Icons.open_in_new),
                label: Text(tr('فتح السياسة في المتصفح', 'Open the policy in the browser')),
              ),
              OutlinedButton.icon(
                onPressed: () => _open(context, privacyContactUrl),
                icon: const Icon(Icons.help_outline),
                label: Text(tr('صفحة الأسئلة على GitHub', 'Questions page on GitHub')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
