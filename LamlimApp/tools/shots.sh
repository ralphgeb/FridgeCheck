#!/bin/zsh
# Builds Lamlim for the simulator and takes screenshots into screens/.
#   tools/shots.sh [names...]   e.g. tools/shots.sh home level1
set -e
cd "$(dirname "$0")/.."
SIM=${SIM:-B59C1888-4D45-493F-A71C-A4EB69A533E6}   # iPhone 18 Pro
APP=com.ralphgeb.halo
swiftc -parse-as-library -o /tmp/lamlim-icon tools/make_icon.swift && /tmp/lamlim-icon Sources/Assets.xcassets/AppIcon.appiconset/icon.png > /dev/null
XG=/Users/ralphgeb/Projects/.tools/xcodegen/bin/xcodegen; [[ -x $XG ]] || XG=xcodegen
$XG generate -q
xcodebuild -project Lamlim.xcodeproj -scheme Lamlim -destination 'generic/platform=iOS Simulator' -derivedDataPath build/dd -quiet build 2>&1 | grep -E "\.swift:[0-9]+:[0-9]+: error" && exit 1 || true
xcrun simctl boot $SIM 2>/dev/null || true
xcrun simctl bootstatus $SIM -b > /dev/null
xcrun simctl status_bar $SIM override --time 08:30 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl install $SIM build/dd/Build/Products/Debug-iphonesimulator/Lamlim.app
OUT=${OUT:-screens}   # SIM=<iPad> OUT=screens/ipad ROTATE=270 for iPad pages (the simulator saves landscape sideways)
mkdir -p $OUT
typeset -A ARGS
typeset -A WAIT
ARGS=(
  home      "-reset -setLevel 7"
  hero      "-setLevel 12 -noads"
  play      "-level 9 -noads -autoplay 10"
  settings  "-setLevel 7 -settings"
  home_en   "-setLevel 7 -lang en"
  level2_en "-level 2 -lang en"
  store_en  "-level 3 -store -lang en"
  rescue_en "-level 22 -lose -lang en"
  fly       "-level 4 -noads -slowfly -autoplay 1"
  pause     "-level 4 -pause"
  level31   "-level 31"
  level36   "-level 36"
  level41   "-level 41"
  level21   "-level 21"
  level26   "-level 26"
  level1    "-reset -level 1"
  level7    "-level 7"
  level16   "-level 16"
  level28   "-level 28"
  level38   "-level 38"
  midgame   "-level 12 -autoplay 14"
  win       "-level 3 -win"
  lose      "-level 22 -lose"
  win38     "-level 38 -win"
  blocked   "-level 17 -blocked"
  rescue    "-level 22 -lose"
  store     "-level 3 -store"
  ad        "-level 3 -ad"
  unlocked  "-level 3 -noads -unlock"
  zoom      "-level 3 -zoom 16"
)
WAIT=(play 9 rescue_en 6 fly 3.8 pause 3 settings 3 win 14 lose 6 rescue 6 ad 2.5 midgame 6 win38 22 blocked 3.2)
NAMES=($@)
(( ${#NAMES} )) || NAMES=(home level1 level7 midgame win)
for n in $NAMES; do
  A=${ARGS[$n]}
  b=$n; L=ar
  # any shot in English: add _en to its name (level8_en, home_en...)
  if [[ -z $A && $n == *_en ]]; then b=${n%_en}; L=en; A=${ARGS[$b]}; fi
  [[ -z $A && $b == level<-> ]] && A="-level ${b#level}"
  [[ $A == *-lang* ]] || A="$A -lang $L"      # Arabic unless the shot asks for English
  xcrun simctl launch --terminate-running-process $SIM $APP ${=A} > /dev/null
  W=${WAIT[$b]:-4}
  # the first level in each room slides across the room first
  [[ $b == level<-> ]] && W=5.5
  sleep $(( W * ${SLOW:-1} ))
  xcrun simctl io $SIM screenshot $OUT/$n.png > /dev/null 2>&1
  [[ -n $ROTATE ]] && sips -r $ROTATE $OUT/$n.png > /dev/null
  echo "shot $n"
done
