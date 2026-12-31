import '../../domain/language.dart';

/// النسخة المنشورة على الإنترنت من السياسة نفسها. تولّدها الأداة tool/privacy_html.dart من هذا الملف.
const privacyUrl = 'https://amralsayd.github.io/know-the-prices/privacy.html';
const privacyContactUrl = 'https://github.com/amralsayd/know-the-prices/issues';

String get privacyTitle => tr('سياسة الخصوصية', 'Privacy policy');
String get privacyDate => tr('آخر تحديث: 31 ديسمبر 2026', 'Last updated: 31 December 2026');

/// كل قسم عنوان ثم فقراته.
List<(String, List<String>)> get privacySections => [
  (
    tr('الخلاصة', 'In short'),
    [
      tr('تخص هذه السياسة تطبيق «اعرف سعرها» لأندرويد. ما تسجله يبقى على جوالك. لا يوجد حساب، ولا خادم لنا، ولا إعلانات، ولا نبيع أي بيانات.',
          'This policy covers the “Know the Prices” app for Android. What you record stays on your phone. There is no account, no server of ours and no advertising, and we do not sell any data.'),
      tr('يتصل التطبيق بالإنترنت في ثلاث حالات فقط، وهي مشروحة بالأسفل: خريطة المتاجر، وتحميل الخصائص الإضافية، والبيانات التشخيصية لقارئ الباركود من Google.',
          'The app connects to the internet in three cases only, explained below: the store map, downloading extra features, and diagnostic data from Google\'s barcode reader.'),
    ],
  ),
  (
    tr('ما يُحفظ على جوالك', 'What is stored on your phone'),
    [
      tr('يحفظ التطبيق المنتجات والأسعار والمتاجر ومواقعها والصور، وما تكتبه في صفحة «بياناتي»: الدولة، والاسم والفئة العمرية والبريد إذا أضفتها. لا نستطيع الوصول إلى أي منها.',
          'The app stores your products, prices, stores and their locations, photos, and what you enter in “My details”: your country, and your name, age group and email if you add them. We cannot access any of it.'),
    ],
  ),
  (
    tr('الصلاحيات', 'Permissions'),
    [
      tr('الكاميرا: لقراءة الباركود وتصوير البطاقات والمنتجات والمتاجر. تُحلل الصور على جوالك ولا تُرسل.',
          'Camera: to scan barcodes and photograph labels, products and stores. Photos are analysed on your phone and are not sent.'),
      tr('الميكروفون: للبحث والإضافة بالصوت أثناء نافذة التسجيل فقط. يُحلل التسجيل على جوالك ثم يُحذف.',
          'Microphone: for voice search and entry, only while the recording window is open. The recording is analysed on your phone and then deleted.'),
      tr('الموقع: لاقتراح أقرب متجر محفوظ، ولتحديد مكان المتجر. يُستخدم والتطبيق مفتوح فقط.',
          'Location: to suggest the nearest saved store and to set a store\'s place. It is used only while the app is open.'),
      tr('كل صلاحية اختيارية، ويمكنك إيقافها من إعدادات الجوال.',
          'Every permission is optional, and you can turn it off in your phone\'s settings.'),
    ],
  ),
  (
    tr('ما يُرسل عبر الإنترنت', 'What is sent over the internet'),
    [
      tr('خريطة المتاجر: عندما تفتحها تُرسل حدود المنطقة المعروضة إلى خدمات OpenStreetMap وخدمة Overpass، لتحميل صور الخريطة وأسماء المتاجر. إذا بدأت الخريطة من مكانك فالمنطقة تدل على موقعك. لا يُرسل شيء إذا لم تفتح الخريطة.',
          'Store map: when you open it, the bounds of the area shown are sent to OpenStreetMap services and the Overpass service, to load map images and store names. If the map starts at your position, that area reveals your location. Nothing is sent if you do not open the map.'),
      tr('الخصائص الإضافية: تُحمّل من موقع Hugging Face بعد موافقتك، ولا يُرسل معها شيء مما سجلته.',
          'Extra features: they are downloaded from Hugging Face after you agree. Nothing you recorded is sent.'),
      tr('قارئ الباركود: يستخدم التطبيق مكتبة ML Kit من Google. تُقرأ الصورة على جوالك، لكن المكتبة قد ترسل إلى Google بيانات تشخيصية: الشركة المصنعة للجوال وطرازه ونسخة نظامه، واسم التطبيق ونسخته، ومعرّفًا خاصًا بتثبيت التطبيق، وقياسات الأداء ورموز الأخطاء. لا تشمل الصور ولا أرقام الباركود ولا أسعارك.',
          'Barcode reader: the app uses Google\'s ML Kit library. The image is read on your phone, but the library may send Google diagnostic data: the phone\'s manufacturer, model and system version, the app\'s name and version, an identifier for this installation of the app, performance measurements and error codes. It does not include your photos, barcode numbers or prices.'),
      tr('ككل اتصال بالإنترنت، ترى هذه الخدمات عنوان IP الخاص بك، وتعالج ما يصلها وفق سياساتها. كل هذه الاتصالات مشفرة أثناء النقل.',
          'As with any internet connection, these services see your IP address, and handle what they receive under their own policies. All of these connections are encrypted in transit.'),
    ],
  ),
  (
    tr('ما ترسله أنت', 'What you send yourself'),
    [
      tr('عندما تشارك منتجات أو تحفظ نسخة احتياطية، ينشئ التطبيق ملفًا وتختار أنت مكانه أو مستلمه. المنتجات المشاركة لا تحتوي صفحة «بياناتي» ولا مواقع المتاجر. النسخة الاحتياطية تحتوي كل بياناتك وهي غير مشفرة، فاحفظها في مكان تثق به.',
          'When you share products or save a backup, the app creates a file and you choose where it goes or who receives it. Shared products do not contain “My details” or store locations. A backup contains all your data and is not encrypted, so keep it somewhere you trust.'),
    ],
  ),
  (
    tr('الحفظ والحذف', 'Keeping and deleting data'),
    [
      tr('تبقى بياناتك على الجوال حتى تحذفها. يمكنك حذف المنتجات والأسعار والمتاجر من داخل التطبيق. ولحذف كل شيء احذف التطبيق، أو امسح بياناته من إعدادات الجوال.',
          'Your data stays on the phone until you delete it. You can delete products, prices and stores in the app. To delete everything, uninstall the app or clear its data in your phone\'s settings.'),
      tr('ليس لدينا نسخة من بياناتك. لذلك لا نستطيع استعادتها ولا حذفها نيابة عنك.',
          'We hold no copy of your data, so we cannot restore it or delete it for you.'),
    ],
  ),
  (
    tr('حماية البيانات', 'Security'),
    [
      tr('تُحفظ البيانات في مساحة التطبيق الخاصة التي يمنع أندرويد التطبيقات الأخرى من قراءتها. والنسخ التلقائي إلى Google Drive متوقف.',
          'Data is kept in the app\'s private storage, which Android prevents other apps from reading. Automatic backup to Google Drive is turned off.'),
    ],
  ),
  (
    tr('العمر', 'Age'),
    [
      tr('التطبيق موجه لمن أعمارهم 18 سنة فأكثر.', 'The app is intended for people aged 18 or older.'),
    ],
  ),
  (
    tr('التغييرات والتواصل', 'Changes and contact'),
    [
      tr('إذا تغيرت السياسة ننشر النسخة الجديدة هنا مع تاريخها.',
          'If this policy changes, we publish the new version here with its date.'),
      tr('للأسئلة عن الخصوصية راسل بريد المطوّر المذكور في صفحة التطبيق على Google Play، أو افتح سؤالًا في صفحة المشروع على GitHub. ما تكتبه هناك يراه الجميع، فلا تضف بيانات شخصية.',
          'For privacy questions, write to the developer email shown on the app\'s Google Play page, or open a question on the project\'s GitHub page. Anything posted there is public, so do not include personal details.'),
    ],
  ),
];
