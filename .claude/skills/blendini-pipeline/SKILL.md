---
name: blendini-pipeline
description: How Unbroken's 3D art is built, checked and shipped - the asset layout, the Blender 5.2 build scripts and their helpers, the containerised workshop (tools/blendini), and a starter Blender glossary. Preloaded into the blendini agent; useful to any agent touching art/blender/ or game/art/models/.
---

# The 3D art pipeline, for whoever has to run it

## Where things live

```
art/palette.json                  the only colours (Art Direction); helpers.material(role) reads it
art/blender/common/helpers.py     reset, material(role), Mesh (cube, prism, ball, poly_extrude, lathe, drift, masks),
                                  empty, triangles, save_and_export(asset, budget), preview
art/blender/<asset>/
  src/build_all.py                builds the model and exports it
  <asset>.blend                   its Blender file, written by the build
  README.md                       size, triangles, node/material names, mask channels
  *_preview.png                   pictures
game/art/models/<asset>.glb       what the game loads
```

A `build_all.py` starts like this (SRC is set by `blendini build`):

```python
# Blender 5.2. Builds <asset> and exports game/art/models/<asset>.glb.
import os
exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())

reset()
stone = material("ground_mid")
m = Mesh("Ridge")
m.prism(stone, radius=1.0, height=12.0, sides=9, radius_top=0.8)
m.drift(0.08, seed=9)
m.finish()
save_and_export("ridge", budget=2000)
preview("ridge", "front", location=(0, -18, 6), target=(0, 0, 5))
```

## The workshop (containerised tools)

`tools/blendini/blendini.sh` (Git Bash) / `tools\blendini\blendini.ps1` (PowerShell) run a Docker image with Blender
5.2.3, Godot 4.7.2, Python with Pillow and numpy, and a virtual display. The repo is mounted at `/work`;
paths you pass are repo-relative. Godot's import cache in the box is a Docker volume of its own, so the Windows editor's
`game/.godot` is never touched. The image builds on first use and again whenever the Dockerfile or `entry.sh` changes.
The workshop itself is shared with the other game repos through gametools, vendored at `tools/gametools/` (git
subtree; don't edit it here). `tools/blendini/` holds thin wrappers, `gametools.toml` holds what is particular to this
repo, and `tools/gametools/docs/blendini.md` and `quirks.md` have the full reference.
Docker Desktop must be running (`D:\Docker\app\Docker Desktop.exe`; it doesn't start with Windows).

| Command | Does |
|---|---|
| `blendini versions` | prints what is in the box |
| `blendini build art/blender/ridge` | runs `src/build_all.py` (or the one `build_*.py`) with `SRC` set |
| `blendini build art/blender/ridge build_crag.py` | a named build script |
| `blendini run art/blender/ridge/src/fix.py` | `blender -b --python <script>`: your own script |
| `blendini py art/pixel/mote/src/build.py` | plain Python (Pillow, numpy): Pixini's builds |
| `blendini check game/tools/checks/p3_03_checks.gd` | a headless Godot script (models and sprites only) |
| `blendini lint art/blender/ridge/ridge.blend` | the conventions in `gametools.toml`'s `[lint]` (origin at the base) |
| `blendini test [filters]` | the check suites through the runner (only those the box can load) |
| `blendini import` | let Godot import the project into the box's cache |
| `blendini blender --python-expr "import bpy; print(bpy.app.version_string)"` | raw Blender, background |
| `blendini xvfb <command...>` | anything under the virtual display, for pictures |
| `blendini shell` | a bash prompt inside |

Every command echoes the real line it runs, prefixed `»`. Quote that line when explaining what happened.

**The box can't load the slice**: it has no build of the swarm GDExtension (`src/swarm/`), only the host does. Checks that need the
slice, and in-game captures, run on the host with the console exe (CLAUDE.md).

### What a headless Blender call is

`blender -b` starts Blender with no window ("background"). `--python script.py` runs a script with `bpy` (Blender's
Python API) loaded; `--python-expr "..."` runs one expression; `--` separates Blender's own flags from the script's.

## Conventions the game relies on (art/README.md)

- Metres. Blender is Z-up, Godot Y-up: exports use `export_yup=True`, so Blender (x, y, z) → Godot (x, z, −y). Props
  face −Y in Blender (+Z in Godot). Origin on the floor at the footprint centre.
- Flat named materials from palette roles (`Env_GroundMid`, `Sig_Honor`), no textures, no UVs, flat shading. Only signal
  roles and `well_glow` may glow. Masks a shader reads go in vertex colour `COLOR_0`, documented per asset.
- Budgets: swarm ≤ 1,500 triangles, Taln ≤ 20,000, miniboss ≤ 10,000, breaker ≤ 30,000, kit pieces ≤ 2,000.
  `save_and_export` refuses to export over the budget you pass.
- The game renders small and scales up whole (around 360 lines tall): model big planes and a clear silhouette; a facet
  under a few internal pixels disappears.
- Names are a contract once code uses them: never rename a node or material a scene or check looks up.

## Glossary starter (grow `docs/art/blender-glossary.md`)

- **mesh**: a shape made of points (vertices), lines between them (edges) and the flat surfaces they bound (faces).
- **face / normal**: a flat polygon; its normal is the direction it points, used for lighting and for "which side is out".
- **flat shading**: each face lit as one flat colour, so facets show; the opposite, smooth shading, blends across edges.
- **origin**: the model's own (0, 0, 0), the point Godot places when it puts the model somewhere.
- **modifier / apply**: a non-destructive operation stacked on a mesh (Solidify, Boolean, Array); apply bakes it in.
- **material slot**: a named colour assigned to some faces of a mesh.
- **vertex colour**: a colour stored on each corner of each face; here it carries masks a shader reads, not paint.
- **bpy / bmesh**: Blender's Python API; `bmesh` is its mesh-editing toolkit (faces, edges, verts as Python objects).
- **glTF / .glb**: the model file format the game loads; `.glb` is the single-file binary flavour.
- **headless / background mode**: Blender or Godot running with no window, driven by a script.
