# kit_roots

What hangs under the four-kit run's map and is seen from there alone (P2-112): nine roots of their stone under each
Fortress and under the Thunderclast while it kneels, nine strands of light under the Well. One goes for each ninth that
is gone. Our own shapes. Proposed 2026-12-30, not ruled.

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/kit_roots`), with `common/helpers.py`, `common/godot_frame.py` and `common/stones.py` |
| Export | `game/art/models/kit_roots.glb` |
| Facing | Godot +Z, each with its origin at the ice, where it hangs from; they go down |
| Triangles | 2,898 together (budget 3,000) |
| Used by | `KitRoots`; the Thunderclast's are a Fortress's, 1.7 times as big |

![front](front_preview.png)

Parts: `Root1` to `Root9`, 5 to 10 m long, and `Strand1` to `Strand9`, 13 to 21 m. Materials: `Root_Stone`,
`Root_Crack`, `Root_Light`. `COLOR_0`'s red is a stone's own shade. The strands swing in the shader (`kit_glow`, `sways`).
