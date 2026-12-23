import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../theme/noor_theme.dart';
import '../utils/web_download_helper.dart';

/// Web-only card allowing visitors to download the Noor Android APK directly
/// from GitHub Releases or open the hosted install guide (`download.html`).
/// Returns an empty box on native Android/iOS builds.
class WebApkDownloadCard extends StatelessWidget {
  const WebApkDownloadCard({
    super.key,
    this.downloadButtonKey,
    this.guideButtonKey,
  });

  final Key? downloadButtonKey;
  final Key? guideButtonKey;

  @override
  Widget build(BuildContext context) {
    if (!isWebDownloadSupported) {
      return const SizedBox.shrink();
    }
    final c = context.noor;
    final l10n = AppLocalizations.of(context);

    return Material(
      color: c.isDark ? c.card : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: c.isDark
              ? NoorColors.warmPaleGold.withValues(alpha: 0.35)
              : c.divider,
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: c.isDark
                        ? NoorColors.warmPaleGold.withValues(alpha: 0.14)
                        : c.highlightChip,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.android_rounded,
                    color: c.isDark
                        ? NoorColors.warmPaleGold
                        : c.onHighlightChip,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.downloadAndroidApk,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.downloadAndroidApkSub,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: downloadButtonKey,
                    style: FilledButton.styleFrom(
                      backgroundColor: c.highlightChip,
                      foregroundColor: c.onHighlightChip,
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      triggerWebApkDownload();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.apkDownloadStarted)),
                      );
                    },
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: Text(
                      l10n.downloadApkBtn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: guideButtonKey,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.textPrimary,
                      side: BorderSide(
                        color: c.accent.withValues(alpha: 0.45),
                      ),
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: openWebDownloadPage,
                    icon: Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: c.accent,
                    ),
                    label: Text(
                      l10n.downloadGuideBtn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
