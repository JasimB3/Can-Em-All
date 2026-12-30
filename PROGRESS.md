## Encounter art and crate recovery

- Built procedural silhouettes for all 26 slime variants, stronger silhouettes for expedition guardians, and distinct models for all eight shared bosses. Existing imported starter models retain their paints and shapes.
- Themed expeditions and shared arenas with biome-specific machinery, perimeter scenery, control galleries, deck treatments, sector signage and a visible checkpoint/extraction arch. Expeditions still reuse one combat footprint across their encounters and keep the current spawn, party, objective and reward rules.
- Added themed attack coloring, faceted projectile treatments, bounded client-side bursts and a shield visual over the existing boss defense window. The existing warning and damage calculations remain authoritative.
- Reworked crate screen layering and the opening/denial/reveal flow. Added a fixture for compact and desktop layouts, rapid clicks, denial recovery, skip and final reward rendering with synthetic input.
- Rojo build, Luau compilation and regression fixtures passed. Studio MCP and the pasted brief were unavailable to this workspace. Play-mode appearance, imported assets and multiplayer performance still need verification in Studio.

## UI organization and visual quality pass

- Grouped the regular skill tree into four progression areas. Active abilities have individually bounded paths and a slot-capacity panel. Related prerequisites use short links and distant prerequisites show a cross-branch marker. Category shortcuts animate to a readable view. The full-screen tree hides the equipment and ability hotbars.
- Replaced the Facility Console's button grid with four grouped feature sections. Detail pages use dedicated headings, a back action, grouped cards, shipment and ascension progress, and related actions. Prestige continues using the existing server endpoint and has its own upgrade cards and return navigation.
- Organized pets into Pets, Evolution, and Crates. Added equipped and favorite filters, improved previews and detail states, and capped the rendered pet page. Mobile switches between list and detail so cards can use the full width.
- Crate preview shows the earned quantity and six weighted reward previews. Reveals retain the server-selected winner, with a centered marker, skip, and rarity feedback.
- Rojo, Luau compilation, and offline fixtures passed. Desktop and mobile layout previews are provided separately. Studio-native captures and Play-mode verification remain open.

## Skill tree and equipment locker

- Replaced the stretched regular skill tree with branch clusters calculated from the existing prerequisite graph. Nodes use icon shapes, state outlines, readable price labels, a local opening zoom, search, branch cycling, and direct links to Prestige and Ascension. Cross-branch prerequisites are marked on the node and listed in its details. Confirmed purchases pulse the node and links and respect reduced effects.
- Added 80 regular progression nodes, including five supporting nodes per active ability, a third ability slot, pet specialization and evolution, expeditions, bosses, production, resource collection, and order upgrades. Added three Prestige perks, three Ascension perks, and three research projects. Ability upgrades feed actual cooldown, recharge, duration, damage, range, movement or temporary factory stats. Pet progression can add two slots and two evolution stages.
- Added the equipment locker, persistent two-weapon loadout, vacuum slot, and custom hotbar. Existing profiles start with Sword and Vacuum and preserve all purchased licenses. The server limits Tool replication to the loadout. Slot assignment is restricted during combat. Mastery tracks confirmed damage hits. Inventory lists the existing resource counts, earned crates, ability ownership, and earned currencies.
- Parallel shipments can consume finished cans on either lane without also selling them. An order moves into the remaining slot when the first completes.
- Added offline checks for 212 node positions, charge sequencing, loadout save validation, and parallel shipment routing. Layout previews were rendered at 1920×1080 from the graph geometry and representative locker state. Studio-native captures and Play mode verification for mouse, mobile, controller, tool switching, and menu layouts remain open. The Prestige and Ascension trees still use their dedicated panels.

## Expeditions, production orders, elite slimes, and active abilities

- Added solo and up-to-four-player expeditions with five, six, and eight sequential rooms, regional encounters, timed survival, hazard crossings, elite hunts, minibosses, and extraction. Rooms reuse one staging arena per run. Floor and walls use the current facility palette. Party entry closes after the first room, and the host leads extraction. Completed rooms pay partial tokens on withdrawal or failure.
- Added saved expedition records, tokens, fragments, challenge clears, shipment mastery, and equipped abilities inside the existing journey save. Existing saves receive defaults. Factory orders consume exact can variants at dispatch on either production lane, pay once, and leave overflow for normal sales.
- Added twelve elite modifiers with visible names and outlines, fragment rewards, and bounded Armored or Phasewalking combinations with Stormbound. Added ten active abilities, one cooldown upgrade per ability, a second slot, four permanent perks, and skill nodes gated by expedition, challenge, research, and shipment progress.
- Shared bosses support three difficulties. Hard uses shorter timing and earlier combinations. Nightmare adds follow-up patterns. Per-boss clears gate entry and Nightmare earns separate crates. Added expedition Scout crate families and a guaranteed token exchange.
- Facility Console now includes expedition, order, ability, and boss screens. The regular tree has search, branch navigation, state-colored connections, and purchase feedback. Common panel styling was applied to several HUD menus.
- Remaining scope includes bespoke room geometries, encounter layouts for larger groups, broader prestige and ascension trees, full UI redesign coverage, and Studio multiplayer and device verification. Time Distortion currently affects eligible slimes instead of projectiles. Expedition guardians reuse elite slime behavior with a phase attack. Final economy tuning remains open.

## Slime imports and combat overhaul

- Preserved all four supplied Blender files. Added single-mesh textured FBXs for Common, Fast, Heavy, and Rare. Rare retains the wings and star, with a 9,658 triangle export. Studio import and asset assignment remain required.
- Added signature attacks for all 26 slimes and phase kits for all eight bosses. Warnings and damage use shared server geometry. Preserved contribution, reward, and damage budget logic. Added authorized encounter testing commands.
- The [combat catalog](COMBAT_CATALOG.md) documents every attack, Studio setup, and the manual multiplayer and performance checks.

## Max prestige testing command

Added `!maxprestige` and `/maxprestige` through the existing authorized test-command handlers. Sets the caller to the configured maximum and awards only the credits for skipped levels. Repeated calls grant no extra credits. Existing factory state and purchased perks persist. Requires Studio or an allowlisted test place. Production and encounter fixtures and Rojo build passed. Live Studio chat verification remains open.

## Facility progression, ascension, and factory journey

- Added five playable facility profiles. The personal plot switches between the starter facility, Frozen Facility, Volcanic Foundry, Mutant Laboratory, and Orbital Facility. First visits require Prestige 0–4. Discovered facilities stay unlocked through resets. Each profile reuses the same plot, machinery, safety boundaries, and production state. The new profiles add procedural equipment accents and palettes.
- Added 20 regional slimes and their ordinary and shiny product IDs. Cooling, burns, toxic zones, explosions, shields, healing, splitting, blinking, and gravity attacks share the existing creature update and telegraph systems. Manual and automated lanes preserve crystal origin and shiny status through sale. Regional cans use the existing mesh and color fallback.
- Expanded the shared coordinator to eight bosses and added eight regional wave events. Regional slime encounters and bosses award their own crate families using the existing pet inventory, rarity, evolution, and collection flow. Regional wave spawning checks the participant's current facility.
- Added five biome or ascension gated regular upgrades, seven prestige perks, six ascension perks, eight contracts, five crystal-funded research projects, four specializations plus Balanced, two achievements, and a skippable eight-stage tutorial. The Factory Journey console covers facility travel, research, contracts, specialization, ascension, training, and spare-particle, damage-number, pet, crate-reveal, and volume settings.
- Profiles write v5 and open v1–4 saves. Regular prestige preserves journey progress. Ascension uses the existing fenced save-and-rejoin transaction, resets regular progression and prestige, and carries over pets, collection, contracts, tokens, settings, facility access, and ascension rewards. Any allowlisted published admin test place now saves under its own scope. The added admin commands use existing server-side UserId authorization.
- Rojo build, Luau compilation, production, encounters, survival, and machine asset fixtures passed. New regression coverage includes mixed regional sale identity and payout, gated upgrades, exact research inputs, contract claiming, fenced ascension through a lost acknowledgement, v4 migration, and test-place isolation.
- Studio verification remains open for terminal placement, travel during concurrent production, input and readability on smaller screens, regional telegraphs, repeated resets against DataStore, and multiplayer load. Functional work still open includes distinct regional recipes or production mechanics, repeatable contracts, deeper skill trees, weapon mastery, and optional fuller onboarding. Regional can label art, bespoke visual effects, and final balancing are deferred.

## Shared bosses, server events and admin testing

- Added a shared industrial arena, registration, capped server-side boss damage, personal contribution and payouts, four bosses with phased abilities, and a token exchange. Boss balance starts at 37 sustained DPS for a beginner and adds progression scaling up to 104 DPS. The opening damage reserve gives slower players time to contribute. Boss crates add four pet families.
- Added Containment Breach, Golden Rush, Shiny Outbreak, Giant Invasion, Factory Frenzy, Slime Swarm and Boss Invasion. One coordinator owns scheduling and mutual exclusion. Wave enemies and event modifiers clean up on exit. Factory Frenzy uses capped per-player contributions and a 72% cooperative goal.
- Added authorized boss, event and pet testing commands and help. Forced rewards and grants require Studio or a configured test place. Profiles now write version 4 and read versions 1 through 3. Tokens and boss collections survive prestige.
- Rojo, Luau compilation and offline encounter, production, survival, machine asset and visual fixtures passed. Live Studio verification is still needed for multiplayer timing, boss and event visuals, chat on the experience's settings and DataStore. Separate evolution-material and prestige-currency boss rewards remain deferred.

## Studio rare slime command

Added `/rareslime` to spawn the normal crate encounter immediately on the caller’s plot in Studio. The Rojo build, Luau compilation and production fixture passed. Live Studio chat verification remains open.

## Conveyor and pet system

- Anchored the discharge drum's visual rotation to its mesh center on local Z at the existing belt speed. The other rollers keep their authored pivots.
- Added arena-active encounter time, tier-matched rare slimes, owner-only crate rewards, six rarity pools, persistent loadouts and buffs, and three protected evolution stages. Evolution combines unlocked, unequipped pets of the same tier, rarity and level. Locks and favorites apply to the whole duplicate stack.
- Added the pet inventory, local followers, procedural accessories, and a crate reveal with server-selected rewards, odds, a center marker and a skip button. Collection entries persist after evolution and prestige. Optional named audio slots are `PetCrateTick` and `PetReveal<Rarity>`. The reveal uses the existing sale cue when available.
- Profile version 3 preserves pets and continues reading versions 1 and 2. A prestige reset retains the pet record. The production fixture covers earned crates, repeated redemption, buff calculations, evolution constraints and save validation.
- Rojo, Luau compilation, production, survival and machine asset fixtures passed. Studio verification remains open for roller clipping, visual reveals on mobile, followers, the full encounter flow and live saves. Studio can shorten `EncounterSeconds` in the pet catalog for isolated tests. Boss bonuses, a separate production-efficiency stat, and a pet-based chance to convert ordinary crystals to shiny cans remain deferred.

## Small UI follow-up

Collection, Prestige and Skill Tree now close each other when switching panels. The HUD and mobile dodge button show cooldown feedback from the server. Rojo build, Luau compilation and the survival and production fixtures passed. Escape and gamepad B close the active panel. Rojo and Luau checks passed for this follow-up. Studio input and UI appearance remain unverified.

## Extended development session

### Phase 1 · Factory completion

- Enabled the existing CF04 and CF05 model loaders in published servers. Missing or invalid assets use the existing geometry. ManualAssets imports, texture permissions and alignment require a Studio and published-server check.
- Snapshots include manual and field vacuum claims in transit without changing the live inventory. Existing save shapes and variant IDs remain compatible.
- Added local belt, roller, press and turret motion, processor status lamps, a hopper fill gauge and procedural dispatch and sale scanner details. The turret uses a separated procedural head and base.
- Rojo build and Luau compilation passed. The production fixture checks repeat snapshots during suction, parcel reservations, variants and sales on two lanes. A model-loader fixture verified simulated non-Studio loading, the conveyor deck fit, processor origin, texture preservation and missing-template fallbacks. Live visual alignment and published asset access remain open.

### Phases 2–5 · Survival, combat and progression

- Added server-owned health, delayed regeneration, safe arena boundaries, protection windows and damage knockback. The existing respawn flow keeps the wallet and plot active. Five hostile attack patterns and the golden slime's evasion run through the existing creature simulation. Concurrent telegraphs are capped per plot.
- Added dodge, attack anticipation, damage numbers, and player health and damage feedback. Retained the existing slime movement and death animation, hit health bar, and weapon FX. The ranged slime shot travels toward the warned location and resolves damage at that location.
- Added 47 ranked upgrades and three other upgrades across the current branches. Rank IDs use the existing purchased-upgrade save format. The interface displays rank and next-rank information, costs, requirements and maxed ranks. Pets and Bosses branches await gameplay consumers.

### Phases 6–8 · Shiny production, collections and prestige

- Added shiny resource IDs through the complete production chain. The shiny press increases processing speed for shiny inputs. It does not reroll ordinary inputs or saved cans.
- Added persistent slime and can discovery categories, completion, and one-time milestone rewards. Saves accept version 1 records and write version 2. Version 2 server rollbacks require a compatible reader.
- Added confirmed prestige resets and two permanent perks. The existing leased final-save transaction writes the reset and credit together. Rejoin after the save result to start a clean plot. Collections and claimed rewards survive prestige.
- Offline fixtures passed for both production lanes, vacuum claims during snapshots, shiny payout, one-time collection rewards, ranked purchases, and a committed prestige write with a lost acknowledgement. Survival checks covered warning and avoidance, safe zones, protection, dodge limits, regeneration and rank-derived stats. Studio GUI interaction, crowd performance, actual asset import and live DataStore behavior remain unverified.
- Next, verify the manual and both automatic lines with CF04 and CF05 imported, cash out regular and shiny cans, test a two-player arena and mobile controls, and confirm a prestige reset in the separate Studio DataStore scope. Pets, shared bosses and mastery remain the next phases after those checks.

## Factory asset-detail batch

Added tank housings, supports, static bubbles, pressure displays and controls; added screen artwork to consoles, fan blades, vent fasteners, rack bracing, a workbench drawer, window sills, door motors, column plinths and beam flanges. Added a containment safety sign. The existing layout test reports 1,156 static parts and four local lights per plot with sampled arena and production routes clear. Rojo build, Luau compilation, variant-flow and visual-polish fixtures passed. Live Studio appearance, sign readability, visitor navigation, and multiplayer profiling remain pending.

## Reusable industrial detail pass

Added reusable pipe flanges, valves, brackets, fasteners, handles and control panels. Applied them to the existing tanks, pipework, compressor, electrical cabinet, consoles and workbench, and added two upper service vents. Rojo build and Luau compilation passed. Geometry checks report 1,024 static parts and four lights per plot, with sampled arena, routes and production footprints clear. Studio visual and multiplayer performance checks remain pending.

## Factory overlap cleanup

Moved the compressor away from the front column, relocated the rear fans and emergency button clear of the columns and containment tank, moved the extinguisher clear of its column, and shortened the dispatch surround to clear the conveyor. Removed repetitive conveyor and sell-zone billboards and limited owner-label range. Slightly lifted ambient lighting. A layout check tested selected prop intersections and the manual and two automatic machine footprints, including non-colliding decorations. Rojo build and Luau compilation passed. Final Roblox Studio visual and multiplayer checks remain pending.

## Factory machinery and dispatch dressing

Added reusable decorative storage shelves, packages and pallets, a pallet jack, compressor, transformer, workbench, controls, wall fans, filtration, emergency stations, hose reel, packing arm, ceiling fan, dispatch gantry, and raised side-bay shutters. Added a third containment vessel. All dressing is static and non-colliding. Geometry checks cover arena and access routes and report 974 parts and four local lights per plot. Rojo build and Luau compilation passed. Roblox Studio visual, selling, visitor access and multiplayer performance tests remain pending.

## Connected factory detail pass

Added containment service vessels and feed lines, overhead cable trays, upper-wall frames, door actuators and indicators, observation controls and bracing, floor drainage and maintenance hatches. Relocated the sorting and observation signs and connected supply pipes to the walls. Geometry checks report 787 parts and four local lights per plot, with the arena and machine routes clear. Rojo build and Luau compilation passed. Blender previews were inspected; live Studio inspection, sign readability, gameplay and multiplayer profiling remain outstanding.

## Factory architecture revision

Deepened wall panels, added a service spine and framed utility panels, reinforced columns and containment door frames, and reduced lighting intensity. Floor seams now form a tighter grid. A scripted geometry check verified the arena, entrances and machine lanes remain clear with 621 static parts and four lights per plot. Rojo build passed. Roblox Studio appearance and multiplayer performance still require testing.

## Factory environment detail pass

Added raised wall panels and trim, heavier columns and doors, enclosed alternating skylights, overhead ductwork, perimeter equipment, arena safety markings, and warmer flooring. Rojo build passed. Studio visual and multiplayer testing remain pending.

# Progress

## Milestone 1

- Implemented first-person camera lock, the rectangular test arena, automatic creature spawning and wandering, and configurable creature stats.
- Implemented a hotbar melee tool with a first-person reticle and server-authoritative hits, health, and despawning.
- Added Rojo project mappings and contributor documentation.
- Added a welded placeholder sword with a local swing, a temporary health bar for the last creature hit, and server-side fleeing after surviving hits.

## Milestone 2

- Added persistent-on-ground creature drops, hold-to-vacuum suction, server-side collection limits, and a storage and money HUD.
- Added a shared processor, individual cans on a conveyor, a selling zone, and owner-specific payouts. All balances are scoped to the current server session.
- Extended the Studio checklist to cover the factory loop, capacity, simultaneous claims, and multiplayer sale ownership.

## Milestone 3

- Moved the balance HUD into a top-level `StarterGui` ScreenGui. Both counters render independently of the skill tree and read server-replicated values.
- Added a full-screen, pannable and zoomable tree with 25 nodes across Combat, Vacuum, Creatures, Factory, and Economy. Updated the Studio checklist for HUD visibility, purchase states, currency deduction, and upgrade effects.
- Added server-validated purchases, prerequisite checks, and personal and shared modifiers. Purchases remain session-only.

## HUD and deposit repair

- The replicated client script explicitly runs on the client and creates the HUD in the local player's `PlayerGui`. The tree mounts on demand from **K** or the HUD button.
- The processor has a visible blue intake. Its native prompt and the client keyboard fallback use the same server validation and cooldown. The HUD reports the result of a deposit attempt.
- Luau checks with Roblox API stubs verified HUD initialization, keyboard launch, tree mounting and node states, rejected and successful deposits, duplicate input handling, and sale payout. Rojo verifies the built client script's RunContext. Live Studio verification remains pending.

## Milestone 4

- Added eight configurable weapons across melee, projectile, hitscan, area, and continuous modes. Added skill-tree unlocks, Backpack switching, recoil and swing animations, sound hooks, and cartoon combat effects.
- Added six creature variants with individual stats, spawn weights, and resource yields. Skill purchases unlock shared variants and can increase rare and golden weights without per-creature timers.
- Rojo 7.7.1 builds the place and all Luau source compiles. Simulations with Roblox API stubs covered all eight attack behaviors, splash cover, hold release and expiry, all six creature variants, 300 creature bounds, all 38 skill purchases, and vacuum, processor, and currency regressions. An end-to-end golden kill with a drop bonus yielded 13 resources and paid $65 after vacuum collection, deposit, processing, and sales. Studio checks for the new models, visuals, and multiplayer replication remain pending.
- The player confirmed the HUD, skill tree, processor, and two upgrades worked in the preceding build.

## Milestone 5

- Added Studio-only Max buttons for each skill branch, and an Automation branch with nine nodes that unlock or improve turrets, field vacuums, transport, and two independent processing lines.
- Added physical resource parcels, bounded hopper and in-transit storage, placeholder workshop models, and per-player rates for pickups, output, and sales. The manual factory and workshop use the same processing and payout logic.
- Reviewed ownership, duplicate processing, connection cleanup, and repeated scans. Each transport reserves capacity once, each can pays once, one shared server update advances the machines, and workshop departure restores incomplete pickups and releases the plot.
- Rojo 7.7.1 builds. Luau simulations with Roblox API stubs cover independent Studio branch grants, staged automation, solid cover, exclusive claims, queue capacity, parallel lines, manual deposits, exact payouts, rate samples, and workshop cleanup. Live Studio visuals and multiplayer profiling remain pending.

## Milestone 6

- Added spawn and ownership for individual plots with independent creatures, vacuum pickups, manual processors, automation, and payouts. Visitors can observe without using the owner’s gameplay systems or blocking them through avatar collisions.
- Added versioned DataStore profiles, fenced session leases, staggered autosaves, retry handling, final saves, and shutdown handling. Saves restore the wallet, storage, upgrades and derived unlocks, and accepted factory work. Default Studio Play uses memory, and persistent Studio tests use a separate scope.
- Tested two-owner routing and isolation, capacity, slot reuse, respawn, automated and manual production, work reloading without duplicate sales, failed loads, version rejection, competing leases, ambiguous writes, and shutdown with Roblox API stubs. Live multiplayer and DataStore API checks remain pending in Studio.

## Studio persistence repair

- Published Studio sessions now use the isolated `studio-test` DataStore by default. Unpublished places and explicitly disabled Studio persistence use memory and emit a reset warning.
- Server Output reports the store and universe, stable player key, loaded and saved balances and upgrade count, retries, lock acquisition and release, and shutdown save timeouts.

## Conveyor visual integration test

- Preserved the original CF-04 Blender source, generator, textures, and three renders. Exported a Roblox FBX with two stationary assemblies, one rubber belt, and 13 independently pivoted drums and rollers.
- Verified the FBX in a fresh Blender import. The Studio-only Command Bar helper and import guide keep the existing collision and can path during the visual preview. The asset has not been previewed in Roblox Studio.

## Packager visual pass

- Replaced the flat processor silhouette with a configurable hopper-style packager built
  from lightweight Roblox primitives: raised hopper and rim, four support legs, discharge
  chute, and a side motor. The original processor collider, blue intake prompt, queue,
  conveyor, and server-authoritative deposit path are unchanged.
- Packager dimensions and colors live in `src/server/Config/Factory.luau`; automatic
  processing lines use the same visual constructor. Studio visual verification remains
  pending.

## Sourced asset pass

- Prepared 15 third-party models for Roblox, including one creature mesh for all six
  variants. The integration retains existing physics parts and uses the sourced art when
  matching MeshParts are installed in the saved place.
- Prepared optional UI, textures, audio and particles with configurable Roblox asset IDs.
  Source licenses, credits and the combined Studio test list are in
  [the asset manifest](assets/ASSET_MANIFEST.md).
- Blender re-imported all 15 FBXs and reported the intended dimensions. Luau compilation
  and Rojo 7.7.1 build passed. Studio uploads and live checks remain pending.

## Projectile and slime visual pass

- Added barrel attachments for the pistol, shotgun, machine gun, rocket launcher and
  laser cannon. Client effects draw from the visible muzzle. Server raycasts and
  projectile simulation still use their original logic. The shotgun sends the endpoints
  of all its actual pellet rays in one effect event.
- Replaced glowing projectile blocks with thin moving tracers, a rocket and short
  exhaust trail, and a continuous two-width cyan laser. The laser's reusable visual
  follows the equipped gun's muzzle and expires when firing stops.
- Added distance-aware client slime motion and hit/death feedback. The nearest 96
  slimes get animated meshes, with close updates every frame and farther updates at
  24 or 10 Hz. Far slimes keep their replicated visuals. One emitter serves nearby
  Golden slimes. Creature movement and damage still use the server proxies.
- Luau compilation and the Rojo 7.7.1 build passed. A Lune harness stepped 300
  simulated slimes for 180 frames and checked the visual cap, ground clearance and
  removal cleanup. It also checked all five weapon paths for visual muzzle data,
  unchanged logical origins, pellet spread, and client projectile and laser cleanup.
  The harness uses simulated scene objects, so Roblox rendering and frame time
  still need a live Studio session.

## Arcade projectile tuning

- Increased pistol, shotgun and machine-gun tracer thickness to 0.14, 0.12 and
  0.16 studs. Short-lived trails and a quick fade improve visibility while
  leaving projectile speeds and raycasts unchanged.
- Replaced the rocket visual with a client-only model. Its body is 0.40 studs
  across and 1.20 studs long, with a red nose, yellow band, four fins, orange
  exhaust and a fading smoke trail. Impacts add a bounded round flash and
  bursts of sparks and smoke.
- The laser pulses around a 0.175-stud white-cyan core and 0.40-stud cyan
  outer beam. Hits add cyan sparks. The existing barrel attachments still
  supply the visual origins.
- The simulated harness checked muzzle starts, dimensions, pellet count,
  rocket orientation and movement, explosion particles, the laser pulse and
  cleanup. Luau compilation and the Rojo build passed. The saved Studio place
  and live first-person verification were unavailable in this workspace.

## Slime soda and muzzle calibration

- Added six slime soda wraps, aluminum finishes and a low-poly pull tab on the
  existing can mesh. The six renders and existing-conveyor lineup are under
  `assets/rendered_previews/`. Existing can dimensions and conveyor movement
  are retained.
- Tracked creature variants from crystal piles through manual or automatic
  pickup, storage, parcels, processing and finished cans. Saved type counts are
  validated against the existing totals. Count-only saves migrate to Common.
  No changes to processing time, capacity, throughput or sale value.
- Moved machine-gun and laser attachments to the opposite local end, using the
  measured barrel center heights. Added optional Studio-only muzzle dots and a
  per-import reference override. Live alignment confirmation is still pending.
- The simulated harness passed older save migration, mixed crystals, interrupted
  pickup return, labeled manual can sales and automatic parcel/in-transit
  accounting. Studio import and gameplay checks remain pending.

## Main factory environment

- The plot exterior now builds as a modular production hall with green and orange
  walls, cream trim, rounded entrances, loading aisles, windows and vents. Overhead
  supply mains, skylights and industrial fixtures give the factory its silhouette.
  A raised observation walk, stairs, handrails and planters sit outside the sorting
  court. Native materials replace the optional realistic floor maps in this hall.
- The arena, spawn, machine and revenue positions use their existing offsets.
  A static layout harness checked the central and side entrances, the full floor
  footprint of the arena and clearances at the manual and both automated lines.
  The default hall uses 381 static parts and four shadow-free lights. Run the
  normal Studio gameplay smoke test after syncing to check camera comfort and
  performance with several plots active.

## CF-05 industrial processor replacement

- Generated a Blender replacement with an open orange steel hopper, teal ground-to-frame
  supports, mounting plates and bolts, diagonal braces, enclosed processing chamber,
  internal rollers, motor, and a direct output chute. Three preview renders and an FBX
  export are stored under `assets/` alongside the editable `.blend` and generator script.
- Added a Studio-only visual attachment using `CF05_Industrial_Processor_Hopper` from
  `ServerStorage.ManualAssets`. The existing processor body is now an invisible hitbox;
  deposits, queues, upgrades, production, and conveyor movement remain unchanged. The
  primitive packager remains a safe fallback until the imported model is present.
- Corrected the import integration after the first Studio check: the attachment applies
  the Z-up-to-Y-up rotation, preserves the floor origin and +X discharge alignment, and
  recolors imported MeshParts by component name when FBX material colors arrive gray.
  Blender rotation/scale transforms are now applied before saving the source and export.

## Verification

- Milestone 3 builds with Rojo 7.7.1 and compiles with the standalone Luau compiler. A simulation with Roblox API stubs exercised all 25 purchases, prerequisite and funds checks, duplicate and malformed requests, upgraded collection and processing, sale bonuses, and shared modifier fallback after disconnect. A client startup check also verified that both HUD counters update before the tree remote is available. A melee simulation exercised upgraded damage, range, and cooldown. In-Studio HUD visibility, mouse capture, and graph interaction still require a visual smoke test.

- Milestone 2 builds with Rojo 7.7.1 and compiles with the standalone Luau compiler. A standalone simulation with Roblox API stubs passed simultaneous claims, stack handling, storage capacity, interrupted suction, deposit validation, conveyor travel, owner-specific payouts, and disconnect cleanup. The existing melee simulation also passed. Studio playtesting remains pending.

- Rojo 7.7.1 builds and serves the place. The built file was checked for the camera mode, script placement, tool, and remote. All Luau source files compile with the standalone Luau compiler.
- The combat update builds in Rojo and compiles in Luau. The built place contains the sword welds and hit feedback remote. A standalone simulation check with Roblox API stubs covered damage, flee speed and direction, boundary reflection, timer refresh and expiry, and lethal removal.
- Studio playtesting and multi-client profiling remain pending. The README includes the smoke test and a 300-creature load check.

- The melee repair sends attacks independently of the local animation, animates the equipped hand joint, and corrects for the first-person camera offset. A standalone check with Roblox API stubs covered direct and assisted hits, cooldown, hit feedback, cover, and reach. Studio verification of input, animation, and the health bar remains pending.
