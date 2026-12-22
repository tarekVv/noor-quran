# Noor (نور) — Deep Security Audit & Hardening Report

**Date:** 2026-12-22  
**Package:** `com.noor.quran` (`v1.0.0+1`)  
**Scope:** Flutter Dart code, Android native manifest/Gradle/R8, iOS `Info.plist` & `PrivacyInfo.xcprivacy`, Web metadata, new Sunnah (`Sunnah.com` / `hadith-api`), Quran Audio (`mp3quran.net`), and Live Quran Radio (`quran.com/ar/radio`) networking.

---

## Executive Summary
A comprehensive OWASP Mobile Top 10 & crash-resilience audit was performed across the entire codebase after introducing HTTPS on-demand audio/radio streaming and online Hadith chapter loading. Every identified risk was fixed, hardened, and verified with automated security & fuzz tests.

---

## Findings & Remediations Applied

| # | Severity | Area | Finding / Vulnerability Risk | Remediation Applied |
| :- | :- | :- | :- | :- |
| 1 | **High** | Network / SSRF / MITM | New streaming/API features could be abused if URLs from external APIs or future changes point to cleartext `http://`, private LAN IPs (`127.0.0.1`, `192.168.x.x`, `169.254.169.254`), non-443 ports, credentialed URLs (`user:pass@`), or untrusted third-party domains. | Added centralized [secure_network.dart](file:///n:/quarn/lib/core/security/secure_network.dart) enforcing HTTPS-only transport, explicit host allowlists (`www.mp3quran.net`, `mp3quran.net`, `cdn.jsdelivr.net` for API; allowlisted CDN suffixes for audio), raw IPv4/IPv6/localhost blocking, userInfo blocking, port 443 enforcement, 12s timeouts, and hard byte caps (`2–4 MB`). Every API audio/radio URL is validated before playback. |
| 2 | **High** | Android Transport Security | Android apps default to allowing backup extraction; explicit cleartext blocking guarantees no plugin downgrades TLS. | Created [network_security_config.xml](file:///n:/quarn/android/app/src/main/res/xml/network_security_config.xml) (`cleartextTrafficPermitted="false"`, system trust anchors only) and updated [AndroidManifest.xml](file:///n:/quarn/android/app/src/main/AndroidManifest.xml) with `android:usesCleartextTraffic="false"` and `android:networkSecurityConfig`. |
| 3 | **Medium** | Android Backup & Theft Extraction | `allowBackup` was unset (defaulting to `true`), allowing ADB/cloud extraction of local preferences, bookmarks, and cached data. | Set `android:allowBackup="false"`, `android:fullBackupContent="false"`, and created [data_extraction_rules.xml](file:///n:/quarn/android/app/src/main/res/xml/data_extraction_rules.xml) excluding `root`, `file`, `database`, and `sharedpref` from cloud backup and device transfer. |
| 4 | **Medium** | Reverse Engineering / Tampering | Release Android builds had `isMinifyEnabled = false` and `isShrinkResources = false`, leaving full unobfuscated symbols and unused code. | Enabled **R8 minification & resource shrinking** in [build.gradle.kts](file:///n:/quarn/android/app/build.gradle.kts) with tuned [proguard-rules.pro](file:///n:/quarn/android/app/proguard-rules.pro) preserving Flutter, `just_audio`/Media3, and `flutter_local_notifications`. |
| 5 | **Medium** | Denial of Service (SVG Parser) | `SvgPathParser.parse` used unchecked `double.parse(tokens[i++])`, which could throw `RangeError` or `FormatException` on truncated/malformed/oversized SVG path strings. | Hardened [svg_path_parser.dart](file:///n:/quarn/lib/core/utils/svg_path_parser.dart) with `maxPathDataLength = 200000`, bounds-checked `double.tryParse`, `isFinite` guards, and safe early returns. |
| 6 | **Medium** | Denial of Service (JSON Backup) | `BackupService.decode` lacked payload size limits and strict nested-type checks before returning decoded maps. | Hardened [backup_service.dart](file:///n:/quarn/lib/core/services/backup_service.dart) with a `512 KB` UTF-8 byte cap and type validation on `settings`, `khatmah`, `tasbih`, and `bookmarks`. |
| 7 | **Low** | Path Traversal (Hadith Cache) | Online Hadith chapters written to local disk must never allow `../` or special characters in filenames. | Enforced `RegExp(r'^[a-z0-9_]+$')` sanitization + bounded `sectionNumber` (`1..200`) inside [sunnah_repository.dart](file:///n:/quarn/lib/features/sunnah/sunnah_repository.dart). |
| 8 | **Low** | Input Bounds / Search Flood | Unbounded search fields allow excessively large strings into normalizer/filter loops. | Added `LengthLimitingTextInputFormatter(120)` + `maxQueryLength = 120` in [quran_search_screen.dart](file:///n:/quarn/lib/features/quran/quran_search_screen.dart), `SunnahScreen`, and `QuranAudioScreen` (`80` chars for reciter/radio filters). |
| 9 | **Low** | iOS Transport & Privacy | Explicit ATS policy and background audio mode needed for streaming. | Added `NSAppTransportSecurity` (`NSAllowsArbitraryLoads = false`) and `UIBackgroundModes = [audio]` in [Info.plist](file:///n:/quarn/ios/Runner/Info.plist). `PrivacyInfo.xcprivacy` already declares `NSPrivacyTracking = false`. |
| 10 | **Low** | Web Referrer Leakage | External CDN requests from web builds could leak the local origin/URL in `Referer`. | Added `<meta name="referrer" content="no-referrer">` to [index.html](file:///n:/quarn/web/index.html). |
| 11 | **Low** | Audio Race Condition & Leaks | Rapidly switching Surahs/Radios could finish out of order or leave orphaned timers. | Added monotonic `_requestSeq` race guard, stream subscription cancellation, and sleep-timer cancellation on `stop()`/`dispose()` in [audio_controller.dart](file:///n:/quarn/lib/features/audio/audio_controller.dart). |
| 12 | **Medium** | TLS Downgrade Redirect (Radio) | Live R8 Android emulator testing caught `stream.radiojar.com` (Cairo `8s5u5tpdtwzuv` & Saudi `0tpy1h0kxtzuv`) issuing a `302` redirect to cleartext `http://nXX.radiojar.com/...`, which Android's `cleartextTrafficPermitted="false"` properly blocked. | Added `SecureNetwork.resolvePlayableAudioUri` in [secure_network.dart](file:///n:/quarn/lib/core/security/secure_network.dart) which intercepts `radiojar.com` `302` redirects without following cleartext HTTP, validates the `Location` target against `allowedAudioHostSuffixes` + anti-SSRF rules, and upgrades it to pure `https://nXX.radiojar.com/...` before passing it to `just_audio` (verified live `200 OK` `audio/mpeg` for both Cairo & Saudi). On Google Firebase Hosting, `Content-Security-Policy: upgrade-insecure-requests` enforces the same upgrade on Web. Android `cleartextTrafficPermitted="false"` remains strictly enabled. |

---

## Remaining Notes
- **Signing Keystore (Play Store Release):** When uploading to Google Play Console, supply a real release keystore via `android/key.properties` (currently falls back to `debug` signing for local sideload testing when `key.properties` is absent). Never commit `key.properties` or `.jks` files.
- **No Secrets / No Trackers / No WebViews:** Static scan confirmed zero hardcoded API keys, zero passwords, zero `eval()`/`innerHTML`, zero analytics/ad SDKs, and zero embedded WebViews anywhere in the app.
- **Automated Verification:** Covered by `test/security_and_features_test.dart`, `test/unit_tests.dart`, `test/widget_responsive_test.dart`, and `test/mobile_platform_test.dart`.
