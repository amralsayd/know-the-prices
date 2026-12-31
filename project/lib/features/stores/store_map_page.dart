import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../shared/app.dart';
import 'nearby_stores.dart';
import '../../domain/language.dart';
import '../../shared/brand.dart';

class PickedPlace {
  const PickedPlace(this.point, [this.name]);
  final LatLng point;
  final String? name;
}

/// اختيار متجر من الخريطة أو وضع دبوس. تعيد [PickedPlace].
class StoreMapPage extends StatefulWidget {
  const StoreMapPage({super.key, required this.center});
  final LatLng center;

  @override
  State<StoreMapPage> createState() => _StoreMapPageState();
}

class _StoreMapPageState extends State<StoreMapPage> {
  final _map = MapController();
  List<MapStore> _stores = const [];
  PickedPlace? _picked;
  bool _loading = false;

  Future<void> _load() async {
    if (_loading) return;
    if (_map.camera.zoom < 14) {
      showMessage(context, tr('قرّب الخريطة أكثر لعرض المتاجر', 'Zoom in to show stores'));
      return;
    }
    setState(() => _loading = true);
    final b = _map.camera.visibleBounds;
    try {
      final stores = await fetchStores(b.south, b.west, b.north, b.east);
      if (!mounted) return;
      setState(() => _stores = stores);
      if (stores.isEmpty) {
        showMessage(context, tr('لا توجد متاجر مسجلة هنا. اضغط على مكان المتجر لوضع دبوس.', 'No stores are listed here. Tap the store\'s place to drop a pin.'));
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, tr('تعذر تحميل المتاجر. تأكد من الإنترنت، أو اضغط على المكان لوضع دبوس.', 'Could not load stores. Check your internet, or tap the place to drop a pin.'));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final picked = _picked;
    return Scaffold(
      appBar: AppBar(title: AppTitle(tr('تحديد من الخريطة', 'Choose on the map'))),
      body: Column(
        children: [
          Expanded(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: widget.center,
                initialZoom: 16,
                maxZoom: 19,
                onMapReady: _load,
                onTap: (_, point) => setState(() => _picked = PickedPlace(point)),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.knowtheprices.app',
                  maxNativeZoom: 19,
                ),
                MarkerLayer(
                  markers: [
                    for (final s in _stores)
                      Marker(
                        point: LatLng(s.latitude, s.longitude),
                        width: 40,
                        height: 40,
                        child: GestureDetector(
                          onTap: () => setState(() =>
                              _picked = PickedPlace(LatLng(s.latitude, s.longitude), s.name)),
                          child: const Icon(Icons.storefront, color: Color(0xFF1F5FA8), size: 30),
                        ),
                      ),
                    if (picked != null)
                      Marker(
                        point: picked.point,
                        width: 48,
                        height: 48,
                        alignment: Alignment.topCenter,
                        child: const IgnorePointer(
                          child: Icon(Icons.location_on, color: Color(0xFFB3261E), size: 48),
                        ),
                      ),
                  ],
                ),
                SimpleAttributionLayer.singleLink(text: '© OpenStreetMap contributors'),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    picked == null
                        ? tr('اضغط على متجر، أو على أي مكان لوضع دبوس.', 'Tap a store, or tap anywhere to drop a pin.')
                        : picked.name ?? tr('دبوس في المكان المحدد', 'Pin at the selected place'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _loading ? null : _load,
                          child: Text(_loading ? tr('جارٍ التحميل…', 'Loading…') : tr('اعرض متاجر المنطقة', 'Show stores in this area')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: picked == null ? null : () => Navigator.pop(context, picked),
                          child: Text(tr('اختيار', 'Select')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
