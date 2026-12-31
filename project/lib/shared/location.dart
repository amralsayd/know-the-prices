import 'package:geolocator/geolocator.dart';

import '../data/database.dart';
import 'app.dart';
import '../domain/language.dart';

class LocationUnavailable implements Exception {
  const LocationUnavailable(this.message);
  final String message;
}

const _settings = LocationSettings(timeLimit: Duration(seconds: 15));

/// موقع الجوال الحالي، مع طلب الإذن عند الحاجة.
Future<Position> currentPosition() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw LocationUnavailable(tr('شغّل خدمة الموقع في الجوال ثم أعد المحاولة.', 'Turn on location on your phone, then try again.'));
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
  if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
    throw LocationUnavailable(tr('اسمح للتطبيق باستخدام الموقع من إعدادات الجوال.', 'Allow the app to use your location in your phone\'s settings.'));
  }
  try {
    return await Geolocator.getCurrentPosition(locationSettings: _settings);
  } catch (_) {
    throw LocationUnavailable(tr('تعذر تحديد الموقع. جرّب في مكان مفتوح.', 'Could not find your location. Try in an open area.'));
  }
}

/// أقرب متجر ضمن المسافة بالمتر.
Store? nearestStore(List<Store> stores, double latitude, double longitude, {double within = 300}) {
  Store? best;
  var bestDistance = within;
  for (final s in stores) {
    if (s.latitude == null || s.longitude == null) continue;
    final d = Geolocator.distanceBetween(latitude, longitude, s.latitude!, s.longitude!);
    if (d <= bestDistance) {
      best = s;
      bestDistance = d;
    }
  }
  return best;
}

/// أقرب متجر محفوظ، وإلا آخر متجر مستخدم. لا يطلب إذن الموقع من المستخدم.
Future<String?> suggestStore(List<Store> stores) async {
  if (stores.any((s) => s.latitude != null)) {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        final here = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(timeLimit: Duration(seconds: 4)));
        final near = nearestStore(stores, here.latitude, here.longitude);
        if (near != null) return near.name;
      }
    } catch (_) {
      // الموقع اقتراح إضافي فقط، فنكتفي بآخر متجر.
    }
  }
  return db.lastStore();
}
