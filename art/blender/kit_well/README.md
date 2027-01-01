# kit_well

What stands round the Well on the four-kit run (P2-140): nine stones with its light in them, in three kinds. One goes
dark for each ninth of it that is gone. Our own shapes. Proposed 2026-12-30, not ruled.

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/kit_well`), with `common/helpers.py`, `common/godot_frame.py` and `common/stones.py` |
| Export | `game/art/models/kit_well.glb` |
| Facing | Godot +Z, each stone with its origin at its foot, 4.35 m from the middle of the pool |
| Triangles | 4,522 together (budget 5,200); a map shows a third of them |
| Used by | `KitWell`; which kind a map has is its `KitLand.well` |

![front](front_preview.png)

Parts: `Slab1` to `Slab9` (leaning slabs, broken off slantwise), `Horn1` to `Horn9` (bent out and in again) and `Stump1`
to `Stump9` (three or four columns of six sides), 1.0 to 3.9 m high, and `SlabRim`, `HornRim`, `StumpRim`, the low stones
that hold the pool. Materials: `Well_Stone`, `Well_Light`. `COLOR_0`'s red is a stone's own shade.
