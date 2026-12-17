#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
swift Artwork/Icon.swift
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
icons="$tmp/Awake.iconset"
mkdir "$icons"
for n in 16 32 128 256 512; do
    sips -z "$n" "$n" Artwork/Awake.png --out "$icons/icon_${n}x${n}.png" >/dev/null
    sips -z "$((2*n))" "$((2*n))" Artwork/Awake.png --out "$icons/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o Artwork/Awake.icns
