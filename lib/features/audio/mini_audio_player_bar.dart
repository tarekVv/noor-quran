import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/noor_theme.dart';
import '../quran/mushaf_reader_screen.dart';
import 'audio_controller.dart';
import 'audio_models.dart';
import 'quran_audio_screen.dart';

/// Compact persistent audio control bar docked above the bottom NavigationBar
/// whenever Quran recitation or live Quran Radio is active.
class MiniAudioPlayerBar extends ConsumerWidget {
  const MiniAudioPlayerBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audio = ref.watch(audioControllerProvider);
    if (!audio.isActive) return const SizedBox.shrink();

    final c = context.noor;
    final ctrl = ref.read(audioControllerProvider.notifier);
    final isRadio = audio.mode == AudioPlaybackMode.radio;
    final isAyah = audio.mode == AudioPlaybackMode.ayah;

    void openTarget() {
      if (isAyah) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MushafReaderScreen(
              initialPage: audio.ayahPage ?? 1,
            ),
          ),
        );
      } else {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => QuranAudioScreen(
              initialTab: isRadio ? 1 : 0,
            ),
          ),
        );
      }
    }

    return Material(
      color: c.surface,
      elevation: 4,
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(
            top: BorderSide(color: c.accent.withValues(alpha: 0.35), width: 1),
          ),
        ),
        child: Row(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: openTarget,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.highlightChip,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isRadio
                      ? Icons.radio_rounded
                      : (isAyah
                          ? Icons.auto_stories_rounded
                          : Icons.headphones_rounded),
                  color: c.onHighlightChip,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                onTap: openTarget,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      audio.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    Text(
                      audio.errorMessage ?? audio.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: audio.errorMessage != null
                            ? c.error
                            : c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (audio.isBuffering)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.accent,
                  ),
                ),
              )
            else
              IconButton(
                onPressed: ctrl.togglePlayPause,
                icon: Icon(
                  audio.isPlaying
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                  color: c.accent,
                ),
              ),
            IconButton(
              onPressed: ctrl.stop,
              icon: Icon(Icons.close_rounded, color: c.textSecondary, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}
