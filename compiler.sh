#!/bin/bash
# Source this file from build or test scripts.
flags=(-target "$(uname -m)-apple-macos14.0" -swift-version 5)
headers="$(dirname "$(xcrun --find swiftc)")/../include/swift"
if [[ -e "$headers/module.modulemap" && -e "$headers/bridging.modulemap" ]] && grep -q 'module SwiftBridging' "$headers/module.modulemap"; then
    # Some Command Line Tools installs leave both SwiftBridging definitions.
    # Hide the duplicate for this invocation, without changing any SDK file.
    headers="$(cd "$headers" && pwd -P)"
    touch "$temp/empty.modulemap"
    echo "{\"version\":0,\"roots\":[{\"type\":\"file\",\"name\":\"$headers/module.modulemap\",\"external-contents\":\"$temp/empty.modulemap\"}]}" > "$temp/overlay.json"
    flags+=(-vfsoverlay "$temp/overlay.json" -Xcc -ivfsoverlay -Xcc "$temp/overlay.json")
fi
