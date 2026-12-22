import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/noor_theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../l10n/app_localizations.dart';
import '../settings/settings_controller.dart';
import 'tasbih_controller.dart';

/// Shared 3-action manual confirmation dialog so Electronic Tasbih ONLY ever
/// resets on explicit user action (from either TasbihScreen or SettingsScreen).
Future<void> showManualTasbihResetDialog(
  BuildContext context,
  WidgetRef ref,
) {
  final l10n = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.resetTasbihTitle),
      content: Text(l10n.resetTasbihDialogBody),
      actionsOverflowButtonSpacing: 8,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(l10n.cancel),
        ),
        OutlinedButton(
          onPressed: () {
            ref.read(tasbihProvider.notifier).resetCurrent();
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.tasbihResetDone)),
            );
          },
          child: Text(l10n.resetCurrentDhikr),
        ),
        FilledButton(
          onPressed: () {
            ref.read(tasbihProvider.notifier).resetAll();
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.tasbihResetDone)),
            );
          },
          child: Text(l10n.resetAllTasbih),
        ),
      ],
    ),
  );
}

class TasbihScreen extends ConsumerStatefulWidget {
  const TasbihScreen({super.key});

  static const resetButtonKey = ValueKey('tasbih_reset_btn');

  @override
  ConsumerState<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends ConsumerState<TasbihScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rippleCtrl;

  @override
  void initState() {
    super.initState();
    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _rippleCtrl.dispose();
    super.dispose();
  }

  void _onTapCounter() {
    final haptics = ref.read(settingsProvider).hapticsEnabled;
    final milestone = ref.read(tasbihProvider.notifier).increment();
    _rippleCtrl.forward(from: 0.0);
    if (haptics) {
      if (milestone) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }
  }

  Future<void> _showPhraseDialog({TasbihPhrase? existing}) async {
    final l10n = AppLocalizations.of(context);
    final textCtrl = TextEditingController(text: existing?.textAr ?? '');
    final meanCtrl = TextEditingController(text: existing?.meaningEn ?? '');
    final targetCtrl = TextEditingController(
      text: (existing?.defaultTarget ?? 33).toString(),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? l10n.addPhrase : l10n.editPhrase),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Directionality(
              textDirection: TextDirection.rtl,
              child: TextField(
                controller: textCtrl,
                decoration: InputDecoration(labelText: l10n.phraseLabel),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: meanCtrl,
              decoration: InputDecoration(labelText: l10n.phraseMeaning),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.targetLabel),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              final text = textCtrl.text.trim();
              if (text.isEmpty) return;
              final tgt = int.tryParse(targetCtrl.text.trim()) ?? 33;
              final ctrl = ref.read(tasbihProvider.notifier);
              if (existing == null) {
                ctrl.addCustomPhrase(
                  textAr: text,
                  meaningEn: meanCtrl.text.trim(),
                  defaultTarget: tgt,
                );
              } else {
                ctrl.editCustomPhrase(
                  id: existing.id,
                  textAr: text,
                  meaningEn: meanCtrl.text.trim(),
                  defaultTarget: tgt,
                );
              }
              Navigator.pop(ctx);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    meanCtrl.dispose();
    targetCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = context.noor;
    final settings = ref.watch(settingsProvider);
    final state = ref.watch(tasbihProvider);
    final active = state.activePhrase;
    final double ratio;
    if (state.target == 0) {
      ratio = 1.0;
    } else if (state.currentCount == 0) {
      ratio = 0.0;
    } else {
      final rem = state.currentCount % state.target;
      ratio = rem == 0 ? 1.0 : rem / state.target;
    }
    final canReset = state.currentCount > 0 ||
        state.cycles > 0 ||
        state.lifetimeTotal > 0;
    final screenH = MediaQuery.sizeOf(context).height;
    final padSize = math.min(math.max(screenH * 0.28, 190.0), 240.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tasbihTitle),
        actions: [
          IconButton(
            tooltip: l10n.addPhrase,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => _showPhraseDialog(),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: c.divider),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Horizontal preset phrase chips
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: state.phrases.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final p = state.phrases[index];
                    final selected = p.id == state.activePhraseId;
                    return ChoiceChip(
                      label: Text(
                        p.textAr,
                        style: TextStyle(
                          fontFamily: settings.arabicFont.fontFamily,
                          fontSize: 13,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w400,
                          color: selected
                              ? c.onHighlightChip
                              : c.textPrimary,
                        ),
                      ),
                      selected: selected,
                      selectedColor: c.highlightChip,
                      backgroundColor: c.surfaceVariant,
                      side: BorderSide(
                        color: selected ? c.accent : c.divider,
                      ),
                      onSelected: (_) =>
                          ref.read(tasbihProvider.notifier).selectPhrase(p.id),
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),
              // Active Dhikr hero display
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: c.divider),
                ),
                child: Column(
                  children: [
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        active.textAr,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: settings.arabicFont.fontFamily,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          height: 1.5,
                          color: c.accent,
                        ),
                      ),
                    ),
                    if (!settings.isArabic && active.meaningEn.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        active.meaningEn,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: c.textSecondary),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        _StatPill(
                          label:
                              '${l10n.cycleLabel}: ${NoorNumberFormatter.format(state.cycles, useArabicIndic: settings.isArabic)}',
                          colors: c,
                        ),
                        _StatPill(
                          label:
                              '${l10n.lifetimeTotal}: ${NoorNumberFormatter.format(state.lifetimeTotal, useArabicIndic: settings.isArabic)}',
                          colors: c,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Target cycle selector
              Wrap(
                spacing: 8,
                alignment: WrapAlignment.center,
                children: [33, 99, 100, 0].map((t) {
                  final sel = state.target == t;
                  return ChoiceChip(
                    label: Text(
                      t == 0
                          ? '∞'
                          : NoorNumberFormatter.format(
                              t,
                              useArabicIndic: settings.isArabic,
                            ),
                    ),
                    selected: sel,
                    selectedColor: c.highlightChip,
                    backgroundColor: c.surfaceVariant,
                    labelStyle: TextStyle(
                      color: sel ? c.onHighlightChip : c.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) =>
                        ref.read(tasbihProvider.notifier).setTarget(t),
                  );
                }).toList(),
              ),
              const SizedBox(height: 28),
              // Large serene thumb-zone ripple counter
              Center(
                child: AnimatedBuilder(
                  animation: _rippleCtrl,
                  builder: (context, child) {
                    final rv = _rippleCtrl.value;
                    final scale = 1.0 - math.sin(rv * math.pi) * 0.04;
                    return GestureDetector(
                      onTap: _onTapCounter,
                      child: SizedBox(
                        width: padSize + 24,
                        height: padSize + 24,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            if (rv > 0 && rv < 1)
                              Container(
                                width: padSize + rv * 24,
                                height: padSize + rv * 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: c.accent
                                        .withValues(alpha: (1 - rv) * 0.45),
                                    width: 3,
                                  ),
                                ),
                              ),
                            Transform.scale(
                              scale: scale,
                              child: Container(
                                width: padSize,
                                height: padSize,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: c.surface,
                                  border: Border.all(color: c.divider, width: 2),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    SizedBox(
                                      width: padSize - 18,
                                      height: padSize - 18,
                                      child: CircularProgressIndicator(
                                        value: state.target == 0 ? 1.0 : ratio,
                                        strokeWidth: 7,
                                        backgroundColor: c.surfaceVariant,
                                        valueColor: AlwaysStoppedAnimation(
                                          state.target == 0
                                              ? c.accent.withValues(alpha: 0.35)
                                              : c.accent,
                                        ),
                                      ),
                                    ),
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          NoorNumberFormatter.format(
                                            state.currentCount,
                                            useArabicIndic: settings.isArabic,
                                          ),
                                          style: TextStyle(
                                            fontSize: 54,
                                            fontWeight: FontWeight.w700,
                                            color: c.textPrimary,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          state.target == 0
                                              ? l10n.tapToCount
                                              : '/ ${NoorNumberFormatter.format(state.target, useArabicIndic: settings.isArabic)}',
                                          style: TextStyle(
                                            fontSize: 15,
                                            color: c.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              // Bottom utility controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    key: TasbihScreen.resetButtonKey,
                    onPressed: canReset
                        ? () => showManualTasbihResetDialog(context, ref)
                        : null,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(l10n.reset),
                  ),
                  const SizedBox(width: 12),
                  IconButton.filledTonal(
                    tooltip: l10n.hapticFeedback,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => ref
                        .read(settingsProvider.notifier)
                        .setHapticsEnabled(!settings.hapticsEnabled),
                    icon: Icon(
                      settings.hapticsEnabled
                          ? Icons.vibration_rounded
                          : Icons.phone_android_rounded,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.lock_outline_rounded, size: 14, color: c.textMuted),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      l10n.tasbihManualOnlyNote,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.colors});

  final String label;
  final NoorColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceVariant,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: colors.textSecondary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
