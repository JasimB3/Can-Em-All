# Creature Factory

A Luau and Rojo prototype for a Roblox incremental factory game. The test place uses built-in parts and Roblox's standard character and hotbar.

## Launch with Rojo and Roblox Studio

1. Clone the repository or extract the source ZIP. Install Roblox Studio, [Rojo 7.7.1](https://github.com/rojo-rbx/rojo/releases/tag/v7.7.1), and the Rojo Studio plugin. With [Aftman](https://github.com/LPGhatguy/aftman) installed, run `aftman install` in the project folder to install the pinned CLI. If needed, run `rojo plugin install` and restart Studio.
2. From the folder containing `default.project.json`, build and serve the place:

   ```sh
   rojo build -o CreatureFactory.rbxlx
   rojo serve
   ```

3. Open the generated `CreatureFactory.rbxlx` in Studio. In the **Plugins** tab, open Rojo and connect to `localhost:34872`. Keep the CLI running for source sync.
4. Select **Play** (F5). Move with WASD and look with the mouse. Equip **Melee** from the hotbar, put the center dot on a nearby creature, and click. Stop and start Play again after editing config modules so the server reloads their values.

Open the freshly built place for a quick test. If Play is already running when you sync a combat update, stop and restart Play so the server and the equipped tool reload from the same build. Rojo is needed for live source sync.

## Run the factory loop

1. Defeat a creature with **Melee**. Look for the blue drop where it fell.
2. Equip **Vacuum**, get within 12 studs, and hold the primary mouse button. Watch the drop travel toward the nozzle and the storage count increase when it arrives.
3. Walk to the orange **Processor** on the left of the spawn pad. Stand in front of the blue intake and press **E**. The HUD confirms the deposit or displays why it was rejected.
4. Watch individual cans travel along the conveyor into the green **Sell zone**. Each sale adds $5 to the depositing player's HUD.

## Open the skill tree

Press **K** to open or close the skill tree. Drag the background to pan and scroll to zoom. The **+**, **−**, and **Fit** controls also work with touch. Select a node to inspect its price, effects, and prerequisites, then choose **Buy upgrade** once it is available.

Each branch starts with an upgrade that has no prerequisite. Follow either arm of a branch, then complete both routes into its final upgrade. Purchased skills and money are retained on respawn and reset when you leave the server. The HUD starts during Play and shows both counters before the tree loads. To check a new build, stop the current session and open the newly built place before pressing **Play** again.

## Studio smoke test

- Verify the camera starts in first person and stays there when zooming out. Verify the sword appears in the character’s hand and the reticle appears while Melee is equipped. Swing at empty space and check that the sword strikes and returns to its resting pose. Unequip mid-swing, then re-equip and check the resting pose.
- Watch green blocks appear inside the blue rectangle. They should remain inside it, pause between destinations, and settle at 40 by default. Expand **Workspace → FactoryTest → Creatures** in the server view to inspect them.
- Aim within nine studs and click at least 0.4 seconds apart. A creature's **Health** attribute should fall from 30 to 20 to 10, then the part should disappear on the third hit. The population should refill. After a surviving hit, the creature should sprint away at 13 studs per second for three seconds, bounce off the boundary, and return to wandering. Follow it to land the next hit.
- Hit a creature once and check that a health bar follows it. Hit another creature to move the bar, wait four seconds to hide it, or finish the creature to clear it immediately.
- Try swinging with empty space under the reticle, from out of range, and through the brown cover near the entrance. Verify a creature behind the cover keeps its health. Repeated clicks closer than the configured cooldown should produce at most one accepted swing per cooldown.
- Use Studio's **Server & Clients** test mode with two players. Confirm both clients see the same creatures and that health changes, fleeing, and removal agree across clients. The bar should appear for the player who landed a hit. Observe from the other client to check that the player holds the sword and its parts stay attached. Reset a player and verify their new character is still in first person and receives Melee.
- Kill a creature and wait before collecting. Confirm the drop remains on the ground and vacuuming does nothing out of range or from behind solid cover. Fill storage to 24 and verify additional drops stay on the ground. Releasing stops new pickups. Unequipping or dying during suction should put any uncollected units back on the ground.
- Deposit several units. Confirm storage drops immediately, cans appear individually, and money changes only after each can reaches the green zone. Reset the player and confirm their storage and money survive the respawn.
- With two players, try vacuuming the same single resource. Only one storage count should increase. Deposit from both players, observe FIFO processing, and verify each can pays the player who deposited its resource. Test a full queue by temporarily lowering `QueueCapacity` and confirm excess resources stay in storage.
- Start a fresh Play session and check the top-left HUD before equipping a tool. Pick up a drop and sell a can to verify both counters update. Open the tree with **K**, pan and zoom, and select nodes in all five branches. Check purchased, available, unaffordable, and locked states.
- Sell three cans at the base rate to earn $15. Buy **Honed Edge**, check that the HUD deducts $15 once, and confirm a fresh creature takes two hits instead of three. Try selecting the final Combat node before buying both prerequisites. Close the tree and verify first-person aiming resumes.
- Buy **Wide Nozzle** and **Large Tank** and verify the pickup range and displayed capacity increase. In a two-player test, verify personal stats and money belong to the buyer, then check that a shared creature or conveyor upgrade affects both players while its owner remains connected.
- For a load check, set `MaxPopulation = 300` and `SpawnInterval = 0.02`. Restart Play, allow the population to fill, then inspect server and client frame times and replication in the Studio MicroProfiler and developer console. Restore the defaults afterward if desired.

## Configuration

| File | Controls |
| --- | --- |
| `src/server/Config/Arena.luau` | Rectangle center and X/Z dimensions, floor, player spawn, visual border and cover |
| `src/server/Config/Creatures.luau` | Creature size and color, health, wander and flee speeds in studs per second, flee duration, spawn interval in seconds, population cap, idle times and movement update interval |
| `src/shared/CombatConfig.luau` | Damage, reach and aim tolerance in studs, and cooldown in seconds |
| `src/shared/VacuumConfig.luau` | Vacuum range, suction speed, collections per second, capacity and hold timing |
| `src/server/Config/Factory.luau` | Resource yield, pile cell size, factory layout, deposit range, queue capacity, processing rate, conveyor speed, can spacing and sale reward |
| `src/shared/UpgradeCatalog.luau` | Branches, node IDs, positions, prerequisites, prices, and effects |
| `src/server/Config/UpgradeRules.luau` | Purchase cooldown and minimum melee cooldown |
| `src/client/Melee/PresentationConfig.luau` | Health bar visibility and swing motion |
| `default.project.json` | First-person camera lock and Roblox instance mappings |

See [GAME_DESIGN.md](GAME_DESIGN.md) for milestone scope, [AGENTS.md](AGENTS.md) and [CLAUDE.md](CLAUDE.md) for contributor guidance, and [PROGRESS.md](PROGRESS.md) for verification status.
