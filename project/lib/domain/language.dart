/// لغة الواجهة الحالية: ar أو en.
String languageCode = 'ar';

bool get isEnglish => languageCode == 'en';

/// كل نص في الواجهة مكتوب باللغتين في مكانه.
String tr(String arabic, String english) => isEnglish ? english : arabic;

/// التصنيفات الجاهزة محفوظة بالعربية، وتُعرض بلغة الواجهة. تصنيفات المستخدم تبقى كما كتبها.
String categoryLabel(String name) => isEnglish ? _categories[name] ?? name : name;

const _categories = {
  'بقالة': 'Groceries',
  'ألبان وأجبان': 'Dairy and cheese',
  'خضار وفواكه': 'Fruit and vegetables',
  'لحوم ودواجن وأسماك': 'Meat, poultry and fish',
  'مخبوزات': 'Bakery',
  'مشروبات': 'Drinks',
  'حلويات وتسالي': 'Sweets and snacks',
  'منظفات': 'Cleaning',
  'عناية شخصية': 'Personal care',
  'مستلزمات أطفال': 'Baby supplies',
  'صيدلية': 'Pharmacy',
  'إلكترونيات': 'Electronics',
  'أدوات منزلية': 'Household',
  'ملابس': 'Clothing',
};
