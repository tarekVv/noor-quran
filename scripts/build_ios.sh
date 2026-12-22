#!/usr/bin/env bash
set -euo pipefail

# Build Noor (نور) iOS release package on macOS.
# Usage:
#   ./scripts/build_ios.sh            # Unsigned .ipa for Sideloadly / AltStore / SideStore
#   ./scripts/build_ios.sh --signed   # Signed App Store / TestFlight .ipa via Xcode signing

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Error: Building native iOS (.ipa) requires macOS with Xcode."
  echo "Use .github/workflows/build-ios.yml (GitHub Actions) or codemagic.yaml from Windows."
  exit 1
fi

flutter pub get
flutter gen-l10n
mkdir -p release

if [[ "${1:-}" == "--signed" ]]; then
  echo "Building signed iOS archive & .ipa for TestFlight / App Store Connect..."
  flutter build ipa --release
  IPA_PATH="$(find build/ios/ipa -name '*.ipa' | head -n 1)"
  if [[ -n "$IPA_PATH" ]]; then
    cp "$IPA_PATH" release/Noor-v1.0.0-signed.ipa
    ls -lh release/Noor-v1.0.0-signed.ipa
  fi
  echo "Done! Upload release/Noor-v1.0.0-signed.ipa via Apple Transporter or Xcode Organizer."
else
  echo "Building unsigned iOS release (.ipa) for Sideloadly / AltStore..."
  flutter build ios --release --no-codesign
  APP_DIR="build/ios/iphoneos/Runner.app"
  test -f "$APP_DIR/PrivacyInfo.xcprivacy"
  test -f "$APP_DIR/ar.lproj/InfoPlist.strings"
  test -f "$APP_DIR/en.lproj/InfoPlist.strings"
  plutil -lint "$APP_DIR/Info.plist"

  rm -rf Payload release/Noor-v1.0.0-unsigned.ipa
  mkdir -p Payload
  cp -R "$APP_DIR" Payload/Runner.app
  zip -qry release/Noor-v1.0.0-unsigned.ipa Payload
  rm -rf Payload
  ls -lh release/Noor-v1.0.0-unsigned.ipa
  echo "Done! Install release/Noor-v1.0.0-unsigned.ipa using Sideloadly, AltStore, or SideStore."
fi
