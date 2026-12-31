import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../domain/text_utils.dart';
import '../../shared/app.dart';
import 'product_page.dart';
import 'product_picker.dart';
import '../../domain/language.dart';

/// المنتجات المرتبطة، مثل حجم أو طعم مختلف، مع أرخص سعر لكل منها.
class LinkedProducts extends StatefulWidget {
  const LinkedProducts({super.key, required this.productId});
  final int productId;

  @override
  State<LinkedProducts> createState() => _LinkedProductsState();
}

class _LinkedProductsState extends State<LinkedProducts> {
  late final _links = db.watchLinks(widget.productId, country.currency);

  Future<void> _add(List<LinkedProduct> current) async {
    final hidden = {widget.productId, for (final l in current) l.product.id};
    final all = await db.watchProducts(country.currency).first;
    if (!mounted) return;
    final options = [for (final s in all) if (!hidden.contains(s.product.id)) s.product];
    if (options.isEmpty) {
      showMessage(context, tr('لا توجد منتجات أخرى لربطها. أضف المنتج الآخر أولًا.', 'There are no other products to link. Add the other product first.'));
      return;
    }
    var kind = LinkKind.size;
    final id = await pickProduct(
      context,
      options,
      header: StatefulBuilder(
        builder: (_, setKind) => SegmentedButton<LinkKind>(
          segments: [
            for (final k in LinkKind.values) ButtonSegment(value: k, label: Text(k.label)),
          ],
          selected: {kind},
          onSelectionChanged: (v) => setKind(() => kind = v.first),
        ),
      ),
    );
    if (id != null) await db.linkProducts(widget.productId, id, kind);
  }

  Future<void> _remove(LinkedProduct link) async {
    if (await confirm(context, tr('فك الربط مع «${link.product.name}»؟ لن يُحذف المنتج.', 'Unlink “${link.product.name}”? The product will not be deleted.'), tr('فك الربط', 'Unlink'))) {
      await db.unlinkProducts(widget.productId, link.product.id);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _links,
        builder: (context, snapshot) {
          final links = snapshot.data ?? const <LinkedProduct>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(tr('منتجات مرتبطة', 'Linked products'), style: Theme.of(context).textTheme.titleMedium),
                  ),
                  TextButton.icon(
                    onPressed: () => _add(links),
                    icon: const Icon(Icons.add_link),
                    label: Text(tr('ربط منتج', 'Link a product')),
                  ),
                ],
              ),
              for (final l in links)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: SavedPhoto(l.product.photo, size: 40),
                  title: Text(l.product.name),
                  subtitle: Text(l.min == null
                      ? l.kind.label
                      : tr('${l.kind.label}، أرخص سعر ${formatAmount(l.min!)}', '${l.kind.label}, lowest price ${formatAmount(l.min!)}')),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute<void>(builder: (_) => ProductPage(l.product.id))),
                  trailing: IconButton(
                    tooltip: tr('فك الربط', 'Unlink'),
                    icon: const Icon(Icons.link_off),
                    onPressed: () => _remove(l),
                  ),
                ),
            ],
          );
        },
      );
}
