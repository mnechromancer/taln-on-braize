# kit_fort

The four-kit run's Fortresses (P2-63): a great column split down the middle by what burns in it, a hood of rocks for its
eye, and nine stones round it that lean in. The nine are its Health: one falls for every ninth it loses, and a lit stump
is left. Three kinds of the same thing, and those in three kinds of rock (P2-160): spikes, tusks and cut-off columns. Our own shape: no picture or model of anybody else's is in it (Art Direction, IP
boundary). Proposed 2026-12-29, not ruled.

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/kit_fort`), with `common/helpers.py`, `common/godot_frame.py` and `common/stones.py` |
| Export | `game/art/models/kit_fort_a.glb`, `_b`, `_c`, `kit_fort_horn_a.glb` to `_c`, `kit_fort_stump_a.glb` to `_c` |
| Facing | Godot +Z, its eye that way at (0, 4.6, 2.3); its origin on the ground in its middle |
| Triangles | 1,500 to 1,800 (budget 1,800 each) |
| Used by | `KitFort`, which gives it its materials and moves its parts |

![a](a_preview.png) ![b](b_preview.png) ![c](c_preview.png)
![horn a](horn_a_preview.png) ![horn b](horn_b_preview.png) ![horn c](horn_c_preview.png)
![stump a](stump_a_preview.png) ![stump b](stump_b_preview.png) ![stump c](stump_c_preview.png)

Parts, each with its origin where it turns: `Half1` and `Half2` at their outer foot, `Stone1` to `Stone9` at the outer
edge of theirs, `Crown` in its middle. `Core`, `Hood` and `Stumps` stay where they are. Materials: `Fort_Stone`,
`Fort_Crack`, `Fort_Light`.
