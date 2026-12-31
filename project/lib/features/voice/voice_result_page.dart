import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../domain/text_utils.dart';
import '../../domain/voice_parser.dart';
import '../../shared/app.dart';
import '../products/product_form_page.dart';
import '../products/product_page.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

/// المنتجات المحفوظة الأقرب لما قيل، أو إضافته منتجًا جديدًا.
class VoiceResultPage extends StatelessWidget {
  const VoiceResultPage({super.key, required this.spoken, required this.matches});
  final SpokenProduct spoken;
  final List<ProductSummary> matches;

  @override
  Widget build(BuildContext context) {
    void open(Widget page) => Navigator.pushReplacement(
        context, MaterialPageRoute<void>(builder: (_) => page));
    return Scaffold(
      appBar: AppBar(title: AppTitle(tr('ما فهمته من كلامك', 'What I understood'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('المنتج: ${spoken.name.isEmpty ? 'غير واضح' : spoken.name}', 'Product: ${spoken.name.isEmpty ? 'unclear' : spoken.name}')),
                  if (spoken.price != null)
                    Text(tr('السعر: ${formatAmount(spoken.price!)} ${country.currencyName}', 'Price: ${formatAmount(spoken.price!)} ${country.currencyName}')),
                  if (spoken.store != null) Text(tr('المتجر: ${spoken.store}', 'Store: ${spoken.store}')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (matches.isNotEmpty)
            Text(spoken.price == null ? tr('هل تقصد أحد هذه؟', 'Did you mean one of these?') : tr('سعر لمنتج محفوظ؟ اختره', 'A price for a saved product? Choose it'), style: Theme.of(context).textTheme.titleMedium),
          for (final s in matches)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: SavedPhoto(s.product.photo, size: 56),
              title: Text(s.product.name),
              subtitle: Text(s.min == null ? tr('لا يوجد سعر', 'No price') : tr('أرخص سعر ${formatAmount(s.min!)}', 'Lowest price ${formatAmount(s.min!)}')),
              onTap: () =>
                  open(ProductPage(s.product.id, price: spoken.price, store: spoken.store)),
            ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () => open(ProductFormPage(
                name: spoken.name,
                price: spoken.price,
                store: spoken.store,
                categoryName: spoken.category)),
            icon: const Icon(Icons.add),
            label: Text(tr('إضافة منتج جديد', 'Add new product')),
          ),
        ],
      ),
    );
  }
}
