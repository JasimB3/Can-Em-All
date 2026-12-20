# CF-04 industrial conveyor

The original editable Blender scene and three renders are preserved. The Roblox export keeps the teal steel frame, rubber belt, exposed rollers, braced feet, bolts, and geared motor. It uses the same four image maps as the source scene. The exporter removes tiny bevel rings from small fasteners and largely hidden rollers while retaining the framing, drive, and drum bevels.

| Folder | Contents |
| --- | --- |
| `source_models/` | Original .blend with 203 editable objects, packed textures, lights and three cameras |
| `blender_scripts/` | Original asset generator, headless check, and scripts to export and verify the Roblox version |
| `exports/` | `CF04_Industrial_Conveyor_Roblox.fbx`, assembly and pivot manifest, verification report, and four PBR PNGs |
| `rendered_previews/` | Original 1200 × 800 hero, reverse, and motor-detail PNGs |
| `studio_tools/` | Optional Studio Command Bar script to recheck existing conveyors |

## Export specifications

- **11,272 triangles across 16 meshes.** Two stationary assemblies, one endless rubber belt, and 13 individual rotating rollers and drums. The largest mesh is the stationary frame at 6,392 triangles.
- **7.168 × 3.332 × 1.9725 meters** in Blender along X length, Y depth, Z height. Roblox coordinates use +X along the conveyor, +Y up, and −Z forward. The model origin is centered at floor level. The belt origin is centered on its deck assembly. Roller origins lie on their respective axles, which run along local Z in Roblox.
- **2,512,844 bytes** for the FBX and **4,700,172 bytes** for the FBX plus the separate PNGs.
- The BaseColor, Normal, Roughness, and Metalness maps are each **1024 × 1024**. All 16 meshes share one atlas and UV set. The generator already converts the procedural surfaces to these images.

## Import into Roblox Studio

### CF-05 processor hopper

The industrial processor replacement is in `exports/CF05_Industrial_Processor_Hopper_Roblox.fbx`, with the editable Blender source in `source_models/CF05_Industrial_Processor_Hopper.blend` and three previews named `processor_hopper_01.png` through `03.png`. Import with **Merge Meshes off**, **Anchored on**, and **Add to Workspace**. Rename the model `CF05_Industrial_Processor_Hopper`, then move it into **ServerStorage → ManualAssets**. The source is authored with a floor-level origin and applied transforms. Roblox's visual attachment applies the documented Z-up-to-Y-up correction and places the +X output chute over the belt. It also assigns the orange, teal, dark, and machined-metal colors by component name because Roblox FBX import may not carry Blender viewport material colors. When a line starts, the processor body remains an invisible hitbox while this model supplies the visible machine. If it is absent, the primitive fallback remains available.

1. With **Play stopped**, open the published place or a local test copy. Choose **File → Import** and select `exports/CF04_Industrial_Conveyor_Roblox.fbx`.
2. In the importer, keep **Merge Meshes** off. Enable **Anchored**, **Add to Workspace**, and **Set Pivot to Scene Origin**. Keep **Use Imported Pivot** enabled on each child. Use **World Forward = Front** and **World Up = Top**. The FBX already declares its axes. Leave **Scale Unit** at **Studs** for the visual test below, which fits the imported model to the current conveyor. To preserve the authoring scale for a separate asset test, choose **Meters** and check the dimensions after import. Select the same Creator as the experience if you upload it with the importer.
3. Import and rename the model **CF04_Conveyor**. Expand it and confirm you have 16 MeshParts, including `Moving_Belt_Rubber`, `Moving_Drum_Infeed`, `Moving_Drum_Discharge`, the seven `Moving_Roller_Load_XX` parts, and the four `Moving_Roller_Return_XX` parts. Check that the belt's long dimension runs along X and its thinnest dimension is Y.
4. If the embedded atlas comes through without the full PBR material, use **Asset Manager → Bulk Import** to upload the four PNGs from `exports/textures/`. Assign a `SurfaceAppearance` to each MeshPart with the map IDs below. You can configure one and copy it to the other meshes. Set MeshPart color to white and clear its `TextureID` if you are using `SurfaceAppearance` for color.

   | PNG | SurfaceAppearance property |
   | --- | --- |
   | `CF04_BaseColor.png` | `ColorMap` |
   | `CF04_Normal.png` | `NormalMap` |
   | `CF04_Roughness.png` | `RoughnessMap` |
   | `CF04_Metalness.png` | `MetalnessMap` |

5. With Play stopped, sync Rojo and expand **ServerStorage → ManualAssets** in Explorer. Move **CF04_Conveyor** into **ManualAssets**. If you already have a saved model (`.rbxm` or `.rbxmx`), right-click **ManualAssets**, choose **Insert from File**, and select that model. If you saved a place (`.rbxl` or `.rbxlx`), open it separately and copy just the conveyor model into **ManualAssets** in the game place.
6. Save the game place if you want to reuse the imported template. Rojo preserves manually added instances inside **ManualAssets** when syncing. Restart `rojo serve` and reconnect if the folder does not appear after pulling the update.

[Roblox Studio Importer documentation](https://create.roblox.com/docs/studio/importer)

## Preview the conveyor in Studio Play

1. With Play stopped, confirm the model is named **CF04_Conveyor** in **ServerStorage → ManualAssets**.
2. Press **Play** (F5), stay in **Client** view, and walk to your processor. Studio applies the conveyor visual when each manual or automatic line is created. Automatic lines appear as you unlock them.
3. Deposit a few resources and watch the cans run from processor to selling zone. The visual uses the original conveyor collider and can path. If the visual is missing, check **Output** for an error beginning with `[CF04]`.

The Command Bar helper is optional if you need to recheck existing conveyors after inserting a template during a Studio Play session. Stop Play to discard the overlays.

The current placeholder is 16 × 1.2 × 3.5 studs. The preview script fits the belt length, deck height, and belt width to those dimensions, which compresses the source proportions vertically. The unmodified FBX is the reference for the original proportions. The automatic visual loads in Studio and in published servers when the saved place includes the model and the experience can access its meshes and textures.

## Animation and manual checks

The rollers and drums are rigid parts, each with a separate axle pivot. With the original proportions, spin each about local Z. If Studio recenters a roller on import, check **Use Imported Pivot** and use the **Pivot** editor to place the pivot on the axle center. The manifest gives every pivot in Blender and Studio orientations. A nonuniformly fitted preview can make roller profiles elliptical, so use uniformly scaled assets for the animation check.

The rubber mesh is a stationary closed loop whose **surface** should appear to move. Roblox does not expose a general runtime UV offset on MeshPart `SurfaceAppearance`. The runtime moves lightweight tread markers over the deck and rotates the separately imported rollers while the line is active. This export contains separate rigid parts, with no bone rig or animation clips.

The FBX passed a fresh Blender re-import that checked triangle counts, texture resolution and UVs, stage exclusion, dimensions, orientation, and each pivot. The Roblox importer, asset permissions, and Play-session overlay still need a check in Studio.

## Rebuild in headless Blender

The Cloud environment used Blender **4.3.2** on x86-64 Linux. Its bundled Python includes NumPy. If the executable is absent in a future session, extract the official Blender Linux x64 archive under the workspace and use that executable. [Blender archives](https://download.blender.org/release/Blender4.3/)

From this `assets/` directory, run the following to export and verify the existing source without rewriting it:

```sh
blender --background --factory-startup --python-exit-code 1 \
  --python blender_scripts/check_bpy.py

blender --background --factory-startup --python-exit-code 1 \
  --python blender_scripts/export_roblox_conveyor.py -- --assets .

blender --background --factory-startup --python-exit-code 1 \
  --python blender_scripts/verify_roblox_conveyor.py -- --assets .
```

To rebuild the concept source and renders, run `create_conveyor.py -- --out <separate-assets-directory>` through Blender's `--python` option. That produces the original six-mesh preview export as well. Run `export_roblox_conveyor.py` against the new directory for the independently animated version. The installed Cloud build does not have OpenImageDenoise. The generator renders on CPU with denoising off by default.
