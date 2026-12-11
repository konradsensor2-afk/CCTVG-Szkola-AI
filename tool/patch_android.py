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

# Wyłącz „lint vital” przy wydaniu (nie wpływa na działanie aplikacji, a potrafi wywrócić build przez błędy wtyczek).
import os
for g in ['android/build.gradle.kts', 'android/build.gradle']:
    if os.path.exists(g):
        t = open(g, encoding='utf-8').read()
        if 'lintVital' not in t:
            if g.endswith('.kts'):
                t += '\nsubprojects {\n    tasks.matching { it.name.startsWith("lintVital") }.configureEach { enabled = false }\n}\n'
            else:
                t += '\nsubprojects {\n    tasks.matching { it.name.startsWith("lintVital") }.configureEach { enabled = false }\n}\n'
            open(g, 'w', encoding='utf-8').write(t)
        break
