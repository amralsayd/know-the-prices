import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/language.dart';

class MapStore {
  const MapStore(this.name, this.latitude, this.longitude);
  final String name;
  final double latitude;
  final double longitude;
}

List<MapStore> parseOverpass(String body) {
  final elements = (jsonDecode(body) as Map<String, dynamic>)['elements'] as List;
  final result = <MapStore>[];
  for (final e in elements.cast<Map<String, dynamic>>()) {
    final tags = e['tags'] as Map<String, dynamic>? ?? const {};
    final name = (tags[isEnglish ? 'name:en' : 'name:ar'] ?? tags['name']) as String?;
    // المباني تأتي إحداثياتها في center.
    final at = (e['center'] ?? e) as Map<String, dynamic>;
    final lat = at['lat'] as num?;
    final lon = at['lon'] as num?;
    if (name != null && lat != null && lon != null) {
      result.add(MapStore(name, lat.toDouble(), lon.toDouble()));
    }
  }
  return result;
}

/// المتاجر والصيدليات المسماة داخل حدود الخريطة، من OpenStreetMap.
Future<List<MapStore>> fetchStores(double south, double west, double north, double east) async {
  final box = '$south,$west,$north,$east';
  final response = await http.post(
    Uri.parse('https://overpass-api.de/api/interpreter'),
    headers: {'User-Agent': 'KnowThePrices/0.2 (com.knowtheprices.app)'},
    body: {
      'data': '[out:json][timeout:20];'
          '(nwr[shop][name]($box);nwr[amenity=pharmacy][name]($box););out tags center 150;',
    },
  ).timeout(const Duration(seconds: 25));
  if (response.statusCode != 200) throw http.ClientException('HTTP ${response.statusCode}');
  return parseOverpass(utf8.decode(response.bodyBytes));
}
