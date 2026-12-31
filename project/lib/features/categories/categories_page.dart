import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../shared/app.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  Future<void> _edit(BuildContext context, [ProductCategory? category]) async {
    final shown = category == null ? '' : categoryLabel(category.name);
    var name = shown;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(category == null ? tr('تصنيف جديد', 'New category') : tr('تعديل التصنيف', 'Edit category')),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          onChanged: (v) => name = v,
          decoration: InputDecoration(labelText: tr('اسم التصنيف', 'Category name')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, name.trim()), child: Text(tr('حفظ', 'Save'))),
        ],
      ),
    );
    if (result == null || result.isEmpty || result == shown) return;
    if (await db.categoryExists(result, exceptId: category?.id)) {
      if (context.mounted) showMessage(context, tr('هذا التصنيف موجود من قبل', 'This category already exists'));
      return;
    }
    category == null ? await db.addCategory(result) : await db.renameCategory(category.id, result);
  }

  Future<void> _delete(BuildContext context, ProductCategory c) async {
    if (await confirm(context, tr('حذف «${categoryLabel(c.name)}»؟ ستنتقل منتجاته إلى «غير مصنف».', 'Delete “${categoryLabel(c.name)}”? Its products will move to “Uncategorized”.'), tr('حذف', 'Delete'))) {
      await db.deleteCategory(c.id);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: AppTitle(tr('التصنيفات', 'Categories'))),
        floatingActionButton: FloatingActionButton(
          tooltip: tr('تصنيف جديد', 'New category'),
          onPressed: () => _edit(context),
          child: const Icon(Icons.add),
        ),
        body: StreamBuilder(
          stream: db.watchCategories(),
          builder: (context, snapshot) => ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              for (final c in snapshot.data ?? const <ProductCategory>[])
                ListTile(
                  title: Text(categoryLabel(c.name)),
                  onTap: () => _edit(context, c),
                  trailing: IconButton(
                    tooltip: tr('حذف', 'Delete'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(context, c),
                  ),
                ),
            ],
          ),
        ),
      );
}
