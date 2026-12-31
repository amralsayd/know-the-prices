import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/database.dart';
import '../../shared/app.dart';
import '../../shared/location.dart';
import 'store_map_page.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

/// إضافة متجر دون خريطة، أو تحديث بياناته مع خريطة اختيارية.
class StoreFormPage extends StatefulWidget {
  const StoreFormPage({super.key, this.store});
  final Store? store;

  @override
  State<StoreFormPage> createState() => _StoreFormPageState();
}

class _StoreFormPageState extends State<StoreFormPage> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.store?.name);
  late String? _photo = widget.store?.photo;
  late LatLng? _point = widget.store?.latitude == null
      ? null
      : LatLng(widget.store!.latitude!, widget.store!.longitude!);
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<LatLng?> _locate() async {
    setState(() => _busy = true);
    try {
      final p = await currentPosition();
      return LatLng(p.latitude, p.longitude);
    } on LocationUnavailable catch (e) {
      if (mounted) showMessage(context, e.message);
      return null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _useCurrent() async {
    final point = await _locate();
    if (point != null && mounted) setState(() => _point = point);
  }

  Future<void> _openMap() async {
    final center = _point ?? await _locate();
    if (center == null || !mounted) return;
    final picked = await Navigator.push(
        context, MaterialPageRoute<PickedPlace>(builder: (_) => StoreMapPage(center: center)));
    if (picked == null || !mounted) return;
    setState(() => _point = picked.point);
    final name = picked.name;
    if (name == null || name == _name.text.trim()) return;
    if (await confirm(context, tr('تغيير اسم المتجر إلى «$name»؟', 'Change the store name to “$name”?'), tr('تغيير', 'Change'))) _name.text = name;
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final name = _name.text.trim();
    final old = widget.store;
    final navigator = Navigator.of(context);
    if (await db.storeExists(name, exceptId: old?.id)) {
      if (mounted) showMessage(context, tr('هذا المتجر مسجل من قبل', 'This store is already saved'));
      return;
    }
    await db.saveStore(
      id: old?.id,
      name: name,
      photo: _photo,
      latitude: _point?.latitude,
      longitude: _point?.longitude,
    );
    if (old?.photo != _photo) await deletePhoto(old?.photo);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: AppTitle(widget.store == null ? tr('متجر جديد', 'New store') : tr('تحديث بيانات المتجر', 'Update store details'))),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(child: SavedPhoto(_photo, size: 140, icon: Icons.storefront)),
              PhotoButtons(
                cameraLabel: tr('صوّر المتجر', 'Photograph store'),
                onPhoto: (photo) => setState(() => _photo = photo),
              ),
              if (_photo != null)
                Center(
                  child: TextButton.icon(
                    onPressed: () async {
                      final edited = await editPhoto(_photo!);
                      if (edited != null && mounted) setState(() => _photo = edited);
                    },
                    icon: const Icon(Icons.crop),
                    label: Text(tr('قص الصورة', 'Crop photo')),
                  ),
                ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _name,
                decoration: InputDecoration(labelText: tr('اسم المتجر', 'Store name')),
                validator: (v) => v!.trim().isEmpty ? tr('اكتب اسم المتجر', 'Enter the store name') : null,
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(_point == null ? Icons.location_off : Icons.location_on),
                title: Text(_point == null ? tr('الموقع غير محدد (اختياري)', 'Location not set (optional)') : tr('تم تحديد الموقع', 'Location set')),
                subtitle: Text(tr('يساعد التطبيق على اقتراح أقرب متجر عند تسجيل السعر.', 'Helps the app suggest the nearest store when you record a price.')),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : _useCurrent,
                icon: const Icon(Icons.my_location),
                label: Text(_busy ? tr('جارٍ تحديد الموقع…', 'Finding your location…') : tr('استخدم موقعي الحالي', 'Use my current location')),
              ),
              if (widget.store != null)
                OutlinedButton.icon(
                  onPressed: _busy ? null : _openMap,
                  icon: const Icon(Icons.map_outlined),
                  label: Text(tr('تحديد من الخريطة (يحتاج إنترنت)', 'Choose on the map (needs internet)')),
                ),
              if (widget.store != null)
                Text(
                  tr('عند فتح الخريطة تُرسل المنطقة المعروضة إلى خدمات OpenStreetMap لتحميلها، وقد تدل على موقعك.', 'Opening the map sends the area shown to OpenStreetMap services to load it. This may reveal your location.'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              const SizedBox(height: 24),
              FilledButton(onPressed: _busy ? null : _save, child: Text(tr('حفظ', 'Save'))),
            ],
          ),
        ),
      );
}
