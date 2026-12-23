import 'package:flutter/foundation.dart';

import 'web_download_helper_stub.dart'
    if (dart.library.js_interop) 'web_download_helper_web.dart' as impl;

const String kNoorApkFileName = 'Noor-v1.0.0.apk';
const String kNoorApkDownloadUrl =
    'https://github.com/tarekVv/noor-quran/releases/latest/download/Noor-v1.0.0.apk';
const String kNoorDownloadPagePath = 'download.html';

@visibleForTesting
bool debugForceWebDownloadCard = false;

@visibleForTesting
void Function(String url)? debugOnDownloadApkOverride;

@visibleForTesting
void Function(String path)? debugOnOpenDownloadPageOverride;

/// True when running on Flutter Web or when forced on in widget tests.
/// Always false on native Android/iOS production builds.
bool get isWebDownloadSupported => kIsWeb || debugForceWebDownloadCard;

/// Triggers a direct browser download of the latest Noor Android APK.
bool triggerWebApkDownload() {
  final override = debugOnDownloadApkOverride;
  if (override != null) {
    override(kNoorApkDownloadUrl);
    return true;
  }
  return impl.triggerApkDownloadImpl(kNoorApkDownloadUrl, kNoorApkFileName);
}

/// Opens the hosted install guide / download page in a new tab on Web.
bool openWebDownloadPage() {
  final override = debugOnOpenDownloadPageOverride;
  if (override != null) {
    override(kNoorDownloadPagePath);
    return true;
  }
  return impl.openDownloadPageImpl(kNoorDownloadPagePath);
}
