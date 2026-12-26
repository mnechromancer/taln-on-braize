# kit_clast

The Thunderclast of the four-kit run (P2-48): a giant that got up out of the ground. Boulders and splinters of the map's
own stone round a core that shows red wherever two stones don't meet. Our own shape: no picture or model of anybody
else's is in it (Art Direction, IP boundary).

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/kit_clast`), with `common/helpers.py` and `common/godot_frame.py` |
| Export | `game/art/models/kit_clast_heavy.glb`, `kit_clast_lean.glb` |
| Facing | Godot +Z, its origin on the ground between its feet |
| Used by | `KitClast`, which gives it its materials and moves its joints; `KitClastTuning.body` says which one |

![heavy](heavy_front_preview.png) ![heavy, from the side](heavy_side_preview.png)
![lean](lean_front_preview.png) ![lean, from the side](lean_side_preview.png)

| Body | Height | Triangles (budget 6,000) | Known by |
| --- | --- | --- | --- |
| heavy | about 10 m | 3,492 | a mane of splinters, a face like an arrowhead, hands as big as Taln |
| lean | about 12 m | 2,674 | ribs over a red core, long arms |

Fifteen parts, each an object with its origin at the joint it turns about: `Hips`, `Chest`, `Head`, and `Arm`, `Fore`,
`Hand`, `Thigh`, `Shin`, `Foot` with `R` or `L` after it. A part hangs from the one it moves with.

| Material | What the game makes of it |
| --- | --- |
| `Clast_Stone` | the enemy's stone (`KitSidesTuning`), with red cracks over some of it. `COLOR_0`'s red is each stone's own shade |
| `Clast_Crack` | the core and the eyes' slits: red, brighter as it gets up |

## What you learned

- **A crack can be a gap.** No crack is modelled or painted on: the red is one simple shape inside, and the stones over
  it leave spaces. Move a stone and the crack moves with it.
- **An origin is a joint.** An object turns about its origin, so an arm whose origin is at the shoulder needs no bones to
  swing: the game turns the object.
