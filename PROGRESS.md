# Progress

## Milestone 1

- Implemented first-person camera lock, the rectangular test arena, automatic creature spawning and wandering, and configurable creature stats.
- Implemented a hotbar melee tool with a first-person reticle and server-authoritative hits, health, and despawning.
- Added Rojo project mappings and contributor documentation.
- Added a welded placeholder sword with a local swing, a temporary health bar for the last creature hit, and server-side fleeing after surviving hits.

## Verification

- Rojo 7.5.1 builds and serves the place. The built file was checked for the camera mode, script placement, tool, and remote. All Luau source files compile with the standalone Luau compiler.
- The combat update builds in Rojo and compiles in Luau. The built place contains the sword welds and hit feedback remote. A standalone simulation check with Roblox API stubs covered damage, flee speed and direction, boundary reflection, timer refresh and expiry, and lethal removal.
- Studio playtesting and multi-client profiling remain pending. The README includes the smoke test and a 300-creature load check.
