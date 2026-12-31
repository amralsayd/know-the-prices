#!/usr/bin/env bash
# Installs the newest APK in dist/ (or the one given) on the USB-connected phone, keeping app data.
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:-$(ls -t dist/*.apk 2>/dev/null | head -1 || true)}"
[ -f "$apk" ] || { echo "لا يوجد ملف APK في المجلد dist" >&2; exit 1; }

devices="$(adb devices | awk 'NR>1 && NF {print $1, $2}')"
ready="$(awk '$2=="device" {print $1}' <<<"$devices")"
if [ -z "$ready" ]; then
  if grep -q unauthorized <<<"$devices"; then
    echo "الجوال متصل لكنه لم يسمح بالاتصال. وافق على رسالة USB debugging على شاشته ثم أعد المحاولة." >&2
  else
    echo "لا يوجد جوال متصل. وصّله بالكابل وفعّل USB debugging، ثم شغّل scripts/install.sh" >&2
  fi
  exit 2
fi
for d in $ready; do
  echo "تثبيت $(basename "$apk") على $d"
  # -r updates in place. Never uninstall here: that would delete the user's data.
  adb -s "$d" install -r "$apk" || { echo "لم يكتمل التثبيت. افتح قفل الجوال ووافق على الرسالة، ثم شغّل scripts/install.sh" >&2; exit 1; }
  adb -s "$d" shell am start -n com.knowtheprices.app/com.knowtheprices.know_the_prices.MainActivity >/dev/null
done
