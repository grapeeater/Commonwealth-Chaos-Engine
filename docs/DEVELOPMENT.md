# Building and development

## Layout

```
src/papyrus/CCE/Director.psc   the engine
src/papyrus/CCE/Forms.psc      GENERATED - do not edit; change tools/PluginBuilder instead
tools/PluginBuilder/           writes the .esp and Forms.psc from one table
tools/RecordDump/              research CLI: find / dump records in the installed game
scripts/                       compile, deploy to the lab, launch the lab
docs/
```

The working folder around the repository holds things that must never be committed: `ref/`
(unpacked and decompiled vanilla data), `lab/` (the Mod Organizer test instance), `build/`.

## Tools

| Tool | Version used | Purpose |
|---|---|---|
| .NET SDK | 10.0 | PluginBuilder, RecordDump |
| Mutagen.Bethesda.Fallout4 | 0.54.4 (NuGet) | Read `Fallout4.esm`, write the plugin |
| Caprica | 0.3.0 | Papyrus compiler (no Creation Kit needed) |
| Champollion | 1.3.2 | Decompile vanilla `.pex` to headers for the compiler |
| Mod Organizer 2 | 2.5.2 | Isolated test profile |

The Creation Kit is not used. The plugin is generated in code.

## Script headers

Caprica needs the base game's script sources to compile against. They are not redistributable and
are not here. Produce your own: unpack `Fallout4 - Misc.ba2`, decompile `Scripts/*.pex` with
Champollion into a folder, and point `FO4_SCRIPT_HEADERS` at it. Run Champollion one file at a time;
it crashed on bulk runs. Decompiled headers have no default arguments, so every native call in
`Director.psc` passes all arguments explicitly.

## Build

```bash
dotnet build tools/PluginBuilder -c Release
tools/PluginBuilder/bin/Release/net10.0/PluginBuilder.exe "<Fallout 4>/Data" build/CommonwealthChaosEngine.esp src/papyrus/CCE/Forms.psc
CAPRICA=<path>/Caprica.exe FO4_SCRIPT_HEADERS=<headers> bash scripts/compile.sh build/scripts
```

PluginBuilder resolves every vanilla form by EditorID from your installed `Fallout4.esm`, and
fails loudly if one is missing. `scripts/deploy-lab.sh` does all of this and copies the result into
the lab's mod folder; its default paths are the author's and are overridable by environment variable
(`CAPRICA`, `FO4_SCRIPT_HEADERS`, `FO4_DIR`).

Setting `CCE_LAB_AUTOTEST=1` when running PluginBuilder makes the plugin start the self-test on
load. Never ship a build made that way.

## Test lab

A portable Mod Organizer 2 instance with a profile that uses profile-local saves and INIs. The game
install and personal saves are never written to. `scripts/launch-lab.sh` starts the game through it.

## Adding an encounter

1. Add a `T_` constant, bump `ENC_TYPES`, add its name in `TypeName` and its tier in `TierOf`.
2. Add gates and weight in `TypeWeight`.
3. Add a recipe in `Setup`: `AddSide(...)` then `SpawnGroup(...)` per side.
4. Optional timed events go in `Beat`, keyed on the encounter's pulse count.

A new faction or creature is a `K_` constant, a row in PluginBuilder's form table and a case in
`KitForm`.

## Papyrus notes learned the hard way

- `State` is reserved; so is any identifier differing only in case from a script variable.
- Caprica needs a user-flags file (`scripts/fo4_flags.flg`).
- A RefCollectionAlias in a plugin is a collection entry *plus* a reference alias with the same ID.
