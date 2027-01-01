# auntie

The animal that carries people out of their valley on the four-kit run's fourth map on Roshar, The Pass (P2-62). A walking
hill: six legs like pillars, a low wedge of a head with two feelers, a back of flat stone plates laid over each other, and
grass where dust has gathered. On top a floor of planks with baskets, a rolled tent and a cloth on four poles. Our own
shape: no picture or model of anybody else's is in it (Art Direction, IP boundary). Proposed 2026-12-29, not ruled.

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/auntie`), with `common/helpers.py` and `common/godot_frame.py` |
| Export | `game/art/models/auntie.glb` |
| Facing | Godot +Z, her origin on the ground under her middle |
| Triangles | 2,416 (budget 5,000) |
| Used by | `KitAuntie`, which gives her her materials and moves her joints |

![from the front](front_preview.png) ![from the side](side_preview.png)

About 5 m to the floor on her back, 7.4 m with the cloth, 14 m from tail to head. One can stand on her.

Seventeen parts, each an object with its origin at the joint it turns about: `Body`, `Load`, `Head`, `FeelerL` and
`FeelerR`, and `Leg` and `Foot` with a side and a number (1 is the front pair). A part hangs from the one it moves with.

Three legs swing while three stand (`KitAuntie.FIRST`): a front and a back one on one side, the middle one on the other.

## What you learned

- **A cloth needs a back.** The first one was two loose sheets, and the game draws only the front of a face: from below
  and from one side it wasn't there. Closing its edges makes one body of it, and Blender then knows which way is out.
