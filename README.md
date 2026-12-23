# نور | Noor

تطبيق **نور (Noor)** — مصحف إلكتروني متكامل، سنة نبوية، أذكار وأدعية، جدول محاسبة يومية، مسبحة إلكترونية، تلاوات صوتية لآية بآية ولكبار القراء، وبث مباشر لإذاعات القرآن الكريم (القاهرة والسعودية والعامة).

A bilingual (**Arabic RTL / English LTR**) Flutter application for **Quran, Tafsir, Sunnah & Hadith, Azkar & Duas, Daily Accountability, Tasbih, Ayah-by-Ayah & Surah Audio, and 24/7 Live Quran Radio**.

## Links / الروابط
- **Web App (iPhone Safari PWA / Desktop):** https://noor-quran-eg.web.app/
- **Download Page & Full Sources/Credits:** https://noor-quran-eg.web.app/download.html
- **Android APK (GitHub Releases):** https://github.com/tarekVv/noor-quran/releases/latest/download/Noor-v1.0.0.apk

## Key Features
- **100% Offline Core:** Complete 604-page Madinah Mushaf (Hafs Uthmani), bilingual Al-Tafsir Al-Muyassar / Al-Mukhtasar (6,236 ayahs), 19 Hisn al-Muslim Azkar categories, Daily Accountability sheet (جدول المحاسبة اليومية), Tasbih (manual reset only), Khatmah planner, and offline bundled Hadiths.
- **18 Sunnah Collections:** Canonical grouping (الكتب التسعة، كتب أخرى، الأربعون) with classical scholarly grading analysis (التخريج والحكم على الحديث) and optional HTTPS chapter caching.
- **Audio & Live Radio:** Default reciter **محمد صديق المنشاوي** for both Ayah-by-Ayah reading mode and Surah listening mode (customizable independently in Settings), plus **Cairo & Saudi Holy Quran Radio** and curated 24/7 streams over strict HTTPS.
- **Bilingual & Multi-Theme:** Instant `العربية (RTL)` / `English (LTR)` switching, Dark OLED, Mushaf Cream Light, Warm Sepia, System theme, adjustable Arabic UI fonts, and adjustable Quran font scaling.
- **Privacy & Security:** Zero ads, zero analytics, zero tracking, strict HTTPS allowlist with SSRF protection, R8 minification & resource shrinking, `cleartextTrafficPermitted="false"`, `allowBackup="false"`, and zero secrets/keystores stored in this repository.

## Development & Verification
```bash
flutter pub get
flutter gen-l10n
flutter analyze --no-fatal-infos
flutter test
flutter test test/unit_tests.dart
```

### Build Releases
```bash
# Lightweight web bundle (hosted on Firebase Hosting; APKs excluded via firebase.json)
flutter build web --release

# Android release APK (hosted via GitHub Releases)
flutter build apk --release
```

iOS unsigned `.ipa` builds are automated via `.github/workflows/build-ios.yml` (`macos-15`) and `codemagic.yaml`.

## Sources & Attributions / المصادر والتراخيص
- King Fahd Glorious Quran Printing Complex — https://qurancomplex.gov.sa
- Al-Muyassar fi Gharib al-Quran (meibassam/Quran-Data-JSON, MIT) — https://github.com/meibassam/Quran-Data-JSON
- Quran.com — https://quran.com
- Sunnah.com — https://sunnah.com
- Hadith API (fawazahmed0) — https://github.com/fawazahmed0/hadith-api
- Hadith JSON (AhmedBaset) — https://github.com/AhmedBaset/hadith-json
- MP3Quran.net — https://www.mp3quran.net
- EveryAyah.com — https://everyayah.com
- Holy Quran Radio (Cairo & Saudi Arabia) — https://stream.radiojar.com
- Curated 24/7 Quran Radio Streams — https://backup.qurango.net
- Daily Accountability Sheet (Amgad Samir) — https://www.amgadsamir.com/accountability
- Hisn al-Muslim — Saeed bin Ali bin Wahf Al-Qahtani
- Calligraphy Pen Writing SFX (Freesound CC0 by black_trillium) — https://freesound.org/people/black_trillium/sounds/397282/
- Flutter & Open-Source Packages — https://flutter.dev
