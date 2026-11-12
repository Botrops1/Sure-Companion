#!/usr/bin/env bash
# Installs the Flutter version pinned in pubspec.yaml (environment: flutter: "x.y.z")
# into <dest>/flutter (default: ~/flutter-sdk). The version is written in ONE place only.
# Usage: tool/install_flutter.sh [dest]
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dest="${1:-$HOME/flutter-sdk}"

version="$(sed -nE 's/^  flutter: "([0-9]+\.[0-9]+\.[0-9]+)".*/\1/p' "$root/pubspec.yaml")"
if [ -z "$version" ]; then
  echo "No pinned Flutter version found in pubspec.yaml" >&2
  exit 1
fi

current="$(git -C "$dest/flutter" describe --tags --exact-match 2>/dev/null || true)"
if [ "$current" != "$version" ]; then
  echo "Installing Flutter $version into $dest/flutter"
  rm -rf "$dest/flutter"
  mkdir -p "$dest"
  git clone --depth 1 -b "$version" https://github.com/flutter/flutter.git "$dest/flutter"
else
  echo "Flutter $version already installed in $dest/flutter"
fi

# First run downloads the Dart SDK and builds the tool.
"$dest/flutter/bin/flutter" --version
echo "Add to PATH: export PATH=\"$dest/flutter/bin:\$PATH\""
