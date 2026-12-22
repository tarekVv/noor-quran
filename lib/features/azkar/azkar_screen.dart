import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../settings/settings_controller.dart';
import 'accountability_controller.dart';
import 'accountability_view.dart';
import 'azkar_controller.dart';
import 'azkar_models.dart';

IconData azkarIconForKey(String key) {
  switch (key) {
    case 'wb_sunny_rounded':
      return Icons.wb_sunny_rounded;
    case 'nights_stay_rounded':
      return Icons.nights_stay_rounded;
    case 'mosque_rounded':
      return Icons.mosque_rounded;
    case 'bedtime_rounded':
      return Icons.bedtime_rounded;
    case 'wb_twilight_rounded':
      return Icons.wb_twilight_rounded;
    case 'menu_book_rounded':
      return Icons.menu_book_rounded;
    case 'auto_awesome_rounded':
      return Icons.auto_awesome_rounded;
    case 'shield_rounded':
      return Icons.shield_rounded;
    case 'explore_rounded':
      return Icons.explore_rounded;
    case 'wc_rounded':
      return Icons.wc_rounded;
    case 'checkroom_rounded':
      return Icons.checkroom_rounded;
    case 'water_drop_rounded':
      return Icons.water_drop_rounded;
    case 'home_rounded':
      return Icons.home_rounded;
    case 'door_front_door_rounded':
      return Icons.door_front_door_rounded;
    case 'directions_walk_rounded':
      return Icons.directions_walk_rounded;
    case 'restaurant_rounded':
      return Icons.restaurant_rounded;
    case 'directions_car_rounded':
      return Icons.directions_car_rounded;
    case 'dark_mode_rounded':
      return Icons.dark_mode_rounded;
    case 'brightness_3_rounded':
      return Icons.brightness_3_rounded;
    case 'light_mode_rounded':
      return Icons.light_mode_rounded;
    case 'spa_rounded':
      return Icons.spa_rounded;
    default:
      return Icons.auto_awesome_rounded;
  }
}

class AzkarScreen extends ConsumerStatefulWidget {
  const AzkarScreen({super.key});

  @override
  ConsumerState<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends ConsumerState<AzkarScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(azkarProgressProvider.notifier).checkMidnightReset();
        ref.read(accountabilityProvider.notifier).syncTodayIfRolledOver();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final categoriesAsync = ref.watch(azkarCategoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navAzkar),
        actions: [
          IconButton(
            tooltip: l10n.reset,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  content: Text(l10n.resetDayConfirm),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(l10n.cancel),
                    ),
                    FilledButton(
                      onPressed: () {
                        ref
                            .read(accountabilityProvider.notifier)
                            .resetSelectedDate();
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(l10n.accountabilityResetDone),
                          ),
                        );
                      },
                      child: Text(l10n.confirm),
                    ),
                  ],
                ),
              );
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: c.divider, height: 1),
        ),
      ),
      body: categoriesAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: c.accent),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(err.toString(), style: TextStyle(color: c.error)),
          ),
        ),
        data: (categories) => AccountabilityView(categories: categories),
      ),
    );
  }
}

class ZikrDetailScreen extends ConsumerWidget {
  const ZikrDetailScreen({super.key, required this.category});

  final AzkarCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(category.titleFor(settings.isArabic)),
        actions: [
          IconButton(
            tooltip: l10n.reset,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              final ctrl = ref.read(azkarProgressProvider.notifier);
              final prev =
                  Map<String, int>.from(ref.read(azkarProgressProvider).counts);
              ctrl.resetCategory(category);
              ScaffoldMessenger.of(context).showSnackBar(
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
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: c.divider),
        ),
      ),
      body: ZikrReaderBody(category: category),
    );
  }
}

class ZikrReaderBody extends ConsumerStatefulWidget {
  const ZikrReaderBody({
    super.key,
    required this.category,
    this.prayerKey,
    this.countKeyPrefix,
    this.onAllCompleted,
  });

  final AzkarCategory category;
  final String? prayerKey;
  final String? countKeyPrefix;
  final VoidCallback? onAllCompleted;

  @override
  ConsumerState<ZikrReaderBody> createState() => _ZikrReaderBodyState();
}

class _ZikrReaderBodyState extends ConsumerState<ZikrReaderBody> {
  final ScrollController _scrollController = ScrollController();

  List<ZikrItem> get _items => widget.prayerKey == null
      ? widget.category.items
      : widget.category.items
          .where((i) => i.matchesPrayer(widget.prayerKey))
          .toList(growable: false);

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onTapItem(ZikrItem item, int index, List<ZikrItem> items) {
    final settings = ref.read(settingsProvider);
    final doneNow = ref.read(azkarProgressProvider.notifier).increment(
          item,
          countKeyPrefix: widget.countKeyPrefix,
        );
    if (settings.hapticsEnabled) {
      if (doneNow) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }
    if (doneNow) {
      final counts = ref.read(azkarProgressProvider).counts;
      final everyDone = items.every(
        (i) => (counts[zikrCountKey(i.id, widget.countKeyPrefix)] ?? 0) >= i.count,
      );
      if (everyDone && widget.onAllCompleted != null) {
        widget.onAllCompleted!();
      }
    }
    if (doneNow && settings.autoAdvanceZikr) {
      final nextIndex = index + 1;
      if (nextIndex < items.length && _scrollController.hasClients) {
        Future<void>.delayed(const Duration(milliseconds: 350), () {
          if (!mounted || !_scrollController.hasClients) return;
          final estOffset =
              (_scrollController.offset + 280).clamp(
                0.0,
                _scrollController.position.maxScrollExtent,
              );
          _scrollController.animateTo(
            estOffset,
            duration: const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final progress = ref.watch(azkarProgressProvider);
    final items = _items;
    final doneCount = items
        .where(
          (i) =>
              (progress.counts[zikrCountKey(i.id, widget.countKeyPrefix)] ??
                  0) >=
              i.count,
        )
        .length;
    final allDone = doneCount >= items.length && items.isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.completedOf(doneCount, items.length),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (allDone)
                    Text(
                      l10n.categoryCompleted,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: c.success,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: items.isEmpty ? 0 : doneCount / items.length,
                  minHeight: 6,
                  backgroundColor: c.surfaceVariant,
                  valueColor:
                      AlwaysStoppedAnimation(allDone ? c.success : c.accent),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final item = items[index];
              final completed =
                  progress.counts[zikrCountKey(item.id, widget.countKeyPrefix)] ??
                      0;
              final remaining = (item.count - completed).clamp(0, item.count);
              final isFinished = remaining == 0;
              final ratio = item.count == 0 ? 0.0 : completed / item.count;

              return Material(
                color: c.card,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isFinished
                        ? c.success.withValues(alpha: 0.55)
                        : c.divider,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: isFinished ? null : () => _onTapItem(item, index, items),
                  onLongPress: () => ref
                      .read(azkarProgressProvider.notifier)
                      .resetItem(
                        item.id,
                        countKeyPrefix: widget.countKeyPrefix,
                      ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: c.surfaceVariant,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${NoorNumberFormatter.format(index + 1, useArabicIndic: settings.isArabic)} / ${NoorNumberFormatter.format(items.length, useArabicIndic: settings.isArabic)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.textSecondary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              tooltip: l10n.copy,
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: item.text),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(l10n.copied)),
                                );
                              },
                              icon: Icon(
                                Icons.copy_rounded,
                                size: 20,
                                color: c.textSecondary,
                              ),
                            ),
                            if (isFinished)
                              IconButton(
                                tooltip: l10n.reset,
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                onPressed: () => ref
                                    .read(azkarProgressProvider.notifier)
                                    .resetItem(
                                      item.id,
                                      countKeyPrefix: widget.countKeyPrefix,
                                    ),
                                icon: Icon(
                                  Icons.replay_rounded,
                                  size: 20,
                                  color: c.textSecondary,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Arabic Zikr ALWAYS strictly RTL even when UI is English.
                        Directionality(
                          textDirection: TextDirection.rtl,
                          child: Text(
                            item.text,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontFamily: settings.arabicFont.fontFamily,
                              fontSize: 21 * settings.fontScale,
                              height: settings.arabicFont.readingHeight,
                              fontWeight: FontWeight.w500,
                              color: c.textPrimary,
                            ),
                          ),
                        ),
                        if (!settings.isArabic &&
                            item.translationEn.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              item.translationEn,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13.5 * settings.fontScale,
                                height: 1.5,
                                color: c.textSecondary,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Divider(color: c.divider),
                        const SizedBox(height: 10),
                        Text(
                          '${l10n.virtueLabel}: ${settings.isArabic ? item.fadlAr : item.fadlEn}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: c.textSecondary,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${l10n.sourceLabel}: ${settings.isArabic ? item.referenceAr : item.referenceEn}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: c.textMuted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: SizedBox(
                            width: 86,
                            height: 86,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: 82,
                                  height: 82,
                                  child: CircularProgressIndicator(
                                    value: ratio,
                                    strokeWidth: 5,
                                    backgroundColor: c.surfaceVariant,
                                    valueColor: AlwaysStoppedAnimation(
                                      isFinished ? c.success : c.accent,
                                    ),
                                  ),
                                ),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isFinished)
                                      Icon(
                                        Icons.check_rounded,
                                        color: c.success,
                                        size: 32,
                                      )
                                    else ...[
                                      Text(
                                        NoorNumberFormatter.format(
                                          remaining,
                                          useArabicIndic: settings.isArabic,
                                        ),
                                        style: TextStyle(
                                          fontSize: 24,
                                          fontWeight: FontWeight.w700,
                                          color: c.accent,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        l10n.tapToCount,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          color: c.textMuted,
                                        ),
                                      ),
                                    ],
                                  ],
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
        ),
      ],
    );
  }
}
