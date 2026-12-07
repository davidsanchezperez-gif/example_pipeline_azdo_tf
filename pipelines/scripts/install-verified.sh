#!/usr/bin/env bash
# Download a release archive, verify its SHA-256 against a pinned value, extract it.
# Usage: install-verified.sh <url> <sha256> <zip|tgz> <member-to-install> <dest-name>
set -euo pipefail

url="$1"; sha256="$2"; kind="$3"; member="$4"; dest="$5"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -sSfL --retry 3 -o "$tmp/archive" "$url"
echo "$sha256  $tmp/archive" | sha256sum -c - || { echo "ERROR: checksum mismatch for $url" >&2; exit 1; }

case "$kind" in
  zip) unzip -q -o "$tmp/archive" "$member" -d "$tmp/out" ;;
  tgz) mkdir -p "$tmp/out" && tar -xzf "$tmp/archive" -C "$tmp/out" "$member" ;;
  *) echo "unknown archive kind: $kind" >&2; exit 2 ;;
esac

sudo install -m 0755 "$tmp/out/$member" "/usr/local/bin/$dest"
echo "installed $dest from $url"
