# taln

Taln, the player character (P3-04): heavy, patched infantry built as a wide planted triangle. He has a wide stance, a
flared plate skirt and squared, mismatched shoulders, with his head sunk low between them. A peakspren gem sits on his
chest plate and the Ashynite vessel hangs on his left hip, seeping green.

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/taln`) |
| Export | `game/art/models/taln.glb`; Godot saves its two meshes as `game/art/models/taln_body.res` and `taln_gem.res` (set in `taln.glb.import`) |
| Size | about 1.85 m tall; origin on the floor between his feet |
| Triangles | 1,120 (budget 20,000). He is 30 to 40 internal pixels tall, so more facets would not show |
| Facing | Godot −Z (his walking direction in `taln.gd`). He is built facing Blender −Y and turned 180° at the end |
| Pose | static, standing planted |
| Used by | `game/scenes/taln.tscn`: the `Body` node (`TalnModel`, `taln_model.gd`) and the `Gem` node (`ToaumaGem`). The collision capsule is unchanged |

![front](taln_front_preview.png) ![back](taln_back_preview.png) ![in game](taln_game_preview.png)

## Objects

| Object | Godot node | What drives it |
| --- | --- | --- |
| `Taln` | `Body` | `TalnModel` replaces each surface's material with `shaders/taln_body.gdshader`. `AgonyBody` sets the ember per instance |
| `Gem` | `Gem` at (0, 1.3, −0.45) | `toauma_gem.gd` (its glow with Toa'uma). The origin is at the gem's centre |

## Materials (palette roles, flat, no textures)

| Material | Role | On |
| --- | --- | --- |
| `Env_Bone` | `bone` | his main plates: the brightest environment value, so he reads first |
| `Env_GroundMid` | `ground_mid` | the mismatched, replaced plates |
| `Env_GroundBase` | `ground_base` | mail and padding between plates; the cracks at rest |
| `Sig_StonewardDark` | `stoneward_dark` | leather bindings and straps (warmth belongs to Taln) |
| `Env_Sky` | `sky` | the visor slit |
| `Sig_Ashynite` (glow 1.2) | `ashynite` | the vessel's seep at its seams |
| `Env_BoneVessel` | `bone` | the vessel's glazed ceramic, in its own slot so it can change later |
| `Sig_StonewardLight` (glow 0.6) | `stoneward_light` | the gem (on `Gem`) |

In game, `TalnModel` draws each plate unlit at `self_light` (0.85) of its palette colour, with the stepped light on top.
His own light sits inside him, so without that base he would render near black. Glowing slots show their full colour.

## The Ember mask (vertex colour `COLOR_0`)

`taln_body.gdshader` lights Agony's ember (Art Direction, VFX: the Agony table) only where the mask allows it at the
current stage. `AgonyBody` sets the stage (0 to 4) and the energy.

| COLOR_0 | Where | Lit from |
| --- | --- | --- |
| (1, 0, 0) | joint seams: knees, waist, elbows, shoulders, gorget and neck ring | stage 1 (25%) |
| (0, 1, 0) | the spreading cracks across the torso, front and back | stage 2 (50%) |
| (0, 0, 1) | the bright cracks: greaves, forearms, pauldrons, the helm | stage 3 (75%) |
| (0, 0, 0) | every other armour face | stage 4 (100%), at `full_body_share` (0.4) of the energy |
| (1, 1, 1) | never: the vessel and the visor | never |

The shoulder seams and the neck ring sit on top of him, so the 25% stage shows from the overhead camera.

## What you learned

- **Vertex colour as data.** COLOR_0 here is not paint. Each face carries a code (red, green, blue, black or white)
  that the shader reads to decide when that face glows. One mesh and one draw call give five glow zones.
- **The render colour attribute.** Blender's glTF exporter only writes the colour attribute marked for rendering
  (`render_color_index`). Float colours skip the sRGB conversion, so a 1.0 stays exactly 1.0 in the game.
- **Axis swaps.** Blender is Z-up, Godot is Y-up: Blender (x, y, z) becomes Godot (x, z, −y). Characters walk facing
  Godot −Z, so Taln is turned 180° before export.
- **Big planes for a small picture.** At 30 to 40 pixels tall a 2 cm detail disappears. Every part here is at least
  about 6 cm, one internal pixel.
