#!/bin/zsh
# Builds Amble for the simulator and takes the review screenshots into screens/.
#   tools/shots.sh [names...]   e.g. tools/shots.sh result duo-landscape
set -e
cd "$(dirname "$0")/.."
SIM=${SIM:-B59C1888-4D45-493F-A71C-A4EB69A533E6}   # iPhone 18 Pro
APP=com.ralphgeb.halo
swiftc -parse-as-library -o /tmp/amble-icon tools/make_icon.swift && /tmp/amble-icon Sources/Assets.xcassets/AppIcon.appiconset/icon.png > /dev/null
/Users/ralphgeb/Projects/.tools/xcodegen/bin/xcodegen generate -q
xcodebuild -project Longway.xcodeproj -scheme Longway -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd -quiet build 2>&1 | grep -E " error|error:" && exit 1 || true
xcrun simctl boot $SIM 2>/dev/null || true
xcrun simctl bootstatus $SIM -b > /dev/null
xcrun simctl status_bar $SIM override --time 08:30 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install $SIM build/dd/Build/Products/Debug-iphonesimulator/Longway.app
xcrun simctl privacy $SIM grant location $APP 2>/dev/null || true
xcrun simctl location $SIM set 51.4618,-0.1384 2>/dev/null || true
mkdir -p screens
typeset -A ARGS
ARGS=(
  intro         "-intro 0"
  intro2        "-intro 1"
  intro3        "-intro 2"
  form          "-demoForm"
  search        "-demoForm -demoSearch"
  result-bottom "-demo -scrollResult"
  result        "-demo"
  live          "-demoLive"
  walks         "-demoWalks -tab 1"
  settings      "-tab 2"
  empty         "-tab 1"
  duo-outside   "-demo -duo outside"
  duo-portrait  "-demo -duo portrait"
  duo-landscape "-demo -duo landscape"
  duo-form      "-demoForm -duo landscape"
  duo-walks     "-demoWalks -tab 1 -duo outside"
  real          "-liveTest 60"
  paris         "-liveTest 50 -liveCity paris"
  nyc           "-liveTest 50 -liveCity nyc"
  tokyo         "-liveTest 50 -liveCity tokyo"
  berlin        "-liveTest 40 -liveCity berlin"
)
NAMES=($@)
(( ${#NAMES} )) || NAMES=(intro intro2 form search result result-bottom live walks settings duo-outside duo-portrait duo-landscape duo-form duo-walks)
for n in $NAMES; do
  xcrun simctl launch --terminate-running-process $SIM $APP ${=ARGS[$n]} > /dev/null
  if [[ $n == real || $n == paris || $n == nyc || $n == tokyo || $n == berlin ]]; then sleep 35; else sleep 6; fi
  xcrun simctl io $SIM screenshot screens/$n.png > /dev/null 2>&1
  [[ $n == duo* ]] || sips -Z 1000 screens/$n.png > /dev/null
  echo "shot $n"
done
