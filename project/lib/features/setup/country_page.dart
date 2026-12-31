import 'package:flutter/material.dart';

import '../../domain/countries.dart';
import '../../shared/app.dart';
import '../settings/settings_page.dart';
import '../transfer/transfer_actions.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

class CountryPage extends StatelessWidget {
  const CountryPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: AppTitle(tr('اختر دولتك', 'Choose your country'))),
        body: ListView(
          children: [
            const SizedBox(height: 16),
            const Center(child: AppLogo(size: 140)),
            const SizedBox(height: 16),
            const Center(child: LanguageSwitch()),
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(tr('تُستخدم الدولة لتحديد عملة الأسعار، ويمكنك تغييرها لاحقًا.', 'Your country sets the currency of prices. You can change it later.')),
            ),
            ListTile(
              leading: const Icon(Icons.settings_backup_restore),
              title: Text(tr('عندي نسخة احتياطية', 'I have a backup')),
              subtitle: Text(tr('استرجاع المنتجات والأسعار من ملف', 'Restore products and prices from a file')),
              onTap: () => openTransferFile(context),
            ),
            const Divider(),
            for (final c in countries)
              ListTile(
                title: Text(c.name),
                subtitle: Text(c.currencyName),
                onTap: () => db.setCountry(c.code),
              ),
          ],
        ),
      );
}
