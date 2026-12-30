# Creature Factory project status

This handoff covers `main` through gameplay commit `81f5a0d` in `JasimB3/Can-Em-All`. It is based on the committed source, asset manifest, fixtures, and development log. The fresh checkout was clean before this documentation update. A separate local checkout and any unsaved or unpublished Studio work were outside this session's visibility. Check both before syncing to the live place.

## Game and architecture

Creature Factory is a first-person Roblox incremental factory game. Players fight slimes in their own arena, vacuum crystal drops, feed the processor, sell cans, and reinvest in combat, vacuum, production, and automation. Players can visit neighboring plots, while combat, pickups, production, and payouts are owner-scoped. Progression adds tougher creatures and facilities, pets, active abilities, expeditions, and shared encounters. Production aisles serve as safe areas.

| System | Current behavior and source |
| --- | --- |
| Place and startup | [default.project.json](default.project.json) maps `src/server` to `ServerScriptService.FactoryServer`, shared modules and client packages to `ReplicatedStorage`, character scripts to `StarterCharacterScripts`, and Sword and Vacuum templates to `StarterPack`. It sets first-person camera. `src/server/Main.server.luau` wires services and remote handlers. `FactoryHUD` and `Weapons` run with Client RunContext via their metadata. |
| Plots and factory | `src/server/FactoryPlots.luau`, `PlotAccess.luau`, `Arena.luau`, and `FactoryEnvironment.luau` build and isolate per-player plots under `Workspace.Factories`. `VacuumService`, `ResourceDrops`, `FactoryLine`, `AutomationService`, and `ProductionStats` handle exclusive suction claims, manual and automatic lines, turret, field vacuum, transport, and rate samples. Normal, shiny, and regional IDs persist through production. Parallel orders take exact can variants at dispatch and pay once. Overflow sells normally. |
| Combat and survival | `CreatureService`, `WeaponService`, `WeaponInventory`, `CombatCast`, `CombatPatterns`, and `SurvivalService` own targeting, damage, movement, telegraphs, dodge, and health. Sword and Vacuum are the initial loadout. Licenses unlock melee, projectile, splash, hitscan, and beam weapons. Players assign two weapon slots and a vacuum slot in a persistent locker. Confirmed hits track mastery. Spawn and attack tuning lives in `src/server/Config/`. |
| Progression and saves | `UpgradeService`, `ProgressionService`, `PrestigeService`, `CollectionIndex`, `ProfileService`, and `ProfileSchema` handle ranked skills, collections and claims, contracts, research, specializations, tutorial, settings, resets, and persistence. Prestige unlocks the Frozen, Volcanic, Mutant, and Orbital facilities. Travel preserves queues. Prestige and ascension use a fenced save-and-rejoin flow with distinct carryover rules. Schema 5 reads versions 1–4. Live enemies and unclaimed ground drops reset on rejoin. |
| Pets, encounters, and abilities | `PetService` and `PetData` handle earned crates, weighted server-selected rewards, equipment, buffs, favorites, locks, and evolution. `SharedBoss`, `WorldEvents`, and `EncounterCommands` coordinate opt-in bosses, events, contribution limits, rewards, and validated test commands. `ExpeditionService` runs solo or up-to-four-player sequences with elite modifiers and extraction. `ActiveAbilities` supports ten abilities and unlockable slots. Shared catalogs in `src/shared/` define encounter, economy, equipment, and progression data. |
| Client | `src/client/FactoryHUD/` contains the HUD, skill tree, Journey/Facility Console, Collection, Prestige, inventory and custom hotbar, pet screens and followers, and encounter feedback. `src/client/Weapons/` owns input and combat presentation. Keep server authority over damage, purchases, crate results, grants, and progression. |

Recent changes reduced arena population and refill speed, synchronized boss jumps and minion pursuit, extended expeditions and progression, and reorganized skill, facility, and pet interfaces. The latest gameplay commit added procedural silhouettes for 26 slime variants and eight shared bosses, facility-themed encounter staging and attack effects, and crate screen layering and denial recovery. The server continues to define warning and damage geometry and chooses each crate reward. See the top of [PROGRESS.md](PROGRESS.md) for the detailed changes and [COMBAT_CATALOG.md](COMBAT_CATALOG.md) for attack patterns.

## Art and assets

- Use the industrial containment-factory look from `FactoryEnvironment`, `FactoryKit`, and `FactoryProps`. Preserve open factory lanes, readable safety markings, non-colliding dressing, and strong slime silhouettes. Regional encounters use distinct facility palettes, machinery, signage, and checkpoint arches. Keep attack warnings readable at gameplay distance and keep client effects bounded.
- [Asset manifest](assets/ASSET_MANIFEST.md) tracks licensing, provenance, names, and integration. `assets/source_models/` contains editable Blender files, including Common, Fast, Heavy, and Rare slime sources. `assets/exports/` holds FBXs and their texture atlases under `textures/`. `assets/sourced/` holds source packs, `assets/rendered_previews/` holds renders, and `assets/import_batch/` holds audio and UI images. `assets/blender_scripts/` and `assets/studio_tools/` contain asset preparation and optional Studio helpers.
- Optional Studio mesh templates live under `ServerStorage.ManualAssets`, including `CF04_Conveyor`, `CF05_Industrial_Processor_Hopper`, and the documented slime and tool imports. `src/server/SourcedVisuals.luau`, `CreatureArt.luau`, and `EncounterArt.luau` resolve models and fallbacks. Optional UI, sprite, and audio instances go in `ReplicatedStorage.PresentationAssets` using names from `src/shared/PresentationAssets.luau`. Production uses procedural visuals when supported templates are missing. Check actual mesh and texture permissions under the experience owner.
- Follow [assets/README.md](assets/README.md) for conveyor and hopper import names, axes, pivots, map assignments, and Blender verification. Preserve CF04's separate rollers and drums. Regional cans currently reuse existing meshes with color fallback. Keep source models, exports, texture maps, and licensing records together when authoring new assets.

## Local workflow and commands

1. In the local repository, inspect `git status --short --branch`, `git diff`, and `git diff --cached`. Compare the intended Studio place with the branch and protect any unsaved edits or manual assets.
2. Install Rojo 7.7.1 with `aftman install` and install the Studio plugin with `rojo plugin install` if needed. Install the standalone Lune CLI for the fixtures.
3. Build a local place and serve the source. Open the generated place for an isolated smoke test, or connect the intended existing test place in Edit mode to retain its manual imports. In the Rojo plugin connect to `localhost:34872`. Stop and restart Play after syncing code, especially cached configuration and modules.

```sh
aftman install
rojo build -o CreatureFactory.rbxlx
rojo serve
```

4. In local Codex, use the Roblox Studio MCP tools to list open instances and select the intended place if required by the tool. Inspect `Workspace`, the asset folders, and the Output or console when available. In Play server view, inspect `Workspace.Factories.Factory_<UserId>` for spawned plots and creatures. Capture relevant warnings and reproduce issues in Play. Use Rojo for source sync and Git for reviewed changes. Inspecting an instance does not save, publish, or establish what exists in a different Studio session.
5. Run the offline suite from the repository root. These fixtures use stand-ins for Roblox behavior. When the standalone Luau compiler is installed, the final command optionally checks source syntax.

```sh
for fixture in tests/*.luau; do
  lune run "$fixture" || exit 1
done
find src -type f -name '*.luau' -exec luau-compile --null {} +
```

The seven fixtures cover encounters and commands, expeditions, machine asset loading, pet crates, production and save paths, progression UI, and survival. See [README.md](README.md) for controls and smoke tests. Use current source configs for expected counts, timing, and tuning. Unpublished local files use in-memory profiles. For live saves, use a published test experience with Studio API access and confirm the configured scope and player key in server Output. Use `!adminhelp` to discover authorized encounter commands. Immediate grants and forced reward commands belong in Studio or an allowlisted test place.

## Verification and open work

- **Previously recorded.** [PROGRESS.md](PROGRESS.md) reports a passing Rojo build, Luau compilation, and offline regression fixtures for the latest gameplay revision. Earlier entries record Blender re-import checks and offline layout previews. Crate tests use synthetic inputs for desktop and compact layouts, rapid clicks, denial, skip, and reward display.
- **Rerun for this handoff.** Rojo 7.7.1 built the place. On Lune 0.10.4, `expeditions`, `machine_assets`, `production`, `progression_ui`, and `survival` passed. `encounters` stopped on a nil call to `CFrame.lookAlong` at `src/server/CreatureArt.luau:110`. `pet_crates` stopped at `tests/pet_crates.luau:121` with `Missing button Pets`. Investigate offline runtime and fixture compatibility and confirm the affected flows in Studio. The rerun did not include standalone Luau compilation.
- **Studio verification pending.** Live Play, actual imports and permissions, UI and input on desktop, mobile and gamepad, multiplayer replication and performance, chat commands, and persistent DataStore behavior have no confirmed pass for this revision in the available handoff records. Runtime behavior described above comes from the implementation and should be confirmed in Studio.
- **Known issue and incomplete features.** The asset manifest records reported CF05 seam gaps that still need reproduction. Crate layering and denial recovery have a source fix and fixture coverage, with runtime confirmation pending. Expedition rooms reuse a combat footprint, and guardians reuse elite behavior with a phase attack. Time Distortion affects eligible slimes and has no projectile effect. Bespoke rooms, larger-group layouts, distinct regional production recipes and labels, deeper prestige and ascension progression, and final economy tuning remain open.

## Recommended development order

1. Establish a Studio baseline with the local MCP connection. Verify intended place identity, runtime paths, asset template names and permissions, import fallbacks, belt alignment, CF05 seams, and the complete fight → vacuum → process → sell loop.
2. Exercise the latest changes. Check crate open, denial, rapid clicks, skip, and reward display. Verify skill, facility, locker, and pet UI across viewport sizes and input devices. Confirm boss and slime telegraphs match the areas that deal damage.
3. Run a two-client test for plot isolation, parallel orders and payout, facility travel with work queued, party expeditions, boss and event rewards, and cleanup. Profile crowded arenas and replicated effects.
4. Verify rejoin, leased saves, and both reset flows in the isolated DataStore scope. Confirm progression and unfinished work follow the documented carryover rules before tuning economy or expanding content.
