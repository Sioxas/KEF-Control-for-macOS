#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
temp="$(mktemp -d)"
trap 'if [[ -n "${pid:-}" ]]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi; rm -rf "$temp"' EXIT
source ./compiler.sh
python3 Tests/server.py "$temp/port" &
pid=$!
swiftc "${flags[@]}" Sources/KEF.swift Sources/Control.swift Tests/Test.swift -o "$temp/verify"
"$temp/verify" "$(cat "$temp/port")"
