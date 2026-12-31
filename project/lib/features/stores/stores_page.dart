import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../shared/app.dart';
import 'store_form_page.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

class StoresPage extends StatelessWidget {
  const StoresPage({super.key});

  void _open(BuildContext context, [Store? store]) => Navigator.push(
      context, MaterialPageRoute<void>(builder: (_) => StoreFormPage(store: store)));

  Future<void> _delete(BuildContext context, Store s) async {
    if (!await confirm(context, tr('حذف «${s.name}»؟', 'Delete “${s.name}”?'), tr('حذف', 'Delete'))) return;
    if (await db.deleteStore(s.id)) {
      await deletePhoto(s.photo);
    } else if (context.mounted) {
      showMessage(context, tr('لا يمكن حذف متجر له أسعار مسجلة', 'A store with recorded prices cannot be deleted'));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: AppTitle(tr('المتاجر', 'Stores'))),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _open(context),
          icon: const Icon(Icons.add_business),
          label: Text(tr('متجر جديد', 'New store')),
        ),
        body: StreamBuilder(
          stream: db.watchStores(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const SizedBox();
            if (snapshot.data!.isEmpty) return Center(child: Text(tr('لا توجد متاجر بعد', 'No stores yet')));
            return ListView(
              padding: const EdgeInsets.only(bottom: 88),
              children: [
                for (final s in snapshot.data!)
                  ListTile(
                    leading: SavedPhoto(s.photo, size: 48, icon: Icons.storefront),
                    title: Text(s.name),
                    subtitle: Text(s.latitude == null
                        ? tr('الموقع غير محدد، اضغط لتحديثه', 'Location not set, tap to update')
                        : tr('الموقع محفوظ', 'Location saved')),
                    onTap: () => _open(context, s),
                    trailing: IconButton(
                      tooltip: tr('حذف', 'Delete'),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _delete(context, s),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}
