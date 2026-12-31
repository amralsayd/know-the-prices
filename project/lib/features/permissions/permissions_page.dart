import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../shared/app.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

List<(Permission, IconData, String, String, String)> get _items => [
  (
    Permission.camera,
    Icons.photo_camera_outlined,
    tr('الكاميرا', 'Camera'),
    tr('قراءة الباركود، وتصوير بطاقات الأسعار والمنتجات والمتاجر.', 'Scanning barcodes, and taking photos of price labels, products and stores.'),
    tr('دونها يمكنك كتابة البيانات واختيار الصور من المعرض.', 'Without it you can type the details and pick photos from the gallery.'),
  ),
  (
    Permission.microphone,
    Icons.mic_none,
    tr('الميكروفون', 'Microphone'),
    tr('البحث والإضافة بالصوت. يعمل أثناء نافذة التسجيل فقط، ويُحذف التسجيل بعد تحليله.', 'Voice search and entry. It is used only while the recording window is open, and the recording is deleted after it is analysed.'),
    tr('دونها يمكنك البحث والإضافة بالكتابة.', 'Without it you can search and add by typing.'),
  ),
  (
    Permission.locationWhenInUse,
    Icons.location_on_outlined,
    tr('الموقع', 'Location'),
    tr('اقتراح أقرب متجر محفوظ، وتحديد موقع المتجر على الخريطة.', 'Suggesting the nearest saved store, and setting a store\'s place on the map.'),
    tr('دونها تختار المتجر بنفسك.', 'Without it you choose the store yourself.'),
  ),
];

/// الصلاحيات الممنوحة للتطبيق، ومنحها أو إزالتها.
class PermissionsPage extends StatefulWidget {
  const PermissionsPage({super.key});

  @override
  State<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends State<PermissionsPage> {
  final _granted = <Permission, bool>{};

  /// المستخدم قد يغير الصلاحية في إعدادات الجوال ثم يعود.
  late final _lifecycle = AppLifecycleListener(onResume: _refresh);

  @override
  void initState() {
    super.initState();
    _lifecycle;
    _refresh();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    for (final (permission, _, _, _, _) in _items) {
      _granted[permission] = await permission.isGranted;
    }
    if (mounted) setState(() {});
  }

  Future<void> _openSettings() async {
    if (!await openAppSettings() && mounted) {
      showMessage(context, tr('تعذر فتح الإعدادات. افتحها من إعدادات الجوال ثم التطبيقات.', 'Could not open settings. Open them from your phone\'s settings, under Apps.'));
    }
  }

  Future<void> _change(Permission permission, String name, bool allow) async {
    if (allow) {
      final status = await permission.request();
      await _refresh();
      if (!status.isPermanentlyDenied || !mounted) return;
      // بعد رفضين لا يعرض أندرويد سؤال الصلاحية مرة أخرى.
      if (await confirm(
          context,
          tr('رُفضت صلاحية $name من قبل، فلا يمكن منحها من هنا. '
          'افتح الإعدادات، ثم «الأذونات»، ثم «$name»، واختر السماح.', '$name permission was denied before, so it cannot be granted here. Open settings, then “Permissions”, then “$name”, and choose Allow.'),
          tr('فتح الإعدادات', 'Open settings'))) {
        await _openSettings();
      }
      return;
    }
    // أندرويد لا يتيح للتطبيق إزالة صلاحيته فورًا.
    if (await confirm(
        context,
        tr('إزالة الصلاحية تتم من إعدادات الجوال. '
        'افتح الإعدادات، ثم «الأذونات»، ثم «$name»، واختر عدم السماح.', 'Permissions are removed in your phone\'s settings. Open settings, then “Permissions”, then “$name”, and choose Don\'t allow.'),
        tr('فتح الإعدادات', 'Open settings'))) {
      await _openSettings();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: AppTitle(tr('الصلاحيات', 'Permissions'))),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(tr('كل صلاحية اختيارية، والتطبيق يعمل دونها بالكتابة. '
                'الصور والصوت تُحلل على جوالك ولا تُرسل.', 'Every permission is optional, and the app works without them by typing. Photos and voice are analysed on your phone and never sent.')),
            const SizedBox(height: 8),
            for (final (permission, icon, name, purpose, without) in _items)
              Card(
                margin: const EdgeInsets.only(top: 12),
                child: SwitchListTile(
                  secondary: Icon(icon),
                  title: Text(
                      tr('$name: ${_granted[permission] ?? false ? 'مسموحة' : 'غير مسموحة'}', '$name: ${_granted[permission] ?? false ? 'allowed' : 'not allowed'}')),
                  subtitle: Text('$purpose\n$without'),
                  isThreeLine: true,
                  value: _granted[permission] ?? false,
                  onChanged: _granted[permission] == null
                      ? null
                      : (allow) => _change(permission, name, allow),
                ),
              ),
            const SizedBox(height: 16),
            Text(tr('الإنترنت: لا يعرض له أندرويد مفتاحًا. يستخدمه التطبيق لتحميل خاصية وافقت عليها، '
                'ولخريطة المتاجر عندما تفتحها. وقارئ الباركود من Google قد يرسل بيانات تشخيصية عن الجوال والأداء، دون صورك أو أسعارك. '
                'التفاصيل في «سياسة الخصوصية».', 'Internet: Android offers no switch for it. The app uses it to download a feature you approved, and for the store map when you open it. Google\'s barcode reader may also send diagnostic data about the phone and performance, without your photos or prices. See “Privacy policy” for details.')),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _openSettings,
              icon: const Icon(Icons.settings_outlined),
              label: Text(tr('فتح إعدادات التطبيق في الجوال', 'Open the app\'s settings on the phone')),
            ),
          ],
        ),
      );
}
