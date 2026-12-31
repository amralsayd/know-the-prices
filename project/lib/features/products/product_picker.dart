import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../domain/text_utils.dart';
import '../../shared/app.dart';
import '../../domain/language.dart';

/// قائمة بحث لاختيار منتج محفوظ، وتعيد رقمه.
Future<int?> pickProduct(BuildContext context, List<Product> products, {Widget? header}) =>
    showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ProductPicker(products, header),
    );

class _ProductPicker extends StatefulWidget {
  const _ProductPicker(this.products, this.header);
  final List<Product> products;
  final Widget? header;

  @override
  State<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends State<_ProductPicker> {
  String _search = '';

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          children: [
            if (widget.header != null) ...[widget.header!, const SizedBox(height: 12)],
            TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration:
                  InputDecoration(hintText: tr('ابحث عن المنتج', 'Search for the product'), prefixIcon: Icon(Icons.search)),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final p in widget.products)
                    if (normalizeArabic(p.name).contains(normalizeArabic(_search)))
                      ListTile(
                        leading: SavedPhoto(p.photo, size: 40),
                        title: Text(p.name),
                        onTap: () => Navigator.pop(context, p.id),
                      ),
                ],
              ),
            ),
          ],
        ),
      );
}
