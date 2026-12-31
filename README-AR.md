<p align="center"><img src="project/tool/brand/logo.svg" width="128" alt="شعار تطبيق اعرف سعرها"></p>

# اعرف سعرها (Know the Prices)

**العربية** | [English](README.md)

تطبيق أندرويد مبني بـ Flutter يخبرك هل السعر الذي أمامك فرصة أم مناسب أم غالٍ. يقارنه بأسعار سجّلتها بنفسك، ويحفظ بياناتك كلها على جوالك.

> **مُولَّد بالذكاء الاصطناعي:** كتب كود هذا المشروع ومستنداته نموذج الذكاء الاصطناعي Claude من شركة Anthropic، باستخدام أداة Claude Code.

## المزايا

- **إضافة المنتجات والبحث عنها** بمسح الباركود، أو تصوير بطاقة السعر على الرف، أو الصوت، أو الكتابة.
- **الحكم على السعر:** يعرض أقل سعر مسجل والمعتاد والأعلى، وموضع السعر الحالي بينها.
- **البحث من مجلات الإعلانات:** حدد منتجًا في صفحة المجلة لتجده بين منتجاتك المحفوظة.
- **التنظيم:** تصنيفات، ومتاجر بصورها ومواقعها، ومعرض صور لكل منتج، وربط الأحجام والنكهات المختلفة.
- **النسخ والمشاركة:** احفظ كل بياناتك في ملف، أو أرسل منتجات تختارها إلى مستخدم آخر ليدمجها دون تكرار.
- **العربية والإنجليزية،** والتبديل بينهما من الإعدادات.

## صور من التطبيق

هذه صفحات التطبيق نفسها، معروضة بمنتجات ومتاجر وأسعار تجريبية.

| شاشة الفتح | منتجاتك | هل السعر جيد؟ | الإعدادات |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/opening-ar.png" width="200" alt="شاشة الفتح وفيها شعار التطبيق"> | <img src="docs/screenshots/products-ar.png" width="200" alt="قائمة المنتجات بأقل سعر وأعلى سعر"> | <img src="docs/screenshots/price-check-ar.png" width="200" alt="صفحة منتج تحكم على السعر 22.50 بأنه ممتاز"> | <img src="docs/screenshots/settings-ar.png" width="200" alt="صفحة الإعدادات وفيها تغيير اللغة"> |

## الخصوصية واستخدام الإنترنت

لا يوجد حساب ولا خادم. تحليل البطاقات والصور والصوت يتم على الجوال. يستخدم التطبيق الإنترنت في حالتين فقط:

- تحميل خاصية إضافية، بعد أن ترى حجمها ومصدرها وتوافق.
- فتح خريطة المتاجر الاختيارية، فتُحمّل صور الخريطة وأسماء المتاجر من خدمات OpenStreetMap للمنطقة المعروضة.

## المتطلبات

- **لاستخدام التطبيق:** جوال بمعالج ARM من فئة 64 بت (arm64) ونظام أندرويد 7.0 أو أحدث.
- **لبناء التطبيق:** برنامج Docker مع Compose. يعمل Flutter داخل حاوية البناء، فلا حاجة لتثبيته.
- **للتثبيت من الكمبيوتر:** أداة `adb`، وتفعيل USB debugging على الجوال.

## البناء والاختبار

شغّل كل الأوامر من هذا المجلد. ابنِ الحاوية مرة واحدة:

```bash
docker compose build
docker compose run --rm flutter flutter --version
```

شغّل الاختبارات ثم ابنِ ملف الـ APK:

```bash
docker compose run --rm flutter flutter test --timeout 40s
docker compose run --rm flutter bash -c 'flutter build apk --release --target-platform android-arm64 && cp build/app/outputs/flutter-apk/app-release.apk /dist/know-the-prices-0.8.1.apk'
```

يحتاج بناء نسخة الإصدار إلى [مفتاح التوقيع](#مفتاح-التوقيع).

بعد تعديل جداول قاعدة البيانات، أعد توليد الكود:

```bash
docker compose run --rm flutter dart run build_runner build
```

## إصدار نسخة وتثبيتها

```bash
scripts/release.sh   # اختبار وبناء ثم تثبيت على الجوال المتصل
scripts/install.sh   # تثبيت آخر نسخة مبنية فقط
```

التثبيت يحدّث التطبيق مع بقاء بياناته. مع كل نسخة جديدة:

1. ارفع رقم `version` في الملف `project/pubspec.yaml`.
2. اكتب تحديثاتها باللغتين في الملف `project/lib/features/about/release_notes.dart`. يفشل أحد الاختبارات إذا اختلف رقم النسخة بين الملفين.

## محتويات المشروع

| المسار | المحتوى |
|---|---|
| `project/` | كود التطبيق واختباراته |
| `project/tool/` | أدوات القياس وملفات الشعار الأصلية |
| `scripts/` | أوامر الإصدار والتثبيت |
| `docker/` | حاوية البناء |
| `docs/` | خطة التطوير ومراحلها |
| `dist/` | ملفات الـ APK المبنية، وهي خارج git |

## الخصائص الإضافية

يوجد نموذجان خارج الـ APK، ويحمّلهما التطبيق من Hugging Face بموافقة المستخدم:

| الخاصية | النموذج | الحجم | الرخصة |
|---|---|---|---|
| البحث والإضافة بالصوت | Whisper base | 60 ميجابايت | MIT |
| البحث بشكل المنتج | DINOv2-small | 24 ميجابايت | Apache 2.0 |

الروابط والبصمات في الملف `project/lib/features/addons/addon.dart`.

نماذج قراءة البطاقات في المجلد `project/assets/ocr` موجودة داخل التطبيق، وهي من مشروع PaddleOCR برخصة Apache 2.0.

المجلد `project/packages/ffmpeg_stub` بديل فارغ لمكتبة FFmpeg التي تطلبها `whisper_ggml` ولا يحتاجها التطبيق.

## قياس دقة القراءة

يشغّل هذا القياس كود قراءة البطاقات نفسه على صور المجلد `project/test/fixtures/labels`:

```bash
docker run -d --rm --name ktp-ocr --network know-the-prices_default -v $PWD/project/assets:/m:ro -v $PWD/project/tool:/t:ro python:3.12-slim sh -c "pip install -q numpy onnxruntime && python /t/ocr_server.py"
docker compose run --rm flutter dart run tool/ocr_bench.dart ktp-ocr
docker rm -f ktp-ocr
```

يُقاس البحث بالصورة بالطريقة نفسها بالأداة `tool/photo_bench.dart`، وطريقة تسمية الصور مكتوبة في أولها. حمّل قبل ذلك نموذج الصور باسم `dino.onnx` داخل مجلد النماذج الذي تقرؤه الأداة `tool/ocr_server.py`.

## مفتاح التوقيع

الملفان `project/android/release.jks` و `project/android/key.properties` خارج git. احتفظ بنسخة منهما في مكان آمن. دونهما لا يمكن تحديث التطبيق المثبت، ويلزم حذفه، وحذفه يمسح بياناته.

## الحالة

النسخة 0.8.1 مبنية، وبانتظار التجربة على الجوال. بقية المراحل في الملف `docs/plan-know-the-prices.md`.

## متغيرات البيئة

لا يوجد متغيرات مطلوبة.

## الرخصة

هذا المشروع مرخّص برخصة [Apache License 2.0](LICENSE).
