import 'package:flutter/material.dart';

import '../../domain/language.dart';
import '../../shared/app_language.dart';
import '../../shared/brand.dart';
import '../about/privacy_page.dart';
import '../addons/addons_page.dart';
import '../permissions/permissions_page.dart';
import '../profile/profile_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: AppTitle(tr('الإعدادات', 'Settings'))),
        body: ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(tr('لغة التطبيق', 'App language')),
              subtitle: const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Align(
                    alignment: AlignmentDirectional.centerStart, child: LanguageSwitch()),
              ),
            ),
            const Divider(),
            for (final (icon, title, note, page) in [
              (
                Icons.person_outline,
                tr('بياناتي', 'My details'),
                tr('الدولة والعملة والاسم', 'Country, currency and name'),
                const ProfilePage(),
              ),
              (
                Icons.extension_outlined,
                tr('الخصائص الإضافية', 'Extra features'),
                tr('تحميل البحث بالصوت والصورة أو حذفهما', 'Download or delete voice and photo search'),
                const AddonsPage(),
              ),
              (
                Icons.shield_outlined,
                tr('الصلاحيات', 'Permissions'),
                tr('الكاميرا والميكروفون والموقع', 'Camera, microphone and location'),
                const PermissionsPage(),
              ),
              (
                Icons.privacy_tip_outlined,
                tr('سياسة الخصوصية', 'Privacy policy'),
                tr('ما يُحفظ على جوالك وما يُرسل عبر الإنترنت', 'What stays on your phone and what is sent'),
                const PrivacyPage(),
              ),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(title),
                subtitle: Text(note),
                onTap: () =>
                    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page)),
              ),
          ],
        ),
      );
}

/// اسم كل لغة مكتوب بها حتى يعرفها من لا يقرأ الأخرى.
class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context) => SegmentedButton<String>(
        segments: const [
          ButtonSegment(value: 'ar', label: Text('العربية')),
          ButtonSegment(value: 'en', label: Text('English')),
        ],
        selected: {languageCode},
        onSelectionChanged: (v) => setLanguage(v.first),
      );
}
