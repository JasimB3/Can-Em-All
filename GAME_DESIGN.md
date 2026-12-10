# Game Design

Creature Factory is an incremental factory game in development. The prototype connects first-person creature combat to a shared processing line.

## Milestone 1

The player spawns beside a marked rectangle. Creatures appear automatically inside it, move toward randomly selected points, and pause after arriving. The player equips a sword, aims in first person, and swings at close range. A surviving creature sprints away from the attacker and stays inside the rectangle. The attacker sees a temporary health bar above their most recent target. Creatures disappear when their health reaches zero, and spawning refills open slots.

The prototype uses a flat test floor, boundary stripes, a spawn pad, a cover block, and single-part creatures. The cover gives testers a place to check melee line of sight. Creature bodies can overlap and players can walk through them.

## Milestone 2

A creature leaves a resource on the ground when defeated. Equip Vacuum and hold the mouse button near drops to pull them into storage. Ground resources have no expiry. Drops in the same small ground cell share a visible pile and are collected one unit at a time.

Deposit stored resources at the processor. The shared processor handles batches in deposit order and creates one can per input unit. Each can travels down the conveyor and pays the depositing player when it reaches the green selling zone. The HUD shows personal storage and money. Both survive character respawns during the same session. Leaving discards personal balances and queued inputs. Cans already on the belt finish their trip without paying a disconnected player.

## Milestone 3

The full-screen skill tree has 25 upgrades across Combat, Vacuum, Creatures, Factory, and Economy. Each branch splits into alternative early purchases and converges at a final node with two prerequisites. The player earns money through can sales and spends it on skills.

Combat, vacuum, drop yield, personal processing rate, deposit reach, and sale value use the owning player's upgrades. Spawn rate, creature cap, conveyor speed, and queue capacity use the strongest active player's bonus independently for each stat. Shared bonuses recalculate when someone buys a node or leaves. If the creature cap or queue limit falls, existing creatures and deposited resources remain and the new limit applies to future spawns and deposits. A sale uses the owner's current bonuses when the can reaches the selling zone.

Rebirths, monetization, and permanent saving remain outside the prototype.

## Milestone 4

The starter sword stays available. Seven additional weapons unlock through Combat purchases and can be equipped from the Backpack. The bats and sword strike at close range. The pistol fires a traveling shot, the shotgun and machine gun use hitscan, rockets apply area damage at impact, and the laser deals continuous damage in discrete server ticks. Weapon effects are stylized flashes, particles, and beams. Optional audio IDs are configurable per weapon.

Common creatures start in the arena. Players unlock fast, heavy, rare, giant, and golden creatures in the Creatures branch. The server rolls against relative spawn weights across the active pool. Connected players contribute their unlocks, with the highest eligible weight per variant used across the server. Existing creatures keep their stats when the pool changes. A kill drops the variant's configured yield plus the killer's existing drop bonuses, then follows the same vacuum, processing, and payout rules.

## Milestone 5

Automation unlocks through its own skill branch. Players begin with the manual loop. A turret unlocks first, then a field vacuum, transport, and the first processor. Players can add a second independent processor and improve machinery stats. Workshops are per player and sell cans for their owners. Automated pickup uses the same public ground drops as handheld vacuums, and feeds a separate workshop hopper. Production counters combine manual and automated activity per player.

In Studio, each skill branch has a Max button that applies its nodes to the test player for free. It uses the same stat and unlock paths as purchases.

## Milestone 6

Factories are allocated per player. Every plot contains its own arena, ground resources, manual line, and unlocked automation. Owners can fight, vacuum, and deposit only at their own factory. Visitors can walk through enabled plots and observe the factory. Avatars do not collide with one another or block gameplay queries. Plot capacity and visitor access are configurable.

One versioned record stores money, handheld storage, upgrades, hopper stock, and accepted production inputs and unsold output. Stable upgrade IDs rebuild all unlocks and stats. Each sale updates the wallet in the same in-memory state from which already-sold cans are removed. When a save is loaded, accepted work restarts from its queue without carrying forward already paid output. Ground drops, moving pickups, and live creatures are session objects.

DataStore `UpdateAsync` transactions acquire and renew a time-limited token and only the current session can write or release it. Failed or unsupported loads never enter gameplay. Autosaves are staggered, failed requests retry with backoff, leave saves serialize after any pending autosave, and shutdown waits up to its configured budget. A crashed server's lock expires when its lease ends. For a future schema change, add an explicit migration to `ProfileSchema.read` and keep stable upgrade IDs or migrate them together with the record.

## Runtime design

- `Main.server.luau` builds the arena and connects one server Heartbeat. `CreatureService` owns spawn timing, population, movement, and health.
- Creatures use one anchored, queryable part each. Movement is throttled and submitted in one `BulkMoveTo` call per movement update. Destination bounds account for the creature footprint. A part lookup and swap removal keep hit resolution and removal independent of population size.
- `WeaponService` accepts aim and trigger intent. The server validates the equipped weapon's unlock, attack interval and active character, and resolves melee, raycasts, swept projectiles, and splash line of sight. Shotgun pellets are grouped per creature before damage. Automatic fire requires a refreshed hold from the equipped tool. The client handles animation, the health bar, tracers, and particles.
- Each creature caches its variant definition on spawn. Weighted tables are rebuilt when the active pool changes, and movement still uses the existing shared batch update. Bounds use each variant's footprint.
- All clients see server-replicated part transforms. The flat arena uses straight-line wandering. Larger populations may make transform replication the limiting cost, so profile a multi-client Studio session before increasing the default population.

- Creature deaths pass a world position to `ResourceDrops`. Ground piles are indexed by X/Z grid cell. `VacuumService` accepts hold intent and validates equipment, range, line of sight, claim cadence, and remaining storage. A claimed unit is reserved for one collector until arrival or cancellation.
- `FactoryLine` verifies deposit proximity and visibility on the server. It tracks batch ownership, drives anchored cans along a configured belt path, and awards each sale once. `PlayerEconomy` keeps the authoritative balances and exposes replicated attributes for the HUD.

- `UpgradeService` validates IDs, prerequisite graphs, funds, and ownership before spending from `PlayerEconomy`. It caches plot and owner modifiers so the simulation does not traverse the tree each tick. Clients send only a node ID and read replicated ownership and display values.
- To add upgrades that use existing stats, add entries to `src/shared/UpgradeCatalog.luau` with a stable ID, position, price, required IDs, and stat deltas. The graph and server both read that catalog. New effect types also need a base value and an integration point in the owning gameplay system. Use unique positions and keep prerequisite paths acyclic.


- `AutomationService` queries nearby creatures on turret cooldowns and claims resources through the same spatial grid as handheld vacuums. A transport parcel reserves queue space at dispatch and converts that reservation into queued resources on arrival. Separate processors run independent queues through `FactoryLine`, which also powers the manual workshop.
- `ProductionStats` counts successful collection, can emission, and completed sales server-side. The leaving owner’s plot is removed after its snapshot is captured. Queued work and unsold cans are captured once, and plot slots are reused.
