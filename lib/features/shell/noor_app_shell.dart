import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/noor_theme.dart';
import '../../l10n/app_localizations.dart';
import '../audio/mini_audio_player_bar.dart';
import '../azkar/azkar_controller.dart';
import '../azkar/azkar_screen.dart';
import '../home/home_screen.dart';
import '../more/more_screen.dart';
import '../quran/quran_index_screen.dart';
import '../sunnah/sunnah_screen.dart';

final activeTabProvider = StateProvider<int>((ref) => 0);

/// Incremented whenever the user taps the Noor logo to jump back to the top
/// of the Home tab (`activeTabProvider == 0`).
final homeScrollToTopTriggerProvider = StateProvider<int>((ref) => 0);

/// Adaptive 5-destination shell (`NavigationBar` on phones < 750dp,
/// `NavigationRail` on tablets/foldables >= 750dp) preserving tab state via
/// `IndexedStack` with a persistent [MiniAudioPlayerBar] docked when active.
class NoorAppShell extends ConsumerWidget {
  const NoorAppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final tabIndex = ref.watch(activeTabProvider).clamp(0, 4);
    final isTablet = MediaQuery.sizeOf(context).width >= 750;

    final pages = const [
      HomeScreen(),
      QuranIndexScreen(),
      SunnahScreen(),
      AzkarScreen(),
      MoreScreen(),
    ];

    if (isTablet) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: tabIndex,
              onDestinationSelected: (i) {
                ref.read(azkarProgressProvider.notifier).checkMidnightReset();
                ref.read(activeTabProvider.notifier).state = i;
              },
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
                      onTap: () {
                        ref
                            .read(azkarProgressProvider.notifier)
                            .checkMidnightReset();
                        ref.read(activeTabProvider.notifier).state = 0;
                        ref
                            .read(homeScrollToTopTriggerProvider.notifier)
                            .state++;
                      },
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
                  Expanded(
                    child: IndexedStack(index: tabIndex, children: pages),
                  ),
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
          Expanded(
            child: IndexedStack(index: tabIndex, children: pages),
          ),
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
          onDestinationSelected: (i) {
            ref.read(azkarProgressProvider.notifier).checkMidnightReset();
            ref.read(activeTabProvider.notifier).state = i;
          },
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
