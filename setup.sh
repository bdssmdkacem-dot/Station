#!/usr/bin/env bash
# يجهّز مجلد Android للمشروع ويضيف الصلاحيات المطلوبة. شغّله مرة واحدة من جذر المشروع.
set -euo pipefail

flutter create --platforms=android --org ma.stationplus --project-name station_plus .

python3 - <<'PY'
p = 'android/app/src/main/AndroidManifest.xml'
s = open(p, encoding='utf-8').read()

block = '''    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
    <queries>
        <intent>
            <action android:name="android.intent.action.VIEW"/>
            <data android:scheme="https"/>
        </intent>
    </queries>
'''

if 'ACCESS_FINE_LOCATION' not in s:
    s = s.replace('<application', block + '    <application', 1)
    open(p, 'w', encoding='utf-8').write(s)
    print('تمت إضافة الصلاحيات إلى AndroidManifest.xml')
else:
    print('الصلاحيات موجودة مسبقاً')
PY

flutter pub get
echo "جاهز. شغّل: flutter test"