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
cp -R Resources/*.lproj "$assets/"
binary="$app/Contents/MacOS/KEFControl"
swiftc "${flags[@]}" -O Sources/*.swift -o "$temp/native"
if [[ "${UNIVERSAL:-0}" == 1 ]]; then
    other=x86_64
    if [[ "$(uname -m)" == x86_64 ]]; then other=arm64; fi
    swiftc "${flags[@]:2}" -target "$other-apple-macos14.0" -O Sources/*.swift -o "$temp/other"
    lipo -create "$temp/native" "$temp/other" -output "$binary"
    lipo "$binary" -verify_arch arm64 x86_64
else
    mv "$temp/native" "$binary"
fi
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
