import '../../domain/language.dart';

class Release {
  const Release(this.version, this.date, this.changes);
  final String version;

  /// التاريخ بصيغة يوم/شهر/سنة.
  final String date;
  final List<String> changes;
}

/// الأحدث أولًا. أضف عنصرًا هنا مع كل رفع لرقم النسخة في pubspec.yaml.
List<Release> get releases => [
  Release('0.8.2', '31/12/2026', [
    tr('صفحة «سياسة الخصوصية» في الإعدادات', '“Privacy policy” page in Settings'),
    tr('وصف أدق لاستخدام الإنترنت، ومنه البيانات التشخيصية لقارئ الباركود', 'A more accurate description of internet use, including the barcode reader\'s diagnostic data'),
    tr('الفئات العمرية تبدأ من 18 سنة', 'Age groups start at 18'),
  ]),
  Release('0.8.1', '31/12/2026', [
    tr('أسماء المنتجات والعناوين الطويلة تظهر في سطرين بدل أن تُقص', 'Long product names and titles use two lines instead of being cut off'),
    tr('شاشة الفتح تملأ الشاشة كلها', 'The opening screen fills the whole display'),
    tr('تصحيح الفاصلة في قائمة الأسعار بالإنجليزية', 'Correct comma in the English price list'),
  ]),
  Release('0.8.0', '29/12/2026', [
    tr('التطبيق بالعربية أو الإنجليزية، من صفحة «الإعدادات»', 'The app in Arabic or English, from the “Settings” page'),
    tr('أيقونة جديدة، وشعار كبير عند الفتح ومصغر في الصفحات', 'New icon, large when the app opens and small on its pages'),
  ]),
  Release('0.7.1', '29/12/2026', [
    tr('صفحة «الصلاحيات» لعرض صلاحيات الكاميرا والميكروفون والموقع والتحكم فيها', '“Permissions” page to view and control camera, microphone and location access'),
  ]),
  Release('0.7.0', '29/12/2026', [
    tr('البحث والإضافة بالصوت على أي جوال، بعد تحميل الخاصية مرة واحدة', 'Voice search and entry on any phone, after downloading the feature once'),
    tr('البحث بشكل المنتج أصبح خاصية اختيارية، فصار التطبيق أصغر', 'Search by product look is now optional, so the app is smaller'),
    tr('صفحة «الخصائص الإضافية» لتحميل الخصائص أو حذفها، مع عرض حجم كل ملف ومصدره ورخصته قبل تحميله', '“Extra features” page to download or delete features, showing each file\'s size, source and license first'),
  ]),
  Release('0.6.3', '29/12/2026', [
    tr('رفع الأزرار السفلية فوق شريط التنقل في كل الشاشات', 'Bottom buttons raised above the navigation bar on every screen'),
  ]),
  Release('0.6.2', '29/12/2026', [
    tr('قراءة صحيحة للسعر الذي تُكتب هللاته بخط أصغر، مثل 22.50 بدل 2250', 'Correct reading of prices with small decimals, such as 22.50 instead of 2250'),
  ]),
  Release('0.6.1', '29/12/2026', [
    tr('تعديل سعر مسجل أو متجره من صفحة المنتج', 'Edit a recorded price or its store from the product page'),
  ]),
  Release('0.6.0', '29/12/2026', [
    tr('نسخة احتياطية كاملة في ملف، واسترجاعها على الجوال نفسه أو جوال جديد', 'Full backup to a file, restored on the same phone or a new one'),
    tr('مشاركة منتج أو مجموعة منتجات بأسعارها وصورها مع مستخدم آخر', 'Share one or more products with their prices and photos with another user'),
    tr('فتح ملف من مستخدم آخر ودمجه مع بياناتك دون حذف أو تكرار', 'Open another user\'s file and merge it without deleting or duplicating'),
  ]),
  Release('0.5.0', '29/12/2026', [
    tr('البحث وإضافة المنتجات بالصوت، والتعرف يتم على الجوال فقط', 'Voice search and entry, recognised on the phone only'),
    tr('قراءة اسم المنتج وسعره من مجلة الإعلانات', 'Reads the product name and price from a flyer'),
    tr('اختيار أكثر من منتج من صفحة المجلة نفسها دون إعادة التصوير', 'Pick several products from one flyer page without a new photo'),
    tr('البحث يجد المنتج بأي ترتيب للكلمات', 'Search finds a product whatever the word order'),
  ]),
  Release('0.4.0', '28/12/2026', [
    tr('البحث بصورة المنتج داخل منتجاتك المحفوظة', 'Search your saved products by photo'),
    tr('البحث بمنتج من مجلة إعلانات بعد تحديده بالإطار', 'Search for a product framed in a flyer'),
  ]),
  Release('0.3.4', '28/12/2026', [
    tr('صفحة «عن التطبيق» وفيها النسخة والتواريخ وآخر التحديثات', '“About” page with version, dates and latest updates'),
  ]),
  Release('0.3.3', '28/12/2026', [
    tr('قراءة أدق وأسرع لبطاقة السعر', 'Faster, more accurate price label reading'),
    tr('قص الصور وتدويرها', 'Crop and rotate photos'),
    tr('معرض صور لكل منتج، مع ربط الصورة بمتجر', 'Photo gallery for each product, with a store for each photo'),
  ]),
  Release('0.3.2', '28/12/2026', [
    tr('اقتراح الصورة المحللة صورةً للمنتج', 'Suggests the analysed photo as the product photo'),
  ]),
  Release('0.3.1', '28/12/2026', [
    tr('قراءة الاسم والسعر والباركود من بطاقة السعر على الرف', 'Reads name, price and barcode from the shelf label'),
    tr('التعرف على الأكواد الداخلية للمتاجر', 'Recognises stores\' internal codes'),
  ]),
  Release('0.3.0', '28/12/2026', [
    tr('شرح للمنتج يشمله البحث', 'Product description, included in search'),
    tr('ربط المنتجات: حجم مختلف أو طعم مختلف', 'Linked products: different size or flavour'),
    tr('صورة المتجر بجانب أسعاره', 'Store photo next to its prices'),
  ]),
  Release('0.2.0', '28/12/2026', [
    tr('المتاجر بالصورة والموقع، مع خريطة اختيارية', 'Stores with photo and location, with an optional map'),
    tr('اقتراح أقرب متجر عند تسجيل السعر', 'Suggests the nearest store when recording a price'),
    tr('صفحة «بياناتي»', '“My details” page'),
  ]),
  Release('0.1.0', '28/12/2026', [
    tr('قراءة الباركود وتسجيل المنتجات والأسعار', 'Barcode scanning, and recording products and prices'),
    tr('عرض أرخص سعر والحكم على السعر الحالي', 'Shows the lowest price and judges the current one'),
    tr('التصنيفات والبحث', 'Categories and search'),
  ]),
];
