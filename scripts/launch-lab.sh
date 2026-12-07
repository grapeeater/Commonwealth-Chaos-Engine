#!/usr/bin/env bash
# Start Fallout 4 through the isolated MO2 lab profile (own saves, own INIs).
WORK="$(cd "$(dirname "$0")/../.." && pwd -W 2>/dev/null || pwd)"
cd "$WORK/lab/mo2" && ./ModOrganizer.exe -p CCE-Dev "moshortcut://:CCELab" &
