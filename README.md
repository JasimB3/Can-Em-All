# Creature Factory

A Luau and Rojo prototype for the first milestone of a Roblox incremental factory game. The test place uses built-in parts and Roblox's standard character and hotbar.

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

## Studio smoke test

- Verify the camera starts in first person and stays there when zooming out. Verify the sword appears in the character’s hand and the reticle appears while Melee is equipped. Swing at empty space and check that the sword strikes and returns to its resting pose. Unequip mid-swing, then re-equip and check the resting pose.
- Watch green blocks appear inside the blue rectangle. They should remain inside it, pause between destinations, and settle at 40 by default. Expand **Workspace → FactoryTest → Creatures** in the server view to inspect them.
- Aim within nine studs and click at least 0.4 seconds apart. A creature's **Health** attribute should fall from 30 to 20 to 10, then the part should disappear on the third hit. The population should refill. After a surviving hit, the creature should sprint away at 13 studs per second for three seconds, bounce off the boundary, and return to wandering. Follow it to land the next hit.
- Hit a creature once and check that a health bar follows it. Hit another creature to move the bar, wait four seconds to hide it, or finish the creature to clear it immediately.
- Try swinging with empty space under the reticle, from out of range, and through the brown cover near the entrance. Verify a creature behind the cover keeps its health. Repeated clicks closer than the configured cooldown should produce at most one accepted swing per cooldown.
- Use Studio's **Server & Clients** test mode with two players. Confirm both clients see the same creatures and that health changes, fleeing, and removal agree across clients. The bar should appear for the player who landed a hit. Observe from the other client to check that the player holds the sword and its parts stay attached. Reset a player and verify their new character is still in first person and receives Melee.
- For a load check, set `MaxPopulation = 300` and `SpawnInterval = 0.02`. Restart Play, allow the population to fill, then inspect server and client frame times and replication in the Studio MicroProfiler and developer console. Restore the defaults afterward if desired.

## Configuration

| File | Controls |
| --- | --- |
| `src/server/Config/Arena.luau` | Rectangle center and X/Z dimensions, floor, player spawn, visual border and cover |
| `src/server/Config/Creatures.luau` | Creature size and color, health, wander and flee speeds in studs per second, flee duration, spawn interval in seconds, population cap, idle times and movement update interval |
| `src/shared/CombatConfig.luau` | Damage, reach and aim tolerance in studs, and cooldown in seconds |
| `src/client/Melee/PresentationConfig.luau` | Health bar visibility and swing motion |
| `default.project.json` | First-person camera lock and Roblox instance mappings |

See [GAME_DESIGN.md](GAME_DESIGN.md) for milestone scope, [AGENTS.md](AGENTS.md) and [CLAUDE.md](CLAUDE.md) for contributor guidance, and [PROGRESS.md](PROGRESS.md) for verification status.
