import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/noor_theme.dart';
import '../../l10n/app_localizations.dart';
import '../audio/mini_audio_player_bar.dart';
import '../azkar/azkar_controller.dart';
import '../azkar/azkar_screen.dart';
import '../home/home_screen.dart';
import '../more/more_screen.dart';
import '../quran/quran_index_screen.dart';
import '../settings/settings_controller.dart';
import '../sunnah/sunnah_screen.dart';

class ActiveTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) => state = index;
}

class HomeScrollTriggerNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void trigger() => state++;
}

final activeTabProvider =
    NotifierProvider<ActiveTabNotifier, int>(ActiveTabNotifier.new);

/// Incremented whenever the user taps the Noor logo to jump back to the top
/// of the Home tab (`activeTabProvider == 0`).
final homeScrollToTopTriggerProvider =
    NotifierProvider<HomeScrollTriggerNotifier, int>(
  HomeScrollTriggerNotifier.new,
);

/// Adaptive 5-destination shell (`NavigationBar` on phones < 750dp,
/// `NavigationRail` on tablets/foldables >= 750dp).
///
/// Lazily mounts each tab on first visit and keeps visited tabs alive inside
/// `IndexedStack` with a subtle cross-fade for instant, silky transitions.
class NoorAppShell extends ConsumerStatefulWidget {
  const NoorAppShell({super.key});

  @override
  ConsumerState<NoorAppShell> createState() => _NoorAppShellState();
}

class _NoorAppShellState extends ConsumerState<NoorAppShell> {
  final Set<int> _mountedTabs = {0};

  void _selectTab(int index) {
    if (!kIsWeb && ref.read(settingsProvider).hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    ref.read(azkarProgressProvider.notifier).checkMidnightReset();
    ref.read(activeTabProvider.notifier).setTab(index);
  }

  void _jumpHomeTop() {
    _selectTab(0);
    ref.read(homeScrollToTopTriggerProvider.notifier).trigger();
  }

  Widget _buildTabContent(int tabIndex) {
    _mountedTabs.add(tabIndex);
    final pages = <Widget>[
      _mountedTabs.contains(0) ? const HomeScreen() : const SizedBox.shrink(),
      _mountedTabs.contains(1)
          ? const QuranIndexScreen()
          : const SizedBox.shrink(),
      _mountedTabs.contains(2)
          ? const SunnahScreen()
          : const SizedBox.shrink(),
      _mountedTabs.contains(3) ? const AzkarScreen() : const SizedBox.shrink(),
      _mountedTabs.contains(4) ? const MoreScreen() : const SizedBox.shrink(),
    ];

    return TweenAnimationBuilder<double>(
      key: ValueKey(tabIndex),
      tween: Tween(begin: 0.88, end: 1.0),
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(opacity: value, child: child),
      child: IndexedStack(index: tabIndex, children: pages),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final tabIndex = ref.watch(activeTabProvider).clamp(0, 4);
    final isTablet = MediaQuery.sizeOf(context).width >= 750;

    if (isTablet) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: tabIndex,
              onDestinationSelected: _selectTab,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 16),
                child: Tooltip(
                  message: l10n.navHome,
                  child: Semantics(
                    button: true,
                    label: l10n.navHome,
                    child: InkWell(
                      key: const ValueKey('shell_logo_home_btn'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: _jumpHomeTop,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Image.asset(
                          'assets/branding/splash_logo.png',
                          width: 40,
                          height: 40,
                          color: c.isDark
                              ? NoorColors.warmPaleGold
                              : NoorColors.midnightNavy,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              destinations: [
                NavigationRailDestination(
                  icon: const Icon(Icons.home_outlined),
                  selectedIcon: const Icon(Icons.home_rounded),
                  label: Text(l10n.navHome),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.menu_book_outlined),
                  selectedIcon: const Icon(Icons.menu_book_rounded),
                  label: Text(l10n.navQuran),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.library_books_outlined),
                  selectedIcon: const Icon(Icons.library_books_rounded),
                  label: Text(l10n.navSunnah),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.auto_awesome_outlined),
                  selectedIcon: const Icon(Icons.auto_awesome_rounded),
                  label: Text(l10n.navAzkar),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.grid_view_outlined),
                  selectedIcon: const Icon(Icons.grid_view_rounded),
                  label: Text(l10n.navMore),
                ),
              ],
            ),
            VerticalDivider(color: c.divider, width: 1),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: _buildTabContent(tabIndex)),
                  const MiniAudioPlayerBar(),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          Expanded(child: _buildTabContent(tabIndex)),
          const MiniAudioPlayerBar(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: c.divider, width: 1)),
        ),
        child: NavigationBar(
          height: 68,
          selectedIndex: tabIndex,
          onDestinationSelected: _selectTab,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: l10n.navHome,
            ),
            NavigationDestination(
              icon: const Icon(Icons.menu_book_outlined),
              selectedIcon: const Icon(Icons.menu_book_rounded),
              label: l10n.navQuran,
            ),
            NavigationDestination(
              icon: const Icon(Icons.library_books_outlined),
              selectedIcon: const Icon(Icons.library_books_rounded),
              label: l10n.navSunnah,
            ),
            NavigationDestination(
              icon: const Icon(Icons.auto_awesome_outlined),
              selectedIcon: const Icon(Icons.auto_awesome_rounded),
              label: l10n.navAzkar,
            ),
            NavigationDestination(
              icon: const Icon(Icons.grid_view_outlined),
              selectedIcon: const Icon(Icons.grid_view_rounded),
              label: l10n.navMore,
            ),
          ],
        ),
      ),
    );
  }
}
