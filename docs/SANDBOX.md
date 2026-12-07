# Developer sandbox

No F4SE is needed. Everything is a console command on the Director quest, a global, or the Field
Controller menu. **All of this is implemented but unverified in game**, except `Custom`, which the
run 01 self-test called from script.

## Console functions

Open the console (`~`) and type `cqf CCE_Director <Function> <args>`.

| Command | Effect |
|---|---|
| `Trigger <type>` | Start encounter type 0-20 now, ignoring pacing and story gates. See [ENCOUNTERS.md](ENCOUNTERS.md). |
| `Custom <kitA> <kitB> <countA> <countB>` | Kit A holds a spot, kit B attacks it. Institute as kit B relays in. |
| `Reinforce <side>` | Add 3 to side 0-3 of the first active encounter. |
| `TestVertibirds <count>` | Vertibirds with crew fly in, 2,500-3,500 units away, and deploy. Nothing to fight. |
| `TestTeleport <count>` | Synths relay in 900-1,500 units away. |
| `Status` | Summary on screen and a full dump in the log. |
| `EndAll` | Every active encounter withdraws. |
| `Purge` | Delete everything the engine has spawned, immediately, in view or not. |
| `Menu` | Open the Field Controller menu. |

### Kit numbers (for `Custom`)

| # | Kit | # | Kit | # | Kit |
|---|---|---|---|---|---|
| 0 | Brotherhood | 8 | Caravan | 16 | Scavengers |
| 1 | Institute | 9 | Civilians | 17 | Mole rats |
| 2 | Raiders | 10 | Deathclaw | 18 | Insects |
| 3 | Gunners | 11 | Yao Guai | 19 | Children of Atom |
| 4 | Super Mutants | 12 | Radscorpion | 20 | Behemoth |
| 5 | Feral ghouls | 13 | Mirelurks | 21 | Radroaches |
| 6 | Minutemen | 14 | Dogs | | |
| 7 | Rival raiders | 15 | Radstags | | |

## Globals

Set with `set <name> to <value>`. They are stored in the save.

| Global | Default | Meaning |
|---|---|---|
| `CCE_Enabled` | 1 | 0 stops the Director starting anything new. |
| `CCE_Frequency` | 2 | 0 off, 1 rare, 2 normal, 3 frequent, 4 chaos. |
| `CCE_MaxActors` | 26 | Budget of live engine actors. |
| `CCE_MaxCorpses` | 30 | Bodies kept before the oldest are removed. |
| `CCE_ScaleCounts` | 100 | Group size, percent. |
| `CCE_DebugNotify` | 1 | On-screen notices for starts, phases and endings. |
| `CCE_IgnoreStoryGate` | 0 | 1 allows e.g. Skyfall before the Prydwen or after a faction is destroyed. |
| `CCE_AutoTest` | 0 | 1 runs the scripted self-test on load (god mode, Raiders vs Gunners, Skyfall, purge). Lab use only. |

## Field Controller

A consumable, **Chaos Engine Field Controller**, opens the same menu as `cqf CCE_Director Menu`
(frequency, start an encounter, status, end all, purge). It is not placed in the world; give it to
yourself with `help "field controller" 4` then `player.additem <id> 1`.

## Log

`Documents\My Games\Fallout4\Logs\Script\User\CCE.0.log`. Needs Papyrus logging on:

```ini
[Papyrus]
bEnableLogging=1
bEnableTrace=1
bLoadDebugInformation=1
```

Every start, anchor search, spawn, phase change, death (with killer), Vertibird state change and
cleanup is logged, plus a state line per encounter every 20 seconds.

## Not available without F4SE

Free camera and time controls are the game's own (`tfc`, `sgtm`, `tgm`). On-screen overlays of AI
targets or paths, in-game faction-relation editing, and saved preset files are not implemented.
