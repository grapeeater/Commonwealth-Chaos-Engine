# Commonwealth Chaos Engine

> **The Commonwealth doesn't revolve around you anymore.**

A dynamic world-encounter system for Fallout 4. Factions, creatures and aircraft run into each other
out in the wasteland whether or not you are there. You can watch, pick a side, shoot everyone, loot
what is left, or keep walking.

**Status: early prototype.** The engine is written and compiles, and one short in-game run has
confirmed the basics. Most encounters have **not** been seen working in game yet. The table below
is the honest state of things; see [docs/TESTING.md](docs/TESTING.md) for the evidence.

| Area | State |
|---|---|
| Plugin builds, loads, quest starts, all script properties bind | **Verified in game** (run 01) |
| Finding a valid spot 3,000+ units from the player | **Verified in game** (run 01) |
| Spawning two opposing groups that fight and die on their own | **Verified in game** (run 01, Raiders vs Gunners) |
| Navmesh-failure handling, resolution/aftermath/withdraw, janitor cleanup | Implemented, **unverified** (fixes written after run 01) |
| Operation Skyfall, Vertibird flight / troop deployment / emergency landing | Implemented, **unverified** |
| Institute relay-in / relay-out effects | Implemented, **unverified** |
| Player truce + provocation (warning shot, then hostile) | Implemented, **unverified** |
| The other 20 encounter recipes | Implemented, **unverified** |
| Field Controller menu and console sandbox | Implemented, **unverified** |
| Save / load recovery | Implemented, **unverified** |
| MCM menu, F4SE native plugin | Not implemented (see [Known limitations](#known-limitations)) |

## What it does

A single quest script, the **Director**, wakes up every 20 seconds and decides whether the world
should do something. When it does, it picks one of 21 encounter recipes, finds walkable ground a
few thousand units from you, and sets two to four groups in motion. From then on the outcome is
whatever the game's own combat AI produces. The Director only decides who shows up, whether
reinforcements arrive, and when to clean up.

The flagship is **Operation Skyfall**: two or three Brotherhood Vertibirds orbit an area, Institute
synths relay in underneath them and open fire, a Vertibird lands to put troops on the ground, more
synths may arrive, a damaged aircraft may make an emergency landing and leave its crew fighting for
the wreck. Before the Prydwen arrives it becomes a Brotherhood recon squad on foot instead.

The full list is in [docs/ENCOUNTERS.md](docs/ENCOUNTERS.md).

## Design principles

- **Nothing spawns in your face.** Groups walk in from 2,000+ units out, relay in with the
  Institute effect, or fly in.
- **Outcomes are not scripted.** Nobody is essential, nobody is told to lose.
- **Neutral means neutral.** Institute units in an encounter will not shoot a bystander. Hit them
  once and you get a warning; do it again and that group, in that encounter only, turns on you.
  Real story hostility (kicked out of the Institute, Brotherhood enemy) is always respected.
- **No vanilla record is edited.** The plugin adds its own factions, globals and one quest. It
  references vanilla actors and AI packages but overrides nothing.
- **Nothing accumulates.** A live-actor budget (26 by default), a corpse cap, and a janitor that
  deletes everything the engine created once you are no longer looking.
- **Major battles stay rare.** They have their own, much longer cooldown.

## Requirements

- Fallout 4 (Steam), runtime **1.11.240**, base game only. No DLC required.
- **No F4SE, no MCM, no other mods.**

## Install

The plugin and compiled scripts are build outputs and are not committed. Build them (see
[docs/DEVELOPMENT.md](docs/DEVELOPMENT.md)), then install the result as a normal mod:

```
CommonwealthChaosEngine.esp
Scripts/CCE/Director.pex
Scripts/CCE/Forms.pex
```

Loose scripts need archive invalidation in `Fallout4Custom.ini`:

```ini
[Archive]
bInvalidateOlderFiles=1
sResourceDataDirsFinal=
```

Use a mod manager and a test save. Do not try a prototype on a save you care about.

## Using it

Encounters start on their own once you have left Vault 111 and are travelling outdoors in the
Commonwealth. To drive it by hand, open the console:

```
cqf CCE_Director Menu            the Field Controller menu
cqf CCE_Director Trigger 0       start Operation Skyfall (types 0-20, see docs/ENCOUNTERS.md)
cqf CCE_Director Custom 2 4 5 6  Raiders x5 vs Super Mutants x6
cqf CCE_Director Status          what is going on right now
cqf CCE_Director EndAll          everyone withdraws
cqf CCE_Director Purge           delete everything the engine ever spawned, immediately
set CCE_Frequency to 3           0 off, 1 rare, 2 normal, 3 frequent, 4 chaos
```

Everything is in [docs/SANDBOX.md](docs/SANDBOX.md).

## Documentation

- [Encounter library](docs/ENCOUNTERS.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Research findings](docs/RESEARCH.md)
- [Developer sandbox](docs/SANDBOX.md)
- [Building and development](docs/DEVELOPMENT.md)
- [Testing and results](docs/TESTING.md)

## Known limitations

- **Mostly untested.** See the table above.
- **Commonwealth only.** Far Harbor and Nuka-World are excluded.
- **No MCM page.** Settings are console globals and the Field Controller menu. An MCM page needs
  F4SE, which for runtime 1.11.240 is only distributed through a Nexus login.
- **No settings files.** Without F4SE, Papyrus cannot read or write files, so presets cannot be
  saved to disk. Settings live in the save.
- **Vertibird crew seating is the least certain part.** It reuses the vanilla ride packages and seat
  keywords from script rather than from quest aliases, which is not how the base game does it.
- **Encounters only run in loaded cells.** If you leave, the fight is settled by a weighted roll and
  remembered, not simulated.

## Legal

No Bethesda assets, game files or decompiled game scripts are in this repository. The plugin is
generated on your machine from your own copy of `Fallout4.esm`. Fallout 4 is a trademark of
Bethesda Softworks LLC; this project is not affiliated with or endorsed by Bethesda.

## License

MIT, see [LICENSE](LICENSE). It covers this project's own source and documentation, not Fallout 4.

The generator tools in `tools/` use [Mutagen](https://github.com/Mutagen-Modding/Mutagen) as a NuGet
dependency, and Mutagen is GPL-3.0. Their source here is MIT, but a compiled build of those tools
that bundles Mutagen falls under GPL-3.0 terms if you redistribute it.
