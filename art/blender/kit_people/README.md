# kit_people

The people of Roshar on the four-kit run (P2-75): `PersonRobe` and `PersonCoat` (a woman and a man), `PersonOld` with a
stick, `PersonChild`, `PersonLoad` with bedding, a sack and a pot on the back, `PersonFisher` in a reed hat,
`PersonBasket` (the same one with a basket of fish on the head) and `PersonSpear`, who fights beside them. Farmers and
fishers in wrapped cloth and sandals. Our own shapes: no picture or model of anybody else's is in them (Art Direction, IP
boundary). Proposed 2026-12-29, not ruled.

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/kit_people`; in the cloud `tools/gametools/blendini/cloud/cloud.sh build art/blender/kit_people`), with `common/helpers.py` and `common/figures.py` |
| Export | `game/art/models/kit_people.glb` |
| Facing | Godot -Z, the origin of each on the ground between the feet |
| Triangles | 5,032 for all eight (budget 1,500 each) |
| Used by | `KitPeople`, which gives them their dyes and poses, and `KitFigures` for the one with the spear |

![from the front](kit_people_front_preview.png)

What is `Dye_A` and `Dye_B` takes another colour for each of the four dyes in `KitPeople.DYES`, so the two have to stay
apart from each other on every model. A robe is two halves, one on each thigh: it opens when they stride.
