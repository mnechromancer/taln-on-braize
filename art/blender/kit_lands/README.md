# kit_lands

What stands far behind each map of Braize (P2-96): twelve ruins too big for anybody, and nobody knows what they were. Our
own shapes. Proposed 2026-12-30, not ruled.

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/kit_lands`), with `common/helpers.py`, `common/godot_frame.py` and `common/stones.py` |
| Export | `game/art/models/kit_lands.glb` |
| Facing | Godot +Z, each with its origin on the ground in its middle |
| Triangles | 32,256 together (budget 62,400), up to 5,500 for one, and a map shows one |
| Used by | `KitLandmark`, which `KitPlace` makes from the map's `KitLand` |

![front](front.png)

From the left: `stones` (a piece of the ground on its side), `view` (nine bent claws), `gates` (nine frames in each
other), `field` (a broken wheel), `two` (a mountain in two halves with nine stitches), `descent` (nine terraces),
`three` (stones lined up in nine squares), `stair` (nine steps that stop), `count` (a wall with nine strokes), `gaps` (a
fallen bridge).

`round` (P2-123) isn't among them: it goes all the way round its map, 121 m from the middle, and is only seen from the
inside. What a well would be lined with, if somebody had dug one as wide as a town, in nine pieces. Its origin is the
map's middle, not its own foot.

`turns` (P2-142) is nine millstones on one another, each with a piece out of it, no two of those over each other.

Each is a body, named as the map, and nine parts `<map>_1` to `<map>_9`, each with a light. Materials: `Land_Stone`,
`Land_Light`. `COLOR_0`'s red is a stone's own shade, its blue how much of its part's light falls on it, so the stone
round a light goes dark with it (`shaders/kit_land.gdshader`).

The build draws one picture of each (`<map>_preview.png`), which git leaves out. `front.png` is the first ten.
