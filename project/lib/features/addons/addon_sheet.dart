import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'addon.dart';
import 'addon_details.dart';
import '../../domain/language.dart';

/// يعيد true إذا كانت الخاصية جاهزة. وإلا يعرض حجم التحميل ولا يبدأ إلا بموافقة المستخدم.
Future<bool> ensureAddon(BuildContext context, Addon addon) async {
  if (addon.isReady) return true;
  return await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        isDismissible: false,
        enableDrag: false,
        builder: (_) => _AddonSheet(addon),
      ) ??
      false;
}

class _AddonSheet extends StatefulWidget {
  const _AddonSheet(this.addon);
  final Addon addon;

  @override
  State<_AddonSheet> createState() => _AddonSheetState();
}

class _AddonSheetState extends State<_AddonSheet> {
  http.Client? _client;
  late int _received = widget.addon.partialBytes;
  String? _error;

  @override
  void dispose() {
    _client?.close();
    super.dispose();
  }

  Future<void> _download() async {
    final client = http.Client();
    setState(() {
      _client = client;
      _error = null;
    });
    try {
      await widget.addon.download(client, (received) {
        // تحديث الشاشة مع كل ميجابايت يكفي.
        final step = received ~/ 1000000 != _received ~/ 1000000;
        _received = received;
        if (step && mounted) setState(() {});
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('addon download failed: $e');
      if (mounted) {
        setState(() => _error = tr('توقف التحميل. تأكد من الإنترنت ومن وجود مساحة كافية، ثم أكمل.', 'The download stopped. Check your internet connection and free space, then resume.'));
      }
    } finally {
      client.close();
      _received = widget.addon.isReady ? widget.addon.bytes : widget.addon.partialBytes;
      if (mounted) setState(() => _client = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final addon = widget.addon;
    final text = Theme.of(context).textTheme;
    final started = _received > 0;
    // المعلومات تُمرر، والأزرار تبقى ظاهرة أسفلها.
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(addon.title, style: text.titleLarge),
          const SizedBox(height: 8),
          Text(addon.purpose),
          const SizedBox(height: 16),
          Text(tr('حجم التحميل: ${megabytes(addon.bytes)}', 'Download size: ${megabytes(addon.bytes)}'),
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(tr('يشغل المساحة نفسها على جوالك. التحميل مرة واحدة، ثم تعمل الخاصية دون إنترنت. '
              'يفضل استخدام الواي فاي.', 'It takes the same space on your phone. You download it once, then it works offline. Wi-Fi is recommended.')),
          const SizedBox(height: 16),
          Flexible(
            child: SingleChildScrollView(child: AddonDetails(addon)),
          ),
          if (started || _client != null) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(value: _received / addon.bytes),
            const SizedBox(height: 8),
            Text(tr('وصل ${megabytes(_received)} من ${megabytes(addon.bytes)}', '${megabytes(_received)} of ${megabytes(addon.bytes)} received')),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 24),
          if (_client == null)
            FilledButton.icon(
              onPressed: _download,
              icon: const Icon(Icons.download),
              label: Text(started
                  ? tr('إكمال التحميل (${megabytes(addon.bytes - _received)})', 'Resume download (${megabytes(addon.bytes - _received)})')
                  : tr('تحميل (${megabytes(addon.bytes)})', 'Download (${megabytes(addon.bytes)})')),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_client == null ? tr('ليس الآن', 'Not now') : tr('إيقاف التحميل', 'Stop download')),
          ),
        ],
      ),
    );
  }
}
