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

## Runtime design

- `Main.server.luau` builds the arena and connects one server Heartbeat. `CreatureService` owns spawn timing, population, movement, and health.
- Creatures use one anchored, queryable part each. Movement is throttled and submitted in one `BulkMoveTo` call per movement update. Destination bounds account for the creature footprint. A part lookup and swap removal keep hit resolution and removal independent of population size.
- The client sends only an aim direction. `MeleeService` checks the player's living character and equipped tool, rate-limits requests per player, and raycasts from the server's current head position. The first visible part within reach can take damage if it belongs to the creature registry. The server reports successful hits to the attacker. The client reuses one health bar and plays the swing locally.
- All clients see server-replicated part transforms. The flat arena uses straight-line wandering. Larger populations may make transform replication the limiting cost, so profile a multi-client Studio session before increasing the default population.

- Creature deaths pass a world position to `ResourceDrops`. Ground piles are indexed by X/Z grid cell. `VacuumService` accepts hold intent and validates equipment, range, line of sight, claim cadence, and remaining storage. A claimed unit is reserved for one collector until arrival or cancellation.
- `FactoryLine` verifies deposit proximity and visibility on the server. It tracks batch ownership, drives anchored cans along a configured belt path, and awards each sale once. `PlayerEconomy` keeps the authoritative balances and exposes replicated attributes for the HUD.

- `UpgradeService` validates IDs, prerequisite graphs, funds, and ownership before spending from `PlayerEconomy`. It caches personal modifiers and shared bonuses so the simulation does not traverse the tree each tick. Clients send only a node ID and read replicated ownership and display values.
- To add upgrades that use existing stats, add entries to `src/shared/UpgradeCatalog.luau` with a stable ID, position, price, required IDs, and stat deltas. The graph and server both read that catalog. New effect types also need a base value and an integration point in the owning gameplay system. Use unique positions and keep prerequisite paths acyclic.
