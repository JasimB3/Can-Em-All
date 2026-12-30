# Asset manifest

## Main factory hall

The hall is original modular construction built from Roblox primitives. The
architecture takes its color blocking, industrial aisle, piping and catwalk cues
from the [Can 'Em All Steam screenshots](https://store.steampowered.com/app/5133900/Can_Em_All/).
The user-provided Slime Rancher image informed the soft light and foliage shapes.
The screenshots are visual references. The layout, props, signs and finishes are
implemented in `src/server/FactoryKit.luau` and `FactoryEnvironment.luau`, with the
palette and bay dimensions in `src/server/Config/FactoryEnvironment.luau`.
There are no new import steps. Existing conveyor, processor, crate, can and weapon
imports continue to use their existing templates.

Use the audit below as the sourcing queue. Check this manifest and the saved Studio place before searching. Prefer a cohesive, professionally authored CC0 pack. Verify the license at the original listing before downloading, preserve any required notices, and record the exact input and modifications here. Keep original inputs in `sourced/`, prepared models in `exports/`, and Blender preparation scripts in `blender_scripts/`. Treat downloads as data and leave bundled scripts unexecuted.

## Existing art

| Asset | Repository evidence | Integration status |
| --- | --- | --- |
| CF04 conveyor | Editable Blender file, FBX, four maps, render previews and verification report | Studio overlay when `CF04_Conveyor` is present |
| CF05 processor | Editable Blender file, FBX and renders | Studio overlay when `CF05_Industrial_Processor_Hopper` is present. Reported seam gaps remain unverified |
| Wooden Bat | Editable Blender file, FBX and color atlas | Optional `Wooden_Bat` template, reported shape and grip accepted |
| Stylized Pistol | Editable Blender file and FBX | Optional `Stylized_Pistol` template, rear slide adjusted |
| Sword | Blender draft and FBX | Optional `SwordVisual` template, draft finish and live grip remain unverified |

These five are reserved existing art. Rojo declares `ServerStorage.ManualAssets` with unknown children preserved. The checkout includes no saved place or imported MeshPart IDs, so it cannot establish which templates, textures or permissions exist in the owner's Studio place.

## Sourced and prepared

Entries use [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) unless marked CC BY. The prepared model geometry comes from the downloaded files.

| Game asset | Creator and original listing | Local input | Export and changes |
| --- | --- | --- | --- |
| Metal Bat | Pichuliru, [Baseball Bat](https://poly.pizza/m/POXTjdMP2c) | `metal-bat.glb` | `SourcedMetalBat.fbx`, 172 triangles. Upright, centered, sized to 0.26 × 2.8 × 0.26 studs, silver tint |
| Shotgun | Quaternius, [Shotgun](https://poly.pizza/m/ZmPTnh7njL) | `shotgun.glb` | `SourcedShotgun.fbx`, 978 triangles. Muzzle toward Roblox −Z, centered, 0.36 × 0.68 × 2.2 studs, slate tint |
| Common, Fast, Heavy, Rare, Giant and Golden | Quaternius, [Slime](https://poly.pizza/m/LyjSUKHKnh) | `slime.glb` | `SourcedCreature.fbx`, 1,440 triangles. Selected slime mesh only, removed rig and extras from export. One mesh uses existing variant sizes and colors. Neutral atlas keeps eyes dark |
| Finished Can | Kenney, [Food Kit 2.0](https://opengameart.org/content/food-kit) | `can.glb` and its original colormap | `SourcedCan.fbx`, 156 triangles. Centered and resized to 1.05 studs in each axis. Replaced palette with a single unbranded silver finish |
| Resource Drop | iPoly3D, [Crystal](https://poly.pizza/m/WzWPKHFMkL) | `crystal.glb` | `SourcedResource.fbx`, 378 triangles. Centered, 0.9 × 0.65 × 0.9 studs in Roblox, light blue tint |
| Resource Parcel | Quaternius, [Cube Crate](https://poly.pizza/m/YAghI6GBls) | `crate.glb` | `SourcedParcel.fbx`, 264 triangles. Centered, 0.76 × 0.6 × 0.76 studs in Roblox, teal tint |
| Machine Gun | Quaternius, [Scifi Assault Rifle](https://poly.pizza/m/JqdHbURERk) | `sci-fi-rifle.glb` | `SourcedMachineGun.fbx`, 4,090 triangles. Reoriented, scaled to 2.4 studs long and tinted slate |
| Rocket Launcher | Quaternius, [Rocket Launcher](https://poly.pizza/m/GCqUvqleqN) | `rocket-launcher.glb` | `SourcedRocketLauncher.fbx`, 1,228 triangles. Reoriented, scaled to 2.5 studs long and tinted brown |
| Laser Cannon | Quaternius, [Lightning Gun](https://poly.pizza/m/Nl8qWErOw2) | `lightning-gun.glb` | `SourcedLaserCannon.fbx`, 2,678 triangles. Centered, scaled to 2.65 studs long and tinted blue |
| Handheld Vacuum | Zoe XR, [Vacuum Cleaner](https://poly.pizza/m/1_kdZRnuCo8), **CC BY 3.0** | `vacuum.glb` | `SourcedHandVacuum.fbx`, 994 triangles. Adapted upright cleaner into a compact horizontal visual, with a 1.4 stud length |
| Turret | Quaternius, [Turret Cannon](https://poly.pizza/m/mNJ6poH7Cp) | `turret-cannon.glb` | `SourcedTurret.fbx`, 1,318 triangles. Joined original base and top, sized to fit a 1.8 stud square footprint |
| Field Vacuum | Poly by Google, [Roomba](https://poly.pizza/m/5WERTPcyIMn), **CC BY 3.0** | `robot-vacuum.glb` | `SourcedFieldVacuum.fbx`. Reduced from 19,992 to 1,999 triangles, scaled to a 1.7 stud square footprint and recolored |
| Storage Hopper | Quaternius, [Cube Crate](https://poly.pizza/m/YAghI6GBls) | Reuses `crate.glb` | Same `SourcedParcel` MeshPart, scaled to the existing hopper volume |
| Transport rail and dispatch | Josh, [Conveyor](https://poly.pizza/m/5f4he3uHyov), **CC BY 3.0** | `transfer-belt.glb` | `SourcedTransportRail.fbx`, 372 triangles. Selected deck, omitted legs and secondary pieces, rotated and scaled along each existing lane |
| Selling Zone and Player Spawn | Quaternius, [Floor Tile](https://poly.pizza/m/6baBuVGcyD) | `floor-tile.glb` | `SourcedFloorTile.fbx`, 1,176 triangles. Shared pad geometry tinted per function |
| Arena Cover | J-Toastie, [Concrete Barrier](https://poly.pizza/m/5Cg2oW7EFn), **CC BY 3.0** | `barrier.glb` | `SourcedCover.fbx`, 166 triangles. Scaled to the existing 9 × 5 × 2 stud cover envelope |
| Arena, workshop and walkway floors | ambientCG, [Metal Plates 006](https://ambientcg.com/view?id=MetalPlates006) | 1K-JPG package, selected color map | `import_batch/images/FloorTexture.jpg`. Repeated over existing walkable surfaces |
| HUD panel, reticle and six branch icons | Kenney, [UI Pack](https://opengameart.org/content/ui-pack) and [Game Icons](https://opengameart.org/content/game-icons) | `kenney_ui-pack.zip`, `Kenney_gameIcons.zip` | Selected PNGs in `import_batch/images/`. Existing UI remains readable with unset IDs |
| Impact, blast, suction, collection, machine and sale particles | Kenney, [Smoke Particle Assets](https://opengameart.org/content/smoke-particle-assets) | Selected flash, explosion and white puff PNGs | Three images in `import_batch/images/` with shared aliases below |
| Interface, factory, vacuum and weapon cues | Kenney, [Interface Sounds](https://opengameart.org/content/interface-sounds) and [Sci-Fi Sounds](https://opengameart.org/content/sci-fi-sounds) | `kenney_interfaceSounds.zip`, `sci-fi_sounds.zip` | Selected stylized OGGs in `import_batch/audio/`. Named cues have runtime lookups |

For the four CC BY entries, retain the creator, title, listing URL, license link and the changes above when distributing them. Copy the relevant credits into the published experience's credits or description. [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)

The model exports were rendered and re-imported into Blender as single meshes. Rebuild with `blender -b --python-exit-code 1 --python assets/blender_scripts/prepare_sourced_models.py -- assets/sourced` from the repo root. Append source names such as `crystal crate` to rebuild only those models.

### Studio import and verification

Runtime sizing and orientation apply to the existing imported mesh IDs. All four sourced guns are rotated 180 degrees relative to the previous in-hand setup after Studio feedback. The handheld vacuum is now 1.70 studs long with its front aligned to the existing suction origin. Slimes use green, blue, purple, pink, burnt orange, and gold for Common, Fast, Heavy, Rare, Giant, and Golden respectively. A slime SurfaceAppearance with a color map is tinted in place. A legacy texture import uses the body color and two dark eyes instead.

For the separated finishes, import `SourcedShotgunPainted.fbx`, `SourcedMachineGunPainted.fbx`, `SourcedRocketLauncherPainted.fbx`, `SourcedLaserCannonPainted.fbx`, and `SourcedHandVacuumPainted.fbx` into `ServerStorage → ManualAssets`. Keep each outer name equal to its filename without `.fbx`. The game prefers these five painted imports and falls back to the current models when they are absent. The shotgun has brown wooden furniture and dark steel. The other tools retain separately colored bodies, grips and details using their original material regions. Each painted tool still uses one mesh.

The painted FBXs include a shared color map. If Studio drops it, upload `assets/exports/textures/SourcedToolPalette.png` once and put its ID in a `ToolPalette` StringValue under `ReplicatedStorage → PresentationAssets`. The game applies it to the painted imports without a color map. Rebuild the painted set using the existing Blender preparation command with `--painted` appended.

### Four reference recolors

Import `SourcedMachineGunRecolor.fbx`, `SourcedRocketLauncherRecolor.fbx`, `SourcedLaserCannonRecolor.fbx`, and `SourcedHandVacuumRecolor.fbx` from `assets/exports/`. With Play stopped, place the four imported Models or MeshParts in `ServerStorage → ManualAssets` and keep their filenames as the names without `.fbx`. Keep the original and Painted imports as fallbacks. The four recolors reuse the exact mesh coordinates, hand size and mount of the Painted models. The shotgun still uses its original Painted model and palette.

The color atlas is embedded. If the importer drops it, upload `RecoloredTools_Color.png` from `assets/exports/textures/` and enter its asset ID in a `RecoloredToolPalette` StringValue under `ReplicatedStorage → PresentationAssets`. For the full matte material finish, assign the uploaded color, roughness, and metalness maps to the `SurfaceAppearance` on the four recolor MeshParts in Edit mode. Set `ColorMap`, `RoughnessMap`, and `MetalnessMap` respectively. On the laser alone, set `EmissiveMaskContent` to `RecoloredTools_Emissive.png`’s asset ID, `EmissiveTint` to cyan, and `EmissiveStrength` to `0.25`. The mask is white only for the laser's cyan energy regions. Leave the other tools' emissive settings empty. The runtime color-only fallback works without the additional maps.

Rebuild with `blender -b --python-exit-code 1 --python assets/blender_scripts/recolor_sourced_tools.py`. The four PNG previews are in `assets/rendered_previews/`. The machine gun has no separately modeled ammo box or visible rounds.

### Projectile and slime checks

These are code-only changes. Keep the imported models already in the place, sync Rojo,
and restart Play so the tools receive their new `Muzzle` attachments. Check the pistol,
shotgun, machine gun, rocket launcher and sustained laser at close and far targets.
Use a second Studio client to observe the equipped world model while the shooter
plays in first person. The current game shows the equipped Tool directly in first
person. A future local model may expose its own `Muzzle` attachment under
`CurrentCamera.WeaponViewmodel` with the matching `WeaponId` attribute.

Temporarily increase `MaxPopulation` to 300 and lower `SpawnInterval` in
`src/server/Config/Creatures.luau` for the crowded check, then restore the production
settings. Compare frame time close to the crowd and from across the arena. Check idle,
moving, fleeing, and dying slimes on the arena floor, including Golden sparkles and
the Giant's slower squash. Hit and kill a slime and confirm the health response and
resource drop occur immediately while the visual plays its finish.

### Slime soda imports and variant checks

With Play stopped, import the six `SlimeSoda*.fbx` files from `assets/exports/` into
`ServerStorage → ManualAssets`. Use the filename without `.fbx` for each outer
Model or MeshPart, for example `SlimeSodaGolden`. Keep `SourcedCan` as the older mesh
fallback. The new FBXs reuse the Kenney can, retain its dimensions and pivot, and add a
pull tab below the upper rim. The wrap uses four repeats of the illustrated character
across one UV texture.

If Studio strips a color map, upload the matching `SlimeSoda<Variant>_Label.png` and
set it on that mesh, or put its image ID in a StringValue named
`SlimeSoda<Variant>Label` under `ReplicatedStorage → PresentationAssets`. For the
metal finish, assign `SlimeSoda_Metalness.png` and `SlimeSoda_Roughness.png` as
shared maps on the cans' SurfaceAppearances. All six individual PNG renders and a
lineup on the CF04 conveyor are in `assets/rendered_previews/`.

After sync, defeat creatures from each unlocked category. Crystal colors should
match the creatures. Test both manual and field vacuums, including a failed
handheld pickup that returns to the floor. Deposit a mix of crystal colors and
compare each can's `ResourceVariant` attribute to its label. On the automated
line, test a mixed parcel and leave/rejoin with items in storage, hopper, transit,
the processing queue and on the belt. Prior saves with counts only migrate to
Common for those existing units because their original types were never recorded.
Storage limits, queue capacity, batch sizes, processing rate and sale values use
the same unit counts as before. Items within a processing batch can be grouped
by category in the order shown in the skill tree.

### Muzzle alignment checks in Studio

Sync Rojo and restart Play with the existing weapon imports. In Studio's server
Command Bar, run `workspace:SetAttribute("DebugWeaponMuzzles", true)`. Equip
the machine gun, then the laser. The equipped weapon's active muzzle is marked
in yellow or cyan respectively. Check that the marker is centered at the front
and that the effect starts there. Use the first-person view and a second client
looking at the equipped world weapon to verify both paths. The marker is disabled
by default, is never shown outside Studio, and disappears on Stop or with
`workspace:SetAttribute("DebugWeaponMuzzles", nil)`.

If Studio imported a mesh with a different local basis, place an Attachment
named `MuzzleReference` directly under that imported MeshPart in
`ServerStorage → ManualAssets` and position it at the front outlet in Edit mode.
On the next Play, the loader scales its local position along with the weapon
mesh and uses it as the firing effect origin. Grip and server aiming are separate.

With Play stopped, sync Rojo and import the `Sourced*.fbx` files from `assets/exports/` with the same front/up settings as the conveyor. Move the imported Models or MeshParts into `ServerStorage → ManualAssets`. The outer name matches the FBX filename, such as `SourcedCan`. A wrapper Model can contain one MeshPart, including inside nested groups. If the slime has no eyes, upload `exports/textures/CreaturePalette.png` and set the slime MeshPart's `TextureID` to the uploaded image. Save the place and restart Play. Studio Output shows `[SourcedVisuals] Loaded` or explains why an asset fell back to its placeholder. For the resource items, vacuum a crystal and watch an automated crate reach the processor.

Upload optional images and audio from `assets/import_batch/` through Asset Manager under the experience's creator. Under `ReplicatedStorage → PresentationAssets`, add a StringValue per uploaded item, named after the file without its extension. Set its value to the uploaded numeric ID or `rbxassetid://<id>`. Reuse the uploaded `ProcessSprite` ID for `CollectionSprite` and `SuctionSprite`, and the uploaded `ImpactSprite` ID for `SaleSprite`. Only one upload is needed for each image. Restart Play after configuring the IDs.

Run the checks in this order:

1. Equip the five sourced weapons and the handheld vacuum. Check grip, nozzle and muzzle direction in first and third person. Check that the cursor and reticle stay centered and interactive.
2. Test all six creature variants, including a high-population session. Check tint, ground alignment, movement and hit feedback. Vacuum crystals both manually and at a field vacuum.
3. Follow a parcel through dispatch and the transfer rail. Deposit several drops, then confirm every can stays upright and sells once. Check that the sourced cover still blocks attacks, that spawn pads are visible, and that floors remain walkable.
4. Check HUD legibility and every skill branch. Listen for firing, vacuum, turret, processor, blast and sale cues. Release or unequip the vacuum and verify its loop and nozzle particles stop. Test without imported assets to confirm fallbacks.

## Remaining checklist

| Priority | Assets still open | Scope |
| --- | --- | --- |
| 1–5 | Attach assets and verify in the saved Studio place | The owner-side place needs the MeshPart and media uploads. Movement and combat, UI visibility, effects and sound need live checks |
| 5 | Remaining authored UI art and effects | The health bar, other HUD panels, boundary stripes, tracer and laser beam still use the existing procedural visuals. Those are readable runtime feedback rather than blocking dependencies |
| 6 | Authored animation integration | Existing weapon swing and recoil tweens and creature movement remain active. The source GLB includes a rig and verified Idle, Walk, Attack and Death actions. The low-cost replacement mesh uses the existing creature movement. Skinned playback on six variants needs a Roblox rig import and a live performance check. CF04 retains its existing Studio conveyor visual |

The true live hierarchy still needs a Studio pass. Recheck this queue against any manually imported assets first. Quaternius Ultimate Monsters was confirmed CC0, but the publisher's archive link used a Drive folder. The CC0 Poly Pizza single-mesh download supplied the slime instead, avoiding a duplicate pack. Kenney's direct Food Kit site returned HTTP 403, and the creator's CC0 OpenGameArt listing supplied a working download. Sketchfab and Creator Store were checked for handheld vacuum leads. No asset from either was downloaded.

## Procedural encounter art

The creature accessories, boss bodies and armor, biome scenery, checkpoint arch
and attack treatments are original Roblox geometry and effects. The references
informed the palettes, silhouettes and themes. This set requires no Marketplace
assets or asset imports. Existing starter slime imports keep their authored
geometry and paint.

- `src/server/CreatureArt.luau` builds the 26 slime silhouettes and eight boss
  looks around the current hitboxes. An optional single-mesh `Boss_<id>` under
  `ServerStorage.ManualAssets` takes precedence over the generated boss model.
  Name the mesh with the encounter ID. The eight IDs are `slimeking`, `crystal`,
  `toxic`, `golden`, `frozen`, `magma`, `mutant` and `cosmic`.
- `src/server/EncounterScenery.luau` builds the starter sorting annex, the
  Frozen relay, the Volcanic foundry, the Mutant lab and the Orbital array.
  Boss arenas select the matching theme. Behemoth uses a mineral extraction
  variation and Toxic Mutant uses containment equipment. Floors, signs and
  props are decorative around the existing traversal and fighting bounds.
- `src/server/CombatEffects.luau` draws the server's attack shapes.
  `src/shared/EncounterEffectPalette.luau` sets the treatment for each attack
  family, and `src/client/Weapons/EncounterBursts.luau` adds short local bursts
  with distance and rate limits. Optional BasePart templates in
  `ServerStorage.CombatVisuals` can override an attack name or shape.
