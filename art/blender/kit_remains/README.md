# kit_remains

What he left on a map of Braize and finds there the next time he comes (P2-94): his wall worn down to stumps, his Cairn
slipped, and a bush where he went down. The Thunderclasts' own models lie where he broke them and his soldiers kneel in
their own pictures, so neither has a model here. Our own shapes. Proposed 2026-12-29, not ruled.

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/kit_remains`), with `common/helpers.py`, `common/godot_frame.py` and `common/stones.py` |
| Export | `game/art/models/kit_remains.glb` |
| Facing | Godot +Z, each with its origin on the ground in its middle |
| Triangles | 754 together (budget 1,400) |
| Used by | `KitRemains`, `KitCairn` and `KitBush`, through `KitRemains.piece` |

![front](front_preview.png)

Parts: `Stump1` to `Stump4`, what is left of a block of his wall (nothing over 0.9 m, he walks over them), `Cairn`,
`Bush` and `Pods`. Materials: `Left_Stone`, `Left_Stalk`, `Left_Pod`. `COLOR_0`'s red is a stone's own shade.
