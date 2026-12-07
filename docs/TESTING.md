# Testing and results

Status words used across this project:

- **Verified** - observed in the running game, with log evidence kept.
- **Unverified** - written and compiling, never observed working.
- **Experimental** - written, and there is a specific reason to doubt it.
- **Not implemented** - designed or researched only.

## Environment

Fallout 4 Steam runtime 1.11.240.0, all DLC present, no other mods, no F4SE. Launched through an
isolated Mod Organizer 2 instance with profile-local saves and INIs, so the real `Data` folder,
personal saves and personal INIs are untouched. New character, `coc RottenLandfillExt`, level 1.

## Run 01 - 2026-12-06

The only in-game run so far. Driven by the scripted self-test; judged from the log alone - nobody
watched the screen. Log: [testlogs/run01_CCE.log](testlogs/run01_CCE.log).

| Check | Result |
|---|---|
| Plugin loads, quest starts, script initialises | Verified |
| Sampled properties bind (marker, Vertibird, synth, relay spell, alias, faction) | Verified |
| Anchor found on first try, 3,300-3,400 units out | Verified (twice) |
| 4 Raiders and 4 Gunners spawned | Verified |
| They found each other and fought (phase FIGHT at pulse 1, 5 s) | Verified |
| A side was wiped out (Raiders 0/4 within 25 s) | Verified |
| Encounter resolves after one side is dead | **Failed** - stayed in FIGHT for 2.5+ minutes until the game was closed |
| Skyfall step of the self-test | **Not reached** |

### Problems found and what was changed

1. **Fight never resolved.** Resolution required the survivors to leave combat, and they did not.
   Now: three quiet pulses with one side left, or one quiet pulse with nobody in combat.
   *Fix unverified.*
2. **"No Navmesh found, object not moved"** appeared in the Papyrus log for some entry markers.
   `MoveToNearestNavmeshLocation` fails silently. Now placement checks whether the marker moved
   and falls back or rejects. *Fix unverified.*
3. **Unknown killer.** The raiders died quickly with all Gunners alive; whether Gunners or something
   else killed them was not logged. Deaths now log the killer.

A second run to check these was not completed (the game refused to start, `ERROR_ACCESS_DENIED`,
cause not investigated), and in-game testing is paused.

## Never tested

- Aftermath, withdraw, end, janitor cleanup, corpse cap, `Purge`
- Operation Skyfall and every Vertibird behaviour: flight, crew seating, landing, deployment,
  emergency landing, departure - **experimental**
- Relay-in and relay-out effects
- Truce faction, warning-then-hostile provocation
- All encounter types except the plain two-group fight
- Reinforcements, complications, Unlikely Allies ceasefire, Synth Infiltration reveal
- Automatic pacing (every encounter so far was forced)
- Field Controller item and menus, every console function except the code path of `Custom`
- Save and load mid-encounter, fast travel mid-encounter, interior transitions
- Performance and script load of any kind
- Anything visual

## Suggested order for the next session

1. `cqf CCE_Director Custom 2 3 4 4`, watch it through to cleanup, read the log.
2. `TestTeleport 5`, then `TestVertibirds 2` - the two riskiest building blocks, in isolation.
3. `Trigger 0` (Skyfall) after `set CCE_IgnoreStoryGate to 1` on a fresh character.
4. Provoke a Ghost Patrol (`Trigger 5`): one hit, then a second.
5. Save mid-fight, quit, reload.
6. Each remaining type once; then an hour of normal play at `CCE_Frequency` 3.
