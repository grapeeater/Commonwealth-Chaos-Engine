#!/usr/bin/env bash
# Build everything and deploy into the isolated MO2 lab instance (never into the real Data folder).
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)"
WORK="$(cd "$ROOT/.." && pwd -W 2>/dev/null || pwd)"
FO4="${FO4_DIR:-C:/Program Files (x86)/Steam/steamapps/common/Fallout 4}"
MOD="$WORK/lab/mo2/mods/CommonwealthChaosEngine"
"$ROOT/tools/PluginBuilder/bin/Release/net10.0/PluginBuilder.exe" "$FO4/Data" "$WORK/build/CommonwealthChaosEngine.esp" "$ROOT/src/papyrus/CCE/Forms.psc"
ERR=$(bash "$ROOT/scripts/compile.sh" "$WORK/build/scripts" | grep -E 'Error' || true)
if [ -n "$ERR" ]; then echo "$ERR"; exit 1; fi
mkdir -p "$MOD/Scripts/CCE" "$MOD/Scripts/Source/User/CCE"
cp "$WORK/build/CommonwealthChaosEngine.esp" "$MOD/"
cp "$WORK/build/scripts/CCE/"*.pex "$MOD/Scripts/CCE/"
cp "$ROOT/src/papyrus/CCE/"*.psc "$MOD/Scripts/Source/User/CCE/"
echo "deployed to $MOD"
