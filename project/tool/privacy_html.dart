// يكتب صفحة سياسة الخصوصية المنشورة من النص الموجود داخل التطبيق، حتى لا يختلفا.
// التشغيل من مجلد المشروع:
// docker compose run --rm -v $PWD/docs:/docs flutter dart run tool/privacy_html.dart /docs/privacy.html
import 'dart:convert';
import 'dart:io';

import 'package:know_the_prices/domain/language.dart';
import 'package:know_the_prices/features/about/privacy_policy.dart';

String _article(String language) {
  languageCode = language;
  final escape = const HtmlEscape(HtmlEscapeMode.element).convert;
  final out = StringBuffer('<article id="$language" lang="$language" dir="${isEnglish ? 'ltr' : 'rtl'}">\n'
      '<h1>${escape(tr('اعرف سعرها', 'Know the Prices'))}: ${escape(privacyTitle)}</h1>\n'
      '<p class="date">${escape(privacyDate)}</p>\n');
  for (final (title, paragraphs) in privacySections) {
    out.writeln('<h2>${escape(title)}</h2>');
    for (final p in paragraphs) {
      out.writeln('<p>${escape(p)}</p>');
    }
  }
  out.writeln('<p><a href="$privacyContactUrl">${escape(tr('صفحة الأسئلة على GitHub', 'Questions page on GitHub'))}</a></p>\n</article>');
  return '$out';
}

void main(List<String> args) => File(args.single).writeAsStringSync('''
<!doctype html>
<html lang="ar" dir="rtl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>سياسة الخصوصية: اعرف سعرها | Privacy policy: Know the Prices</title>
<style>
body{margin:0;background:#f7f6f2;color:#22251f;font:17px/1.8 system-ui,"Noto Sans Arabic",sans-serif}
main{max-width:720px;margin:0 auto;padding:24px 20px 64px}
article,nav{background:#fff;border:1px solid #edebe4;border-radius:14px;padding:16px 24px;margin-top:20px}
h1{font-size:1.5rem;line-height:1.4}h2{font-size:1.15rem;margin:1.6em 0 0}p{margin:.5em 0}
.date{color:#666a60}a{color:#1b7f3b}
</style>
</head>
<body>
<main>
<nav><a href="#ar">العربية</a> · <a href="#en" lang="en">English</a></nav>
${_article('ar')}${_article('en')}</main>
</body>
</html>
''');
