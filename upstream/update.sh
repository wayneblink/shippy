#!/usr/bin/env bash
# Refresh the vendored Ship nightly source from upstream.
set -euo pipefail
cd "$(dirname "$0")"

base="https://ship-lang.dev/downloads"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "fetching release metadata..."
curl -fsSL -o "$tmp/releases.json" "https://ship-lang.dev/releases.json"
if command -v jq >/dev/null; then
  jq -r '"upstream build: \(.build)"' "$tmp/releases.json"
else
  cat "$tmp/releases.json"
  echo
fi

echo "fetching archive..."
curl -fsSL -o "$tmp/ship-nightly.tar.gz" "$base/ship-nightly.tar.gz"
curl -fsSL -o "$tmp/ship-nightly.tar.gz.sha256" "$base/ship-nightly.tar.gz.sha256"

expected="$(cut -d' ' -f1 "$tmp/ship-nightly.tar.gz.sha256")"
actual="$(sha256sum "$tmp/ship-nightly.tar.gz" | cut -d' ' -f1)"
if [ "$expected" != "$actual" ]; then
  echo "checksum mismatch: expected $expected, got $actual" >&2
  exit 1
fi

mv "$tmp/ship-nightly.tar.gz" ship-nightly.tar.gz
cp "$tmp/ship-nightly.tar.gz.sha256" ship-nightly.tar.gz.sha256
echo "updated upstream/ship-nightly.tar.gz ($actual)"
echo "next: update the \`release\` string in ../flake.nix to the upstream build id, then nix build"
