#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
temp="$(mktemp -d)"
trap 'rm -rf "$temp"' EXIT
source ./compiler.sh
dest="${1:-$PWD/build}"
app="$temp/KEF Control.app"
assets="$app/Contents/Resources"
mkdir -p "$dest" "$assets" "$app/Contents/MacOS" "$temp/AppIcon.iconset"
cp Info.plist "$app/Contents/"
swiftc "${flags[@]}" -O Sources/*.swift -o "$app/Contents/MacOS/KEFControl"
swiftc "${flags[@]}" Resources/Artwork.swift -o "$temp/Artwork"
"$temp/Artwork" "$assets/Pair.png" "$temp/large.png"
for dim in 16 32 128 256 512; do
    for scale in 1 2; do
        suffix=""
        if [[ "$scale" == 2 ]]; then suffix="@2x"; fi
        sips -Z "$((dim*scale))" "$temp/large.png" --out "$temp/AppIcon.iconset/icon_${dim}x${dim}${suffix}.png" >/dev/null
    done
done
iconutil -c icns "$temp/AppIcon.iconset" -o "$assets/AppIcon.icns"
codesign --force --sign - --identifier local.menu.KEFControl "$app"
codesign --verify --strict "$app"
ditto "$app" "$dest/KEF Control.app"
echo "$dest/KEF Control.app"
