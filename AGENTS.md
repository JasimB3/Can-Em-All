# Agent Guide

Read [GAME_DESIGN.md](GAME_DESIGN.md) and [PROGRESS.md](PROGRESS.md) before changing gameplay. Follow the Studio workflow in [README.md](README.md).

- Treat `default.project.json` and `src/` as the source for the place. Edit source files and rebuild or sync through Rojo.
- Keep input and presentation in `src/client`, authoritative simulation and damage in `src/server`, and config needed on both sides in `src/shared`. Keep gameplay tuning in the configuration modules. The camera setting lives in the Rojo project.
- Keep creature work in the shared server update loop and use the creature registry to resolve hits. Profile changes that increase instance count, per-creature work, or transform replication.
- Validate client requests on the server. Keep damage, range, cooldown, and target resolution under server control.
- Coordinate shared file edits with other agents before changing module interfaces or Rojo mappings. Record merged behavior and verification gaps in `PROGRESS.md`.
- Run `rojo build -o CreatureFactory.rbxlx` after changes. Use the relevant README smoke tests for behavior and record the checks actually run.
- Use [the asset manifest](assets/ASSET_MANIFEST.md) before sourcing or modeling. Prefer verified, commercially usable free packs. Record the license, original listing, changes and Studio status. Reuse existing art and prepare sourced meshes in Blender when possible.
