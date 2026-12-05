#!/usr/bin/env bash
# Finds the newest stable Blender release on download.blender.org that has a
# Linux x64 tarball, and writes its version and SRI hash to version.json.
set -euo pipefail

base="https://download.blender.org/release"
out="${1:-version.json}"

mapfile -t series_dirs < <(
  curl -fsSL "$base/" \
    | grep -oE 'Blender[0-9]+\.[0-9]+/' \
    | tr -d '/' \
    | sort -uV \
    | tac
)

file=""
dir=""
for candidate in "${series_dirs[@]}"; do
  listing=$(curl -fsSL "$base/$candidate/")
  file=$(grep -oE 'blender-[0-9]+\.[0-9]+\.[0-9]+-linux-x64\.tar\.xz' <<<"$listing" | sort -uV | tail -n1 || true)
  if [ -n "$file" ]; then
    dir="$candidate"
    break
  fi
done

if [ -z "$file" ]; then
  echo "No Linux x64 release found" >&2
  exit 1
fi

version="${file#blender-}"
version="${version%-linux-x64.tar.xz}"

hex=$(curl -fsSL "$base/$dir/blender-$version.sha256" | grep -F "$file" | awk '{print $1}' | head -n1)
if ! [[ "$hex" =~ ^[0-9a-f]{64}$ ]]; then
  echo "Could not read a valid sha256 for $file" >&2
  exit 1
fi

hash="sha256-$(printf '%s' "$hex" | xxd -r -p | base64 -w0)"

jq -n --arg version "$version" --arg hash "$hash" '{version: $version, hash: $hash}' > "$out"
echo "Blender $version ($hash)"
