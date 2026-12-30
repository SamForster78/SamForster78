#!/bin/bash
# Opens each screen of the debug build in a simulator and saves a picture of it.
# Usage: scripts/ci_screenshots.sh iPhone|iPad   (after a build into ./build)
set -euo pipefail
family="${1:-iPhone}"
app="build/Build/Products/Debug-iphonesimulator/Spelloop.app"
case "$family" in iPhone) want="Pro Max";; *) want="iPad Pro 13";; esac
udid=$(xcrun simctl list devices available | grep -E "$want" | tail -1 | grep -oE '[0-9A-F-]{36}')
[ -n "$udid" ] || { echo "No $want simulator" >&2; xcrun simctl list devices available >&2; exit 1; }
xcrun simctl boot "$udid" || true
xcrun simctl bootstatus "$udid" -b
xcrun simctl status_bar "$udid" override --time 09:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 || true
xcrun simctl install "$udid" "$app"
mkdir -p "shots/$family"
for screen in home game listen galaxy memory results progress; do
  SIMCTL_CHILD_SMF_NO_SPLASH=1 SIMCTL_CHILD_SPELLOOP_SEED=1 SIMCTL_CHILD_SPELLOOP_SCREEN=$screen \
    xcrun simctl launch --terminate-running-process "$udid" com.samforster.spelloop
  sleep 8
  shot="shots/$family/$screen.png"
  xcrun simctl io "$udid" screenshot "$shot"
  # A small copy goes in the log, for tools that can read logs but not download files.
  sips -Z 1100 -s format jpeg -s formatOptions 55 "$shot" --out small.jpg >/dev/null
  echo "SHOT $family/$screen $(base64 -i small.jpg | tr -d '\n')"
done
rm -f small.jpg
xcrun simctl shutdown "$udid"
