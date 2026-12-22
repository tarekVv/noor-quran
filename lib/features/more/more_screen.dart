import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../audio/quran_audio_screen.dart';
import '../khatmah/khatmah_controller.dart';
import '../khatmah/khatmah_screen.dart';
import '../quran/quran_controller.dart';
import '../quran/quran_index_screen.dart';
import '../settings/settings_controller.dart';
import '../settings/settings_screen.dart';
import '../tasbih/tasbih_controller.dart';
import '../tasbih/tasbih_screen.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  String _themeLabel(AppLocalizations l10n, NoorThemeMode mode) {
    switch (mode) {
      case NoorThemeMode.dark:
        return l10n.themeDark;
      case NoorThemeMode.light:
        return l10n.themeLight;
      case NoorThemeMode.sepia:
        return l10n.themeSepia;
      case NoorThemeMode.system:
        return l10n.themeSystem;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final khatmah = ref.watch(khatmahProvider);
    final tasbih = ref.watch(tasbihProvider);
    final bookmarks = ref.watch(quranUserStateProvider).bookmarks;
    final activeLang = settings.isArabic ? l10n.langArabic : l10n.langEnglish;
    final scaleStr = settings.fontScale.toStringAsFixed(2);
    final settingsSummary =
        '$activeLang • ${_themeLabel(l10n, settings.themeMode)} • ${scaleStr}x';

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.moreTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: c.divider),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ★ Settings entry prominently placed at the VERY TOP per spec
          Material(
            color: c.isDark ? c.card : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                color: c.isDark
                    ? NoorColors.warmPaleGold.withValues(alpha: 0.38)
                    : c.divider,
                width: 1.2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: c.isDark
                            ? NoorColors.warmPaleGold.withValues(alpha: 0.14)
                            : NoorColors.warmPaleGold,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.settings_rounded,
                        color: c.isDark
                            ? NoorColors.warmPaleGold
                            : NoorColors.midnightNavy,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.settingsTitle,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: c.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            settingsSummary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: c.accent,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.dailyTools,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: c.textSecondary,
                ),
          ),
          const SizedBox(height: 10),
          _MoreTile(
            icon: Icons.headphones_rounded,
            title: l10n.audioTitle,
            colors: c,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const QuranAudioScreen(initialTab: 0),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _MoreTile(
            icon: Icons.radio_button_checked_rounded,
            title: l10n.tasbihTitle,
            badge: NoorNumberFormatter.format(
              tasbih.lifetimeTotal,
              useArabicIndic: settings.isArabic,
            ),
            colors: c,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const TasbihScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _MoreTile(
            icon: Icons.track_changes_rounded,
            title: l10n.khatmahTitle,
            badge: '${(khatmah.progress * 100).round()}%',
            colors: c,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const KhatmahScreen()),
            ),
          ),
          const SizedBox(height: 10),
          _MoreTile(
            icon: Icons.bookmark_rounded,
            title: l10n.bookmarksTab,
            badge: NoorNumberFormatter.format(
              bookmarks.length,
              useArabicIndic: settings.isArabic,
            ),
            colors: c,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const QuranIndexScreen(initialTab: 3),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.shortcuts,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: c.textSecondary,
                ),
          ),
          const SizedBox(height: 10),
          _MoreTile(
            icon: Icons.notifications_none_rounded,
            title: l10n.secReminders,
            colors: c,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SettingsScreen(initialSection: 4),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _MoreTile(
            icon: Icons.verified_user_outlined,
            title: l10n.secDataAbout,
            colors: c,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const SettingsScreen(initialSection: 5),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: c.surfaceVariant,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.shield_outlined, size: 18, color: c.accent),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    l10n.offlineBadge,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: c.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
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

class _MoreTile extends StatelessWidget {
  const _MoreTile({
    required this.icon,
    required this.title,
    required this.colors,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String title;
  final NoorColors colors;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: colors.accent, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              if (badge != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.highlightChip,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: colors.onHighlightChip,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Icon(Icons.chevron_right_rounded, color: colors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
