#!/bin/zsh
set -euo pipefail
cd "${0:A:h}/.."
signing_args=()
if [[ -f LocalSigning.xcconfig ]]; then
    signing_args=(-xcconfig "$PWD/LocalSigning.xcconfig" -allowProvisioningUpdates)
fi
xcodegen generate
xcodebuild -project MenuHush.xcodeproj -scheme MenuHush -configuration "${1:-Debug}" \
    -destination "platform=macOS,arch=$(uname -m)" -derivedDataPath build -jobs 2 "${signing_args[@]}" build
