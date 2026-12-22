# Store Submission & Release Readiness Guide — نور | Noor (`com.noor.quran`)

> **Version:** `1.0.0+1` (`pubspec.yaml`)  
> **Architecture:** 100% Offline, Bilingual (`ar` RTL / `en` LTR), Zero Ads, Zero Analytics, Zero Tracking  
> **Identifiers:** Android `applicationId = com.noor.quran` | iOS target Bundle ID = `com.noor.quran` *(update from current `com.noor.quran.noorQuran` before archiving)*

---

## 1. Pre-Upload Audit Findings Summary

| Area | Check | Status | Details & Required Action |
| :--- | :--- | :--- | :--- |
| **Offline Isolation** | Code, `pubspec.yaml`, release `AndroidManifest.xml` | **PASS** | 0 `INTERNET` permission in `main/AndroidManifest.xml`; 0 `http`, `dio`, `firebase`, or `google_fonts` dependencies. Only 6 non-network regex hits (comments + XML/DTD headers). |
| **Debug/Profile Manifests** | `src/debug` & `src/profile` `AndroidManifest.xml` | **PASS** (Verify merged) | Flutter template `INTERNET` exists for dev/hot-reload only. Verify merged release manifest excludes `INTERNET` before upload. |
| **Bundled Assets & Fonts** | `pubspec.yaml` (`assets/`, `fonts:`) | **PASS** | `assets/branding/`, `assets/data/`, `IBMPlexSansArabic` (400–700), `Amiri` (400/700), `Inter` variable font declared locally. |
| **Quran & Azkar Data** | Unit tests (`test/unit_tests.dart`) | **PASS** | 114 Surahs, 6,236 Ayahs, 604 pages; 9 *Hisn al-Muslim* categories, valid UTF-8, count ≥ 1, authentic sources. |
| **Responsive & Bilingual UI** | `flutter test` (`360×640`, `393×852`, `1024×1366`) | **PASS** | 20/20 passed across `ar` (RTL) & `en` (LTR), Dark & Light themes, `textScaler: 1.3`, all 4 tabs, live Settings switch. |
| **Static Analysis** | `flutter analyze --no-fatal-infos` | **PASS** | Exit 0 (0 errors, 0 warnings; 21 informational notices). |
| **Store Icons (Specs)** | `assets/branding/` IHDR & size check | **PASS** | iOS `1024×1024` RGB no-alpha (`94.7 KB`); Play `512×512` RGBA (`60.6 KB` < 1024 KB); adaptive foreground safe radius `289.1 px <= 312 px`; monochrome silhouette OK; 21 unique PNGs match `AppIcon.appiconset/Contents.json` (25 slots). |
| **Android Adaptive XML** | `mipmap-anydpi-v26/ic_launcher.xml` | **VERIFY VISUALLY** | Uses `android:inset="16%"` on top of an already-padded foreground (`~56.5%` diameter → `~38%` effective). Preview on Android 13+ launcher (incl. themed monochrome) and remove inset if too small. |
| **Android Desugaring** | `android/app/build.gradle.kts` | **FIXED** | `flutter_local_notifications: ^18.0.1` + `timezone: ^0.10.0` require `isCoreLibraryDesugaringEnabled = true` and `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")` (AGP 9.3.1 compatible). |
| **Android Signing** | `android/app/build.gradle.kts` | **ACTION BEFORE UPLOAD** | Currently falls back to `debug` signing if `android/key.properties` is missing. Add release keystore + `key.properties` and resolve `storeFile` relative to `android/` (`rootProject.file(it)`). |
| **Android SDK Levels** | `compileSdk` / `minSdk` / `targetSdk` | **PASS** (Check Play annual req) | `minSdk = 23`, `compileSdk = 35`, `targetSdk = 35`. Confirm current Google Play minimum target API level at upload time. |
| **Android Notification Receivers** | `main/AndroidManifest.xml` | **VERIFY MERGED** | Uses `AndroidScheduleMode.inexactAllowWhileIdle` (no `SCHEDULE_EXACT_ALARM` needed). Confirm merged release manifest includes boot/scheduled receivers for `RECEIVE_BOOT_COMPLETED`. |
| **iOS Privacy Manifest** | `ios/Runner/PrivacyInfo.xcprivacy` | **FIXED** | File contents are valid (`NSPrivacyTracking: false`, `UserDefaults` reason `CA92.1`). Registered in `Runner.xcodeproj/project.pbxproj` (`PBXFileReference`, `PBXBuildFile`, `PBXGroup`, `PBXResourcesBuildPhase`). |
| **iOS Bundle Identifier** | `Runner.xcodeproj/project.pbxproj` | **FIXED** | Updated from `com.noor.quran.noorQuran` to `com.noor.quran` (and RunnerTests to `com.noor.quran.RunnerTests`) to match Android. |
| **iOS Export Compliance** | `ios/Runner/Info.plist` | **FIXED** | Added `<key>ITSAppUsesNonExemptEncryption</key><false/>` to bypass manual App Store Connect prompts. |
| **iOS Localizations** | `Info.plist` + `project.pbxproj` | **ACTION RECOMMENDED** | `CFBundleLocalizations` lists `ar` and `en` (PASS), `knownRegions` includes `ar`, and localized `InfoPlist.strings` (`"نور"` / `"Noor"`) should be verified in Xcode on macOS. |
| **iOS Foreground Alerts** | `ios/Runner/AppDelegate.swift` | **VERIFY ON DEVICE** | Does not set `UNUserNotificationCenter.current().delegate`. Set it if foreground notification banners are desired while app is open. |
| **Backup/Restore & Settings UX** | `settings_screen.dart` | **PASS** (Minor polish) | Clipboard JSON backup/restore (`noor_backup_v1`) avoids `share_plus` iPad popover risk. Minor: invalid-JSON `SnackBar` renders behind the open import dialog. |

---

## 2. Pre-Release Fixes Checklist

### A. Android (`android/app/build.gradle.kts`)
1. Enable core library desugaring inside `compileOptions` and add the dependency:
   ```kotlin
   compileOptions {
       isCoreLibraryDesugaringEnabled = true
       sourceCompatibility = JavaVersion.VERSION_17
       targetCompatibility = JavaVersion.VERSION_17
   }

   dependencies {
       coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
   }
   ```
2. Tighten `signingConfigs` path resolution so `storeFile` resolves reliably relative to `android/` (or use an absolute path in `key.properties`):
   ```kotlin
   storeFile = keystoreProperties.getProperty("storeFile")?.let { rootProject.file(it) }
   ```
3. *(Recommended)* Fail fast on unsigned release builds instead of silently falling back to `debug`:
   Remove the `else { signingConfigs.getByName("debug") }` fallback once CI/local `key.properties` is in place.
4. *(Optional)* Remove `isMinifyEnabled = false` only after adding ProGuard keep rules for `flutter_local_notifications` and testing a release APK on hardware.

### B. iOS (`ios/Runner/Info.plist` & Xcode)
1. Open `ios/Runner.xcworkspace` on macOS:
   - Verify `ios/Runner/PrivacyInfo.xcprivacy` is listed under **Runner** target → **Build Phases → Copy Bundle Resources**.
   - Verify **Bundle Identifier** is `com.noor.quran` (and `RunnerTests` is `com.noor.quran.RunnerTests`).
   - Under Project → **Info → Localizations**, verify **Arabic (`ar`)** is included in `knownRegions`.
   - Create `ios/Runner/ar.lproj/InfoPlist.strings`:
     ```strings
     "CFBundleDisplayName" = "نور";
     ```
   - Create `ios/Runner/en.lproj/InfoPlist.strings`:
     ```strings
     "CFBundleDisplayName" = "Noor";
     ```
2. Verify Export Compliance key in `ios/Runner/Info.plist`:
   ```xml
   <key>ITSAppUsesNonExemptEncryption</key>
   <false/>
   ```
3. *(Optional)* Set `UNUserNotificationCenter.current().delegate` in `AppDelegate.swift` if foreground notifications should display while Noor is open.
4. Verify `Icon-App-1024x1024@1x.png` has no alpha channel before archiving.

---

## 3. Android Keystore Setup & Exact Build Commands

### Generate Upload Keystore (run once, back up securely — never commit to Git)
```bash
keytool -genkey -v -keystore android/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

### Create `android/key.properties` (git-ignored)
```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=upload-keystore.jks
```
*(Because `build.gradle.kts` resolves via `rootProject.file(it)`, placing `upload-keystore.jks` in `android/` matches `storeFile=upload-keystore.jks`.)*

### Release Build Commands
```bash
# 1. Verify tests & static analysis
flutter pub get
flutter analyze --no-fatal-infos
flutter test test/unit_tests.dart test/widget_responsive_test.dart

# 2. Android App Bundle (.aab) for Google Play Console
flutter build appbundle --release

# Output:
# build/app/outputs/bundle/release/app-release.aab

# Verify merged release manifest has NO android.permission.INTERNET:
# Inspect build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml

# 3. iOS Archive / IPA (macOS + Xcode required)
cd ios && pod install && cd ..   # Only if CocoaPods plugins are used alongside SwiftPM
flutter build ipa --release

# Output:
# build/ios/ipa/noor_quran.ipa  (or open build/ios/archive/Runner.xcarchive in Xcode Organizer)
```

---

## 4. Google Play Console Submission Checklist

- **App Icon:** Upload `assets/branding/play_store_512.png` (`512 × 512 px`, 32-bit PNG, sRGB, `60.6 KB` < 1024 KB limit, full-bleed square, no rounded corners/badges).
- **Feature Graphic (Required):** `1024 × 500 px`, PNG or JPEG (24-bit, no alpha), showcase Noor emblem on `#071A29` Midnight Navy with warm gold accents (`#FFE9A6`).
- **Screenshots:**
  - **Phone:** 2–8 screenshots (`16:9` or `9:16`, min side `320 px`, max side `3840 px`; recommended `1080 × 1920 px` or `1080 × 2400 px`). Capture both Arabic (RTL) and English (LTR) + Dark & Mushaf Cream themes.
  - **7-inch & 10-inch Tablets:** Recommended `1200 × 1920 px` or `1600 × 2560 px` showing two-page/tablet split layouts.
- **Data Safety Form:**
  - *Does your app collect or share any of the required user data types?* → **No**
  - **Zero data collected / Zero data shared.** No analytics SDK, no ad SDK, no crash reporting SDK, no account system, no backend servers.
- **Advertising ID / Ads Declaration:** *"Does your app contain ads?"* → **No**.
- **App Access:** All functionality works immediately offline with no login required.
- **Content Rating (IARC):** Religious / Reference utility — expected rating **Everyone / PEGI 3**.
- **Privacy Policy URL:** Required by Play Console; host a simple static page summarizing Section 7 below.
- **App Category:** Books & Reference.
- **Target Audience:** General (not specifically directed at children).

---

## 5. Apple App Store Connect Submission Checklist

- **App Store Icon:** Included in `AppIcon.appiconset/Icon-App-1024x1024@1x.png` sourced from `assets/branding/ios_app_store_1024.png` (`1024 × 1024 px`, 8-bit RGB, **no alpha**, full square).
- **Bundle ID:** `com.noor.quran` (ensure matches Apple Developer Portal + Xcode).
- **Localizations:** Both **Arabic (`ar`)** and **English (`en`)** declared in `CFBundleLocalizations` and App Store Connect metadata.
- **Privacy Manifest (`PrivacyInfo.xcprivacy`):** Bundled inside `Runner.app` (Copy Bundle Resources). Declares `NSPrivacyTracking = false`, empty `NSPrivacyCollectedDataTypes`, and `NSPrivacyAccessedAPICategoryUserDefaults` reason `CA92.1`.
- **App Privacy ("Nutrition Labels"):** Select **Data Not Collected**.
- **Export Compliance:** `ITSAppUsesNonExemptEncryption = false` (no custom/non-exempt encryption).
- **Age Rating:** **4+**.
- **Category:** Reference (Primary), Lifestyle or Books (Secondary).
- **Screenshots (PNG/JPEG, no alpha):**
  - **iPhone 6.9" Display (Required):** `1320 × 2868 px` (or `1290 × 2796 px` / `1260 × 2736 px`).
  - **iPhone 6.5" Display (if required fallback):** `1284 × 2778 px` (or `1242 × 2688 px`).
  - **iPad 13" Display (Required — `TARGETED_DEVICE_FAMILY = "1,2"`):** `2064 × 2752 px` (or `2048 × 2732 px`).
- **App Review Notes:** Explicitly note *"100% offline religious reference app. No login, no network calls, no ads, no IAP. Local notifications are optional reminders triggered from More → Settings."*

---

## 6. Store Metadata (Ready to Paste — Arabic & English)

### English (`en`)
- **App Name / Title** *(27 / 30 chars)*:
  `Noor: Offline Quran & Azkar`
- **Apple Subtitle** *(30 / 30 chars)*:
  `Madinah Mushaf, Tajweed & Duas`
- **Google Play Short Description** *(78 / 80 chars)*:
  `100% offline 604-page Madinah Mushaf, Tajweed, Hisn al-Muslim Azkar. Zero ads.`
- **Apple Keywords** *(94 / 100 chars)*:
  `quran,mushaf,azkar,adhkar,dua,tasbih,tajweed,offline,hisn al muslim,khatmah,ramadan,islamic`
- **Full Description:**
  > **Noor (نور)** is a serene, distraction-free companion for reading the Holy Quran and daily Azkar — engineered to work **100% offline** with **zero ads, zero tracking, and zero internet permission required**.
  >
  > **Highlights**
  > • **604-Page Madinah Mushaf (Hafs 'an 'Asim):** Authentic Uthmanic script layout with quick Surah, Juz, and page navigation plus instant offline Arabic search.
  > • **Color-Coded Tajweed Mode:** Optional visual Tajweed rules to support accurate recitation (toggle anytime).
  > • **Authentic Azkar & Duas (*Hisn al-Muslim*):** 9 curated categories (Morning, Evening, Sleep, After Prayer, and more) with clear source references, interactive tap counters, haptic feedback, auto-advance, and automatic local-midnight reset.
  > • **Digital Tasbih & Khatmah Planner:** Keep track of daily remembrance and Quran completion goals completely on-device.
  > • **Bookmarks & Reading Comfort:** Save favorite verses, adjust font scaling (`0.85× – 1.50×`) with live preview, and keep your screen awake while reciting.
  > • **Four Refined Themes:** Dark (OLED Night), Light (Mushaf Cream), Warm Sepia, and System Default — all honoring classic Islamic manuscript elegance.
  > • **True Bilingual Experience:** Switch effortlessly between Arabic (RTL) and English (LTR) while Quran pages and Arabic Azkar stay strictly right-to-left.
  > • **Calligraphic Launch Experience:** Inspired by traditional Arabic penmanship, featuring an animated Noor handwriting intro you can replay anytime from Settings.
  > • **Private Local Reminders:** Optional offline daily/weekly notifications (Morning, Evening, Sleep, Daily Wird, Friday Surah Al-Kahf).
  >
  > **Complete Privacy:** Noor never collects, stores externally, or shares any personal data. Everything stays safely on your device.

### العربية (`ar`)
- **اسم التطبيق / العنوان** *(28 / 30 حرف)*:
  `نور: القرآن والأذكار بدون نت`
- **العنوان الفرعي (Apple)** *(29 / 30 حرف)*:
  `مصحف المدينة وتجويد وحصن مسلم`
- **الوصف القصير (Google Play)** *(75 / 80 حرف)*:
  `مصحف المدينة ٦٠٤ صفحة بالتجويد وأذكار حصن المسلم بدون إنترنت وبدون إعلانات.`
- **الكلمات المفتاحية (Apple)** *(92 / 100 حرف)*:
  `القرآن,مصحف,أذكار,أدعية,تجويد,تسبيح,حصن المسلم,ختمة,بدون نت,رمضان,إسلامي,قراءة,ورد,سورة الكهف`
- **الوصف الكامل:**
  > **نور (Noor)** تطبيق هادئ وخالٍ من المشتتات لتلاوة القرآن الكريم والأذكار اليومية — مصمم ليعمل **بدون إنترنت بنسبة ١٠٠٪**، و**بدون أي إعلانات أو تتبّع أو أذونات شبكة**.
  >
  > **أبرز المزايا**
  > • **مصحف المدينة المنورة (٦٠٤ صفحة):** بالرسم العثماني برواية حفص عن عاصم مع تنقّل سلس بين السور والأجزاء والصفحات وبحث عربي فوري دون اتصال.
  > • **ألوان التجويد الاختيارية:** لإبراز أحكام التلاوة وتيسير القراءة الصحيحة مع إمكانية التشغيل أو الإيقاف في أي وقت.
  > • **أذكار وأدعية موثّقة من حصن المسلم:** ٩ فئات يومية (الصباح، المساء، النوم، بعد الصلاة، وغيرها) مع توثيق المصادر، وعدّادات تفاعلية مع اهتزاز لطيف وتنقل تلقائي وتصفير يومي تلقائي عند منتصف الليل المحلي.
  > • **المسبحة الإلكترونية ومتابعة الختمة:** لحفظ أذكارك وتقدّمك في ختم القرآن الكريم محلياً على جهازك.
  > • **الفواصل وراحة القراءة:** حفظ الآيات، تكبير الخط (`0.85× – 1.50×`) مع معاينة حيّة، وخيار إبقاء الشاشة مضاءة أثناء التلاوة.
  > • **أربعة سمات أنيقة:** الليلي (OLED)، النهاري (كريم المصحف)، السيبيا الدافئ، واتّباع النظام.
  > • **دعم كامل للعربية والإنجليزية:** تبديل فوري بين العربية (RTL) والإنجليزية (LTR) مع بقاء صفحات المصحف والأذكار العربية بمحاذاة من اليمين إلى اليسار دائماً.
  > • **افتتاحية خطّية فنيّة:** رسم حيّ لشعار «نور» مستوحى من فنون الخط العربي مع إمكانية إعادة عرضها من الإعدادات.
  > • **تذكيرات محلية خاصة:** إشعارات اختيارية دون إنترنت لأذكار الصباح والمساء والنوم والورد اليومي وسورة الكهف يوم الجمعة.
  >
  > **خصوصية تامة:** لا يجمع تطبيق «نور» أي بيانات شخصية ولا يشاركها مع أي جهة — جميع بياناتك تبقى على جهازك فقط.

---

## 7. Privacy Policy Summary ("Zero Data Collected — 100% Offline")

> **Privacy Policy — Noor (نور)**  
> **Effective Date:** Launch Release (`1.0.0`)
>
> 1. **Zero Data Collected:** Noor does **not** collect, transmit, store on external servers, sell, or share any personal information, usage analytics, device identifiers, location data, or diagnostics.
> 2. **100% Offline Architecture:** Release builds of Noor do **not** request the Android `INTERNET` permission and contain no networking SDKs, advertising frameworks, analytics libraries, or cloud services.
> 3. **On-Device Storage Only:** Reading progress, bookmarks, Khatmah plans, Azkar daily counters, Tasbih counts, and app preferences are stored exclusively on your device (via local preferences / `UserDefaults` on iOS, declared under Apple Required Reason API `CA92.1`).
> 4. **Local Notifications (Optional):** Reminder notifications are scheduled locally on your device using your system clock and never rely on remote push servers.
> 5. **Third-Party Services:** None. Noor displays zero advertisements and integrates zero third-party trackers.
> 6. **Children's Privacy:** Because Noor collects zero data from any user, it complies cleanly with COPPA and global privacy standards.
> 7. **Contact:** *(Insert your support email or repository URL before hosting this policy publicly for Google Play / App Store Connect.)*
