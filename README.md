# Creature Factory

A Luau and Rojo prototype for a Roblox incremental factory game. The test place uses Roblox's standard character with a custom equipment locker and hotbar.

## Launch with Rojo and Roblox Studio

1. Clone the repository or extract the source ZIP. Install Roblox Studio, [Rojo 7.7.1](https://github.com/rojo-rbx/rojo/releases/tag/v7.7.1), and the Rojo Studio plugin. With [Aftman](https://github.com/LPGhatguy/aftman) installed, run `aftman install` in the project folder to install the pinned CLI. If needed, run `rojo plugin install` and restart Studio.
2. From the folder containing `default.project.json`, build and serve the place:

   ```sh
   rojo build -o CreatureFactory.rbxlx
   rojo serve
   ```

3. Open the generated `CreatureFactory.rbxlx` in Studio. In the **Plugins** tab, open Rojo and connect to `localhost:34872`. Keep the CLI running for source sync.
4. Select **Play** (F5). Move with WASD and look with the mouse. Equip **Sword** from the hotbar, put the center dot on a nearby creature, and click. Stop and start Play again after editing config modules so the server reloads their values.

Open the freshly built place for a quick test. If Play is already running when you sync a combat update, stop and restart Play so the server and the equipped tool reload from the same build. Rojo is needed for live source sync.

## Run the factory loop

1. Defeat a creature with **Sword**. Look for the blue drop where it fell.
2. Equip **Vacuum**, get within 12 studs, and hold the primary mouse button. Watch the drop travel toward the nozzle and the storage count increase when it arrives.
3. Walk to the orange **Processor** on the left of the spawn pad. Stand in front of the blue intake and press **E**. The HUD confirms the deposit or displays why it was rejected.
4. Watch individual cans travel along the conveyor into the green **Sell zone**. Each sale adds $5 to the depositing player's HUD.

The processor is presented as a placeholder packager: a raised hopper, four-leg frame,
intake chute, and side-mounted motor sit around the same blue deposit intake. The hopper
is visual scaffolding only; resources are still validated and transferred by the server.

## Open the skill tree

Press **K** to open or close the skill tree. Drag the background to pan and scroll to zoom. The **+**, **−**, and **Fit** controls also work with touch. Select a node to inspect its price, effects, and prerequisites, then choose **Buy upgrade** once it is available.

Each branch starts with an upgrade that has no prerequisite. Follow either arm of a branch, then complete both routes into its final upgrade. Purchased skills and money are retained on respawn and saved when persistence is enabled. The HUD starts during Play and shows both counters before the tree loads. To check a new build, stop the current session and open the newly built place before pressing **Play** again.

## Weapons and creature variants

The **Sword** is available immediately. Buy weapon nodes in **Combat**, then equip the unlocked weapons from the Roblox hotbar or Backpack. Use a click for the bats, sword, pistol, shotgun, and rocket launcher. Hold the trigger for the machine gun or laser cannon. Unlocked weapons return after respawn and are rebuilt from your saved upgrades when you rejoin.

| Weapon | Attack |
| --- | --- |
| Wooden Bat, Metal Bat, Sword | Close-range strikes with different damage, reach, and swing timing |
| Pistol | Visible projectile |
| Shotgun | Spread of seven instant-hit pellets |
| Machine Gun | Repeated instant-hit shots while held |
| Rocket Launcher | Visible projectile with a splash radius |
| Laser Cannon | Beam that deals damage in ticks while held |

Buy sightings in **Creatures** to add fast, heavy, rare, giant, and golden creatures to your plot’s spawn pool. Common creatures remain available from the start. Each unlocked variant's weight contributes to the chance of the next spawn, and **Prismatic Lures** increases the rare and golden weights. Unlocks and spawn weights affect only your factory. Existing creatures remain when your pool changes.

Variants have distinct colors, sizes, health, movement, flee behavior, and resource yields. The order from common through golden yields **1, 2, 3, 5, 8, and 12** units before the killer's resource upgrades. Several units can appear as one pile. Each vacuum pickup still collects one unit.

## Factory automation

Each plot is housed in the main factory hall. Use the wide end entrance and either
side service aisle to reach other plots. The yellow-railed stairs beside the
sorting court lead to an observation walk above the arena edge. Factory construction
uses built-in Roblox parts and needs no additional Studio imports.

Open the **Automation** branch. Earn $45 through regular can sales to buy **Automatic Turret**, then unlock **Field Vacuum**, **Resource Transport**, and **Automatic Processor**. The turret and vacuum appear in the arena. The turquoise hopper, transport rails, and automatic processing lines appear on a workshop pad beyond the spawn-side edge of the arena. A second processor runs on its own conveyor after buying **Parallel Processors**.

The field vacuum takes nearby ground drops into the workshop hopper. The transporter sends visible parcels to a processor with space. Your workshop and handheld vacuum draw from the same drops on your plot. The workshop has its own hopper and leaves your handheld storage separate. You can keep fighting, vacuuming, and using the manual processor while it runs. The bottom-right HUD reports your combined manual and automated resources collected, cans produced, and dollars earned per second.

## Multiplayer factories and saving

Each player spawns in their own factory. Walk across the connecting pavement to visit other factories. Their creatures, drops, intake, and production remain owner-only. Set `AllowVisitors` to false to return visitors to their own plot. Set `MaxPlayers` in `src/shared/PlotConfig.luau` and match it in the published experience's server settings. Creature population is configured separately per plot.

Published servers save automatically using Roblox DataStoreService. Saves contain money, handheld storage, earned upgrade IDs, and accepted factory work. The upgrade IDs restore weapons, creature unlocks, and machinery. Queued inputs, hopper stock, transport reservations, and unsold cans resume as work after rejoining. Live creatures and unclaimed ground drops reset. Manual and automatic crystals already claimed by suction are included in the respective storage snapshots. Studio dev money toggles and HUD rate samples are session-only.

Studio Play in a published experience uses the separate `studio-test` DataStore scope by default. Open the published place in Studio and enable **Game Settings → Security → Enable Studio Access to API Services**. Unpublished local files use memory and reset when Play stops. You can also select memory explicitly with `StudioUsesDataStore = false` in `src/server/Config/Persistence.luau`.

In Studio's server **Output**, look for `[FactoryData] Using DataStore`, followed by `Loaded` and a `player_<UserId>` key. Earn money and buy an upgrade, stop Play, then look for `Final save ... session lock released`. Start Play again in the same published experience with the same Roblox account or Studio test-player slot. The key and scope should match, and the load line should show the saved money and upgrade count. The Studio **∞ (DEV)** toggle does not create a cash balance. To test autosave, wait up to 63 seconds under the default schedule before stopping. DataStore failures appear in Output and a failed load blocks entry to protect the existing record.

## Mouse cursor and chat

Press **Left Alt** to free the cursor so you can click Roblox chat or the HUD. Press **Left Alt** again after leaving chat, or click **Lock cursor** to return to aiming. The white dot is visible while aiming with a weapon.

## Studio testing controls

Type `/rareslime` in chat during Studio Play to spawn your normal crate encounter immediately. It uses your highest unlocked slime tier and allows one active encounter per plot.

During Studio **Play**, press **Left Alt** to free the cursor, then click **Infinite money: OFF** on the bottom-left HUD. When chat is available, `/infmoney` also toggles the same setting. The HUD switches to **∞ (DEV)**. Upgrade prerequisites still apply, and toggling off restores normal spending from your existing balance.

In the skill tree, scroll the right-hand details panel to **Studio testing** and click **Max Automation** or another branch. Each button grants every upgrade in that branch to your test player without spending money. You can max branches independently and immediately test their unlocks. To start over, click **Wipe my test save** in the same section, then **Confirm wipe and exit** within six seconds. This clears your Studio money, storage, unlocks, and factory work. After confirmation of the save, stop and restart Play.

## Survival, collections and prestige

Use **Q**, gamepad **B**, or the mobile **Dodge** button in your creature arena. Stay outside a slime's marked attack area to avoid damage. Health regenerates after a delay and slimes cannot damage you in the production aisles. Death respawns your character and keeps factory progress.

The **Collection** button opens the index. Defeat regular and shiny slimes and produce their cans to fill it. Claim each discovery milestone once. Shiny crystals retain their type in both vacuums, storage, transport and processing. The Shiny Press speeds up shiny production and shiny cans use the configured sale multiplier.

The **Prestige** panel shows the cash requirement and permanent perks. Confirming a reset saves the new prestige level and asks you to rejoin. Money, storage, regular upgrades, weapons and unfinished factory work reset. Collections, claimed rewards and prestige perks carry over. Studio uses its separate test data scope. The infinite-money toggle does not count toward prestige eligibility.

## Pets

While alive and active in your arena, you accrue time toward a rare slime encounter. Its tier follows your highest slime unlock. Defeat it to earn a crate, then open it from **Pets** when ready. Three pets can be equipped. Browse duplicates and evolution in the detail panel. A locked pet stack or an equipped copy is protected from evolution. Pet crates, equipped pets, and discoveries carry through prestige. Preview bodies use the existing imported slime mesh when available.

## Shared encounters and admin testing

Boss registration opens on a provisional 27-minute interval. Use **Join** on the boss HUD to enter the arena, or continue working on your plot. Boss health scales with the group. Your damage requirement and sustained DPS budget appear on the HUD. Boss tokens, boss crates and collection progress carry through prestige. Use **Boss exchange** to trade tokens for cash or a pet crate.

Events rotate at a provisional 12-minute interval. Wave events have an opt-in button. Factory Frenzy gives each player a personal quota and counts only up to that quota toward the shared goal. Golden Rush and Shiny Outbreak change upcoming spawns while active. Boss Invasion uses the shared boss lifecycle.

Experience owners and user IDs in `src/server/Config/EncounterAdmins.luau` can use `!adminhelp`. Group-owned experiences resolve the group owner. Slash forms are also available. The server validates the caller for every command. Studio or an allowlisted test place is required for forced rewards, item grants and the immediate crate encounter.

| Command | Arguments |
| --- | --- |
| `!boss` | `slimeking`, `crystal`, `toxic`, `golden`, `random` |
| `!killboss`, `!stopboss` | Defeat a boss in combat for reward testing or cancel it |
| `!event` | `breach`, `golden`, `shiny`, `giant`, `factory`, `swarm`, `random` |
| `!stopevent`, `!eventstatus` | Clean up an event or show active and scheduled timers |
| `!rareslime` | Spawn a personal crate encounter immediately |
| `!givecrate <tier or name> [amount]` | Example `!givecrate common 3`. Boss crate tiers are 7 through 10 |
| `!givepet <petID> [amount]` | Example `!givepet 1_3_0 3` for three base rare Common-tier pets |

Run `lune run tests/encounters.luau` for the offline encounter and command checks. Use a two-client Studio session to verify telegraphs, weapon hits, reward UI and event cleanup.

## Facility progression and ascension

Use the **Facility Terminal** on your own plot to travel or research. The **Journey** HUD button opens contracts, specialization, ascension, settings, and tutorial controls. Prestige 1–4 unlocks access to Frozen, Volcanic, Mutant, and Orbital respectively. Enter a facility once to retain its access through later resets. Travel reuses your plot and preserves stored crystals and production queues. Research consumes the specified crystal variants from handheld storage.

Ascension requires Prestige 4, an Orbital visit, 12 regular upgrades, two prestige perks, and one boss discovery. Review and confirm the reset from the Journey console, then rejoin after the server confirms the save. Saves from versions 1–4 start with the base facility and retain their original progression.

Use `!maxprestige` to reach Prestige 30 and receive the credits for skipped levels. Repeating it grants no additional credits. Your current factory continues running. Use `!journeystatus`, `!testcash <1–100000>`, `!testcrystal <variant> [1–100]`, and `!resettutorial` in Studio or an allowlisted test place. The test place uses a separate DataStore scope. Use `!adminhelp` for all boss, event, and pet commands.

For the Studio progression smoke test, start two players, prestige one, and travel to Frozen while the other stays in the starter facility. Verify that each sees the correct local creatures and keeps their own queues. Process a normal and shiny Frozen crystal, confirm the two collection entries and sale credits, rejoin, and confirm the selected facility restores. Test a regional boss and event, then confirm ascension preserves facilities, pets, collection, tokens, and claimed contracts. On mobile, check the first tutorial objective and the major menus.

## Studio smoke test

Run `lune run tests/production.luau` `lune run tests/survival.luau`, and `lune run tests/machine_assets.luau` from the repository root for the offline regression fixtures.

- Verify the camera starts in first person and stays there when zooming out. Verify the sword appears in the character’s hand and the reticle appears while Sword is equipped. Swing at empty space and check that the sword strikes and returns to its resting pose. Unequip mid-swing, then re-equip and check the resting pose.
- Watch green blocks appear inside the blue rectangle. They should remain inside it, pause between destinations, and settle at 40 by default. Expand **Workspace → Factories → Factory_<UserId> → Creatures** in the server view to inspect them.
- Aim within nine studs and click at least 0.4 seconds apart. A creature's **Health** attribute should fall from 30 to 20 to 10, then the part should disappear on the third hit. The population should refill. After a surviving hit, the creature should sprint away at 13 studs per second for three seconds, bounce off the boundary, and return to wandering. Follow it to land the next hit.
- Hit a creature once and check that a health bar follows it. Hit another creature to move the bar, wait four seconds to hide it, or finish the creature to clear it immediately.
- Try swinging with empty space under the reticle, from out of range, and through the brown cover near the entrance. Verify a creature behind the cover keeps its health. Repeated clicks closer than the configured cooldown should produce at most one accepted swing per cooldown.
- Use Studio's **Server & Clients** test mode with two players. Visit the other player's plot and confirm both clients see that plot's creatures flee or despawn when its owner attacks. Try hitting one yourself with melee, hitscan, or rocket splash and verify its health stays the same. The bar should appear for the player who landed a hit. Observe from the other client to check that the player holds the sword and its parts stay attached. Reset a player and verify their new character is still in first person and receives Sword.
- Kill a creature and wait before collecting. Confirm the drop remains on the ground and vacuuming does nothing out of range or from behind solid cover. Fill storage to 24 and verify additional drops stay on the ground. Releasing stops new pickups. Unequipping or dying during suction should put any uncollected units back on the ground.
- Deposit several units. Confirm storage drops immediately, cans appear individually, and money changes only after each can reaches the green zone. Reset the player and confirm their storage and money survive the respawn.
- Visit another player’s drop and intake with resources in your storage. Confirm your vacuum cannot take the drop and the intake does not accept your resources. Deposit at your own plot and verify only your money increases. Test a full queue by temporarily lowering `QueueCapacity` and confirm excess resources stay in storage.
- Start a fresh Play session and check the bottom-left HUD before equipping a tool. Pick up a drop and sell a can to verify both counters update. Open the tree with **K**, pan and zoom, and select nodes in all six branches. Check purchased, available, unaffordable, and locked states.
- Sell three cans at the base rate to earn $15. Buy **Honed Edge**, check that the HUD deducts $15 once, and confirm a fresh creature takes two hits instead of three. Try selecting the final Combat node before buying both prerequisites. Close the tree and verify first-person aiming resumes.
- Buy **Wide Nozzle** and **Large Tank** and verify the pickup range and displayed capacity increase. In a two-player test, verify personal stats and money belong to the buyer, then check that creature and conveyor upgrades change only the buyer’s plot.
- Unlock the wooden bat and compare its damage and reach to the Sword, then try the metal bat. Verify newly purchased weapons appear in the Backpack, survive respawn in the same session, and remain unavailable to a different player until they buy the corresponding node.
- Test a pistol shot in flight, multiple shotgun hits, a rocket hitting nearby creatures, and cover blocking splash. Verify a surviving direct rocket target keeps the health bar even when splash hits other creatures. Hold and release the machine gun and laser cannon, then open the skill tree or switch tools mid-fire. Verify firing stops in each case.
- Unlock sightings in a server with two players. Verify both can see new variants at the owner’s factory, each variant stays inside its own arena, and unlocking it leaves the other factory’s pool alone. Check the `Variant` and `Health` attributes in Studio. Buy **Prismatic Lures** and compare the incoming spawn mix.
- Defeat a higher-yield variant, vacuum its pile, deposit the units, and count the resulting cans and payouts. Repeat with a drop bonus and verify that only the killer's upgrade adds units.
- In a fresh Play session, open the skill tree and confirm no automation stations exist. Buy **Automatic Turret**, verify a creature takes damage, and check that the vacuum and processors remain locked until purchased. Test each stage or click **Max Automation** under **Studio testing** to exercise the whole chain immediately.
- Place the manual and automatic vacuum near the same pile and confirm each unit is collected once. Check that timed parcels feed both automatic processors, the two lines can produce at the same time, and each can pays its owner only after it reaches the selling zone. Confirm manual deposits still work and contribute to the HUD rates.
- With two players, watch their workshop payouts and then disconnect one. That player's whole factory should disappear and its slot should become available. Rejoin and verify accepted work resumes and sold cans do not pay again. Check that the other player's lines continue running.
- For a load check, set `MaxPopulation = 300` and `SpawnInterval = 0.02`. Restart Play, allow the population to fill, then inspect server and client frame times and replication in the Studio MicroProfiler and developer console. Restore the defaults afterward if desired.

## Conveyor visual integration

The [CF-04 asset guide](assets/README.md) covers the editable Blender source, Roblox FBX, PBR maps, and installation of the conveyor visual for both Studio and published servers.

## Configuration

| File | Controls |
| --- | --- |
| `src/server/Config/Arena.luau` | Rectangle center and X/Z dimensions, floor, player spawn, visual border and cover |
| `src/server/Config/FactoryEnvironment.luau` | Hall palette, wall bays and entrance dimensions |
| `src/server/Config/Creatures.luau` | Creature size and color, health, wander and flee speeds in studs per second, flee duration, spawn interval in seconds, population cap, idle times and movement update interval |
| `src/shared/CombatConfig.luau` | Starter sword baseline and melee upgrade reference values |
| `src/shared/WeaponCatalog.luau` | Weapon damage, range, intervals, projectile speed, spread, blast radius, placeholder size, and optional sound asset IDs |
| `src/server/Config/Weapons.luau` | Server attack leases, projectile cap, request limits, and effect visibility distance |
| `src/shared/CreatureVariants.luau` | Variant colors, sizes, health, movement, fleeing, spawn weights, and drop yield |
| `src/shared/VacuumConfig.luau` | Vacuum range, suction speed, collections per second, capacity and hold timing |
| `src/server/Config/Factory.luau` | Resource yield, pile cell size, factory layout, deposit range, queue capacity, processing rate, conveyor speed, can spacing and sale reward |
| `src/shared/UpgradeCatalog.luau` | Branches, node IDs, positions, prerequisites, prices, effects, weapon and variant unlocks, and weight bonuses |
| `src/shared/PlotConfig.luau` | Server player limit, plot spacing, and visitor access |
| `src/server/Config/Persistence.luau` | DataStore scopes, Studio mode, autosave, retries, session lease, and shutdown timing |
| `src/server/Config/Automation.luau` | Turret, field vacuum, hopper, transport, processing and conveyor tuning, workshop placement, and rate sampling interval |
| `src/server/Config/UpgradeRules.luau` | Purchase cooldown and minimum melee cooldown |
| `src/client/Weapons/PresentationConfig.luau` | Health bars, swing and recoil, tracers, particles, and audio settings |
| `default.project.json` | First-person camera lock and Roblox instance mappings |

See [GAME_DESIGN.md](GAME_DESIGN.md) for milestone scope, [AGENTS.md](AGENTS.md) and [CLAUDE.md](CLAUDE.md) for contributor guidance, and [PROGRESS.md](PROGRESS.md) for verification status.

## Expeditions, orders, abilities, and boss challenges

- Use the **Expedition Terminal** beside the Facility Terminal. Normal, Hard, and Nightmare have five, six, and eight rooms. Clear each difficulty in the current biome to unlock the next. Start solo or share your Roblox User ID so up to three qualified players can join from their terminals before the first room clears. The host leads extraction. Defeat, withdrawal, and timeout pay tokens for rooms already cleared. Extraction adds tokens, regional crystals, fragments, and a regional Scout crate on the first clear.
- In **Facility Console → Orders**, accept one shipment per biome. Matching cans are diverted at dispatch, including automated production. Extra cans sell normally. Finished orders pay once and increase mastery, which improves sale value and unlocks larger orders.
- In **Facility Console → Abilities**, equip purchased abilities outside the arena. Use **Z / X**, the controller stick buttons, or the ability buttons on the HUD. The second slot is a skill-tree unlock.
- In **Facility Console → Bosses**, request a Normal, Hard, or Nightmare shared encounter. Higher modes require a clear at the preceding difficulty and wait until the current server encounter ends. Hard pays bonus tokens and fragments. Nightmare awards its own boss crate.
- In Studio or an authorized test place, use `!testexpedition normal`, `!testelite common Armored`, `!testorder standard`, `!testability phase_dash 1`, and `!testchallenge slimeking 2`. Ability testing uses the normal skill unlock. Expedition testing starts at the terminal.

For multiplayer verification, join a host from a second client in the first room. Check that both players can damage the same expedition enemies, hazards hit eligible participants, each reward is paid once, and each factory's queues still process. Repeat with a guest disconnect, a host disconnect, and a boss challenge already running.

## Equipment locker and skill tree

Open the locker with **I** or the **Locker** button. Select a weapon and tap either slot to assign it. Mouse users can also drag a weapon row onto a slot. Assign equipment outside combat. Use **1 / 2 / 3**, the hotbar buttons, or the controller D-pad left/right/down to switch between two weapons and the vacuum. Pressing the active slot again holsters it. Active ability slots use **Z / X / C**, the on-screen controls, or controller L3/R3/D-pad Up. Weapon unlocks add ownership and leave the current slots intact.

In the skill tree, use **Next branch** to jump between categories, type a node name in **Find upgrade** and press Enter, or use the home button to recenter at a readable zoom. A small arrow beside the price marks a prerequisite in another category. Prestige and Ascension are available from the top bar.

Studio verification checklist: unlock several weapons and confirm the hotbar never grows beyond its three equipment slots, assign a loadout and rejoin, respawn with a selected Tool, test an attempted swap from combat, and verify melee, projectile, and continuous weapon switching. For the tree, inspect search and links at 1920×1080 and narrow touch resolutions, check successful and rejected purchases, and verify reduced-effects behavior.
