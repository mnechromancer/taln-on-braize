# taln

Taln, the player character (P3-04; new body in P2-44): broad, planted, bareheaded. Dark hair and a beard, bare arms with
old scars, patched plate over the rest of him, a plate skirt over his thighs. A peakspren gem sits on his breastplate and
the Ashynite vessel hangs on his left hip, seeping green. Jamison picked him without a helmet on 2026-12-26.

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/taln`), with `common/helpers.py` and `common/figures.py` |
| Export | `game/art/models/taln.glb`; Godot saves its two meshes as `game/art/models/taln_body.res` and `taln_gem.res` (set in `taln.glb.import`) |
| Size | 1.89 m tall; origin on the floor between his feet |
| Triangles | 2,130 (budget 20,000). He is about 60 pixels tall at 3 cm a pixel, so more facets would not show |
| Facing | Godot −Z (his walking direction in `taln.gd`). `figures.py` works in the game's axes, so nothing is turned |
| Pose | standing. On the four-kit run `KitTalnCard` poses him by his joints; everywhere else he stands |
| Used by | `game/scenes/taln.tscn`: the `Body` node (`TalnModel`, `taln_model.gd`) and the `Gem` node (`ToaumaGem`). The collision capsule is unchanged. On the four-kit run `KitFigures` reads the same .glb for his pictures |

![front](taln_front_preview.png) ![back](taln_back_preview.png) ![in game](taln_game_preview.png)

## Objects

| Object | Godot node | What drives it |
| --- | --- | --- |
| `Taln` | `Body` | `TalnModel` replaces each surface's material with `shaders/taln_body.gdshader`. `AgonyBody` sets the ember per instance |
| `Gem` | `Gem` at (−0.115, 1.365, −0.255) | `toauma_gem.gd` (its glow with Toa'uma). The origin is at the gem's centre |

`Taln` carries two extras that `FigureModel` reads: `joints` (height and depth of hip, knee, shoulder, elbow, neck and
cloth) and `front` (which way he faces).

## Materials (palette roles, flat, no textures)

A number at the end of a name is a shade: `Env_Bone_74` is `bone` at 74%.

| Material | Role | On |
| --- | --- | --- |
| `Env_Skin` | `skin` | face, neck, arms and hands. The one colour that is only his (Art Direction v1.3) |
| `Env_Bone`, `Env_Bone_86`, `Env_Bone_74` | `bone` | his plates, the worn ones darker |
| `Env_GroundMid` | `ground_mid` | the mismatched, replaced plates |
| `Env_GroundBase`, `Env_GroundBase_82` | `ground_base` | mail and padding between plates |
| `Env_Sky` | `sky` | hair, beard and eyes |
| `Env_SkyCrack` | `sky` | the cracks in his plate at rest, in their own slot |
| `Sig_StonewardDark_90` to `_40` | `stoneward_dark` | leather, straps, cloth and boots (warmth belongs to Taln) |
| `Sig_Ashynite` (glow 1.2) | `ashynite` | the vessel's seep at its seams |
| `Env_BoneVessel` | `bone` | the vessel's glazed ceramic, in its own slot so it can change later |
| `Sig_StonewardLight` (glow 0.6) | `stoneward_light` | the gem (on `Gem`) |

As a mesh, `TalnModel` draws each plate unlit at `self_light` (0.85) of its palette colour, with the stepped light on top.
His own light sits inside him, so without that base he would be near black. Glowing slots show their full colour.

## The Ember mask (vertex colour `COLOR_0`)

`taln_body.gdshader` lights Agony's ember (Art Direction, VFX: the Agony table) only where the mask allows it at the
current stage. `AgonyBody` sets the stage (0 to 4) and the energy.

| COLOR_0 | Where | Lit from |
| --- | --- | --- |
| (1, 0, 0) | joint seams: knees, waist, elbows, shoulders | stage 1 (25%) |
| (0, 1, 0) | the scars on his arms and face, and the cracks across the breastplate | stage 2 (50%) |
| (0, 0, 1) | the bright cracks: greaves, forearms, pauldrons | stage 3 (75%) |
| (0, 0, 0) | all the rest of him | stage 4 (100%), at `full_body_share` (0.4) of the energy |
| (1, 1, 1) | never: the vessel and his eyes | never |

Alpha is the body part a face belongs to, (15 − number) / 15, numbered as in `PARTS` in `figures.py`: body, thighs,
shins, arms, forearms, head, cloth. On the four-kit run the same marks become inks (`FigureModel.Kind`), and they glow
with his speed.

## What you learned

- **Vertex colour as data.** COLOR_0 here is not paint. Each face carries a code (red, green, blue, black or white)
  that the shader reads to decide when that face glows, and in alpha which limb it is on. One mesh, five glow zones and
  eleven body parts, with no skeleton.
- **A hidden mesh can still be the source.** On the four-kit run he is a picture 3 cm a pixel. The picture is drawn from
  this model while playing, so a change here shows there with nothing else to rebuild.
- **The render colour attribute.** Blender's glTF exporter only writes the colour attribute marked for rendering
  (`render_color_index`). Float colours skip the sRGB conversion, so a 1.0 stays exactly 1.0 in the game.
- **Big planes for a small picture.** At 3 cm a pixel a 2 cm detail disappears. Scars and seams are at least 3 cm wide.
