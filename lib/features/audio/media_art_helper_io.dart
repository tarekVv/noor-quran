import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

Uri? _cachedArtUri;

/// Copies a bundled brand artwork asset into temp storage once so Android/iOS
/// system media notifications can display crisp offline artwork via `file://`.
Future<Uri?> resolveLocalMediaArtUri(String assetPath) async {
  final cached = _cachedArtUri;
  if (cached != null) return cached;
  try {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/noor_media_art.png');
    if (!await file.exists()) {
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      await file.writeAsBytes(bytes, flush: true);
    }
    _cachedArtUri = file.uri;
    return _cachedArtUri;
  } catch (_) {
    return null;
  }
}
