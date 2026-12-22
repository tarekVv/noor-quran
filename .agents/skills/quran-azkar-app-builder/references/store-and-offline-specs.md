# Store Icon & Offline Compliance Specifications

## App Icon Matrix
| Target | Exact Size | Format & Color | Transparency / Mask Rules |
| :--- | :--- | :--- | :--- |
| **Apple App Store** | `1024 x 1024 px` | PNG, sRGB | **No alpha / opaque only.** Full square; iOS applies corner mask automatically. |
| **Google Play Store** | `512 x 512 px` | 32-bit PNG, sRGB, under `1024 KB` | Full-bleed square; Google Play dynamically applies rounded mask and shadows. No badges or "Free/New" tags. |
| **Android Adaptive Icon** | `108 x 108 dp` (`432 x 432 px` xxxhdpi) | Foreground + Background + Monochrome layers | Keep main symbol inside inner `66 x 66 dp` (61%) safe viewport to prevent clipping across OEM shapes. |

## Store Rejection Traps to Avoid
- Baking rounded corners or drop shadows into the PNG artwork.
- Leaving an alpha channel in the iOS `1024x1024` icon (Xcode/App Store Connect rejects it).
- Including `android.permission.INTERNET` while claiming "Works 100% Offline / Collects No Data" on store data safety forms.
- Missing `PrivacyInfo.xcprivacy` on iOS when using `UserDefaults` / `shared_preferences`.
- Forgetting to list both `ar` and `en` in iOS `Info.plist` (`CFBundleLocalizations`).

## Verified Offline Flutter Data Options
- **Quran Mushaf:** `qcf_quran_lite` (~10 MB, 604-page Madinah layout, two-page tablet spread, Tajweed, offline search) or `mushaf_text` (604 pages, 15 lines, KFGQPC HAFS Uthmanic Script, 26 Tajweed rules, MIT code + King Fahd Complex font license).
- **Azkar & Duas:** Local JSON/SQLite compiled from *Hisn al-Muslim* (حصن المسلم) bundled directly inside `assets/data/`.
