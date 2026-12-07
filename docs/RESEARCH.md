# Research findings

From reading the installed game's records with Mutagen and its decompiled scripts. Runtime
1.11.240.0. FormIDs are `Fallout4.esm`.

## The game

- Steam build with all six DLC and Creation Club content. Only the base master is required.
- The base game's own random encounters are Story Manager quests that fill aliases at trigger
  volumes. They are tied to fixed places and to the player arriving, which is the opposite of what
  this mod wants, so none of them is started or altered.

## Reusable AI packages

These have no owning quest and no conditions; they act on a linked ref. See
[ARCHITECTURE.md](ARCHITECTURE.md) for how they are used.

| Package | FormID | Linked-ref keyword |
|---|---|---|
| `RETravel_WeaponOut` | 142402 | `RELinkTravel` (030860) |
| `RETravel` | 142403 | `RELinkTravel` |
| `REHoldPosition` | 1ACFA9 | `RELinkGuard` (035951) |
| `REFollowNPCWeaponsOut` | 084EB6 | `RELinkFollow` (084EB7) |
| `REVertibirdOrbitPackage` | 1090F0 | `RELinkOrbit` (1090F5) |
| `REVertibirdLandPackage` | 19432D | `RELinkOrbit` |
| `REVertibirdHoverPackage` | 194331 | `RELinkOrbit` |
| `RETravel_WeaponOut_Ride` | 1090F3 | `LinkVehicle` (0F8FDF) |
| `REVertibirdDismountWeaponOut` | 109484 | `RELinkTravel` |

## Vertibirds

- A Vertibird is an Actor (`REVertibirdOrbit`, 1AE11B, is the encounter variant). Flight is entirely
  package-driven: orbit, hover, land.
- Crew are separate actors (`LvlBoSVertibirdPilot`, `LvlBoSSoldierVertibirdGunner`) who "ride" by
  running a ride package with a `LinkVehicle` link to the aircraft. The seat is chosen by an attach
  keyword: `p-AttachPilot`, `p-AttachGunner`, `p-AttachSlot1`, `p-AttachSlot2`.
- Vanilla does this through quest aliases filled at start. Doing it from script after spawning is
  **untested** and is the main technical risk in Operation Skyfall.
- A Vertibird's death, crash and explosion are handled by the actor itself. The mod only adds the
  decision to land when below 35% health.

## Institute relay

Vanilla `TeleportActorScript` simply adds a spell: `TeleportInSpell` on arrival, `TeleportOutSpell`
before removal. The mod does the same from the Director. Untested.

## Factions

- Explicit Enemy relations are rare. Brotherhood ↔ `SynthFaction` is one. Most hostility comes from
  actors being Aggressive or Very Aggressive toward anyone not allied.
- Consequence: two raider gangs spawned side by side would not fight. Hence the encounter-scoped
  side factions.
- Story state is readable from globals: `BoSPrydwenArrived`, `PlayerBOS_Destroyed`,
  `PlayerInstitute_Destroyed`, `PlayerInstitute_KickedOut`.

## Placement

- `MoveToNearestNavmeshLocation` logs "No Navmesh found, object not moved" and leaves the reference
  where it was, with no return value. Detect failure by comparing position before and after.
- In run 01, navmesh was found on the first try ~3,300 units from the player outdoors.

## Tooling for runtime 1.11.240

| Tool | Finding |
|---|---|
| F4SE | 0.7.9 targets this runtime. Distributed through Nexus, which needs a login. Not installed. |
| Address Library | Reported to have a build for this runtime. Not confirmed here. |
| MCM | Compatibility with this runtime not confirmed. |
| CommonLibF4 | Maintained forks exist (xmake, C++23). Not used. |
| Creation Kit | Not installed; not needed, the plugin is generated with Mutagen. |

## Dead ends

- Bulk decompiling with Champollion crashed; one file at a time works.
- Papyrus without F4SE cannot read files, query terrain height, or enumerate nearby actors cheaply.
  The engine tracks only what it spawns and uses a marker plus navmesh snap for terrain.
