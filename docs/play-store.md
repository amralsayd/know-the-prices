# نشر «اعرف سعرها» على Google Play

هذا الملف فيه كل ما تنسخه إلى Play Console. الشروط مراجعة بتاريخ 31 ديسمبر 2026، وقد تغيّرها Google.

## قبل الرفع

1. جرّب النسخة 0.8.2 على جوال حقيقي: الباركود، وبطاقة السعر، والصوت، والخريطة، والنسخ الاحتياطي، وصفحة «سياسة الخصوصية».
2. ارفع التعديلات إلى GitHub، ثم فعّل الصفحة من إعدادات المستودع: Settings ثم Pages، واختر الفرع `main` والمجلد `/docs`.
3. افتح رابط السياسة في متصفح خاص وتأكد أنه يعمل: <https://amralsayd.github.io/know-the-prices/privacy.html>
4. احفظ نسخة من `project/android/release.jks` و `project/android/key.properties` خارج هذا الجهاز.

## الرفع الأول

اختر عند أول رفع استخدام مفتاحك الحالي في Play App Signing، ولا تترك Google ينشئ مفتاحًا جديدًا. بغير ذلك لا تُحدَّث النسخ المثبتة من ملف APK عن طريق المتجر.

ابنِ الحزمة بهذا الأمر:

```bash
docker compose run --rm flutter bash -c 'flutter build appbundle --release --target-platform android-arm64 && cp build/app/outputs/bundle/release/app-release.aab /dist/know-the-prices-0.8.2.aab'
```

ارفع كل نسخة برقم بناء أعلى من السابق، وهو الرقم بعد علامة `+` في `project/pubspec.yaml`.

## بيانات صفحة المتجر

| الحقل | القيمة |
|---|---|
| النوع | تطبيق، مجاني |
| الفئة | تسوق (Shopping) |
| البريد | بريد مخصص للتطبيق، لأنه يظهر للجميع |
| سياسة الخصوصية | <https://amralsayd.github.io/know-the-prices/privacy.html> |
| الأيقونة | `docs/store/icon-512.png` |
| الغلاف | `docs/store/feature-graphic-ar.png` و `docs/store/feature-graphic-en.png` |
| اللقطات | مجلد `docs/store/screenshots`، أربع لكل لغة |

اللقطات بالترتيب المقترح: `price-check` ثم `products` ثم `settings` ثم `opening`.

### النصوص العربية

الاسم:

```text
اعرف سعرها: مقارنة الأسعار
```

الوصف القصير:

```text
اعرف هل السعر أمامك فرصة أم غالٍ، بمقارنته بأسعار سجّلتها بنفسك.
```

الوصف الكامل:

```text
هل السعر الذي أمامك جيد فعلًا؟ يقارنه «اعرف سعرها» بالأسعار التي سجّلتها من قبل، ويخبرك هل هو فرصة أم مناسب أم غالٍ.

كيف يعمل
سجّل سعر المنتج واسم المتجر عند الشراء. في المرة القادمة اكتب السعر الذي أمامك، فترى أقل سعر سجّلته والسعر المعتاد والأعلى.

المزايا
• إضافة المنتج بمسح الباركود، أو تصوير بطاقة السعر على الرف، أو الكتابة.
• البحث والإضافة بالصوت، بعد تحميل خاصية اختيارية.
• البحث عن منتجاتك المحفوظة من صورة أو من صفحة في مجلة إعلانات.
• تصنيفات، ومتاجر بصورها ومواقعها، ومعرض صور لكل منتج.
• ربط الأحجام والنكهات المختلفة للمنتج نفسه.
• نسخة احتياطية في ملف، ومشاركة منتجات تختارها مع شخص آخر.
• واجهة بالعربية والإنجليزية.

الخصوصية
لا يوجد حساب ولا إعلانات. منتجاتك وأسعارك وصورك تبقى على جوالك، وتحليل الصور والصوت يتم عليه. تفاصيل ما يُرسل عبر الإنترنت في سياسة الخصوصية.

ملاحظات
• الأسعار هي التي تسجلها أنت. لا يجلب التطبيق أسعارًا من المتاجر.
• قراءة البطاقات والصوت قد تخطئ، فراجع القيمة قبل الحفظ.
• حذف التطبيق يحذف بياناته، فاحفظ نسخة احتياطية قبل ذلك.
```

### النصوص الإنجليزية

الاسم:

```text
Know the Prices: Price Tracker
```

الوصف القصير:

```text
See if a price is a bargain or expensive, using the prices you recorded.
```

الوصف الكامل:

```text
Is the price in front of you really good? Know the Prices compares it with the prices you recorded before, and tells you whether it is a bargain, fair or expensive.

How it works
Record a product's price and store when you shop. Next time, type the price in front of you to see the lowest, usual and highest prices you recorded.

Features
• Add a product by scanning its barcode, photographing the shelf price label, or typing.
• Search and add by voice, after downloading an optional feature.
• Find your saved products from a photo or a page of a store flyer.
• Categories, stores with photos and locations, and a photo gallery for each product.
• Link different sizes and flavours of the same product.
• Back up to a file, and share chosen products with someone else.
• Arabic and English.

Privacy
No account and no ads. Your products, prices and photos stay on your phone, where photos and voice are analysed. The privacy policy explains what is sent over the internet.

Please note
• The prices are the ones you record. The app does not fetch prices from stores.
• Label and voice reading can make mistakes, so check the value before saving.
• Uninstalling the app deletes its data, so save a backup first.
```

## نموذج أمان البيانات (Data safety)

الإجابات مبنية على كود التطبيق وعلى [إفصاح ML Kit](https://developers.google.com/ml-kit/android-data-disclosure). أنت المسؤول عن صحتها أمام Google، فراجعها قبل الإرسال.

| السؤال | الإجابة |
|---|---|
| هل يجمع التطبيق بيانات أو يشاركها؟ | نعم. ما يُرسل من الجوال يُعد «جمعًا» حتى لو أرسلته مكتبة |
| هل كل البيانات مشفرة أثناء النقل؟ | نعم |
| هل توفر طريقة لطلب حذف البيانات؟ | لا. ليس لدينا خادم، ولا نملك ما أُرسل إلى الخدمات الأخرى |
| هل ينشئ المستخدم حسابًا؟ | لا |

البيانات المطلوب اختيارها، وما عداها لا يُختار:

| نوع البيانات | السبب | تُجمع | تُشارك | مؤقتة | إلزامية | الغرض |
|---|---|---|---|---|---|---|
| Precise location | حدود الخريطة قد تكون أقل من 3 كم² | نعم | لا | لا | اختيارية | App functionality |
| Device or other IDs | معرّف التثبيت في ML Kit | نعم | لا | لا | إلزامية | Analytics |
| Diagnostics | الأداء ورموز الأخطاء في ML Kit | نعم | لا | لا | إلزامية | Analytics |

سبب اختيار «لا» للمشاركة:

- الموقع يُرسل بفعل من المستخدم، ويظهر التنبيه تحت زر الخريطة. يستثني Google هذه الحالة من تعريف المشاركة.
- بيانات ML Kit يعالجها Google لتشغيل المكتبة، وقد ذكر أنه لا ينقلها إلى طرف ثالث. اعتبرناه مقدم خدمة.

بيانات صفحة «بياناتي» والصور والصوت والأسعار لا تُختار، لأنها لا تخرج من الجوال إلا في ملف يرسله المستخدم بنفسه.

## بقية نماذج المحتوى

| النموذج | الإجابة |
|---|---|
| الإعلانات | لا يحتوي إعلانات |
| الوصول إلى التطبيق | كل الوظائف متاحة دون تسجيل دخول |
| الفئة المستهدفة | 18 سنة فأكثر |
| التصنيف العمري | أداة. لا عنف ولا محتوى جنسي ولا مقامرة ولا شراء داخل التطبيق ولا تواصل بين المستخدمين. إذا سُئلت عن مشاركة الموقع مع مستخدمين آخرين فالإجابة لا |
| الأخبار والصحة والخدمات المالية والتطبيقات الحكومية | لا |
| معرّف الإعلانات | لا يستخدمه، ولا يطلب صلاحيته |

## الاختبار المغلق

الحسابات الشخصية المنشأة بعد 13 نوفمبر 2023 تحتاج 12 مختبِرًا على الأقل، مشتركين 14 يومًا متصلة. ادعُ 15 إلى 20 شخصًا، واحتفظ بملاحظاتهم وما عدّلته، لأن Google يسأل عنها عند طلب النشر.

رسالة مقترحة للمختبرين:

```text
أحتاج مساعدتك في تجربة تطبيقي «اعرف سعرها» قبل نشره على Google Play.
1. افتح رابط الاختبار واضغط على قبول، ثم ثبّت التطبيق من المتجر.
2. ابقَ مشتركًا 14 يومًا على الأقل، واستخدمه عند التسوق عدة مرات.
3. أرسل لي أي مشكلة أو اقتراح.
الرابط: [ضع رابط الاختبار]
```

## عند تغيير التطبيق

- عدّل نص السياسة في `project/lib/features/about/privacy_policy.dart` وحده، ثم ولّد الصفحة:

```bash
docker compose run --rm -v $PWD/docs:/docs flutter dart run tool/privacy_html.dart /docs/privacy.html
```

- راجع السياسة ونموذج أمان البيانات مع كل مكتبة جديدة تتصل بالإنترنت.
- لقطات المتجر تولّدها الأداة `project/tool/screenshots.dart`، والأمر مكتوب في أولها. احذف الشفافية منها قبل الرفع، فالمتجر لا يقبلها.
