#!/bin/zsh
# Builds Amble and uploads it to TestFlight from this Mac (Xcode must be signed in to the Apple account).
# Usage: tools/upload.sh <build number>   e.g. tools/upload.sh 311  (must be higher than the last upload)
set -e
cd "$(dirname "$0")/.."
BUILD=${1:?give a build number higher than the last upload}
swiftc -parse-as-library -o /tmp/amble-icon tools/make_icon.swift && /tmp/amble-icon Sources/Assets.xcassets/AppIcon.appiconset/icon.png
swiftc -parse-as-library -o /tmp/amble-icon tools/make_icon.swift && /tmp/amble-icon Sources/Assets.xcassets/AppIcon.appiconset/icon.png
/Users/ralphgeb/Projects/.tools/xcodegen/bin/xcodegen generate -q
rm -rf build/Longway.xcarchive build/export
xcodebuild -project Longway.xcodeproj -scheme Longway -configuration Release -destination generic/platform=iOS \
  -archivePath build/Longway.xcarchive -allowProvisioningUpdates CURRENT_PROJECT_VERSION=$BUILD archive | grep -E "^error|ARCHIVE"
cat > build/export.plist <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>method</key><string>app-store-connect</string>
<key>destination</key><string>upload</string>
<key>teamID</key><string>6VSC2LH9Q7</string>
<key>signingStyle</key><string>automatic</string>
<key>manageAppVersionAndBuildNumber</key><false/>
</dict></plist>
PLIST
xcodebuild -exportArchive -archivePath build/Longway.xcarchive -exportOptionsPlist build/export.plist \
  -exportPath build/export -allowProvisioningUpdates | grep -E "error|EXPORT|Upload succeeded"
