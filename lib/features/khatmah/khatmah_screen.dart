import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../quran/mushaf_reader_screen.dart';
import '../settings/settings_controller.dart';
import 'khatmah_controller.dart';

class KhatmahScreen extends ConsumerWidget {
  const KhatmahScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final khatmah = ref.watch(khatmahProvider);
    final pct = (khatmah.progress * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.khatmahTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: c.divider),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Progress hero ring
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.divider),
            ),
            child: Column(
              children: [
                SizedBox(
                  width: 148,
                  height: 148,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 140,
                        height: 140,
                        child: CircularProgressIndicator(
                          value: khatmah.progress,
                          strokeWidth: 10,
                          backgroundColor: c.surfaceVariant,
                          valueColor: AlwaysStoppedAnimation(
                            khatmah.isCompleted ? c.success : c.accent,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${NoorNumberFormatter.format(pct, useArabicIndic: settings.isArabic)}%',
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              color: c.accent,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          Text(
                            '${NoorNumberFormatter.format(khatmah.completedPages, useArabicIndic: settings.isArabic)} / ${NoorNumberFormatter.format(KhatmahState.totalQuranPages, useArabicIndic: settings.isArabic)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  khatmah.isCompleted
                      ? l10n.khatmahCompleted
                      : l10n.dailyPortion,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: khatmah.isCompleted ? c.success : c.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  khatmah.isCompleted
                      ? l10n.streakDays(khatmah.streakDays)
                      : l10n.pagesRange(
                          khatmah.todayFromPage,
                          khatmah.todayToPage,
                        ),
                  style: TextStyle(fontSize: 13, color: c.textSecondary),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    if (!khatmah.isCompleted) ...[
                      FilledButton.icon(
                        onPressed: () {
                          ref
                              .read(khatmahProvider.notifier)
                              .markTodayPortionComplete();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.portionMarked)),
                          );
                        },
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: Text(l10n.markComplete),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => MushafReaderScreen(
                                initialPage: khatmah.todayFromPage,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.menu_book_rounded, size: 18),
                        label: Text(l10n.open),
                      ),
                    ] else
                      FilledButton.icon(
                        onPressed: () => ref
                            .read(khatmahProvider.notifier)
                            .startNewKhatmah(),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(l10n.startNewKhatmah),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // Goal Calculator
          Text(
            l10n.khatmahGoal,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [7, 15, 30, 60].map((days) {
              final sel = khatmah.targetDays == days;
              return ChoiceChip(
                label: Text(l10n.khatmahDays(days)),
                selected: sel,
                selectedColor: c.highlightChip,
                backgroundColor: c.surfaceVariant,
                labelStyle: TextStyle(
                  color: sel ? c.onHighlightChip : c.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) =>
                    ref.read(khatmahProvider.notifier).setTargetDays(days),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.pagesPerDay(khatmah.dailyGoalPages),
            style: TextStyle(fontSize: 13, color: c.textSecondary),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.khatmahHistory,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          if (khatmah.history.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.divider),
              ),
              child: Text(
                l10n.noKhatmahHistory,
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
            )
          else
            ...khatmah.history.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final rec = entry.value;
              final datePart = rec.completedAtIso.split('T').first;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  tileColor: c.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: c.divider),
                  ),
                  leading: Icon(Icons.verified_rounded, color: c.success),
                  title: Text('${l10n.khatmahTitle} #$idx'),
                  subtitle: Text(
                    '$datePart • ${l10n.khatmahDays(rec.targetDays)}',
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
