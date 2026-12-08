#!/usr/bin/env bash
# Makes a fresh factory workspace ready: installs the Flutter SDK that CI pins
# (once per machine or Box, cached under $HOME) and fetches the Dart packages.
#
# Run by the factory from .factory/setup.json before the agent starts, with the
# recipe's `path` (the cached SDK's bin) already in front of PATH. Idempotent,
# and it leaves tracked files alone. Works on linux-arm64 (the VPS, Upstash
# Boxes), linux-x64 and macOS: the SDK comes from a git clone, which fetches the
# right Dart SDK for the host (Flutter ships no linux-arm64 release archive).
set -euo pipefail

# The version CI pins, so the factory and CI agree.
version="$(sed -n "s/^ *flutter-version: *'\([^']*\)'.*/\1/p" .github/workflows/ci.yml | head -1)"
if [ -z "$version" ]; then
  echo "factory-setup: no flutter-version in .github/workflows/ci.yml" >&2
  exit 1
fi
sdk="$HOME/.cache/factory/flutter-$version"
if ! grep -q "flutter-$version/bin" .factory/setup.json; then
  echo "factory-setup: CI pins Flutter $version but .factory/setup.json's path doesn't name flutter-$version/bin; update it" >&2
  exit 1
fi

if [ ! -x "$sdk/bin/flutter" ]; then
  echo "factory-setup: installing Flutter $version in $sdk"
  mkdir -p "$(dirname "$sdk")"
  tmp="$sdk.tmp.$$"
  rm -rf "$tmp"
  git clone --quiet --depth 1 --branch "$version" https://github.com/flutter/flutter.git "$tmp"
  # A finished install appears at once, so a half-done one is never reused.
  mv "$tmp" "$sdk"
fi

export FLUTTER_SUPPRESS_ANALYTICS=true
"$sdk/bin/flutter" config --no-analytics >/dev/null 2>&1 || true
"$sdk/bin/dart" --disable-analytics >/dev/null 2>&1 || true
"$sdk/bin/flutter" --version
"$sdk/bin/flutter" pub get
