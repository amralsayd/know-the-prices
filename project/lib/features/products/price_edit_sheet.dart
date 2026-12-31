import 'package:flutter/material.dart';

import '../../data/database.dart';
import '../../domain/countries.dart';
import '../../domain/text_utils.dart';
import '../../shared/app.dart';
import '../../domain/language.dart';

/// تصحيح سعر مسجل أو متجره. تاريخ التسجيل والعملة لا يتغيران.
Future<void> editPrice(BuildContext context, PriceEntry entry, List<String> stores) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _PriceEditSheet(entry, stores),
    );

class _PriceEditSheet extends StatefulWidget {
  const _PriceEditSheet(this.entry, this.stores);
  final PriceEntry entry;
  final List<String> stores;

  @override
  State<_PriceEditSheet> createState() => _PriceEditSheetState();
}

class _PriceEditSheetState extends State<_PriceEditSheet> {
  final _form = GlobalKey<FormState>();
  late final _price = TextEditingController(text: formatAmount(widget.entry.price.amount));
  late final _store = TextEditingController(text: widget.entry.store);
  final _storeFocus = FocusNode();
  bool _saving = false;

  @override
  void dispose() {
    _price.dispose();
    _store.dispose();
    _storeFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    _saving = true;
    await db.updatePrice(widget.entry.price.id,
        amount: parsePrice(_price.text)!, store: _store.text.trim());
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 24, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr('تعديل سعر ${formatDate(widget.entry.price.createdAt)}', 'Edit price from ${formatDate(widget.entry.price.createdAt)}'),
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _price,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                    labelText: tr('السعر الصحيح', 'Correct price'),
                    suffixText: currencyName(widget.entry.price.currency)),
                validator: (v) => parsePrice(v!) == null ? tr('اكتب سعرًا صحيحًا', 'Enter a valid price') : null,
              ),
              const SizedBox(height: 16),
              StoreField(controller: _store, focusNode: _storeFocus, stores: widget.stores),
              const SizedBox(height: 16),
              FilledButton(onPressed: _save, child: Text(tr('حفظ التعديل', 'Save changes'))),
            ],
          ),
        ),
      );
}
