#!/usr/bin/env bash
# Installs the latest KeepClean into /Applications after checking its SHA-256.
# Note: curl does not set the quarantine flag, so macOS shows no Gatekeeper prompt.
set -euo pipefail

BASE="https://github.com/adhamhaithameid/KeepClean/releases/latest/download"
ZIP="KeepClean-universal.zip"

main() {
  [[ "$(uname -s)" == Darwin ]] || { echo "KeepClean runs on macOS only." >&2; exit 1; }
  (( $(sw_vers -productVersion | cut -d. -f1) >= 12 )) ||
    { echo "KeepClean needs macOS 12 or later." >&2; exit 1; }

  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  cd "$tmp"
  curl -fsSLO "$BASE/$ZIP"
  curl -fsSLO "$BASE/SHA256SUMS.txt"
  grep " $ZIP\$" SHA256SUMS.txt | shasum -a 256 -c -
  ditto -x -k "$ZIP" .
  codesign --verify --deep --strict KeepClean.app

  dest=/Applications
  [[ -w "$dest" ]] || { dest="$HOME/Applications"; mkdir -p "$dest"; }
  osascript -e 'tell application "KeepClean" to quit' >/dev/null 2>&1 || true
  rm -rf "$dest/KeepClean.app"
  ditto KeepClean.app "$dest/KeepClean.app"
  echo "Installed $dest/KeepClean.app"
}

main "$@"
