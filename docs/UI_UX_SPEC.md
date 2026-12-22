# نور / Noor — Bilingual UI/UX System Specification

| Property | Value |
| :--- | :--- |
| **App Name** | **نور** (Arabic) / **Noor** (English) |
| **Product Category** | 100% Offline Quran, Azkar & Duas Mobile Companion |
| **Target Framework** | Flutter (single codebase — Android & iOS, zero network permissions) |
| **Design Compliance** | Material 3 (Android) & Apple Human Interface Guidelines (iOS) |
| **Languages & Direction** | Instant offline switch: `العربية` (`ar`, RTL) ↔ `English` (`en`, LTR) |
| **Default Theme** | Dark — Midnight / OLED Night (`#000000` / `#071A29` / `#FFE9A6`) |
| **Network Dependency** | **Zero** — No `INTERNET` permission, no remote fonts, no analytics, no ads |
| **Document Version** | `1.0.0` (Phase 3 Baseline — Ready for Phase 4 Implementation & Phase 5 QA) |

---

## 0. Brand Palette & Production Asset Inventory

### 0.1 Locked Core Brand Colors

| Role | Name | Hex | RGB | Usage |
| :--- | :--- | :--- | :--- | :--- |
| **Primary Brand** | Midnight Navy | `#071A29` | `7, 26, 41` | Brand headers, splash center, dark surface layer, light-theme primary ink/buttons |
| **Brand Accent** | Warm Pale Gold | `#FFE9A6` | `255, 233, 166` | Emblem calligraphy, dark-theme accents, active highlights, soft light-theme chips |
| **True Dark Base** | Obsidian Black | `#000000` | `0, 0, 0` | OLED root canvas, splash radial outer vignette |

### 0.2 Production Brand Assets (`assets/branding/`)

| File Path | Dimensions / Format | Color & Safe-Zone Spec | Runtime Usage |
| :--- | :--- | :--- | :--- |
| `assets/branding/ios_app_store_1024.png` | `1024×1024` RGB PNG (no alpha) | Full-bleed radial `#071A29 → #000000`, centered `#FFE9A6` emblem | Apple App Store listing & iOS `AppIcon.appiconset` |
| `assets/branding/play_store_512.png` | `512×512` 32-bit RGBA PNG | Full-bleed radial `#071A29 → #000000`, centered `#FFE9A6` emblem | Google Play Store high-res listing icon |
| `assets/branding/android_adaptive_foreground.png` | `1024×1024` RGBA PNG | `#FFE9A6` emblem constrained strictly within **61% centered safe circle** | Android adaptive icon foreground (`flutter_launcher_icons`) |
| `assets/branding/android_adaptive_background.png` | `1024×1024` RGB/RGBA PNG | Radial gradient `#071A29` (center) → `#000000` (edges) | Android adaptive icon background |
| `assets/branding/android_monochrome.png` | `1024×1024` RGBA PNG | Flat pure white (`#FFFFFF`) silhouette inside safe circle | Android 13+ themed monochrome icon |
| `assets/branding/splash_logo.png` | `1024×1024` RGBA PNG | Transparent background, `#FFE9A6` calligraphic emblem | Native launch splash (`flutter_native_splash`) & Reduce Motion fallback |
| `assets/branding/noor_emblem.svg` | `viewBox="0 0 1024 1024"` SVG | **11 pure cubic-Bezier contours** across 3 `<g>` groups (`letter-noon`: 2, `letter-qaf-sad`: 4, `tashkeel-ornaments`: 5) | Vector mask source for animated splash & subtle UI watermarks |
| `assets/branding/noor_handwriting_strokes.json` | JSON v1 (`durationMs: 3000`) | 9 ordered centerline brush-reveal strokes verified at **100.00% coverage** (`ن → ق → ص → Tashkeel`) | Drive `CustomPainter` calligraphy animation on app launch |

#### Verified `noor_emblem.svg` Contour Groups (11 Contours Total)
- `letter-noon` (2): `letter-noon-noon-body-0` (area `14745`), `letter-noon-noon-dot-1` (area `1550`)
- `letter-qaf-sad` (4): `letter-qaf-sad-interwoven-body-0` (area `46188`), `letter-qaf-sad-sad-counter-eye-1` (area `4566`), `letter-qaf-sad-qaf-dots-2` (area `3062`), `letter-qaf-sad-qaf-counter-eye-3` (area `622`)
- `tashkeel-ornaments` (5): `tashkeel-ornaments-mini-sad-0` (area `1892`), `tashkeel-ornaments-damma-1` (area `1544`), `tashkeel-ornaments-ihmal-chevron-2` (area `942`), `tashkeel-ornaments-mini-sad-eye-3` (area `235`), `tashkeel-ornaments-damma-eye-4` (area `98`)

---

## 1. Signature Calligraphic Handwriting Launch Screen (Splash → Home Transition)

### 1.1 Creative Direction
When the user opens **نور / Noor**, the native splash (`flutter_native_splash`: radial `#071A29 → #000000` with centered `splash_logo.png` suppressed or seamlessly handed off on cold frame) hands off immediately into the **Signature Handwriting Launch Screen**. Rather than tracing an outline wireframe, the `#FFE9A6` Andalusi calligraphy emblem is revealed as though written live by a master calligrapher's reed pen (*qalam*) in authentic Arabic flow: **`ن` → `ق` → `ص` → Tashkeel**.

### 1.2 Rendering Architecture (Centerline Brush Reveal — NOT Outline Trace)
Use a dedicated Flutter `CustomPainter` (`NoorCalligraphyPainter`) driven by a single `AnimationController(duration: const Duration(milliseconds: 3000))`:

1. **Background Layer:** Full-bleed `RadialGradient(center: Alignment.center, radius: 0.78, colors: [Color(0xFF071A29), Color(0xFF000000)])` matching `android_adaptive_background.png` pixel-for-pixel.
2. **Coordinate Transform:** Scale the `1024×1024` coordinate space uniformly (`min(size.width, size.height) * 0.62` on phones, capped at `320.0 dp` on tablets) and center inside `SafeArea`.
3. **Offscreen Mask Compositing (`Canvas.saveLayer` + `BlendMode.dstIn`):**
   - **Step A (Ink Layer):** Draw the solid `#FFE9A6` filled emblem (`noor_emblem.svg` contours pre-parsed into Flutter `Path` objects using `fillType = PathFillType.evenOdd` so counter eyes like `sad-counter-eye-1`, `qaf-counter-eye-3`, `mini-sad-eye-3`, and `damma-eye-4` punch through cleanly). *Do NOT draw the `<rect id="background">` inside the SVG mask layer.*
   - **Step B (`saveLayer` Mask Pass):** Open a `Canvas.saveLayer(bounds, Paint()..blendMode = BlendMode.dstIn)`.
   - **Step C (Centerline Brush Strokes):** For each stroke in `assets/branding/noor_handwriting_strokes.json`, compute normalized local progress:
     ```dart
     final localT = ((progress - stroke.start) / (stroke.end - stroke.start)).clamp(0.0, 1.0);
     final easedT = Curves.easeInOutCubic.transform(localT);
     ```
     Using `strokePath.computeMetrics()`, call `metric.extractPath(0.0, metric.length * easedT)` and stroke with:
     ```dart
     Paint()
       ..color = const Color(0xFFFFFFFF)
       ..style = PaintingStyle.stroke
       ..strokeWidth = stroke.width.toDouble()
       ..strokeCap = StrokeCap.round
       ..strokeJoin = StrokeJoin.round
     ```
   - **Step D (`Canvas.restore()`):** Restore the mask layer, then restore the outer `saveLayer`. Only the parts of `#FFE9A6` calligraphy crossed by the moving brush remain visible, producing thick-to-thin authentic *qalam* strokes at **60/120 fps** with **100.00% final coverage**.
   - **Optional Optimization:** Once `progress >= 1.0`, swap from the masked `saveLayer` to the crisp unmasked emblem `Path` (or pre-rasterized `splash_logo.png`) to eliminate offscreen buffer overhead during the glow pulse and fade-out.
4. **Why `BlendMode.dstIn` Over Outline Tracing:**
   - Outline tracing creates hollow neon-looking tubes unsuitable for classical Islamic calligraphy.
   - `dstIn` centerline masking preserves authentic Andalusi variable stroke widths, sharp serifs, diamond *nuqat*, and inner counter eyes exactly as designed.

### 1.3 Exact Stroke Timing Table (Matches `noor_handwriting_strokes.json`, `durationMs = 3000`)

| Order | Stroke ID | SVG Group | Normalized Window (`start → end`) | Wall-Clock (`ms`) | Brush Width (`px`) | Calligraphic Action |
| :---: | :--- | :--- | :---: | :---: | :---: | :--- |
| 1 | `noon_bowl` | `letter-noon` | `0.00 → 0.20` | `0 → 600` | `88` | Top-right serif descending around the **ن** bowl to left horn |
| 2 | `noon_dot` | `letter-noon` | `0.20 → 0.24` | `600 → 720` | `72` | **ن** diamond dot (*nuqta*) |
| 3 | `noon_damma` | `tashkeel-ornaments` | `0.24 → 0.31` | `720 → 930` | `58` | Upper-right *damma* and oblique *fatha* glide |
| — | *(Pen Lift)* | — | `0.31 → 0.33` | `930 → 990` | — | Natural *raf'at al-qalam* pause before lower composition |
| 4 | `qaf_loop_and_sweep` | `letter-qaf-sad` | `0.33 → 0.57` | `990 → 1710` | `118` | **ق** head loop descending powerfully into lower sweep |
| 5 | `qaf_neck_fill` | `letter-qaf-sad` | `0.53 → 0.57` | `1590 → 1710` | `64` | Concurrent inner shoulder seal for **ق** neck (overlaps end of stroke 4) |
| 6 | `qaf_dots` | `letter-qaf-sad` | `0.57 → 0.63` | `1710 → 1890` | `74` | **ق** twin diamond dots swept right-to-left |
| — | *(Pen Lift)* | — | `0.63 → 0.65` | `1890 → 1950` | — | Natural pause transitioning to interwoven **ص** |
| 7 | `sad_loop_and_tail` | `letter-qaf-sad` | `0.65 → 0.89` | `1950 → 2670` | `118` | **ص** crest loop sweeping across base into deep bowl & rising 9 o'clock tip |
| 8 | `tashkeel_ihmal` | `tashkeel-ornaments` | `0.89 → 0.94` | `2670 → 2820` | `52` | Left *ihmal* chevron (`علامة الإهمال ⌄`) |
| 9 | `tashkeel_mini_sad` | `tashkeel-ornaments` | `0.94 → 1.00` | `2820 → 3000` | `62` | Miniature `صـ` glide tucked inside the **ق** bowl |

### 1.4 Choreography Timeline (Launch → Completion → Home)

```
0 ms         600 ms   930 ms       1710 ms  1890 ms    2670 ms   3000 ms   3550 ms  3900 ms
|----ن bowl---|dot|damma|  |---ق loop/sweep---|dots|  |---ص loop/tail---|⌄|صـ|
                        [60ms]  [seal 1590-1710]   [60ms]
                                                           |---Glow Pulse & Wordmark---|
                                                           2600ms            3550ms
                                                                                 |--Cross-Fade--|
                                                                                 3550ms   3900ms
                                                                                 (-> Home Tab)
```

- **Ambient Glow Pulse (`2600 ms → 3550 ms`):** Once `sad_loop_and_tail` nears completion, render a soft blurred radial glow (`#FFE9A6` at `0.0 → 0.22 → 0.10` alpha, `blurRadius = 48`) behind the emblem center.
- **Bilingual Wordmark Reveal (`2650 ms → 3350 ms`):** Fade + subtle `6 dp` upward translate (`Curves.easeOutCubic`) of **`نور  •  Noor`** below the emblem (`Amiri` Bold `26 sp` + `Inter` Medium `16 sp`, `#FFE9A6` at `92%` alpha; separator dot `•` at `50%` alpha), plus a tiny quiet caption (`القرآن والأذكار والأدعية` / `Quran, Azkar & Duas`, `#B8C2CC`, `13 sp`).
- **Tap-to-Skip Gesture:** Full-screen `GestureDetector(behavior: HitTestBehavior.opaque)` triggers immediate `250 ms` cross-fade to Home. Add semantic label: `ar: "تخطي شاشة الترحيب"` / `en: "Skip launch animation"`.
- **Accessibility Fallback (`MediaQuery.of(context).disableAnimations` / Reduce Motion):** Skip stroke masking completely; display `assets/branding/splash_logo.png` + `نور • Noor` with a gentle `350 ms` opacity fade, hold `500 ms`, then cross-fade to Home.
- **Seamless Home Transition (`350 ms`):** `PageRouteBuilder` using `FadeTransition` (`Curves.easeInOut`) with a `0.98 → 1.0` scale settle on the Home shell so there is zero white flash. Also preload `SharedPreferences`, the active theme/locale, and the local SQLite database handle **in parallel during the splash animation** so Home renders its first frame with real resume data instantly.

### 1.5 Native Splash Synchronization (`flutter_native_splash`)
- Background color: `#071A29` (closest solid fallback where radial PNG isn't supported on Android 12+ splash API) or `background_image: assets/branding/android_adaptive_background.png`.
- Image: `assets/branding/splash_logo.png` (`android_12.image` constrained to safe circle).
- Keep the status bar & navigation bar transparent (`SystemUiMode.edgeToEdge`, light icons).

---

## 2. Visual Design System & Reading Comfort

### 2.1 Four Appearance Modes (Selectable in `More → Settings`)

All contrast ratios below are **mathematically verified against WCAG 2.1 AA** (`>= 4.5:1` for normal body text, `>= 3.0:1` for large text, display icons, and active borders).

#### Mode 1: Dark — Midnight / OLED Night (**Default Brand Theme**)
True obsidian black base layered with Midnight Navy `#071A29` surfaces, warm glare-free off-white ink `#F4EFE6`, and luminous pale gold `#FFE9A6` highlights.

| Token | Flutter `ColorScheme` Mapping | Hex | Verified Contrast Ratio |
| :--- | :--- | :--- | :--- |
| `background` | `surface` (scaffold root) | `#000000` | Base OLED layer |
| `surface` | `surfaceContainerLow` | `#071A29` | Brand Midnight Navy layer |
| `surfaceVariant` | `surfaceContainer` | `#0B2235` | Nested pills / search bar |
| `card` | `surfaceContainerHigh` | `#0E2940` | Cards, bottom sheets, tiles |
| `primary` | `primary` | `#FFE9A6` | `14.69:1` on `#071A29` / `17.46:1` on `#000000` |
| `onPrimary` | `onPrimary` | `#071A29` | `14.69:1` on `#FFE9A6` |
| `accent` | `secondary` | `#FFE9A6` | `12.38:1` on `#0E2940` |
| `onAccent` | `onSecondary` | `#071A29` | `14.69:1` on `#FFE9A6` |
| `textPrimary` | `onSurface` | `#F4EFE6` | `18.34:1` on `#000000` / `15.43:1` on `#071A29` / `13.00:1` on `#0E2940` |
| `textSecondary` | `onSurfaceVariant` | `#B8C2CC` | `11.63:1` on `#000000` / `9.79:1` on `#071A29` / `8.25:1` on `#0E2940` |
| `textMuted` | *(custom token)* | `#8C9AA8` | `7.30:1` on `#000000` / `6.15:1` on `#071A29` / `5.18:1` on `#0E2940` |
| `divider` | `outlineVariant` | `#1F3D54` | Decorative hairline (`1px`) |
| `outline` | `outline` | `#3E617D` | Subtle active border |
| `highlightChip` | *(custom token)* | `#1A354D` *(border `#FFE9A6` 35%)* | `#FFE9A6` text on `#1A354D` `> 9.5:1` |
| `success` | *(custom token)* | `#5CE0A8` | `10.68:1` on `#071A29` (`#071A29` ink on chip) |
| `warning` | *(custom token)* | `#F5B951` | `10.05:1` on `#071A29` |
| `error` | `error` | `#FF7B7B` | `7.05:1` on `#071A29` |

#### Mode 2: Light — Mushaf Cream
Glare-free warm cream parchment (`#FAF6EE`) modeled after physical Madinah Mushaf paper, paired with deep `#071A29` headers/buttons, charcoal ink (`#14191F`), soft `#FFE9A6` highlight chips, and WCAG-verified bronze-gold (`#7D6215`) for text/icons on light surfaces.

| Token | Flutter `ColorScheme` Mapping | Hex | Verified Contrast Ratio |
| :--- | :--- | :--- | :--- |
| `background` | `surface` (scaffold root) | `#FAF6EE` | Mushaf parchment base |
| `surface` | `surfaceContainerLow` | `#FFFDF8` | Bottom bar, sheets, app bar |
| `surfaceVariant` | `surfaceContainer` | `#F3EDE1` | Input fields, unselected chips |
| `card` | `surfaceContainerHigh` | `#FFFFFF` | Elevated cards & Settings groups |
| `primary` | `primary` | `#071A29` | `16.40:1` on `#FAF6EE` / `17.68:1` on `#FFFFFF` |
| `onPrimary` | `onPrimary` | `#FFFFFF` | `17.68:1` on `#071A29` |
| `accent` | `secondary` | `#7D6215` | `5.37:1` on `#FAF6EE` / `5.79:1` on `#FFFFFF` / `4.96:1` on `#F3EDE1` |
| `onAccent` | `onSecondary` | `#FFFFFF` | `5.79:1` on `#7D6215` |
| `textPrimary` | `onSurface` | `#14191F` | `16.40:1` on `#FAF6EE` / `17.68:1` on `#FFFFFF` |
| `textSecondary` | `onSurfaceVariant` | `#4A5560` | `7.06:1` on `#FAF6EE` / `7.61:1` on `#FFFFFF` |
| `textMuted` | *(custom token)* | `#5C6773` | `5.36:1` on `#FAF6EE` |
| `divider` | `outlineVariant` | `#E3DAC9` | Decorative hairline (`1px`) |
| `outline` | `outline` | `#B8AC96` | Form borders & subtle frames |
| `highlightChip` | *(custom token)* | `#FFE9A6` | `#071A29` / `#14191F` ink on chip = `14.69:1` |
| `success` | *(custom token)* | `#1B6E4F` | `5.75:1` on `#FAF6EE` |
| `warning` | *(custom token)* | `#945D00` | `5.09:1` on `#FAF6EE` |
| `error` | `error` | `#B3261E` | `6.06:1` on `#FAF6EE` |

#### Mode 3: Warm Sepia
Low-blue-light aged manuscript paper (`#F2E7D3`) engineered for prolonged night or dim-room reading with reduced eye strain, retaining `#071A29` navigation accents, `#FFE9A6` soft surface sheen, and readable `#6E5410` accent text.

| Token | Flutter `ColorScheme` Mapping | Hex | Verified Contrast Ratio |
| :--- | :--- | :--- | :--- |
| `background` | `surface` (scaffold root) | `#F2E7D3` | Aged manuscript base |
| `surface` | `surfaceContainerLow` | `#EFE3CD` | Bars & navigation chrome |
| `surfaceVariant` | `surfaceContainer` | `#E8DAC0` | Search bars, inactive segments |
| `card` | `surfaceContainerHigh` | `#F7EFE0` | Soft elevated reading cards |
| `primary` | `primary` | `#071A29` | `14.43:1` on `#F2E7D3` / `15.47:1` on `#F7EFE0` |
| `onPrimary` | `onPrimary` | `#FAF6EE` | `16.40:1` on `#071A29` |
| `accent` | `secondary` | `#6E5410` | `5.84:1` on `#F2E7D3` / `5.18:1` on `#E8DAC0` / `6.26:1` on `#F7EFE0` |
| `onAccent` | `onSecondary` | `#FAF6EE` | `6.70:1` on `#6E5410` |
| `textPrimary` | `onSurface` | `#1E1B16` | `13.99:1` on `#F2E7D3` / `15.05:1` on `#F7EFE0` |
| `textSecondary` | `onSurfaceVariant` | `#4F4639` | `7.56:1` on `#F2E7D3` / `8.13:1` on `#F7EFE0` |
| `textMuted` | *(custom token)* | `#5D5343` | `6.05:1` on `#F2E7D3` |
| `divider` | `outlineVariant` | `#D7C8AC` | Decorative hairline (`1px`) |
| `outline` | `outline` | `#A9987A` | Subtle card & pill borders |
| `highlightChip` | *(custom token)* | `#FFE9A6` | `#071A29` ink on chip = `14.69:1` |
| `success` | *(custom token)* | `#196144` | `6.05:1` on `#F2E7D3` |
| `warning` | *(custom token)* | `#824E00` | `5.64:1` on `#F2E7D3` |
| `error` | `error` | `#9E221B` | `6.36:1` on `#F2E7D3` |

#### Mode 4: System Default
- Dynamically listens to `MediaQuery.platformBrightnessOf(context)` (`ThemeMode.system`):
  - OS Light → **Light — Mushaf Cream** (`#FAF6EE`)
  - OS Dark → **Dark — Midnight / OLED Night** (`#000000` / `#071A29`)
- Updates instantaneously when the user flips OS Dark Mode without losing scroll position or reading state.

#### Tajweed Color-Coding Overlay Tokens (Optional Toggle — Off by Default)
Colors remain distinct from backgrounds with strong legibility on both Dark and Light/Sepia themes:

| Tajweed Rule | Arabic Name | Dark Theme (`#000000`/`#071A29`) | Light / Sepia (`#FAF6EE`/`#F2E7D3`) |
| :--- | :--- | :---: | :---: |
| *Ghunnah / Ikhfa* | غنّة / إخفاء | `#52D681` | `#166B38` |
| *Qalqalah* | قلقلة | `#58C4FF` | `#0D5E8F` |
| *Idgham / Silent* | إدغام / حرف ساكن | `#8C9AA8` | `#6E6A63` |
| *Madd Lazim / Muttasil* | مدّ لازم / متّصل | `#FF7F8A` | `#A61C2E` |
| *Madd Munfasil / Arid* | مدّ منفصل / عارض | `#F5B951` | `#9C5700` |

> **Design Note:** Include a compact, scrollable Tajweed Color Legend modal (`دليل ألوان التجويد`) accessible via an info chip in the Quran reader toolbar whenever Tajweed mode is enabled.

---

### 2.2 Typography Hierarchy (100% Locally Bundled — Zero `google_fonts` HTTP Calls)

All font binaries reside under `assets/fonts/` and are declared in `pubspec.yaml`. No remote font package is permitted.

| Family | Local Files | Script / Role | Supported Weights |
| :--- | :--- | :--- | :--- |
| **`KFGQPC HAFS Uthmanic Script`** | `assets/fonts/UthmanicHafs.ttf` | Authentic Madinah Mushaf Quran text & Surah ayah blocks | Regular (`400`) |
| **`IBM Plex Sans Arabic`** *(primary choice; `Cairo` acceptable equivalent)* | `IBMPlexSansArabic-{Regular,Medium,SemiBold,Bold}.ttf` | Arabic UI labels, buttons, navigation, Azkar body & translations | `400`, `500`, `600`, `700` |
| **`Amiri`** | `Amiri-{Regular,Bold}.ttf` | Calligraphic Arabic headings, Surah titles, Dua titles, `نور` wordmark | `400`, `700` |
| **`Inter`** | `Inter-{Regular,Medium,SemiBold,Bold}.ttf` | English UI labels, Latin metadata, numerals in English mode | `400`, `500`, `600`, `700` |

#### Type Scale Tokens

| Token | Arabic (`ar`) Family & Size / LH | English (`en`) Family & Size / LH | Weight | Usage |
| :--- | :--- | :--- | :---: | :--- |
| `displayQuran` | `KFGQPC HAFS` `26 sp` / `1.95` *(scales via slider)* | *(Always Arabic RTL)* | `400` | Scrollable Surah reader Ayah text |
| `mushafPage` | `KFGQPC HAFS` *(auto-fit 15 lines per page)* | *(Always Arabic RTL)* | `400` | 604-page Madinah Mushaf canvas |
| `zikrBody` | `IBM Plex Sans Arabic` `22 sp` / `1.90` *(scales via slider)* | *(Arabic Zikr stays RTL; English note below)* | `500` | Full vocalized Tashkeel Zikr/Dua cards |
| `duaHeading` | `Amiri` `24 sp` / `1.45` | `Inter` `20 sp` / `1.30` | `700` | Surah banners, Dua headers, greeting title |
| `headlineMedium` | `IBM Plex Sans Arabic` `20 sp` / `1.35` | `Inter` `20 sp` / `1.30` | `600` | Screen AppBar titles |
| `titleMedium` | `IBM Plex Sans Arabic` `16 sp` / `1.40` | `Inter` `16 sp` / `1.35` | `600` | Card titles, Settings section headers |
| `bodyMedium` | `IBM Plex Sans Arabic` `14 sp` / `1.55` | `Inter` `14 sp` / `1.50` | `400` | Descriptions, virtue (*fadl*), settings rows |
| `labelLarge` | `IBM Plex Sans Arabic` `14 sp` / `1.20` | `Inter` `14 sp` / `1.20` | `600` | Primary buttons, segmented pills |
| `labelSmall` | `IBM Plex Sans Arabic` `11 sp` / `1.25` | `Inter` `11 sp` / `1.20` | `500` | Bottom nav labels, badges, Juz pills |
| `caption` | `IBM Plex Sans Arabic` `12 sp` / `1.40` | `Inter` `12 sp` / `1.35` | `400` | Hadith references (`المرجع`), timestamps |

#### User Font Size Slider & OS `textScaler` Resilience
- **Reading Scale Slider** (`More → Settings → Reading Comfort`):
  - Range: **`0.85x → 1.50x`**, step **`0.05x`**, default **`1.00x`**.
  - Applies smoothly to: Scrollable Surah Reader Quran text, Azkar & Duas Arabic text, Dua translation text, and Live Preview card inside Settings.
  - **Does NOT distort** the fixed 15-line geometry of the 604-page authentic Madinah Mushaf view (which auto-fits its viewport cleanly; offer pinch-to-zoom up to `2.0x` instead).
- **OS Accessibility `textScaler`:** Clamp UI chrome scaling to `1.0x–1.3x` inside fixed-height bottom bars/chips (using `Flexible` + `maxLines: 2` + `TextOverflow.ellipsis`) so zero `RenderFlex overflow` occurs at **1.3x system font scale**, while allowing scrolling reading cards to scale freely.
- **Line Height Guardrail for Arabic Tashkeel:** Never set `height < 1.75` on vocalized Quran or Zikr paragraphs, preventing *fatha/damma/kasra/shadda* vertical clipping across lines.

---

### 2.3 Spacing, Elevation, Corner Radius & Touch Targets

| Category | Token | Value | Notes |
| :--- | :--- | :---: | :--- |
| **Spacing Grid** | `xs` / `sm` / `md` / `lg` / `xl` / `2xl` | `4` / `8` / `16` / `24` / `32` / `48 dp` | 4dp base unit |
| **Screen Margin** | `pagePadding` | `16 dp` (compact `< 380dp`: `12 dp`) / `24 dp` (tablet) | Applied horizontally via `EdgeInsetsDirectional` |
| **Card Padding** | `cardPadding` | `16 dp` (`20 dp` on Mushaf/Zikr hero cards) | Generous breathing room |
| **Section Gap** | `sectionGap` | `24 dp` | Separates Settings groups and Home blocks |
| **Corner Radius** | `rChip` / `rButton` / `rCard` / `rSheet` | `12` / `14` / `20` / `28 dp` | Serene soft geometry; pills use `999 dp` |
| **Elevation** | Flat M3 style | Dark: `0 dp` + `1 dp` subtle border (`#1F3D54`); Light/Sepia: `0–1 dp` + `#E3DAC9`/`#D7C8AC` hairline | Zero harsh drop shadows |
| **Minimum Tap Target** | `minTouchTarget` | **`48 × 48 dp`** everywhere | Applies to back icons, bookmark buttons, count reset, Tasbih presets, sliders |

---

### 2.4 Bidirectional RTL (`ar`) & LTR (`en`) Mirroring Rules

| UI Element | Arabic Mode (`ar`, RTL) | English Mode (`en`, LTR) | Implementation Rule |
| :--- | :--- | :--- | :--- |
| **App Root Directionality** | `TextDirection.rtl` | `TextDirection.ltr` | Driven by `MaterialApp(locale: ...)` |
| **Padding & Alignment** | Right = `start`, Left = `end` | Left = `start`, Right = `end` | Always use `EdgeInsetsDirectional`, `AlignmentDirectional`, `BorderRadiusDirectional`, `PositionedDirectional` |
| **Navigation Back / Forward / Chevrons** | Back points **Right** (`→`), list chevron points **Left** (`‹`) | Back points **Left** (`←`), list chevron points **Right** (`›`) | Use Material auto-mirrored icons (`Icons.arrow_back`, `Icons.chevron_right` with `matchTextDirection: true`) |
| **Bottom Bar Order** | Right→Left: `الرئيسية` · `القرآن` · `الأذكار` · `المزيد` | Left→Right: `Home` · `Quran` · `Azkar` · `More` | Native Flutter `NavigationBar` handles RTL/LTR automatically |
| **Progress Rings & Linear Bars** | Progress fills clockwise / right-to-left | Progress fills clockwise / left-to-right | `LinearProgressIndicator` respects ambient `Directionality` |
| **Quran Mushaf Pages & Surah Text** | **STRICTLY RTL** | **STRICTLY RTL** | Always wrap inside `Directionality(textDirection: TextDirection.rtl)` |
| **Mushaf Page Swipe Gesture** | Swipe **left-to-right** advances (`p → p+1`), matching a physical Arabic book | **STRICTLY SAME** (swipe left-to-right advances `p → p+1`) | Always set `PageView` inside `Directionality(textDirection: TextDirection.rtl)` |
| **Arabic Azkar & Dua Text Blocks** | **STRICTLY RTL** | **STRICTLY RTL** (English translation/virtue below sits LTR) | Explicit `Directionality` per text block |
| **Arabic Numerals Preference** | Default Eastern Arabic-Indic (`١٢٣`) or Western based on user readability (keep Page/Ayah counters clean & tabular `FontFeature.tabularFigures()`) | Western numerals (`123`) | Centralized `NoorNumberFormatter` utility |

---

## 3. Information Architecture, Navigation Map & User Flows

### 3.1 App Navigation & Instant Language Switch Flowchart

```mermaid
flowchart TD
    Launch["Native Splash\n(#071A29 + splash_logo.png)"] --> Anim["Signature Handwriting Splash\n3.0s dstIn Brush Reveal\n(ن → ق → ص → Tashkeel)"]
    Anim -->|Complete or Tap-to-Skip\nor Reduce Motion| Shell["Adaptive App Shell\n(< 750dp: 4-Tab Bottom Bar)\n(≥ 750dp: NavigationRail)"]

    Shell --> Home["Tab 1: الرئيسية / Home\n• Continue Reading\n• Daily Wird Ring\n• Context-Aware Azkar\n• Quick Search"]
    Shell --> Quran["Tab 2: القرآن / Quran\n• 604-Page Mushaf / Surah List\n• Surahs (114) | Juz (30) | Hizb (60) | Bookmarks"]
    Shell --> Azkar["Tab 3: الأذكار / Azkar & Duas\n• 9+ Hisn al-Muslim Categories\n• Interactive Zikr Reader\n• Midnight Auto-Reset"]
    Shell --> More["Tab 4: المزيد / More\n★ Settings (الإعدادات) at TOP\n• Electronic Tasbih (المسبحة)\n• Khatmah Planner (ختمة القرآن)\n• Offline Reminders Shortcut"]

    Home -->|Resume Card| Mushaf["Quran Reader\n(Mushaf 604-page or Surah List)"]
    Home -->|Search Bar| Search["Offline FTS5 Smart Search\n(Tashkeel-stripped SQLite)"]
    Home -->|Quick Azkar Card| ZikrReader["Zikr Detail Reader\n(Tap-to-Count + Haptics + Virtue)"]
    Search -->|Tap Result| Mushaf

    Quran --> Mushaf
    Mushaf -->|Long Press Ayah| AyahSheet["Ayah Action Sheet\nBookmark • Highlight • Copy • Share"]

    Azkar --> ZikrReader
    More --> Settings["Dedicated Settings Screen\n1. Language (ar RTL ↔ en LTR)\n2. Appearance (4 Modes)\n3. Reading Comfort\n4. Azkar & Tasbih\n5. Offline Reminders\n6. Data Backup & About"]
    More --> Tasbih["Electronic Tasbih\n(Thumb Ripple + Presets + Custom CRUD)"]
    More --> Khatmah["Khatmah Planner\n(Goal Calculator + Streak)"]
    More --> Reminders["Scroll Directly to\nSettings → Offline Reminders"]

    Settings -->|Instant Locale Change| Switch["Rebuild MaterialApp Directionality\n(ar RTL ↔ en LTR)\nZero App Restart • State Preserved"]
    Switch -.-> Shell
```

### 3.2 Adaptive Primary Navigation (4 Destinations — Exact Order)

- **Phones (`width < 750 dp`):** Thumb-friendly Material 3 `NavigationBar` (height `68–72 dp` + bottom `SafeArea`), subtle top hairline divider, gold pill indicator (`#1A354D` + `#FFE9A6` icon in Dark; `#FFE9A6` + `#071A29` icon in Light/Sepia).
- **Tablets & Foldables (`width >= 750 dp`):** Vertical `NavigationRail` along the `start` edge (right in RTL, left in LTR) with centered `نور` mini emblem at the top.
- **State Preservation:** Wrap tabs inside `IndexedStack` so switching tabs preserves exact scroll position, Mushaf page, and Azkar counter state.

| Index | Arabic Label | English Label | Icon (Outline / Filled) | Route Key |
| :---: | :--- | :--- | :--- | :--- |
| `0` | **الرئيسية** | **Home** | `home_outlined` / `home_rounded` | `/home` |
| `1` | **القرآن** | **Quran** | `menu_book_outlined` / `menu_book_rounded` | `/quran` |
| `2` | **الأذكار** | **Azkar** | `auto_awesome_outlined` / `auto_awesome_rounded` | `/azkar` |
| `3` | **المزيد** | **More** | `grid_view_outlined` / `grid_view_rounded` | `/more` |

---

## 4. Detailed Screen Wireframes & Component Specs

### 4.1 Home Dashboard (`الرئيسية / Home`)

**Purpose:** Calm, clutter-free daily anchor with zero ads, zero noise, and instant access to the user's last reading spot and time-appropriate Azkar.

```
┌────────────────────────────────────────────────┐  (RTL mirrors start/end)
│  [نور emblem]  السلام عليكم           [Search] │  ← Subtle Islamic geometric wash
│                Good Morning • الثلاثاء ٨ جمادى   │     (6% opacity gold on Midnight)
├────────────────────────────────────────────────┤
│  ┌──────────────────────────────────────────┐  │
│  │  متابعة القراءة / Continue Reading        │  │  ← Hero Card (#071A29 gradient)
│  │  سورة الكهف • الآية ١٠                   │  │     #FFE9A6 page badge
│  │  صفحة ٢٩٤ • الجزء ١٥                     │  │
│  │  [━━━━━━━░░░░░░░░]  48%        [أكمل ›] │  │  ← 48dp tall gold CTA pill
│  └──────────────────────────────────────────┘  │
│                                                │
│  ┌─────────────────────┐ ┌──────────────────┐  │
│  │   الورد اليومي      │ │  أذكار الصباح    │  │  ← 2-col row (stacks on <360dp
│  │    ╭───╮            │ │  ☀️ موصى بها الآن │  │     if textScaler ≥ 1.25x)
│  │    │ 65%│  13/20 ص  │ │  ٢٤ ذكر • ٣٥٪   │  │     Context-aware by local
│  │    ╰───╯            │ │  [ابدأ الآن ›]  │  │     device clock (no internet)
│  │  سلسلة ٥ أيام 🔥    │ └──────────────────┘  │
│  └─────────────────────┘                       │
│                                                │
│  وصول سريع / Quick Access                      │
│  ┌────────┐ ┌────────┐ ┌────────┐ ┌────────┐   │
│  │ السور  │ │ المساء │ │المسبحة │ │الختمة  │   │  ← Horizontal 48dp+ icon tiles
│  └────────┘ └────────┘ └────────┘ └────────┘   │
│                                                │
│  آية اليوم / Daily Reflection (Offline Pool)   │  ← Curated local Ayah table
│  ┌──────────────────────────────────────────┐  │     (rotated by day-of-year)
│  │  ﴿ اللَّهُ نُورُ السَّمَاوَاتِ وَالْأَرْضِ ﴾  │  │
│  │  سورة النور — آية ٣٥          [فتح] [نسخ] │  │
│  └──────────────────────────────────────────┘  │
└────────────────────────────────────────────────┘
│ [الرئيسية]   [القرآن]   [الأذكار]   [المزيد]    │
```

**Context-Aware Azkar Clock Rule (100% Local Device Clock):**
| Local Hour | Highlighted Quick Card | Arabic / English Label |
| :---: | :--- | :--- |
| `04:00 – 11:59` | Morning Azkar | `أذكار الصباح` / `Morning Azkar` |
| `12:00 – 15:29` | After-Prayer / Daily Duas | `أذكار بعد الصلاة` / `After Prayer` |
| `15:30 – 20:59` | Evening Azkar | `أذكار المساء` / `Evening Azkar` |
| `21:00 – 03:59` | Sleep Azkar | `أذكار النوم` / `Sleep Azkar` |
| **Friday (All Day)** | Additional subtle pill | `سورة الكهف يوم الجمعة` / `Friday: Surah Al-Kahf` |

---

### 4.2 Quran Index (`القرآن / Quran`)

- **Top Bar:** Screen title (`القرآن الكريم` / `The Noble Quran`), Search icon button (`48×48 dp`), **View Mode Toggle Segmented Pill** switching seamlessly between **مصحف (604-Page Mushaf)** and **قائمة (Scrollable Surah/Ayah View)**.
- **4 Index Tabs (`TabBar` with gold underline):**
  1. **`السور` / `Surahs` (114):** Number inside an 8-point Rub el Hizb geometric badge, Arabic Surah name (`Amiri` Bold), English transliteration + meaning (shown in English mode or muted subtitle), revelation badge (`مكية` / `مدنية` • `Meccan` / `Medinan`), ayah count, and starting page number.
  2. **`الأجزاء` / `Juz` (30):** Cards showing Juz number (`الجزء ١`–`٣٠`), opening Surah & first few words snippet, page range, and completion indicator dot if linked to Khatmah.
  3. **`الأحزاب` / `Hizb` (60):** Grouped two-by-two under each Juz, showing Hizb number (`الحزب ١`–`٦٠`), Rub' quarters summary, and starting page.
  4. **`المحفوظات` / `Bookmarks`:** Color-tagged bookmarks sorted by recency or Surah order, quick swipe-to-delete with Undo snackbar, plus a pinned "Last Read" card at top.

---

### 4.3 604-Page Madinah Mushaf Reader

**Layout & Reading Immersion:**
- Strictly wrapped in `Directionality(textDirection: TextDirection.rtl)` regardless of UI language.
- **Single-Page Mode (Phones `< 750 dp`):** Authentic 604-page Madinah layout filling available `SafeArea` width/height with crisp classical margin frame (`#FFE9A6` 25% on Dark, `#7D6215` 30% on Light/Sepia).
- **Two-Page Open Book Spread (Tablets & Foldables `>= 750 dp` — Optional Toggle):**
  - Displays **right page (odd, e.g., p. 1)** and **left page (even, e.g., p. 2)** side-by-side mirroring a real printed Mushaf.
  - Subtle central spine fold gradient (`16 dp` width, `12%` opacity shadow).
  - Toggle button in reader top chrome: Single Page ↔ Two-Page Spread.
- **Page Turning:** Natural RTL `PageView.builder` (swiping **right** goes to the **next** higher page number; swiping **left** goes back). Volume-key turning optional future hook; no accidental conflict with edge back gestures (`edgeSwipe` respected).
- **Tap-to-Toggle Translucent Chrome:**
  - Single tap anywhere on the page margin or neutral space smoothly toggles (`200 ms` fade+slide) both:
    - **Top Pill Bar:** Back button, Surah name (`سورة البقرة`), Juz (`الجزء ١`), quick Bookmark icon (`48×48 dp`), Tajweed toggle chip, Spread toggle (tablet only), Reader settings icon (theme quick-cycle + screen awake).
    - **Bottom Pill Bar:** Compact page scrubber slider (`1 → 604` reversed RTL), current page badge (`ص ٢٩٤ / ٦٠٤`), quick Jump-to-Surah/Juz button, and toggle to **Scrollable Surah View**.
- **Long-Press Ayah Action Sheet (`DraggableScrollableSheet` / Modal Bottom Sheet):**
  - Soft highlighted backdrop on the selected Ayah (`#FFE9A6` at `22%` alpha on Dark; `#FFE9A6` at `65%` alpha on Light/Sepia).
  - Displays selected Surah + Ayah reference pill (`الكهف : ١٠`) and Arabic preview.
  - Actions (`48 dp` min height each):
    - **حفظ كعلامة / Bookmark** (color tag picker: Gold, Emerald, Sapphire, Rose)
    - **تظليل / Highlight** (toggle persistent highlight)
    - **نسخ الآية / Copy Ayah** (includes clean Uthmanic text + citation)
    - **مشاركة كنص / Share Text** (uses OS share sheet — zero internet required)
    - **تحديد كـ "آخر قراءة" / Set Last Read**

---

### 4.4 Scrollable Surah Reader View

Designed for comfortable large-text reading when the user prefers continuous vertical scrolling and customizable font scaling (`0.85x → 1.50x`):
- Ornate **Surah Header Banner** (Arabic Surah name in `Amiri` Bold inside geometric frame, revelation type, Ayah count, starting page).
- **Basmalah** centered above every Surah except **Surah At-Tawbah (9)** (and treated as Ayah 1 in Al-Fatihah per Hafs 'an 'Asim convention).
- **Ayah Cards or Flowing Verse Stream:** Clean generous padding (`16 dp`), strict RTL `KFGQPC HAFS Uthmanic Script`, ornate Ayah-end medallion (`﴿١٠﴾`), optional compact inline English translation subtitle (when UI language is English and user keeps translation visible; 100% locally bundled), tap/long-press opens the exact same Ayah Action Sheet.
- Reading progress updates `lastReadSurah`, `lastReadAyah`, and `lastReadPage` automatically as the user scrolls past each verse (debounced `500 ms`).

---

### 4.5 Offline Smart Arabic Search

**Zero-Network SQLite FTS5 Search Engine:**
- Accessible from Home header, Quran Index toolbar, and Quick Access.
- **Arabic Text Normalization Pipeline** (applied to BOTH indexed `search_normalized` column AND user query string):
  1. Strip all Tashkeel / diacritics (`\u064B-\u065F`, `\u0670`, Quranic annotation marks `\u06D6-\u06ED`, *tatweel* `\u0640`).
  2. Unify Alif variants: `أ إ آ ٱ → ا`
  3. Unify Taa Marbuta: `ة → ه`
  4. Unify Alif Maqsura: `ى → ي`
  5. Unify Hamza seats: `ؤ → و`, `ئ → ي` (keep `ء` trimmed when isolated)
  6. Trim and collapse multiple whitespace characters.
- **Unified Search Scope Filter Chips:** `الكل / All` · `القرآن / Quran` · `الأذكار / Azkar` · `السور / Surahs`
- **Performance Target:** `< 50 ms` query latency across all 6,236 Ayahs + Hisn al-Muslim corpus on mid-range Android devices.
- **Result Card Anatomy:** Surah name + Ayah/Page pill, Arabic snippet with **matched substring highlighted** (`#FFE9A6` soft chip background with `#071A29` ink on Light/Sepia, or `#FFE9A6` bold text + subtle underline on Dark), direct one-tap jump to the exact page/Ayah or Zikr card.
- **Empty & Zero-Match States:** Show recent local search chips (stored locally, max 8, clearable) and gentle guidance copy (`لم نجد نتائج مطابقة — جرّب كلمة أقصر بدون تشكيل`).

---

### 4.6 Bookmarks & Khatmah Tracker (`ختمة القرآن`)

- **Bookmarks Manager:**
  - Filter pills by color tag (`الكل` / Gold / Emerald / Sapphire / Rose).
  - Supports **one-tap resume**, edit optional short local note, and swipe-to-delete with Undo.
- **Khatmah Planner (`ختمة القرآن` — Accessible from Home & More):**
  - **Goal Calculator Card:** Choose target completion duration (`7`, `15`, `30`, `60` days, or Custom days) → auto-calculates **exact daily pages (`صفحة/يوم`)**, Juz equivalent, and estimated minutes per day (using `604 / targetDays` rounded safely).
  - **Active Khatmah Ring:** Large circular gold progress ring showing completed pages (`e.g., 182 / 604 — 30%`), **Today's Portion** (`من ص ١٨٣ إلى ص ٢٠٢`) with one-tap **"Mark Portion Complete"** button and **"Read Now"** CTA.
  - **Local Streak Counter:** Consecutive days meeting daily goal (persisted purely in local SQLite/preferences; zero cloud sync).
  - **Completed Khatmah History:** Quiet celebratory local log listing completion dates (e.g., `الختمة ١ — مكتملة في ٢٤ رمضان`) with option to start a new Khatmah.

---

### 4.7 Azkar & Duas (`الأذكار والأدعية` — Complete Hisn al-Muslim)

#### Category Grid (`2 columns` on phones, `3–4 columns` on tablets, `1 column` if `width < 360dp` and `textScaler >= 1.3x`)
1. **أذكار الصباح** / Morning Azkar *(Sun/Dawn icon)*
2. **أذكار المساء** / Evening Azkar *(Crescent/Twilight icon)*
3. **أذكار بعد الصلاة** / After Prayer *(Prayer beads/arch icon)*
4. **أذكار النوم** / Sleep Azkar *(Moon/Stars icon)*
5. **أذكار الاستيقاظ** / Waking Up *(Sunrise icon)*
6. **أدعية قرآنية** / Quranic Duas *(Open Mushaf icon)*
7. **أدعية نبوية** / Prophetic Duas *(Lantern/Quill icon)*
8. **الرقية الشرعية** / Ruqyah Shariah *(Shield/Star icon)*
9. **أدعية متنوعة** / Various Duas *(Compass/Travel/Home/Food/Forgiveness sub-groups)*

Each category card displays: serene vector icon inside tinted circle, bilingual category title (`Amiri`/primary + English subtitle in EN mode), total count badge (`٢٤ ذكر`), and subtle completion progress bar (`#FFE9A6` or `#1B6E4F` when 100% done with checkmark).

#### Interactive Zikr Detail Reader
```
┌────────────────────────────────────────────────┐
│  [‹]   أذكار الصباح              [Reset] [Aa]  │  ← Top AppBar (48dp icons)
│  [━━━━━━━━━━░░░░░░░░░░░░░░░]  9 / 24 Completed │  ← Thin gold linear progress
├────────────────────────────────────────────────┤
│  ┌──────────────────────────────────────────┐  │
│  │  ١ / ٢٤                   [نسخ] [مشاركة] │  │
│  │                                          │  │
│  │  أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ،   │  │  ← Strictly RTL, scaled
│  │  وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ... │  │     by Reading Comfort slider
│  │                                          │  │
│  │  ▸ English translation (collapsed in AR, │  │  ← Optional clean LTR card
│  │    visible in EN mode)                   │  │
│  │  ──────────────────────────────────────  │  │
│  │  الفضل: من قالها حين يصبح...              │  │  ← Collapsible / subtle tint
│  │  المرجع: رواه مسلم (٢٧٢٣)                │  │  ← Caption token
│  │                                          │  │
│  │         ╭──────────────────╮             │  │
│  │         │     2  /  3      │             │  │  ← 76×76 dp Circular
│  │         │  اضغط للعدّ      │             │  │     tap-to-count badge
│  │         ╰──────────────────╯             │  │     (or tap anywhere on card)
│  └──────────────────────────────────────────┘  │
└────────────────────────────────────────────────┘
```

**Interactive Counter Rules:**
- **Tap-to-Count:** Tapping the circular counter badge (or the main Zikr text surface) decrements remaining count (`3 → 2 → 1 → ✓`) with an animated circular progress ring around the badge.
- **Haptic Feedback** (respects Settings toggle):
  - Normal tap: `HapticFeedback.selectionClick()` (light tick).
  - Item completed (`0` remaining): `HapticFeedback.mediumImpact()` + gold ring flash + checkmark transition.
  - Whole category completed: gentle celebratory banner (`تقبّل الله طاعتك` / `May Allah accept your remembrance`).
- **Auto-Advance** (respects Settings toggle, default **ON**): `350 ms` after an item reaches `0`, smoothly scroll/page to the next unfinished Zikr card.
- **One-Tap Reset:** Reset button in AppBar resets the current category counters immediately (with Undo snackbar). Individual card long-press allows resetting a single Zikr.
- **Automatic Local-Midnight Reset:** On app launch or resume, compare `lastResetLocalDate` (`YYYY-MM-DD`) against device local date; if date changed, reset daily Azkar counters (Morning, Evening, Sleep, Waking Up, After Prayer) cleanly without losing bookmarks or Tasbih lifetime totals.

---

### 4.8 Electronic Tasbih Counter (`المسبحة الإلكترونية`)

Designed specifically for **one-handed eyes-free thumb operation**:
- **Top Section:** Current **Dhikr Phrase** display (`Amiri` Bold `26 sp`, strictly RTL), target cycle pill (`33` / `99` / `100` / `∞` / Custom), and subtle **Lifetime Count** (`الإجمالي: ١٬٤٢٠`).
- **Preset Dhikr Chips (horizontal scrollable strip):**
  - `سبحان الله` (SubhanAllah)
  - `الحمد لله` (Alhamdulillah)
  - `الله أكبر` (Allahu Akbar)
  - `لا إله إلا الله` (La ilaha illallah)
  - `أستغفر الله` (Astaghfirullah)
  - `اللهم صلِّ على محمد` (Salawat)
  - `+ إضافة ذكر / Custom` button (opens local CRUD sheet: add, edit, delete custom Dhikr phrases + default target).
- **Hero Thumb-Zone Ripple Counter:**
  - Centered circular interactive pad (`200–240 dp` diameter depending on viewport height, positioned inside comfortable lower-middle thumb arc).
  - Surrounded by a luminous `#FFE9A6` radial progress ring filling smoothly toward the active target (`e.g., 19 / 33`).
  - Tap triggers serene concentric ripple (`#FFE9A6` 20% → 0% opacity, `300 ms`) + tabular numeral scale bounce + optional light haptic (`HapticFeedback.lightImpact()`).
  - Milestone (`33 / 99 / 100 / custom`): double subtle pulse (`HapticFeedback.heavyImpact()` or two medium impacts) + cycle counter increments (`دورة ٢`).
- **Bottom Utility Row (`48×48 dp` buttons):** `إعادة العدّ / Reset Current` (with confirmation if count `> 5`), `إدارة الأذكار / Manage Phrases`, `الاهتزاز / Haptic Quick Toggle`.

---

### 4.9 More Tab (`المزيد / More`)

**Strict Ordering Requirement:** The dedicated **Settings (`الإعدادات`)** entry MUST sit prominently at the very top of the More screen so users find Language, Appearance, and Reading Comfort within 2 taps from anywhere.

1. **★ Top Hero List Tile — الإعدادات / Settings**
   - Gold/navy accented container (`#0E2940` with `#FFE9A6` gear icon chip on Dark; `#FFFFFF` card with `#FFE9A6` soft chip + `#071A29` gear icon on Light).
   - Subtitle summarizes active state dynamically: e.g., `العربية • ليلي • خط ١.٠x` / `English • Midnight • 1.0x`.
   - Chevron pointing `end` (`‹` in RTL, `›` in LTR).
2. **Tools Group (`أدوات يومية / Daily Tools`):**
   - **المسبحة الإلكترونية / Electronic Tasbih** (shows today's total count pill)
   - **ختمة القرآن / Khatmah Planner** (shows active progress `%` pill)
   - **المحفوظات والعلامات / Bookmarks** (shows saved count pill)
3. **Shortcuts Group (`اختصارات / Shortcuts`):**
   - **التنبيهات المحلية / Offline Reminders** (deep-links straight to Section 5 inside Settings)
   - **عن نور والخصوصية / About & Privacy** (deep-links to Section 6 inside Settings)
4. **Quiet Offline Footer Badge:** Shield/lock icon + `يعمل بالكامل دون إنترنت • بدون إعلانات` / `100% Offline • Zero Ads • Zero Tracking`.

---

## 5. Dedicated Settings Screen (`More → Settings / المزيد ← الإعدادات`)

Clean, grouped **Material 3 / iOS Inset Grouped** list with **6 unmistakable sections**. On tablets (`>= 750 dp`), renders as a **Master–Detail Split View**: left/start rail lists the 6 sections; right/end pane displays the active section's live controls and preview.

All preferences persist **immediately** in local `SharedPreferences` / SQLite (`settings_kv` table) — zero Save button required.

### Section 1: Language (`اللغة`)
- **Control:** Full-width segmented switcher (`SegmentedButton` / custom sliding pill, `48 dp` height): **`العربية`** | **`English`**.
- **Behavior:** Instant offline switch flipping `MaterialApp.locale` and `TextDirection` (`RTL ↔ LTR`) without restarting the app or leaving the Settings screen.
- **Persistence Key:** `pref_locale` (`"ar"` | `"en"`, defaults to device locale if `"ar"` or `"en"`, otherwise `"ar"`).

### Section 2: Appearance (`المظهر`)
- **Control:** 2×2 visual **Theme Swatch Card Selector** (4 cards on phone, 4 across on tablet) showing a miniature preview of each surface's background, text bar, and gold accent:
  1. **داكن — منتصف الليل / Dark (Midnight / OLED)** (`#000000` / `#071A29` / `#FFE9A6`) — *Default Brand Theme*
  2. **فاتح — ورق المصحف / Light (Mushaf Cream)** (`#FAF6EE` / `#071A29` / `#7D6215`)
  3. **سيبيا دافئ / Warm Sepia** (`#F2E7D3` / `#071A29` / `#6E5410`)
  4. **تلقائي النظام / System Default** (split Light/Dark icon swatch)
- Selected card shows a crisp `2 dp` accent border and checkmark badge.
- **Persistence Key:** `pref_theme_mode` (`"dark_midnight"` | `"light_cream"` | `"warm_sepia"` | `"system"`).

### Section 3: Reading Comfort (`القراءة والخط`)
1. **Live Arabic Preview Card** (pinned right above the slider):
   - Renders a vocalized sample strictly RTL: `﴿ وَنُنَزِّلُ مِنَ الْقُرْآنِ مَا هُوَ شِفَاءٌ وَرَحْمَةٌ لِّلْمُؤْمِنِينَ ﴾` (`KFGQPC HAFS`) + a short Zikr line (`سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ`) scaling live as the user drags.
2. **Font Size Slider (`حجم الخط`):**
   - Range: `0.85x → 1.50x`, step `0.05x`, default `1.00x`, with `A-` / `A+` `48×48 dp` step buttons on each side and live percentage pill (`100%`).
   - **Key:** `pref_font_scale` (`double`).
3. **Default Quran View (`عرض القرآن الافتراضي`):**
   - Segmented choice: `صفحات المصحف (٦٠٤)` (`mushaf_604`) vs. `قائمة السور القابلة للتمرير` (`surah_scroll`).
   - **Key:** `pref_quran_default_view`.
4. **Keep Screen Awake (`إبقاء الشاشة مضاءة`):**
   - `SwitchListTile` preventing device auto-lock while inside Quran Reader, Azkar Reader, or Tasbih (`wakelock_plus`). Default: `true`.
   - **Key:** `pref_keep_screen_awake`.
5. **Tajweed Color Coding (`ألوان التجويد`):**
   - `SwitchListTile` enabling/disabling subtle WCAG-safe Tajweed overlay in Scrollable/annotated Quran views, with inline link to open the Tajweed Color Legend. Default: `false`.
   - **Key:** `pref_tajweed_enabled`.

### Section 4: Azkar & Tasbih (`الأذكار والمسبحة`)
1. **Haptic Feedback (`الاهتزاز اللمسي`):**
   - `SwitchListTile` enabling gentle vibration on tap and completion milestones. Default: `true`.
   - **Key:** `pref_haptics_enabled`.
2. **Auto-Advance to Next Zikr (`الانتقال التلقائي للذكر التالي`):**
   - `SwitchListTile` advancing smoothly `350 ms` after a Zikr reaches `0` remaining. Default: `true`.
   - **Key:** `pref_azkar_auto_advance`.
3. **Manual Reset Daily Counters (`إعادة تعيين عدادات اليوم`):**
   - Destructive-tinted action tile opening a **Confirmation Dialog**:
     - Title: `إعادة تعيين عدادات الأذكار اليومية؟` / `Reset today's Azkar counters?`
     - Body: `سيتم تصفير عدادات اليوم فقط. لن تتأثر المحفوظات أو تقدم الختمة أو المسبحة الكلية.` / `Only today's Azkar counters will reset. Bookmarks, Khatmah progress, and total Tasbih counts remain safe.`
     - Actions: `إلغاء / Cancel` | `إعادة تعيين / Reset`.

### Section 5: Offline Reminders (`التنبيهات المحلية`)
Scheduled 100% locally via `flutter_local_notifications` + OS alarm/calendar APIs (**zero push server, zero internet**). First toggle triggers contextual OS notification permission request with clear pre-prompt.

| Reminder | Default Toggle | Default Local Time | Schedule | Persistence Keys |
| :--- | :---: | :---: | :--- | :--- |
| **أذكار الصباح / Morning Azkar** | `false` | `06:00` | Daily | `rem_morning_on`, `rem_morning_time` |
| **أذكار المساء / Evening Azkar** | `false` | `17:00` | Daily | `rem_evening_on`, `rem_evening_time` |
| **أذكار النوم / Sleep Azkar** | `false` | `22:00` | Daily | `rem_sleep_on`, `rem_sleep_time` |
| **الورد اليومي / Daily Quran Wird** | `false` | `20:30` | Daily | `rem_wird_on`, `rem_wird_time` |
| **سورة الكهف يوم الجمعة / Friday Surah Al-Kahf** | `false` | `10:00` | Weekly (Friday) | `rem_kahf_on`, `rem_kahf_time` |

- Each row displays: Toggle switch on `end`, tappable time pill (`06:00 ص` / `6:00 AM`) opening native Material/Cupertino `TimeOfDay` picker.
- Tapping any reminder notification deep-links directly into the matching screen (Morning Azkar, Evening Azkar, Sleep Azkar, Last Read, or Surah Al-Kahf p. 293).

### Section 6: Data & About (`البيانات وعن التطبيق`)
1. **Export Local Backup (`تصدير نسخة احتياطية JSON`):**
   - Writes a versioned UTF-8 JSON file (`noor_backup_YYYY-MM-DD.json`) via native OS save/share dialog containing **zero sensitive data**: bookmarks, highlights, Khatmah plan & progress, custom Tasbih phrases, lifetime Tasbih counters, and Settings preferences.
   - Schema envelope:
     ```json
     {
       "app": "noor",
       "schemaVersion": 1,
       "exportedAtLocal": "2026-12-21T08:00:00",
       "preferences": { "locale": "ar", "themeMode": "dark_midnight", "fontScale": 1.0 },
       "lastRead": { "surah": 18, "ayah": 10, "page": 294 },
       "bookmarks": [],
       "khatmah": {},
       "tasbih": { "lifetimeTotal": 0, "customPhrases": [] }
     }
     ```
2. **Restore Local Backup (`استيراد نسخة احتياطية JSON`):**
   - Opens OS local file picker → validates `app == "noor"` and `schemaVersion` strictly → displays preview summary dialog (`عدد العلامات / الخطط / الأذكار المخصصة`) → merges or replaces only after explicit user confirmation.
3. **Source Attribution (`المصادر والتراخيص`):**
   - Quran Script & Font: **King Fahd Glorious Quran Printing Complex (KFGQPC) — Hafs 'an 'Asim Uthmanic Script**.
   - Azkar & Duas: **Hisn al-Muslim (`حصن المسلم`) — Sheikh Sa'id ibn Ali ibn Wahf al-Qahtani** (verified local bundle).
   - UI Fonts: `IBM Plex Sans Arabic`, `Amiri`, `Inter` (bundled locally under SIL Open Font License).
4. **App Version & Build:** e.g., `نور / Noor — الإصدار 1.0.0 (1)`.
5. **Privacy Notice Card:**
   - Shield icon + **`يعمل دون إنترنت ١٠٠٪ — لا يتم جمع أو إرسال أي بيانات`** / **`100% Offline — Zero Data Collected`**.

---

## 6. Multi-Device Responsiveness & Accessibility Matrix

### 6.1 Viewport Breakpoints & Layout Behavior

| Device Class | Reference Size | Breakpoint | Navigation Shell | Home & Azkar Grid | Mushaf Reader | Settings |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Compact Phones** | `360 × 640 dp` | `width < 380 dp` | 4-tab `NavigationBar` (`68 dp`), concise labels | `12 dp` outer padding; 2-col compact cards (auto-stack to 1-col if `textScaler >= 1.25x`) | Single-page full width; auto-hide chrome on scroll/tap; zero horizontal overflow | Single-column inset grouped list |
| **Modern Tall / Notched Phones** | `393 × 852 dp` | `380 ≤ width < 750 dp` | 4-tab `NavigationBar` + bottom home-indicator `SafeArea` | `16 dp` outer padding; 2-col cards; comfortable vertical rhythm | Single-page centered inside `SafeArea` (Dynamic Island / status bar / gesture bar clear) | Single-column inset grouped list |
| **Foldables & Tablets** | `1024 × 1366 dp` (and landscape) | `width ≥ 750 dp` | `NavigationRail` on `start` edge (`right` in RTL, `left` in LTR) | `24 dp` padding; 3–4 col Azkar grid; centered max-width `840 dp` reading cards | **Optional two-page open book spread** (odd right, even left + spine shadow) | **Master–detail split view** (`320 dp` section rail + detail pane) |

### 6.2 Edge-to-Edge & Safe Area Rules
- Enable `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` on both Android and iOS.
- Top AppBars, launch emblem, and reader overlays always respect `SafeArea(bottom: false)` (top notch / Dynamic Island / punch-hole camera).
- Bottom bars, Tasbih action row, and modal sheets always respect `SafeArea(top: false)` (gesture navigation pill / home indicator).
- Status bar icon brightness switches dynamically with theme: **light icons** on Dark Midnight/Splash, **dark icons** on Light Mushaf Cream & Warm Sepia.

### 6.3 Accessibility & Calm Product Standards

| Requirement | Concrete Specification |
| :--- | :--- |
| **WCAG Contrast** | **>= 4.5:1** for all body/caption/button text across all 3 palettes; **>= 3.0:1** for large display icons and active outlines (verified in §2.1). |
| **Bilingual Screen-Reader Labels (`Semantics`)** | Every icon-only button, circular counter, bottom tab, Mushaf page scrubber, and splash skip overlay provides localized `Semantics(label: ...)`: e.g., `ar: "الذكر ١ من ٢٤، المتبقي ٣ مرات، اضغط للعدّ"` / `en: "Zikr 1 of 24, 3 remaining, tap to count"`. |
| **Reduce Motion** | Honor `MediaQuery.of(context).disableAnimations`: launch screen switches from 3.0s brush reveal to static `splash_logo.png` fade; Tasbih ripple softens to instant opacity pulse; page transitions minimize parallax. |
| **Dynamic Text Scaling** | Zero overflow or clipped Arabic Tashkeel at OS `textScaler = 1.3x` and internal slider `1.50x`. |
| **Zero Ads / Zero Popups** | **No** banner ads, interstitials, rate-me popups, newsletter walls, or account sign-in prompts anywhere in the app. |

---

## 7. Acceptance Criteria Checklist (Handoff to Phase 4 & Phase 5)

### For Phase 4 (`flutter-offline-engineer`)
- [ ] **Launch Screen:** Implements `CustomPainter` + `Canvas.saveLayer` + `BlendMode.dstIn` + `PathMetric.extractPath` using exact timings from `assets/branding/noor_handwriting_strokes.json` (`3000 ms`, `ن → ق → ص → Tashkeel`), radial `#071A29 → #000000` background, glow pulse, `نور • Noor` fade-in, tap-to-skip, and `disableAnimations` fallback (`splash_logo.png`).
- [ ] **Zero Network Footprint:** Zero `INTERNET` permission in `AndroidManifest.xml`, zero `google_fonts` dependency, zero HTTP packages, all 4 font families bundled under `assets/fonts/`.
- [ ] **4 Appearance Modes:** Midnight OLED (`default`), Mushaf Cream, Warm Sepia, and System Default implemented via centralized `ThemeExtension<NoorPalette>` matching exact hex tokens in §2.1.
- [ ] **Instant Bilingual Switching:** `More → Settings → Language` flips `ar` (RTL) ↔ `en` (LTR) instantly with zero restart; Quran Mushaf pages and Arabic Azkar blocks stay strictly RTL in English mode.
- [ ] **Core Features Complete & Offline:** Home Dashboard (clock-aware Azkar), 604-page Mushaf Reader (phone single-page + tablet two-page spread), Scrollable Surah Reader, 4-Tab Index (Surahs/Juz/Hizb/Bookmarks), SQLite FTS5 Arabic normalized Search, Bookmarks & Khatmah Tracker, complete Hisn al-Muslim Azkar with midnight reset, Electronic Tasbih with custom CRUD, and all 6 Settings sections including local JSON backup/restore & local notifications.
- [ ] **Branding Wired:** `flutter_launcher_icons` and `flutter_native_splash` reference `assets/branding/*` cleanly.

### For Phase 5 (`qa-store-release-auditor`)
- [ ] Verify APK/AAB merged manifest contains **no `android.permission.INTERNET`** and zero outbound network calls under airplane-mode execution.
- [ ] Verify all exported brand assets (`ios_app_store_1024.png` no-alpha, `play_store_512.png`, adaptive foreground inside 61% safe circle, monochrome silhouette, `splash_logo.png`, `noor_emblem.svg`, `noor_handwriting_strokes.json`).
- [ ] Run automated widget/golden smoke checks across:
  - `360×640 dp` (compact phone), `393×852 dp` (tall/notched phone), `1024×1366 dp` (tablet two-page Mushaf + `NavigationRail` + split Settings)
  - Both `ar` (RTL) and `en` (LTR) locales
  - Dark Midnight, Light Mushaf Cream, and Warm Sepia themes
  - OS `textScaler = 1.3x` and slider `1.50x` with zero `RenderFlex overflow` exceptions
- [ ] Verify Settings persistence across cold restarts, local JSON backup/restore round-trip, and midnight Azkar counter rollover.
- [ ] Confirm Android `.aab` and iOS `PrivacyInfo.xcprivacy` + bilingual `Info.plist` (`CFBundleLocalizations: [ar, en]`) readiness.

---

## Appendix A: Core Local Persistence Keys Reference

| Key | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `pref_locale` | `String` | Device locale (`ar` fallback) | `"ar"` \| `"en"` |
| `pref_theme_mode` | `String` | `"dark_midnight"` | `"dark_midnight"` \| `"light_cream"` \| `"warm_sepia"` \| `"system"` |
| `pref_font_scale` | `double` | `1.0` | `0.85` – `1.50` |
| `pref_quran_default_view` | `String` | `"mushaf_604"` | `"mushaf_604"` \| `"surah_scroll"` |
| `pref_tablet_spread` | `bool` | `true` | Two-page Mushaf spread on `>= 750dp` |
| `pref_keep_screen_awake` | `bool` | `true` | Wakelock inside reader & Tasbih screens |
| `pref_tajweed_enabled` | `bool` | `false` | Optional Tajweed overlay |
| `pref_haptics_enabled` | `bool` | `true` | Azkar & Tasbih tactile feedback |
| `pref_azkar_auto_advance` | `bool` | `true` | Auto-scroll to next unfinished Zikr |
| `last_read_surah` / `ayah` / `page` | `int` | `1` / `1` / `1` | Resume Reading card anchor |
| `azkar_last_reset_date` | `String` | Today (`YYYY-MM-DD`) | Triggers local-midnight daily reset |
| `rem_*_on` / `rem_*_time` | `bool` / `String` | `false` / see §5.5 | 5 local notification schedules |