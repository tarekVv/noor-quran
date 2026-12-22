---
name: quran-azkar-app-builder
description: End-to-end orchestrator for designing a Quran & Azkar (القرآن والأذكار والأدعية) mobile app logo in Canva and building a 100% offline bilingual (Arabic/English) cross-platform Flutter app ready for Google Play and Apple App Store. Use when creating, designing, or packaging an offline Quran and Azkar app with subagents. Do NOT use for web-only landing pages or online-streaming audio apps.
---

# Quran & Azkar Offline App Builder Skill

You are the lead architect coordinating specialized subagents via `invoke_subagent` to deliver a production-grade, 100% offline Quran, Azkar, and Duas (الأذكار والأدعية) app targeting Android (Google Play) and iOS (Apple App Store).

## Core Non-Negotiable Constraints
1. **100% Local & Offline:** The app must work completely without an internet connection. Bundle all Quran text, Uthmani fonts, Azkar/Duas databases (حصن المسلم), translations/localizations, icons, and assets locally. Never add network permissions or remote font/API dependencies.
2. **Bilingual Arabic (RTL) & English (LTR):** Support instant offline switching between Arabic (`العربية`, RTL) and English (`English`, LTR) inside **More → Settings**, defaulting to Arabic or the device locale. Keep Quran verses and Arabic Azkar blocks strictly RTL-aligned even when the UI language is English.
3. **Full Theme & Comfort Controls:** Support Light (Mushaf Cream), Dark (OLED Night), Warm Sepia, and System Default themes, plus reading, Azkar, reminder, and local backup settings inside **More → Settings**.
4. **Universal Device Support:** Responsive layouts for compact phones (360dp width), modern tall phones with notches/Dynamic Island, foldables, and tablets (two-page Mushaf book spread on wide screens).
5. **Store-Ready Branding:** Logo created in Canva based strictly on the user's chosen style and exported to exact Google Play and Apple App Store icon specifications.

## Execution Workflow

Follow these 5 phases in strict order. Wait for user approval at the gates marked **[USER GATE]**.

### Phase 1: Discovery & Logo Direction [USER GATE]
Before invoking any subagent, ask the user (concisely, in one message) for any details not already provided:
1. **App Name** (Arabic and English, e.g., نور / Noor).
2. **Logo Style** — ask them to pick one or describe their own:
   - *A. Sacred Geometry* (8-point Islamic star / Rub el Hizb framing a subtle motif)
   - *B. Minimalist Open Mushaf* (clean geometric open book with crescent or light ray)
   - *C. Modern Arabic Calligraphy* (bold Thuluth/Kufic monogram of the app name)
   - *D. Mihrab / Islamic Arch* (arched doorway with subtle lantern or star)
   - *E. Custom concept* (user's exact description)
3. **Color Palette Preference** (default: Deep Emerald `#0F4C3A` + Warm Gold `#D4AF37` + Parchment Cream `#FAF6EE`).
4. **Target Framework Confirmation** (default: **Flutter** for single-codebase Android + iOS offline performance).

### Phase 2: Logo Creation in Canva (`logo-canva-designer`) [USER GATE]
1. Read `references/store-and-offline-specs.md`.
2. Call `invoke_subagent` on `logo-canva-designer` passing the user's App Name, chosen Logo Style, colors, and the store icon rules.
3. Present the Canva design links/previews and ask the user to approve or request revisions.
4. Once approved, instruct `logo-canva-designer` to finalize exports into `assets/branding/` (App Store `1024x1024`, Play Store `512x512`, Android adaptive foreground/background/monochrome layers, and splash mark).

### Phase 3: Full UI/UX System (`uiux-architect`) [USER GATE]
1. Call `invoke_subagent` on `uiux-architect` with the approved brand palette and app name.
2. Have the subagent produce `docs/UI_UX_SPEC.md` covering:
   - Information architecture, navigation map, and bidirectional RTL/LTR user flows.
   - Design tokens (Light Mushaf Cream, Dark OLED Night, Warm Sepia, System Default), Arabic & English typography scale, spacing, and touch-target accessibility.
   - Detailed screen wireframes/specs for: Home Dashboard, 604-Page Mushaf Reader, Surah/Juz/Hizb Index, Offline Smart Search, Bookmarks & Khatmah Tracker, الأذكار والأدعية (Morning, Evening, Prayer, Sleep, Prophetic & Quranic Duas), Interactive Tasbih Counter, and the dedicated **Settings (الإعدادات)** screen inside the **More (المزيد)** tab (Language, Appearance, Reading Comfort, Azkar & Tasbih, Offline Reminders, and Local Data/About).
   - Multi-device responsiveness rules (small phones, standard phones, tablets).
3. Summarize the UI/UX spec for the user and confirm before coding.

### Phase 4: Offline App Engineering (`flutter-offline-engineer`)
1. Call `invoke_subagent` on `flutter-offline-engineer` with `docs/UI_UX_SPEC.md` and `assets/branding/`.
2. The subagent builds the full bilingual Flutter application (`ar` RTL & `en` LTR), implements the complete **More → Settings** screen with persistent Light/Dark/Sepia/System theming and reading/reminder/backup preferences, bundles offline Quran data & Uthmani font, bundles complete verified Hisn al-Muslim Azkar & Duas locally in SQLite/JSON, wires `flutter_launcher_icons` and `flutter_native_splash`, and implements local notifications without internet dependencies.

### Phase 5: Quality Assurance & Store Packaging (`qa-store-release-auditor`)
1. Call `invoke_subagent` on `qa-store-release-auditor` to verify:
   - Zero network calls, zero `INTERNET` permission, zero remote font downloads.
   - Store icon dimensions, alpha channel rules, safe zones, and file sizes.
   - Multi-screen responsive layout tests across both `ar` (RTL) and `en` (LTR) locales and Light/Dark themes, plus offline Settings persistence.
   - Android App Bundle (`.aab`) and iOS Archive / `PrivacyInfo.xcprivacy` / bilingual `Info.plist` release readiness.
2. Deliver a final walkthrough artifact showing completed tests, file paths, and step-by-step Play Console and App Store Connect upload instructions.
