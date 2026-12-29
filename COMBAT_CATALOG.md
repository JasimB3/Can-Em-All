# Creature combat catalog

Damage and timing live in [CombatKits.luau](src/server/Config/CombatKits.luau). Values are provisional. Each plot can have up to two ordinary slime attacks active, with a gap between starts. Boss attacks use ordered sequences at 70% and 30% health, with a short transition window and the existing personal damage budget. In the final phase, rotating beams, moving walls, sequential strikes, and spirals add a marked follow-up at the original target position after the main attack. Slime hitboxes, health, unlocks, and drops use the existing creature data.

## Slime Processing Facility

Common starts unlocked. Fast and Heavy unlock through Lure and Habitat. Rare unlocks through Rich Drops. Giant follows Heavy. Golden requires both Rare and Giant. Short windups and single hazards teach movement before prediction and projectile spreads.

| Slime | Variant ID | Signature attack | Pattern |
| --- | --- | --- | --- |
| Common | `common` | Puddle Hop | jump |
| Fast | `fast` | Blue Streak | charge |
| Heavy | `heavy` | Crush Ring | ring |
| Rare | `rare` | Angel Star Fan | stars |
| Giant | `giant` | Forecast Stomp | meteors |
| Golden | `golden` | Gilded Corona | radial |

### Slime King

1. Royal Landing (jump)
2. Crown Fan (fan)
3. Court Guard (summon)
4. Royal Shockwave (ring)
5. Royal Procession (sequence)

Phase order by ability number

- Above 70% → 1 → 2
- 70% to 30% → 3 → 1 → 4
- 30% and below → 4 → 5 → 2 → 1

### Crystal Behemoth

1. Crystal Eruption (meteors)
2. Shard Volley (fan)
3. Crystal Armor (armor)
4. Prism Cross (cross)
5. Refracted Beam (rotate)
6. Armor Shatter (radial)

Phase order by ability number

- Above 70% → 1 → 2
- 70% to 30% → 3 → 4 → 2
- 30% and below → 5 → 3 → 6 → 1

### Toxic Mutant

1. Toxic Spill (pool)
2. Venom Spray (cone)
3. Toxic Shell (shield)
4. Outbreak (summon)
5. Toxic Migration (track)
6. Spore Spiral (spiral)

Phase order by ability number

- Above 70% → 1 → 2
- 70% to 30% → 4 → 3 → 1
- 30% and below → 5 → 6 → 2 → 4

### Golden Titan

1. Bullion Rush (charge)
2. Golden Burst (radial)
3. Gilded Shell (shield)
4. Mint Stamp (donut)
5. Golden Pursuit (meteors)
6. Treasury Sweep (sweep)

Phase order by ability number

- Above 70% → 1 → 2
- 70% to 30% → 3 → 4 → 1
- 30% and below → 5 → 6 → 2 → 1

## Frozen Facility

Prestige 1. Slow effects make leaving an ice warning early more valuable. The late encounters introduce moving fronts and inward rings.

| Slime | Variant ID | Signature attack | Pattern |
| --- | --- | --- | --- |
| Flurry | `frozen_1` | Flurry Fan | fan |
| Icicle | `frozen_2` | Icicle Fall | meteors |
| Cryo Guard | `frozen_3` | Cryo Bastion | cross |
| Glacier | `frozen_4` | Glacier Front | wall |
| Whiteout | `frozen_5` | Whiteout Eye | collapse |

### Frozen Colossus

1. Icicle Rain (meteors)
2. Frostbound (fan)
3. Ice Front (wall)
4. Closing Frost (collapse)
5. Cryo Beam (rotate)
6. Blizzard Eye (safe)
7. Frozen Patch (pool)
8. Ice Split (cross)

Phase order by ability number

- Above 70% → 1 → 2 → 3
- 70% to 30% → 4 → 7 → 5 → 1
- 30% and below → 6 → 3 → 8 → 5

## Volcanic Foundry

Prestige 2. Lingering heat and sequential eruptions reward routing around earlier warnings.

| Slime | Variant ID | Signature attack | Pattern |
| --- | --- | --- | --- |
| Ember | `volcanic_1` | Ember Wake | trail |
| Cinder | `volcanic_2` | Cinder Bed | pool |
| Blast | `volcanic_3` | Blast Vent | donut |
| Basalt | `volcanic_4` | Basalt Fan | cone |
| Inferno | `volcanic_5` | Inferno Fault | sequence |

### Magma Overlord

1. Rising Heat (sequence)
2. Lava Pool (pool)
3. Fire Fan (cone)
4. Flame Front (wall)
5. Caldera Ring (ring)
6. Volcanic Bombs (meteors)
7. Fault Cross (cross)
8. Clearing Eruption (safe)

Phase order by ability number

- Above 70% → 1 → 2 → 3
- 70% to 30% → 4 → 1 → 5 → 2
- 30% and below → 6 → 7 → 8 → 4

## Mutant Laboratory

Prestige 3. Splitting, shields and healing add target priority alongside poison pressure.

| Slime | Variant ID | Signature attack | Pattern |
| --- | --- | --- | --- |
| Culture | `mutant_1` | Culture Spill | pool |
| Splinter | `mutant_2` | Splinter Spray | spiral |
| Ward | `mutant_3` | Ward Reversal | donut |
| Mender | `mutant_4` | Mender Sweep | sweep |
| Overgrowth | `mutant_5` | Overgrowth Roots | trail |

### Mutant Abomination

1. Toxic Bloom (pool)
2. Mutagen Spray (fan)
3. Hardened Tissue (armor)
4. Mutant Brood (summon)
5. Growth Front (trail)
6. Mutation Cross (cross)
7. Poison Spiral (spiral)
8. Reject Culture (donut)

Phase order by ability number

- Above 70% → 1 → 2
- 70% to 30% → 3 → 4 → 5 → 2
- 30% and below → 6 → 7 → 8 → 4

## Orbital Facility

Prestige 4. Sweeps, converging attacks, gravity slows, and spirals reward planning for the next safe position.

| Slime | Variant ID | Signature attack | Pattern |
| --- | --- | --- | --- |
| Orbit | `orbital_1` | Orbit Sweep | rotate |
| Phase | `orbital_2` | Phase Rupture | doubleDash |
| Pulse | `orbital_3` | Pulse Lance | line |
| Gravity | `orbital_4` | Gravity Sink | pool |
| Nebula | `orbital_5` | Nebula Spiral | spiral |

### Cosmic Leviathan

1. Meteor Array (meteors)
2. Gravity Well (pool)
3. Orbital Pulse (orbit)
4. Phase Arrival (jump)
5. Event Horizon (collapse)
6. Orbital Laser (rotate)
7. Vacuum Corridor (wall)
8. Nebular Spiral (spiral)
9. Eclipse Eye (safe)
10. Zenith Cross (cross)

Phase order by ability number

- Above 70% → 1 → 2 → 3
- 70% to 30% → 4 → 5 → 6 → 2
- 30% and below → 7 → 8 → 9 → 10 → 6

## Studio setup and visuals

Import `SlimeCommon.fbx`, `SlimeFast.fbx`, `SlimeHeavy.fbx`, and `SlimeRare.fbx` from `assets/exports` as one MeshPart per file, keeping each exact basename under `ServerStorage.ManualAssets`. If Studio drops the baked paint, attach a SurfaceAppearance and assign the matching PNG from `assets/exports/textures` to ColorMap. Source Blender files are in `assets/source_models/slimes`. Rare uses lower accessory subdivision and a baked static version of its material. The original Blender scenes retain the editable models and materials.

Attack cues are generated by [CombatEffects.luau](src/server/CombatEffects.luau). Each active cue model is named after the move and uses parts named `Indicator`, with an `EffectOrigin` attachment. To override the geometry, create `ServerStorage.CombatVisuals` and add a Part or MeshPart named exactly like the move or its shape (`circle`, `ring`, `box`, `beam`, `orb`, `star`, `orbit`, or `tracking`). Put your emitters under `EffectOrigin`. The renderer sets size, position, and tint to match the server's damage shape. Game rules and timings live in the kit and pattern modules.

## Test commands

The new commands use the existing server-side admin checks in Studio and allowlisted test places. Slash aliases work too.

- `!testslime rare` or `!testslime orbital_5 6` spawns an individual slime or group.
- `!boss cosmic` opens a full encounter. Register normally before testing individual moves.
- `!bossmove 6` casts move six from the current boss's numbered catalog through its normal warning and damage path.
- `!bossphase 3` sets the phase health threshold for the current fight.
- `!combatgod` toggles invulnerability for the caller.
- `!stopboss` cancels and cleans up the active boss encounter.

## Manual verification

Verify the four mesh imports and their front orientation in Studio. Play server and clients with a beginner and a veteran. Check attack visibility at low graphics quality, reachable safe gaps around walls and arena edges, shield interruption, armor weak points, solo qualification, death and respawn, and disconnect cleanup. Profile worst-case visuals with two crowded plots and a Cosmic boss running together. Server-generated cues are temporary and use native parts.

## Design references

Terraria's Moon Lord illustrates separating vulnerable parts from sweeping arena pressure. Lost Ark's Valtan encounter and World of Warcraft raid guides informed the use of phase-specific sequences, readable exits, and recovery windows. Dungeon Quest and other action games named in the brief guided the direction toward readable ground geometry and paced combinations. The attack layouts here are original.

- [Terraria Moon Lord](https://terraria.wiki.gg/wiki/Moon_Lord)
- [Lost Ark Valtan Gate 2](https://www.icy-veins.com/lost-ark/valtan-gate-2-guide)
- [World of Warcraft raid guides](https://www.icy-veins.com/wow/raid-guides)
