import 'dart:io';

import 'package:flutter/foundation.dart';

import '../domain/language.dart';

/// يعيد بناء الواجهة عند تغيير اللغة.
final appLanguage = ValueNotifier(languageCode);

/// ملف صغير يحفظ اختيار اللغة، لأنه مطلوب قبل إنشاء الملف الشخصي.
late File languageFile;

void loadLanguage() => _apply(
    languageFile.existsSync() && languageFile.readAsStringSync().trim() == 'en' ? 'en' : 'ar');

void setLanguage(String code) {
  languageFile
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(code);
  _apply(code);
}

void _apply(String code) {
  languageCode = code;
  appLanguage.value = code;
}
