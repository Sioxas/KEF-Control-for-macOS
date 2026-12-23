#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
temp="$(mktemp -d)"
trap 'if [[ -n "${pid:-}" ]]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi; rm -rf "$temp"' EXIT
source ./compiler.sh
python3 Tests/server.py "$temp/port" &
pid=$!
bundle="$temp/Verify.app/Contents"
mkdir -p "$bundle/MacOS" "$bundle/Resources"
cp Info.plist "$bundle/"
cp -R Resources/*.lproj "$bundle/Resources/"
swiftc "${flags[@]}" Sources/Language.swift Sources/KEF.swift Sources/Control.swift Tests/Test.swift -o "$bundle/MacOS/KEFControl"
for lang in en zh-Hans; do
    "$bundle/MacOS/KEFControl" "$(cat "$temp/port")" "$lang" -AppleLanguages "($lang)"
done
