#!/usr/bin/env bash
# Compile the Papyrus sources with Caprica.
ROOT="$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)"
HOME_W="$(cd "$HOME" && pwd -W 2>/dev/null || pwd)"
CAPRICA="${CAPRICA:-$HOME_W/CODrimLab/tools/caprica/Caprica.exe}"
HEADERS="${FO4_SCRIPT_HEADERS:-$ROOT/../ref/psc}"
OUT="${1:-$ROOT/../build/scripts}"
cd "$ROOT/src/papyrus" && "$CAPRICA" --game fallout4 --ignorecwd -q -f "$ROOT/scripts/fo4_flags.flg" -i "$ROOT/src/papyrus" -i "$HEADERS" -o "$OUT" CCE/Director.psc CCE/Forms.psc 2>&1 | grep -v -E '^(Adding|Import|Compiling)'
