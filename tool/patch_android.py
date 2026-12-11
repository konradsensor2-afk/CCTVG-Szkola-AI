"""Uzupełnia wygenerowany projekt Android: uprawnienia, nazwa aplikacji, zapytania TTS."""
import re, sys
p = 'android/app/src/main/AndroidManifest.xml'
s = open(p, encoding='utf-8').read()
if 'android.permission.INTERNET' not in s:
    s = s.replace('<application', '<uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1)
s = re.sub(r'android:label="[^"]*"', 'android:label="Szkoła AI"', s, count=1)
if 'TTS_SERVICE' not in s:
    tts = '<intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>'
    if '<queries>' in s:
        s = s.replace('<queries>', '<queries>\n        ' + tts, 1)
    else:
        s = s.replace('</manifest>', '    <queries>' + tts + '</queries>\n</manifest>', 1)
open(p, 'w', encoding='utf-8').write(s)
print(s)
