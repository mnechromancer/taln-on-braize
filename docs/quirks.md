# Workshop quirks

Behaviours of Blender, the glTF exporter, Godot's importer and the box that cost time to find. Game-agnostic ones
only; a game's own findings stay in that repo's agent memory. First collected in friendsloppirates (October 2026).

## Godot's import cache

- **Godot never reads a `.glb` or `.png` directly**, only its imported copy under `.godot/`. `entry.sh` re-imports
  when art is newer than `.godot/blendini_imported` and says so on a `»` line. Scratch files under `tmp/` and `wt/`
  are never auto-imported: run `blendini import` once after copying a model there.
- **The box and the host share `.godot/`** unless `godot_cache = "volume"`. Don't swap a `.glb` in the working tree
  while a background check runs.
- **A Git LFS pointer file imports as a broken resource**, and a suite that loads it hits a script error and never
  quits. If a check hangs on a fresh clone, look at the first bytes of the model before anything else.
- **Import compression can make slivers the model doesn't have.** Imported meshes carry the compression flag, and a
  point shared by two material surfaces can come back about 0.2 mm apart. Before fixing an overlap an in-engine
  audit reports, measure the `.glb` itself; zero overlaps in the file means the importer made it, and only the
  `.glb.import` setting can change that.
- **To test an import setting without touching the committed one**, copy the `.glb` to `tmp/<x>/` with a copy of its
  `.import` minus the `uid=`, `path=` and `dest_files=` lines.
- **Worktrees work with the box**: run the wrapper inside the worktree and it mounts that worktree. Its first Godot
  run imports the whole project.

## The glTF exporter

- **Exporter version changes vertex colours.** Files whose `asset.generator` is `Khronos glTF Blender I/O v5.2.39`
  have white `COLOR_0` (RGB and alpha) on every material slot but the first; v5.2.41, the one in the box, writes all
  of them. Read the generator string of the committed `.glb` before a rebuild, to know whether baked AO or
  alpha-driven motion will change.
- **Triangle order is not stable run to run** for spheres and tori: the same build gives a different `.glb`
  byte-wise with identical triangles. Compare models order-free, never with `cmp`.
- **The glTF importer keeps each primitive's points separate**, so per-point probes on an imported `.glb` see seams
  that the source mesh does not have.

## Rendering pictures

- **Workbench renders print `EGL Error (0x3009): EGL_BAD_MATCH`** three times in the box. The PNGs still save.
- **Vertex-colour (AO) renders look washed out** under the default view transform. Set
  `scene.view_settings.view_transform = 'Standard'`.
- **A still render can't show a z-fight between exactly matching triangles**: the same face wins every frame. Show
  it with a section instead (Workbench `show_xray`, orthographic side view, the covering objects hidden). Two
  different triangles in one plane do show, as speckle stripes, with the game's near and far planes.
- **An orthographic camera's `clip_start` and `clip_end` are two cutting planes.** Set them just in front of and
  behind one part to cut a section through a big mesh.
- **To see holes, turn on `scene.display.shading.show_backface_culling`**; the game culls back faces and the default
  viewport does not.
- **Material colours of an imported `.glb`** sit in a MIX node's `B_Color` input (times `COLOR_0`). Copy that into
  `material.diffuse_color` and render with `color_type='MATERIAL'`.
- **`shot` in the box is software Vulkan** (lavapipe, 32-bit float depth). It is correct but not the owner's GPU:
  flicker counts are far smaller than on real hardware. Use it for stills and layout, not for flicker budgets.

## Scripts and hosts

- **Host Python on Windows writes CRLF in text mode.** Write repo files with `newline="\n"` or in binary.
- **Don't name a scratch script `inspect.py`, `json.py` or any stdlib name**: it shadows the module for every script
  run from that folder.
- **`blendini build` sets `SRC`** to the asset's `src/` folder. A script that expects another variable needs a
  fallback from `SRC`.
- **Compare ring and cap planes, not just centres**, when checking that two parts line up: the same centre and
  radius can hide a rotation.
- **On Windows PowerShell 5.1 a `.ps1` without a byte-order mark is read as ANSI**, which garbles `»`.
  `blendini.ps1` is saved with one; keep it when editing.
