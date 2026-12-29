import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mushaf_text/mushaf_text.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/web_download_helper.dart';
import '../../core/widgets/surah_calligraphy_name.dart';
import '../../l10n/app_localizations.dart';
import '../audio/audio_catalog_defaults.dart';
import '../audio/audio_controller.dart';
import '../audio/reader_ayah_player_bar.dart';
import '../azkar/accountability_controller.dart';
import '../azkar/azkar_controller.dart';
import '../splash/calligraphic_splash_screen.dart';
import '../tasbih/tasbih_screen.dart';
import 'settings_controller.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.initialSection = 0});

  final int initialSection;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late int _selectedSection;

  @override
  void initState() {
    super.initState();
    _selectedSection = widget.initialSection.clamp(0, 5);
  }

  List<_SectionMeta> _sections(AppLocalizations l10n) => [
        _SectionMeta(Icons.translate_rounded, l10n.secLanguage),
        _SectionMeta(Icons.palette_outlined, l10n.secAppearance),
        _SectionMeta(Icons.menu_book_rounded, l10n.secReading),
        _SectionMeta(Icons.auto_awesome_rounded, l10n.secAzkar),
        _SectionMeta(Icons.notifications_none_rounded, l10n.secReminders),
        _SectionMeta(Icons.shield_outlined, l10n.secDataAbout),
      ];

  Widget _buildSectionContent(int index) {
    switch (index) {
      case 0:
        return _LanguageSection();
      case 1:
        return _AppearanceSection();
      case 2:
        return _ReadingComfortSection();
      case 3:
        return _AzkarTasbihSection();
      case 4:
        return _RemindersSection();
      default:
        return _DataAboutSection();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final isTablet = MediaQuery.sizeOf(context).width >= 750;
    final sections = _sections(l10n);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: c.divider),
        ),
      ),
      body: isTablet
          ? Row(
              children: [
                SizedBox(
                  width: 280,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: sections.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, idx) {
                      final meta = sections[idx];
                      final sel = idx == _selectedSection;
                      return Material(
                        color: sel ? c.highlightChip : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          leading: Icon(
                            meta.icon,
                            color: sel ? c.onHighlightChip : c.textSecondary,
                          ),
                          title: Text(
                            meta.title,
                            style: TextStyle(
                              fontWeight:
                                  sel ? FontWeight.w700 : FontWeight.w500,
                              color: sel ? c.onHighlightChip : c.textPrimary,
                            ),
                          ),
                          onTap: () => setState(() => _selectedSection = idx),
                        ),
                      );
                    },
                  ),
                ),
                VerticalDivider(color: c.divider, width: 1),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: _buildSectionContent(_selectedSection),
                  ),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: sections.length,
              separatorBuilder: (_, _) => const SizedBox(height: 22),
              itemBuilder: (context, idx) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(sections[idx].icon, size: 18, color: c.accent),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            sections[idx].title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _buildSectionContent(idx),
                  ],
                );
              },
            ),
    );
  }
}

class _SectionMeta {
  const _SectionMeta(this.icon, this.title);
  final IconData icon;
  final String title;
}

class _LanguageSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);

    return _GroupCard(
      colors: c,
      child: SegmentedButton<String>(
        segments: [
          ButtonSegment(
            value: 'ar',
            label: Text(l10n.langArabic),
            icon: const Icon(Icons.language_rounded, size: 18),
          ),
          ButtonSegment(
            value: 'en',
            label: Text(l10n.langEnglish),
            icon: const Icon(Icons.translate_rounded, size: 18),
          ),
        ],
        selected: {settings.localeCode},
        onSelectionChanged: (sel) {
          ref.read(settingsProvider.notifier).setLocale(sel.first);
        },
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: c.highlightChip,
          selectedForegroundColor: c.onHighlightChip,
          minimumSize: const Size(0, 48),
        ),
      ),
    );
  }
}

class _AppearanceSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);

    final options = [
      (
        mode: NoorThemeMode.dark,
        label: l10n.themeDark,
        bg: const Color(0xFF000000),
        card: const Color(0xFF071A29),
        accent: const Color(0xFFFFE9A6),
      ),
      (
        mode: NoorThemeMode.light,
        label: l10n.themeLight,
        bg: const Color(0xFFFAF6EE),
        card: const Color(0xFFFFFFFF),
        accent: const Color(0xFF071A29),
      ),
      (
        mode: NoorThemeMode.sepia,
        label: l10n.themeSepia,
        bg: const Color(0xFFF2E7D3),
        card: const Color(0xFFF7EFE0),
        accent: const Color(0xFF6E5410),
      ),
      (
        mode: NoorThemeMode.system,
        label: l10n.themeSystem,
        bg: const Color(0xFF071A29),
        card: const Color(0xFFFAF6EE),
        accent: const Color(0xFFFFE9A6),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.55,
      ),
      itemCount: options.length,
      itemBuilder: (context, index) {
        final opt = options[index];
        final selected = settings.themeMode == opt.mode;
        return Material(
          color: c.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: selected ? c.accent : c.divider,
              width: selected ? 2.0 : 1.0,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () =>
                ref.read(settingsProvider.notifier).setThemeMode(opt.mode),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 26,
                        decoration: BoxDecoration(
                          color: opt.bg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: c.outline.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              right: 4,
                              top: 4,
                              bottom: 4,
                              width: 18,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: opt.card,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 5,
                              top: 8,
                              bottom: 8,
                              width: 10,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: opt.accent,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (selected)
                        Icon(Icons.check_circle_rounded,
                            color: c.accent, size: 20),
                    ],
                  ),
                  Text(
                    opt.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: c.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReadingComfortSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);

    return _GroupCard(
      colors: c,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Dedicated Quran Font Size control (synced with Mushaf & Surah views)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.quranFontSizeLabel,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.quranFontSizeSub,
                            style: TextStyle(
                              fontSize: 12,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${(settings.quranFontScale * 100).round()}%',
                      style: TextStyle(
                        color: c.accent,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: settings.quranFontScale,
                  min: NoorSettings.minQuranFontScale,
                  max: NoorSettings.maxQuranFontScale,
                  divisions: 35,
                  onChanged: ctrl.setQuranFontScale,
                ),
                if ((settings.quranFontScale - 1.0).abs() >= 0.01)
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ActionChip(
                        label: Text(l10n.standardMushafSize),
                        onPressed: () => ctrl.setQuranFontScale(1.0),
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: c.surfaceVariant,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.livePreviewLabel,
                        style: TextStyle(fontSize: 11, color: c.textMuted),
                      ),
                      const SizedBox(height: 6),
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ﴿١﴾',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: mushafFontFamily,
                            package: 'mushaf_text',
                            fontSize:
                                (22 * settings.quranFontScale).clamp(16.0, 52.0),
                            height: 1.9,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(color: c.divider),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        l10n.fontSizeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${settings.fontScale.toStringAsFixed(2)}x',
                      style: TextStyle(
                        color: c.accent,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: settings.fontScale,
                  min: 0.85,
                  max: 1.50,
                  divisions: 13,
                  onChanged: ctrl.setFontScale,
                ),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: c.surfaceVariant,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.livePreviewLabel,
                        style: TextStyle(fontSize: 11, color: c.textMuted),
                      ),
                      const SizedBox(height: 6),
                      Center(
                        child: SurahCalligraphyName(
                          surahNumber: 1,
                          semanticNameAr: 'الفاتحة',
                          fontSize: 34,
                          color: c.accent,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Directionality(
                        textDirection: TextDirection.rtl,
                        child: Text(
                          'اللَّهُ نُورُ السَّمَاوَاتِ وَالْأَرْضِ',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: settings.arabicFont.fontFamily,
                            fontSize: 22 * settings.fontScale,
                            height: settings.arabicFont.readingHeight,
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(color: c.divider),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.arabicFontLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.arabicFontSub,
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    mainAxisExtent:
                        MediaQuery.textScalerOf(context).scale(1.0) >= 1.2
                            ? 106
                            : 90,
                  ),
                  itemCount: NoorArabicFont.values.length,
                  itemBuilder: (context, idx) {
                    final font = NoorArabicFont.values[idx];
                    final selected = settings.arabicFont == font;
                    return Material(
                      color: selected ? c.highlightChip : c.surfaceVariant,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: selected ? c.accent : c.divider,
                          width: selected ? 1.8 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => ctrl.setArabicFont(font),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Directionality(
                                      textDirection: TextDirection.rtl,
                                      child: Text(
                                        'بِسْمِ اللَّهِ',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontFamily: font.fontFamily,
                                          fontSize: 17,
                                          color: selected
                                              ? c.onHighlightChip
                                              : c.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (selected) ...[
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 16,
                                      color: c.onHighlightChip,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                settings.isArabic
                                    ? font.displayNameAr
                                    : font.displayNameEn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? c.onHighlightChip
                                      : c.textPrimary,
                                ),
                              ),
                              Text(
                                settings.isArabic
                                    ? font.styleTagAr
                                    : font.styleTagEn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: selected
                                      ? c.onHighlightChip
                                          .withValues(alpha: 0.8)
                                      : c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Divider(color: c.divider),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.defaultQuranView,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                SegmentedButton<QuranViewMode>(
                  segments: [
                    ButtonSegment(
                      value: QuranViewMode.mushaf,
                      label: Text(l10n.viewMushaf),
                    ),
                    ButtonSegment(
                      value: QuranViewMode.surahList,
                      label: Text(l10n.viewList),
                    ),
                  ],
                  selected: {settings.defaultQuranView},
                  onSelectionChanged: (sel) =>
                      ctrl.setDefaultQuranView(sel.first),
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: c.highlightChip,
                    selectedForegroundColor: c.onHighlightChip,
                    minimumSize: const Size(0, 48),
                  ),
                ),
              ],
            ),
          ),
          Divider(color: c.divider),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.mushafScrollDirection,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                SegmentedButton<MushafScrollDirection>(
                  key: const ValueKey('settings_mushaf_scroll_dir'),
                  segments: [
                    ButtonSegment(
                      value: MushafScrollDirection.horizontal,
                      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                      label: Text(
                        l10n.scrollHorizontal,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment(
                      value: MushafScrollDirection.vertical,
                      icon: const Icon(Icons.swap_vert_rounded, size: 18),
                      label: Text(
                        l10n.scrollVertical,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  selected: {settings.mushafScrollDirection},
                  onSelectionChanged: (sel) =>
                      ctrl.setMushafScrollDirection(sel.first),
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: c.highlightChip,
                    selectedForegroundColor: c.onHighlightChip,
                    minimumSize: const Size(0, 48),
                  ),
                ),
              ],
            ),
          ),
          Divider(color: c.divider),
          SwitchListTile(
            title: Text(l10n.keepScreenAwake),
            subtitle: Text(l10n.keepScreenAwakeSub),
            value: settings.keepScreenAwake,
            onChanged: ctrl.setKeepScreenAwake,
          ),
          Divider(color: c.divider),
          SwitchListTile(
            title: Text(l10n.tajweedColors),
            subtitle: Text(l10n.tajweedColorsSub),
            value: settings.tajweedEnabled,
            onChanged: ctrl.setTajweedEnabled,
          ),
          Divider(color: c.divider),
          Builder(
            builder: (ctx) {
              final readingRec = ayahReciterById(settings.readingReciterId);
              final listeningCatalog =
                  ref.watch(recitersCatalogProvider).value ??
                      defaultMp3QuranReciters;
              final listeningRec = listeningCatalog.firstWhere(
                (r) => r.id == settings.listeningReciterId,
                orElse: () => defaultMp3QuranReciters.first,
              );
              return Column(
                children: [
                  ListTile(
                    key: const ValueKey('settings_reading_reciter_tile'),
                    leading: Icon(Icons.auto_stories_rounded, color: c.accent),
                    title: Text(l10n.readingReciterLabel),
                    subtitle: Text(
                      '${readingRec.nameFor(settings.isArabic)} • ${readingRec.styleFor(settings.isArabic)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: c.textMuted,
                    ),
                    onTap: () => showReadingReciterPickerSheet(context, ref),
                  ),
                  Divider(color: c.divider),
                  ListTile(
                    key: const ValueKey('settings_listening_reciter_tile'),
                    leading: Icon(Icons.headphones_rounded, color: c.accent),
                    title: Text(l10n.listeningReciterLabel),
                    subtitle: Text(
                      listeningRec.nameFor(settings.isArabic),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: c.textMuted,
                    ),
                    onTap: () => showListeningReciterPickerSheet(context, ref),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AzkarTasbihSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);

    return _GroupCard(
      colors: c,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          SwitchListTile(
            title: Text(l10n.hapticFeedback),
            subtitle: Text(l10n.hapticFeedbackSub),
            value: settings.hapticsEnabled,
            onChanged: ctrl.setHapticsEnabled,
          ),
          Divider(color: c.divider),
          SwitchListTile(
            title: Text(l10n.autoAdvanceZikr),
            subtitle: Text(l10n.autoAdvanceZikrSub),
            value: settings.autoAdvanceZikr,
            onChanged: ctrl.setAutoAdvanceZikr,
          ),
          Divider(color: c.divider),
          SwitchListTile(
            key: const ValueKey('settings_auto_reset_azkar_switch'),
            title: Text(l10n.autoResetDailyAzkar),
            subtitle: Text(l10n.autoResetDailyAzkarSub),
            value: settings.autoResetDailyAzkar,
            onChanged: ctrl.setAutoResetDailyAzkar,
          ),
          Divider(color: c.divider),
          ListTile(
            leading: Icon(Icons.restart_alt_rounded, color: c.warning),
            title: Text(l10n.resetDailyAzkar),
            subtitle: Text(l10n.resetDailyAzkarSub),
            onTap: () {
              showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  content: Text(l10n.resetDailyConfirm),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(l10n.cancel),
                    ),
                    FilledButton(
                      onPressed: () {
                        ref.read(azkarProgressProvider.notifier).resetAll();
                        ref
                            .read(accountabilityProvider.notifier)
                            .resetDate(todayLocalKey());
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.countersReset)),
                        );
                      },
                      child: Text(l10n.confirm),
                    ),
                  ],
                ),
              );
            },
          ),
          Divider(color: c.divider),
          ListTile(
            key: const ValueKey('settings_reset_tasbih_tile'),
            leading: Icon(Icons.radio_button_checked_rounded, color: c.accent),
            title: Text(l10n.resetTasbihManual),
            subtitle: Text(l10n.resetTasbihManualSub),
            onTap: () => showManualTasbihResetDialog(context, ref),
          ),
        ],
      ),
    );
  }
}

class _RemindersSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final ctrl = ref.read(settingsProvider.notifier);

    final rows = [
      ('morning', l10n.remMorning, settings.morningReminder),
      ('evening', l10n.remEvening, settings.eveningReminder),
      ('sleep', l10n.remSleep, settings.sleepReminder),
      ('wird', l10n.remDailyWird, settings.wirdReminder),
      ('friday_kahf', l10n.remFridayKahf, settings.fridayKahfReminder),
    ];

    return _GroupCard(
      colors: c,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(color: c.divider),
            ListTile(
              title: Text(rows[i].$2),
              subtitle: Text(rows[i].$3.time.format(context)),
              onTap: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: rows[i].$3.time,
                );
                if (picked != null) {
                  ctrl.updateReminder(
                    rows[i].$1,
                    rows[i].$3.copyWith(
                      hour: picked.hour,
                      minute: picked.minute,
                    ),
                  );
                }
              },
              trailing: Switch(
                value: rows[i].$3.enabled,
                onChanged: (v) => ctrl.updateReminder(
                  rows[i].$1,
                  rows[i].$3.copyWith(enabled: v),
                ),
              ),
            ),
          ],
          Divider(color: c.divider),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.offline_pin_outlined, size: 18, color: c.success),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.remindersOfflineNote,
                    style: TextStyle(fontSize: 12, color: c.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DataAboutSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);

    return _GroupCard(
      colors: c,
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          if (isWebDownloadSupported) ...[
            ListTile(
              key: const ValueKey('settings_download_apk_tile'),
              leading: Icon(Icons.android_rounded, color: c.accent),
              title: Text(l10n.downloadAndroidApk),
              subtitle: Text(
                l10n.downloadAndroidApkSub,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Icon(Icons.download_rounded, color: c.accent),
              onTap: () {
                triggerWebApkDownload();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.apkDownloadStarted)),
                );
              },
            ),
            Divider(color: c.divider),
          ],
          ListTile(
            leading: Icon(Icons.draw_rounded, color: c.accent),
            title: Text(l10n.replayIntro),
            subtitle: Text(l10n.replayIntroSub),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (ctx) => CalligraphicSplashScreen(
                    isReplay: true,
                    onFinished: () => Navigator.of(ctx).pop(),
                  ),
                ),
              );
            },
          ),
          Divider(color: c.divider),
          ListTile(
            key: const ValueKey('settings_sources_tile'),
            leading: Icon(Icons.menu_book_outlined, color: c.accent),
            title: Text(l10n.attributions),
            subtitle: Text(
              l10n.attributionsTapSub,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Icon(Icons.chevron_right_rounded, color: c.textMuted),
            onTap: () => showSourcesAndLicensesSheet(context),
          ),
          Divider(color: c.divider),
          ListTile(
            leading: Icon(Icons.verified_user_rounded, color: c.success),
            title: Text(l10n.privacyNotice),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.privacyNoticeBody,
                style: TextStyle(fontSize: 12, color: c.textSecondary),
              ),
            ),
          ),
          Divider(color: c.divider),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              '${l10n.appNameArabic} • ${l10n.appName} — ${l10n.appVersion}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: c.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showSourcesAndLicensesSheet(BuildContext context) {
  final c = context.noor;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => const _SourcesAndLicensesSheet(),
  );
}

class _SourcesAndLicensesSheet extends StatefulWidget {
  const _SourcesAndLicensesSheet();

  @override
  State<_SourcesAndLicensesSheet> createState() =>
      _SourcesAndLicensesSheetState();
}

class _SourcesAndLicensesSheetState extends State<_SourcesAndLicensesSheet> {
  String? _copiedUrl;
  Timer? _copiedTimer;

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  Future<void> _copyUrl(String url) async {
    try {
      await Clipboard.setData(ClipboardData(text: url));
    } catch (_) {
      // Clipboard API can be unavailable in insecure HTTP browser contexts.
    }
    if (!mounted) return;
    _copiedTimer?.cancel();
    setState(() => _copiedUrl = url);
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copiedUrl = null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.noor;
    final l10n = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final sources = <(String, String?)>[
      (
        isArabic
            ? 'مجمع الملك فهد لطباعة المصحف الشريف'
            : 'King Fahd Glorious Quran Printing Complex',
        'https://qurancomplex.gov.sa',
      ),
      (
        isArabic
            ? 'الميسر في غريب القرآن (MIT)'
            : 'Al-Muyassar fi Gharib al-Quran (MIT)',
        'https://github.com/meibassam/Quran-Data-JSON',
      ),
      ('Quran.com', 'https://quran.com'),
      ('Sunnah.com', 'https://sunnah.com'),
      (
        'Hadith API (fawazahmed0)',
        'https://github.com/fawazahmed0/hadith-api',
      ),
      (
        'Hadith JSON (AhmedBaset)',
        'https://github.com/AhmedBaset/hadith-json',
      ),
      ('MP3Quran.net', 'https://www.mp3quran.net'),
      ('EveryAyah.com', 'https://everyayah.com'),
      (
        isArabic
            ? 'إذاعة القرآن الكريم — القاهرة والسعودية'
            : 'Holy Quran Radio — Cairo & Saudi Arabia',
        'https://stream.radiojar.com',
      ),
      (
        isArabic
            ? 'إذاعات القرآن العامة (24/7)'
            : 'Curated 24/7 Quran Radio Streams',
        'https://backup.qurango.net',
      ),
      (
        isArabic
            ? 'جدول المحاسبة اليومية — أمجد سمير'
            : 'Daily Accountability Sheet — Amgad Samir',
        'https://www.amgadsamir.com/accountability',
      ),
      (
        isArabic
            ? 'حصن المسلم — الشيخ سعيد بن علي بن وهف القحطاني'
            : 'Hisn al-Muslim — Saeed bin Ali bin Wahf Al-Qahtani',
        null,
      ),
      (
        isArabic
            ? 'صوت القلم والكتابة (Freesound CC0)'
            : 'Calligraphy Pen Writing SFX (Freesound CC0)',
        'https://freesound.org/people/black_trillium/sounds/397282/',
      ),
      (
        isArabic ? 'Flutter وحزم المصدر المفتوح' : 'Flutter & Open-Source Packages',
        'https://flutter.dev',
      ),
    ];

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.84,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
              child: Row(
                children: [
                  Icon(Icons.menu_book_outlined, color: c.accent, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.attributions,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('sources_sheet_close_btn'),
                    icon: const Icon(Icons.close_rounded),
                    color: c.textSecondary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Divider(color: c.divider, height: 1),
            Expanded(
              child: ListView(
                key: const ValueKey('sources_sheet_list'),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: c.surfaceVariant,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      l10n.attributionsBody,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.55,
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _GroupCard(
                    colors: c,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < sources.length; i++) ...[
                          if (i > 0) Divider(color: c.divider, height: 1),
                          ListTile(
                            dense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 16),
                            leading: Icon(
                              sources[i].$2 != null
                                  ? Icons.link_rounded
                                  : Icons.auto_stories_outlined,
                              size: 18,
                              color: c.accent,
                            ),
                            title: Text(
                              sources[i].$1,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary,
                              ),
                            ),
                            subtitle: sources[i].$2 != null
                                ? Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Align(
                                      alignment: isArabic
                                          ? Alignment.centerRight
                                          : Alignment.centerLeft,
                                      child: Text(
                                        sources[i].$2!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: c.textMuted,
                                        ),
                                      ),
                                    ),
                                  )
                                : null,
                            trailing: sources[i].$2 != null
                                ? Icon(
                                    _copiedUrl == sources[i].$2
                                        ? Icons.check_rounded
                                        : Icons.copy_rounded,
                                    size: 16,
                                    color: _copiedUrl == sources[i].$2
                                        ? c.success
                                        : c.textMuted,
                                  )
                                : null,
                            onTap: sources[i].$2 == null
                                ? null
                                : () => _copyUrl(sources[i].$2!),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () {
                      showLicensePage(
                        context: context,
                        applicationName:
                            '${l10n.appNameArabic} • ${l10n.appName}',
                        applicationVersion: l10n.appVersion,
                      );
                    },
                    icon: const Icon(Icons.article_outlined, size: 18),
                    label: Text(
                      l10n.openSourceLicenses,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_copiedUrl != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: c.highlightChip,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: c.success.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_rounded,
                          size: 18, color: c.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${l10n.copied}: $_copiedUrl',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: c.onHighlightChip,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.colors,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final NoorColors colors;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}
