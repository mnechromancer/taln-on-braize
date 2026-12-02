# The Shelf's kit (P3-03)

Modular pieces that dress Tier I's CSG in `game/tools/build_braize_slice.gd`. The CSG keeps collision; each piece
encloses the CSG it sits on (faces 5–8 cm outside it, drifting further out only), so the CSG's faces stay hidden and
nothing z-fights. `game/tools/checks/p3_03_checks.gd` proves it by sampling every exposed CSG face.

Build: `tools/blendini/blendini.sh build art/blender/shelf_kit` writes one `.glb` per piece into
`game/art/models/kit/`, `shelf_kit.blend` (all pieces in a row) and `lineup_preview.png` (an orthographic modelling
picture with a raking sun; the game has no sun). Pieces are modelled in Godot's frame (`common/godot_frame.py`), so
the numbers in `src/build_all.py` read straight against the builder's.

| Piece (`.glb`) | Node | Size (m) | Triangles | Dresses |
|---|---|---|---|---|
| `ridge_a`, `ridge_b`, `ridge_c` | `RidgeA/B/C` | 4.2 × ~12.5 × ~2.6 | 84, 84, 100 | Ridge I, one every 4 m (neighbours overlap 10 cm). A leans 2.5° north, B 2.5° south, C 1° with a 0.55 m plinth to 5 m: a step too tall |
| `wall_block` | `WallBlock` | 2.1 × ~3.07 × ~1.3 | 38 | ShelfWallA (6), ShelfWallB (5). Leans 2.5°; low crest 5–9 cm over the CSG top so overlapping ends don't z-fight |
| `plateau` | `Plateau` | nonagon r 12.05, 1.53 tall | 176 | ShelfPlateau (radius 12, 1.5 m). Flat top 3 cm up; a Well seam round its foot |
| `ledge_block` | `LedgeBlock` | 10.1 × 3.03 × 10.1 | 116 | ShelfLedge. Flat top 3 cm up; Well seam at its foot |
| `ramp_20` | `Ramp20` | 4.1 wide, 1.5 rise | 16 | The plateau's three ramps; scaled ×2 along run and rise for the ledge's 3 m ramp. Slope 2.5 cm (5 cm scaled) over the CSG's |
| `crag_a` | `CragA` | ~4 × 4.6 × ~4 | 104 | Accretion: a leaning stump, a sunken block, a slab; a Well fracture |
| `crag_b` | `CragB` | ~6 × 4.3 × ~5 | 220 | Accretion: three drums, steps too tall, Well seams between, an arc of something buried |
| `pillar` | `Pillar` | ~1.8 × 6.85 × ~1.8 | 136 | One of the ninefold ring; leans 2.5° under an oversized capital |

Budget: 2,000 triangles a piece (`export_glb` refuses more).

**Origins** sit on the floor at the footprint centre, except the ramp's, which sits at the middle of the slope's
footprint (top edge + run / 2 along its fall line). The ramp falls toward its local +X; walls and ridges run along
local X, the Shelf's side at +Z.

**Materials** (names are a contract; `EnvDressing` maps them to the pixel render's `braize_flat` materials):

- `Env_GroundBase`: every body.
- `Env_WellGlow`: Well seams (plateau and ledge feet, crag fractures, the pillar's foot), glowing; in game they show
  as the ground's seams do (ground base + well glow × `render_tuning.seam_glow`).

**Collider marks**: `Collider_*` empties (crags: `Collider_Stump`; `Collider_Base`, `Collider_Stack`; pillar:
`Collider_Shaft`). The builder stands a nine-sided CSG cylinder on each in the raised geometry: radius = the empty's
x scale, height = its y scale (in Godot). They sit inside the leaning shapes, so they're smaller than what you see.

No vertex-colour masks.
