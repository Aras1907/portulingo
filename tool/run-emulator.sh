#!/bin/sh
# Starts the emulator with sound and your microphone, at low priority so the laptop stays responsive.
# Usage: tool/run-emulator.sh [avd-name]
SDK="${ANDROID_HOME:-$HOME/Android/Sdk}"
# The mic stays muted until told otherwise, so switch it on once the emulator is up.
(
  "$SDK/platform-tools/adb" wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 3; done'
  "$SDK/platform-tools/adb" emu avd hostmicon
) >/dev/null 2>&1 &
exec nice -n 10 "$SDK/emulator/emulator" -avd "${1:-play}" \
  -allow-host-audio -cores 2 -memory 3072 -no-boot-anim -camera-back none -camera-front none
