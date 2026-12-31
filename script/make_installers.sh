#!/usr/bin/env bash
# Builds every release artifact into ./release:
#   KeepClean-{universal,arm64,x86_64}.{dmg,zip}, KeepClean.pkg, SHA256SUMS.txt
# Signs ad hoc unless SIGN_IDENTITY names a certificate in the keychain.
set -euo pipefail

APP_NAME="KeepClean"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DERIVED_DATA="$ROOT_DIR/.derived-data-release"
RELEASE_DIR="$ROOT_DIR/release"
WORK_DIR="$RELEASE_DIR/.work"
BUILD_LOG="$RELEASE_DIR/release-build.log"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
VERSION="$(awk '/MARKETING_VERSION:/ { print $2; exit }' "$ROOT_DIR/project.yml")"
BUILD_NUMBER="${BUILD_NUMBER:-$(git -C "$ROOT_DIR" rev-list --count HEAD)}"

sign() {
  local flags=(--force --sign "$SIGN_IDENTITY" --options runtime
    --preserve-metadata=entitlements,identifier)
  [[ "$SIGN_IDENTITY" == "Developer ID"* ]] && flags+=(--timestamp)
  codesign "${flags[@]}" "$1"
}

# Nested code first; `codesign --deep` would break Sparkle's XPC services.
sign_app() {
  local app="$1" sparkle="$1/Contents/Frameworks/Sparkle.framework/Versions/B"
  local item
  for item in "$sparkle"/XPCServices/*.xpc "$sparkle/Updater.app" "$sparkle/Autoupdate" \
    "$app/Contents/Frameworks/Sparkle.framework" "$app/Contents/Helpers/KeepCleanHelper" "$app"; do
    [[ -e "$item" ]] && sign "$item"
  done
  codesign --verify --deep --strict "$app"
}

make_archives() {
  local app="$1" label="$2"
  local dmg_root="$WORK_DIR/dmg-$label"
  ditto -c -k --sequesterRsrc --keepParent "$app" "$RELEASE_DIR/$APP_NAME-$label.zip"
  mkdir -p "$dmg_root/.background"
  ditto "$app" "$dmg_root/$APP_NAME.app"
  ln -s /Applications "$dmg_root/Applications"
  swift "$ROOT_DIR/script/create_dmg_background.swift" "$dmg_root/.background/installer-background.png"
  hdiutil create -volname "$APP_NAME" -srcfolder "$dmg_root" -ov -format UDZO \
    "$RELEASE_DIR/$APP_NAME-$label.dmg" >/dev/null
}

make_pkg() {
  local root="$WORK_DIR/pkg-root" plist="$WORK_DIR/component.plist"
  mkdir -p "$root"
  ditto "$1" "$root/$APP_NAME.app"
  pkgbuild --analyze --root "$root" "$plist" >/dev/null
  # Otherwise Installer "relocates" onto any other copy of the app it finds.
  plutil -replace 0.BundleIsRelocatable -bool NO "$plist"
  pkgbuild --root "$root" --component-plist "$plist" --install-location /Applications \
    --identifier com.adhamhaithameid.keepclean --version "$VERSION" \
    "$RELEASE_DIR/$APP_NAME.pkg" >/dev/null
}

rm -rf "$RELEASE_DIR"
mkdir -p "$WORK_DIR"
xcodegen generate --spec "$ROOT_DIR/project.yml" >/dev/null

xcodebuild \
  -project "$ROOT_DIR/$APP_NAME.xcodeproj" \
  -scheme "$APP_NAME" \
  -configuration Release \
  -derivedDataPath "$DERIVED_DATA" \
  -destination 'generic/platform=macOS' \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  CODE_SIGN_IDENTITY=- \
  clean build >"$BUILD_LOG" 2>&1 || { tail -n 200 "$BUILD_LOG" >&2; exit 1; }

# Kept at release/KeepClean.app for notarization and the release checks.
ditto "$DERIVED_DATA/Build/Products/Release/$APP_NAME.app" "$RELEASE_DIR/$APP_NAME.app"
sign_app "$RELEASE_DIR/$APP_NAME.app"

for label in universal arm64 x86_64; do
  app="$WORK_DIR/$label/$APP_NAME.app"
  if [[ "$label" == universal ]]; then
    ditto "$RELEASE_DIR/$APP_NAME.app" "$app"
  else
    ditto --arch "$label" "$RELEASE_DIR/$APP_NAME.app" "$app"
    sign_app "$app"
  fi
  [[ -x "$app/Contents/MacOS/$APP_NAME" ]]
  make_archives "$app" "$label"
done

make_pkg "$RELEASE_DIR/$APP_NAME.app"

(cd "$RELEASE_DIR" && shasum -a 256 *.dmg *.zip *.pkg >SHA256SUMS.txt)
rm -rf "$WORK_DIR"

echo "Created $APP_NAME $VERSION (build $BUILD_NUMBER) in $RELEASE_DIR:"
ls "$RELEASE_DIR"
