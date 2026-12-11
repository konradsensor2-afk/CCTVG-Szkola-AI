# CCTVG Szkoła AI 1.0.0

Korepetytor AI (Google Gemini) ze wszystkich przedmiotów dla szkoły branżowej I i II stopnia, technikum i liceum – każda klasa, zakres podstawowy i rozszerzony.
Następca **CCTVG Chemia AI 0.4.0** – ta sama architektura (Flutter, Gemini BYOK lub własny serwer HTTPS, prywatna pamięć na telefonie, kopia na Google Drive), rozszerzona o przedmioty, poziomy, tryby i pamięć rozmowy.

## Struktura
- `lib/curriculum.dart` – szkoły, klasy, zakresy, 14 przedmiotów z regułami dla AI, 10 trybów pracy
- `lib/gemini_client.dart` – zapytania do Gemini (instrukcja zależna od przedmiotu i poziomu, ponawianie błędów, wybór modelu)
- `lib/google_backup.dart` – kopia na Google Drive (appDataFolder)
- `lib/main.dart` – interfejs: Start, Skaner, Korepetytor (rozmowa), Pamięć, Ustawienia
- `.github/workflows/build.yml` – automatyczne budowanie APK na GitHub Actions

## Budowanie
Wrzuć do repozytorium GitHub – Actions zbuduje `CCTVG-Szkola-AI.apk` (zakładka Releases / Artifacts).
Lokalnie: `flutter create --org org.cctvg --project-name szkola_ai --platforms android . && python3 tool/patch_android.py && flutter build apk --release`.

## Serwer (opcjonalnie)
POST `{serwer}/tutor` z polami: mode, question, context, history, subject, subjectName, school, grade, scope, style, level, web, images (base64), mimeTypes. Odpowiedź: `{"answer": "...", "sources": []}`.
