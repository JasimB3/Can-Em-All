# Creature Factory

A Luau and Rojo prototype for the first milestone of a Roblox incremental factory game. The test place uses built-in parts and Roblox's standard character and hotbar.

## Launch with Rojo and Roblox Studio

1. Extract the source ZIP. Install Roblox Studio, [Rojo 7.5.1](https://github.com/rojo-rbx/rojo/releases/tag/v7.5.1), and the Rojo Studio plugin. With [Aftman](https://github.com/LPGhatguy/aftman) installed, run `aftman install` in the project folder to install the pinned CLI. If needed, run `rojo plugin install` and restart Studio.
2. From the folder containing `default.project.json`, build and serve the place:

   ```sh
   rojo build -o CreatureFactory.rbxlx
   rojo serve
   ```

3. Open the generated `CreatureFactory.rbxlx` in Studio. In the **Plugins** tab, open Rojo and connect to `localhost:34872`. Keep the CLI running for source sync.
4. Select **Play** (F5). Move with WASD and look with the mouse. Equip **Melee** from the hotbar, put the center dot on a nearby creature, and click. Stop and start Play again after editing config modules so the server reloads their values.

The supplied place file can also be opened directly for a quick test. Rojo is needed for live source sync.

## Studio smoke test

- Verify the camera starts in first person and stays there when zooming out. Verify the reticle appears while Melee is equipped.
- Watch green blocks appear inside the blue rectangle. They should remain inside it, pause between destinations, and settle at 40 by default. Expand **Workspace → FactoryTest → Creatures** in the server view to inspect them.
- Aim within nine studs and click at least 0.4 seconds apart. A creature's **Health** attribute should fall from 30 to 20 to 10, then the part should disappear on the third hit. The population should refill.
- Try swinging with empty space under the reticle, from out of range, and through the brown cover near the entrance. Verify a creature behind the cover keeps its health. Repeated clicks closer than the configured cooldown should produce at most one accepted swing per cooldown.
- Use Studio's **Server & Clients** test mode with two players. Confirm both clients see the same creatures and that damage and removal are visible to both. Reset a player and verify their new character is still in first person and receives Melee.
- For a load check, set `MaxPopulation = 300` and `SpawnInterval = 0.02`. Restart Play, allow the population to fill, then inspect server and client frame times and replication in the Studio MicroProfiler and developer console. Restore the defaults afterward if desired.

## Configuration

| File | Controls |
| --- | --- |
| `src/server/Config/Arena.luau` | Rectangle center and X/Z dimensions, floor, player spawn, visual border and cover |
| `src/server/Config/Creatures.luau` | Creature size and color, health, movement speed in studs per second, spawn interval in seconds, population cap, idle times and movement update interval |
| `src/shared/CombatConfig.luau` | Damage, reach in studs and cooldown in seconds |
| `default.project.json` | First-person camera lock and Roblox instance mappings |

See [GAME_DESIGN.md](GAME_DESIGN.md) for milestone scope, [AGENTS.md](AGENTS.md) and [CLAUDE.md](CLAUDE.md) for contributor guidance, and [PROGRESS.md](PROGRESS.md) for verification status.
