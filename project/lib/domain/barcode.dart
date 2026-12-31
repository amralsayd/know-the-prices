class ScannedCode {
  const ScannedCode(this.value, {required this.isGlobal});
  final String value;

  /// باركود عالمي للمنتج، وليس كودًا داخليًا للمتجر.
  final bool isGlobal;
}

/// يفحص الطول ورقم التحقق، ويستبعد البدايات المحجوزة للاستخدام داخل المتاجر.
bool isGlobalBarcode(String code) {
  if (!RegExp(r'^(\d{8}|\d{12}|\d{13})$').hasMatch(code)) return false;
  final digits = [for (final c in code.split('')) int.parse(c)];
  var sum = 0;
  // الرقم السابق لرقم التحقق وزنه 3 في كل الأنواع.
  for (var i = digits.length - 2, weight = 3; i >= 0; i--, weight = 4 - weight) {
    sum += digits[i] * weight;
  }
  if ((10 - sum % 10) % 10 != digits.last) return false;
  if (code.length == 8) return !RegExp('^[02]').hasMatch(code);
  return !RegExp('^(2|02|04)').hasMatch(code.padLeft(13, '0'));
}
