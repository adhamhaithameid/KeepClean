#!/usr/bin/env bash
# Usage: update_cask.sh <version> <path-to-universal-dmg>
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
sha="$(shasum -a 256 "$2" | cut -d' ' -f1)"
sed -i '' -E \
  -e "s/^  version .*/  version \"$1\"/" \
  -e "s/^  sha256 .*/  sha256 \"$sha\"/" \
  "$ROOT_DIR/Casks/keepclean.rb"
