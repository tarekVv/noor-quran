import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../quran/mushaf_reader_screen.dart';
import '../quran/quran_controller.dart';
import '../settings/settings_controller.dart';
import 'accountability_controller.dart';
import 'azkar_controller.dart';
import 'azkar_models.dart';
import 'azkar_screen.dart';

const List<String> _arWeekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];
const List<String> _arMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];
const List<String> _enWeekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const List<String> _enMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _formatAccountabilityDate(DateTime date, bool isArabic) {
  final wd = isArabic
      ? _arWeekdays[date.weekday - 1]
      : _enWeekdays[date.weekday - 1];
  final month =
      isArabic ? _arMonths[date.month - 1] : _enMonths[date.month - 1];
  final dayStr =
      NoorNumberFormatter.format(date.day, useArabicIndic: isArabic);
  final yearStr =
      NoorNumberFormatter.format(date.year, useArabicIndic: isArabic);
  return isArabic
      ? '$wd، $dayStr $month $yearStr'
      : '$wd, $dayStr $month $yearStr';
}

/// Evolved **جدول المحاسبة اليومية** styled identically to Noor's core design
/// system (Midnight Navy gradient hero + circular progress ring + Warm Pale
/// Gold accents + Emerald completion states — zero harsh red boxes).
///
/// Clicking directly on any Azkar/Dua card opens **what to say** immediately
/// with interactive tap counters and a live Mark Done button.
class AccountabilityView extends ConsumerWidget {
  const AccountabilityView({super.key, required this.categories});

  final List<AzkarCategory> categories;

  AzkarCategory? _findCategory(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final isArabic = settings.isArabic;
    final state = ref.watch(accountabilityProvider);
    final ctrl = ref.read(accountabilityProvider.notifier);
    final azkarProgress = ref.watch(azkarProgressProvider);

    final width = MediaQuery.sizeOf(context).width;
    final hPad = width < 380 ? 12.0 : (width >= 750 ? 24.0 : 16.0);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cols = width >= 750 ? 4 : (width < 340 ? 1 : 2);
    final cardExtent = textScale >= 1.2 ? 154.0 : 128.0;

    final pctStr =
        '${NoorNumberFormatter.format(state.percentage, useArabicIndic: isArabic)}%';
    final ptsLabel = l10n.pointsOfTotal(state.earnedPoints, state.totalPoints);
    final habitsLabel =
        l10n.habitsDoneOf(state.completedCount, kAccountabilityTotalItems);

    final heroIsDark = c.isDark;
    final heroTextPrimary =
        heroIsDark ? const Color(0xFFF5F1E6) : c.textPrimary;
    final heroTextMuted =
        heroIsDark ? const Color(0xFFB8C2CC) : c.textSecondary;
    final heroGold = heroIsDark ? NoorColors.warmPaleGold : c.accent;
    final ringTrack = heroIsDark
        ? Colors.white.withValues(alpha: 0.14)
        : c.surfaceVariant;

    return ListView(
      padding: EdgeInsetsDirectional.fromSTEB(hPad, 12, hPad, 28),
      children: [
        // Noor-native Midnight Navy Hero Progress Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: heroIsDark
                ? const LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [Color(0xFF071A29), Color(0xFF0D2D46)],
                  )
                : null,
            color: heroIsDark ? null : c.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: heroIsDark
                  ? NoorColors.warmPaleGold.withValues(alpha: 0.28)
                  : c.accent.withValues(alpha: 0.28),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Date selector bar inside hero
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: l10n.previous,
                    constraints:
                        const BoxConstraints(minWidth: 40, minHeight: 40),
                    padding: EdgeInsets.zero,
                    onPressed: () => ctrl.stepDay(-1),
                    icon: Icon(
                      Icons.chevron_left_rounded,
                      color: heroGold,
                    ),
                  ),
                  Flexible(
                    child: Material(
                      color: heroGold.withValues(alpha: heroIsDark ? 0.16 : 0.12),
                      borderRadius: BorderRadius.circular(999),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: const ValueKey('acc_date_picker_btn'),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: state.selectedDate,
                            firstDate: DateTime(2024, 1, 1),
                            lastDate:
                                DateTime.now().add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            ctrl.selectDate(picked);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 14,
                                color: heroGold,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  _formatAccountabilityDate(
                                    state.selectedDate,
                                    isArabic,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: heroGold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 16,
                                color: heroGold,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.next,
                    constraints:
                        const BoxConstraints(minWidth: 40, minHeight: 40),
                    padding: EdgeInsets.zero,
                    onPressed: () => ctrl.stepDay(1),
                    icon: Icon(
                      Icons.chevron_right_rounded,
                      color: heroGold,
                    ),
                  ),
                ],
              ),
              if (!state.isToday) ...[
                const SizedBox(height: 6),
                Center(
                  child: ActionChip(
                    avatar: Icon(Icons.today_rounded, size: 15, color: heroGold),
                    label: Text(
                      l10n.todayLabel,
                      style: TextStyle(color: heroGold, fontSize: 12),
                    ),
                    backgroundColor: heroGold.withValues(alpha: 0.12),
                    side: BorderSide(color: heroGold.withValues(alpha: 0.35)),
                    onPressed: () => ctrl.jumpToToday(),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              // Progress Ring + Summary Metrics
              Row(
                children: [
                  SizedBox(
                    width: 68,
                    height: 68,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 68,
                          height: 68,
                          child: CircularProgressIndicator(
                            value: state.progress,
                            strokeWidth: 6.5,
                            backgroundColor: ringTrack,
                            valueColor: AlwaysStoppedAnimation(
                              state.percentage >= 100 ? c.success : heroGold,
                            ),
                          ),
                        ),
                        Text(
                          pctStr,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color:
                                state.percentage >= 100 ? c.success : heroGold,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.overallProgress,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: isArabic
                                ? settings.arabicFont.fontFamily
                                : 'Inter',
                            fontSize: isArabic ? 17 : 15.5,
                            fontWeight: FontWeight.w700,
                            color: heroTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            Text(
                              ptsLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: heroGold,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            Text(
                              habitsLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: heroTextMuted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.tapCardToReadHint,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: heroTextMuted,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: state.progress,
                  minHeight: 6,
                  backgroundColor: ringTrack,
                  valueColor: AlwaysStoppedAnimation(
                    state.percentage >= 100 ? c.success : heroGold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // 8 Noor-native Worship Sections
        for (final section in kAccountabilitySections) ...[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c.highlightChip,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        azkarIconForKey(section.iconKey),
                        size: 19,
                        color: c.onHighlightChip,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        section.titleFor(isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: isArabic
                              ? settings.arabicFont.fontFamily
                              : 'Inter',
                          fontSize: isArabic ? 17 : 15,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    _SectionScorePill(
                      section: section,
                      completed: state.selectedCompleted,
                      isArabic: isArabic,
                      colors: c,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    mainAxisExtent: cardExtent,
                  ),
                  itemCount: section.items.length,
                  itemBuilder: (context, idx) {
                    final item = section.items[idx];
                    final checked = state.isCompleted(item.id);
                    final linkedCategory = item.azkarCategoryId == null
                        ? null
                        : _findCategory(item.azkarCategoryId!);

                    // Calculate live Azkar progress for today's badge cue
                    var zikrDone = 0;
                    var zikrTotal = 0;
                    if (linkedCategory != null) {
                      for (final z in linkedCategory.items) {
                        if (!z.matchesPrayer(item.prayerKey)) continue;
                        zikrTotal++;
                        final k = zikrCountKey(z.id, item.countKeyPrefix);
                        if ((azkarProgress.counts[k] ?? 0) >= z.count) {
                          zikrDone++;
                        }
                      }
                    }

                    final uncheckedBg = c.surfaceVariant;
                    final uncheckedBorder = c.divider;
                    final checkedBg =
                        c.success.withValues(alpha: c.isDark ? 0.16 : 0.12);
                    final checkedBorder = c.success.withValues(alpha: 0.72);
                    final checkedFg = c.isDark
                        ? const Color(0xFF7BE3A8)
                        : const Color(0xFF1A683B);

                    final pointsStr = NoorNumberFormatter.format(
                      item.points,
                      useArabicIndic: isArabic,
                    );

                    void onCardTap() {
                      if (item.hasAzkar && linkedCategory != null) {
                        showAccountabilityAzkarModal(
                          context: context,
                          ref: ref,
                          item: item,
                          category: linkedCategory,
                        );
                      } else {
                        final nowChecked = ctrl.toggleItem(item.id);
                        if (settings.hapticsEnabled) {
                          if (nowChecked) {
                            HapticFeedback.lightImpact();
                          } else {
                            HapticFeedback.selectionClick();
                          }
                        }
                      }
                    }

                    void onQuickCheck() {
                      final nowChecked = ctrl.toggleItem(item.id);
                      if (settings.hapticsEnabled) {
                        if (nowChecked) {
                          HapticFeedback.lightImpact();
                        } else {
                          HapticFeedback.selectionClick();
                        }
                      }
                    }

                    return Material(
                      color: checked ? checkedBg : uncheckedBg,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: checked ? checkedBorder : uncheckedBorder,
                          width: checked ? 1.5 : 1.0,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: ValueKey('acc_card_${item.id}'),
                        onTap: onCardTap,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Top row: Quick-Check Circle + Points Badge
                              Row(
                                children: [
                                  InkWell(
                                    key: ValueKey('acc_check_${item.id}'),
                                    customBorder: const CircleBorder(),
                                    onTap: onQuickCheck,
                                    child: Padding(
                                      padding: const EdgeInsets.all(2),
                                      child: Icon(
                                        checked
                                            ? Icons.check_circle_rounded
                                            : Icons.radio_button_unchecked_rounded,
                                        size: 22,
                                        color: checked
                                            ? checkedFg
                                            : c.textMuted,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: checked
                                          ? c.success.withValues(alpha: 0.2)
                                          : c.highlightChip,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      '+$pointsStr',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: checked
                                            ? checkedFg
                                            : c.onHighlightChip,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              // Centered title
                              Expanded(
                                child: Center(
                                  child: Text(
                                    item.titleFor(isArabic),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: isArabic
                                          ? settings.arabicFont.fontFamily
                                          : 'Inter',
                                      fontSize: isArabic ? 13.5 : 12.5,
                                      fontWeight: FontWeight.w700,
                                      height: 1.25,
                                      color: checked ? checkedFg : c.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                              // Bottom action cue pill / subtitle
                              if (item.hasAzkar && linkedCategory != null)
                                Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: checked
                                          ? c.success.withValues(alpha: 0.14)
                                          : c.accent.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.menu_book_rounded,
                                          size: 12,
                                          color: checked ? checkedFg : c.accent,
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            zikrDone > 0 && zikrTotal > 0
                                                ? '${l10n.whatToSayLabel} • ${NoorNumberFormatter.format(zikrDone, useArabicIndic: isArabic)}/${NoorNumberFormatter.format(zikrTotal, useArabicIndic: isArabic)}'
                                                : l10n.whatToSayLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w600,
                                              color: checked
                                                  ? checkedFg
                                                  : c.accent,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              else if (item.opensMushaf)
                                Center(
                                  child: InkWell(
                                    key: ValueKey('acc_mushaf_${item.id}'),
                                    borderRadius: BorderRadius.circular(999),
                                    onTap: () {
                                      final lastPage = ref
                                          .read(quranUserStateProvider)
                                          .lastReadPage;
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => MushafReaderScreen(
                                            initialPage: lastPage,
                                          ),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.accent.withValues(alpha: 0.12),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.auto_stories_rounded,
                                            size: 12,
                                            color: c.accent,
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              l10n.openMushafShort,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: c.accent,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                )
                              else if (item.subtitleFor(isArabic).isNotEmpty)
                                Text(
                                  item.subtitleFor(isArabic),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: checked
                                        ? checkedFg.withValues(alpha: 0.85)
                                        : c.textMuted,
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
          const SizedBox(height: 14),
        ],
        // 9th unified section: Duas & Ruqyah (all remaining library categories)
        ..._buildExtraDuasSection(
          context: context,
          ref: ref,
          l10n: l10n,
          c: c,
          settings: settings,
          isArabic: isArabic,
          azkarProgress: azkarProgress,
          cols: cols,
          cardExtent: cardExtent,
        ),
      ],
    );
  }

  List<Widget> _buildExtraDuasSection({
    required BuildContext context,
    required WidgetRef ref,
    required AppLocalizations l10n,
    required NoorColors c,
    required NoorSettings settings,
    required bool isArabic,
    required AzkarProgressState azkarProgress,
    required int cols,
    required double cardExtent,
  }) {
    const extraCategoryIds = [
      'quranic_duas',
      'prophetic_duas',
      'ruqyah',
      'various_duas',
    ];
    final extraCategories = extraCategoryIds
        .map(_findCategory)
        .whereType<AzkarCategory>()
        .toList(growable: false);
    if (extraCategories.isEmpty) return const [];

    return [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: c.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: c.highlightChip,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    size: 19,
                    color: c.onHighlightChip,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.duasAndRuqyahSection,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: isArabic
                          ? settings.arabicFont.fontFamily
                          : 'Inter',
                      fontSize: isArabic ? 17 : 15,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                mainAxisExtent: cardExtent,
              ),
              itemCount: extraCategories.length,
              itemBuilder: (context, idx) {
                final cat = extraCategories[idx];
                final total = cat.items.length;
                final done = cat.items
                    .where((z) => (azkarProgress.counts[z.id] ?? 0) >= z.count)
                    .length;
                final allDone = done >= total && total > 0;
                final checkedFg = c.isDark
                    ? const Color(0xFF7BE3A8)
                    : const Color(0xFF1A683B);

                return Material(
                  color: allDone
                      ? c.success.withValues(alpha: c.isDark ? 0.16 : 0.12)
                      : c.surfaceVariant,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: allDone
                          ? c.success.withValues(alpha: 0.72)
                          : c.divider,
                      width: allDone ? 1.5 : 1.0,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('azkar_extra_${cat.id}'),
                    onTap: () => showAzkarCategoryModal(
                      context: context,
                      ref: ref,
                      category: cat,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                allDone
                                    ? Icons.check_circle_rounded
                                    : azkarIconForKey(cat.iconKey),
                                size: 20,
                                color: allDone ? checkedFg : c.accent,
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: allDone
                                      ? c.success.withValues(alpha: 0.2)
                                      : c.highlightChip,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${NoorNumberFormatter.format(done, useArabicIndic: isArabic)}/${NoorNumberFormatter.format(total, useArabicIndic: isArabic)}',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: allDone
                                        ? checkedFg
                                        : c.onHighlightChip,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Expanded(
                            child: Center(
                              child: Text(
                                cat.titleFor(isArabic),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: isArabic
                                      ? settings.arabicFont.fontFamily
                                      : 'Inter',
                                  fontSize: isArabic ? 13.5 : 12.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.25,
                                  color: allDone ? checkedFg : c.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: allDone
                                    ? c.success.withValues(alpha: 0.14)
                                    : c.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.menu_book_rounded,
                                    size: 12,
                                    color: allDone ? checkedFg : c.accent,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      l10n.whatToSayLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: allDone ? checkedFg : c.accent,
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
                  ),
                );
              },
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
    ];
  }
}

class _SectionScorePill extends StatelessWidget {
  const _SectionScorePill({
    required this.section,
    required this.completed,
    required this.isArabic,
    required this.colors,
  });

  final AccountabilitySection section;
  final Set<String> completed;
  final bool isArabic;
  final NoorColors colors;

  @override
  Widget build(BuildContext context) {
    final earned = section.items
        .where((i) => completed.contains(i.id))
        .fold<int>(0, (s, i) => s + i.points);
    final total = section.items.fold<int>(0, (s, i) => s + i.points);
    final allDone = earned >= total && total > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: allDone
            ? colors.success.withValues(alpha: 0.16)
            : colors.surfaceVariant,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '${NoorNumberFormatter.format(earned, useArabicIndic: isArabic)} / ${NoorNumberFormatter.format(total, useArabicIndic: isArabic)}',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: allDone ? colors.success : colors.textSecondary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Opens a scrollable Noor-styled **What to say** bottom sheet for any
/// Azkar/Dua library category (without an accountability checkbox).
Future<void> showAzkarCategoryModal({
  required BuildContext context,
  required WidgetRef ref,
  required AzkarCategory category,
}) {
  final l10n = AppLocalizations.of(context);
  final c = context.noor;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: c.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final maxH = MediaQuery.sizeOf(ctx).height * 0.88;
      return Consumer(
        builder: (ctx, sheetRef, _) {
          final settings = sheetRef.watch(settingsProvider);
          final isArabic = settings.isArabic;

          return SizedBox(
            height: maxH,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: c.highlightChip,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          azkarIconForKey(category.iconKey),
                          color: c.onHighlightChip,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              category.titleFor(isArabic),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: isArabic
                                    ? settings.arabicFont.fontFamily
                                    : 'Inter',
                                fontSize: isArabic ? 18.5 : 16.5,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                            Text(
                              l10n.whatToSayLabel,
                              style: TextStyle(
                                fontSize: 12,
                                color: c.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.reset,
                        onPressed: () {
                          final ctrl =
                              sheetRef.read(azkarProgressProvider.notifier);
                          final prev = Map<String, int>.from(
                            sheetRef.read(azkarProgressProvider).counts,
                          );
                          ctrl.resetCategory(category);
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(l10n.countersReset),
                              action: SnackBarAction(
                                label: l10n.undo,
                                onPressed: () => ctrl.restoreCounts(prev),
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                      IconButton(
                        tooltip: l10n.close,
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Divider(color: c.divider, height: 1),
                Expanded(
                  child: ZikrReaderBody(category: category),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// Opens a scrollable Noor-styled **What to say** bottom sheet with interactive
/// counters for the linked Azkar/Dua collection and a live docked bottom button
/// to check/uncheck the item inside **جدول المحاسبة**.
Future<void> showAccountabilityAzkarModal({
  required BuildContext context,
  required WidgetRef ref,
  required AccountabilityItem item,
  required AzkarCategory category,
}) {
  final l10n = AppLocalizations.of(context);
  final c = context.noor;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: c.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      final maxH = MediaQuery.sizeOf(ctx).height * 0.88;
      return Consumer(
        builder: (ctx, sheetRef, _) {
          final settings = sheetRef.watch(settingsProvider);
          final accState = sheetRef.watch(accountabilityProvider);
          final isChecked = accState.isCompleted(item.id);
          final isArabic = settings.isArabic;

          return SizedBox(
            height: maxH,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.divider,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: c.highlightChip,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          azkarIconForKey(category.iconKey),
                          color: c.onHighlightChip,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.titleFor(isArabic),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: isArabic
                                    ? settings.arabicFont.fontFamily
                                    : 'Inter',
                                fontSize: isArabic ? 18.5 : 16.5,
                                fontWeight: FontWeight.w700,
                                color: c.textPrimary,
                              ),
                            ),
                            Text(
                              l10n.whatToSayLabel,
                              style: TextStyle(
                                fontSize: 12,
                                color: c.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.reset,
                        onPressed: () {
                          final ctrl =
                              sheetRef.read(azkarProgressProvider.notifier);
                          final prev = Map<String, int>.from(
                            sheetRef.read(azkarProgressProvider).counts,
                          );
                          ctrl.resetCategory(
                            category,
                            prayerKey: item.prayerKey,
                            countKeyPrefix: item.countKeyPrefix,
                          );
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(
                              content: Text(l10n.countersReset),
                              action: SnackBarAction(
                                label: l10n.undo,
                                onPressed: () => ctrl.restoreCounts(prev),
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                      IconButton(
                        tooltip: l10n.close,
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Divider(color: c.divider, height: 1),
                Expanded(
                  child: ZikrReaderBody(
                    category: category,
                    prayerKey: item.prayerKey,
                    countKeyPrefix: item.countKeyPrefix,
                    onAllCompleted: () {
                      sheetRef
                          .read(accountabilityProvider.notifier)
                          .markItemCompleted(item.id);
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text(l10n.completedAutoChecked)),
                        );
                      }
                    },
                  ),
                ),
                // Docked bottom completion bar
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border(top: BorderSide(color: c.divider)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        key: const ValueKey('acc_modal_toggle_done_btn'),
                        onPressed: () {
                          final nowChecked = sheetRef
                              .read(accountabilityProvider.notifier)
                              .toggleItem(item.id);
                          if (settings.hapticsEnabled) {
                            HapticFeedback.lightImpact();
                          }
                          if (nowChecked) {
                            Navigator.of(ctx).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.markedDoneInAccountability),
                              ),
                            );
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: isChecked
                              ? c.success
                              : (c.isDark ? NoorColors.warmPaleGold : c.accent),
                          foregroundColor: isChecked
                              ? Colors.white
                              : (c.isDark
                                  ? NoorColors.midnightNavy
                                  : Colors.white),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: Icon(
                          isChecked
                              ? Icons.check_circle_rounded
                              : Icons.task_alt_rounded,
                          size: 19,
                        ),
                        label: Text(
                          isChecked
                              ? l10n.markedDoneInAccountability
                              : l10n.markDoneInAccountability,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
