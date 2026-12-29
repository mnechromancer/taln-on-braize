# lake

What stands and lies about at The Lake, the four-kit run's fifth map on Roshar (P2-74): two huts on posts whose roofs are
old boats turned over, a rack for fish, a pole with a mark for how high the water is, a flat boat, a basket and a fish.
Our own shapes: no picture or model of anybody else's is in them (Art Direction, IP boundary). Proposed 2026-12-29, not
ruled.

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/lake`; in the cloud `tools/gametools/blendini/cloud/cloud.sh build art/blender/lake`), with `common/helpers.py` and `common/godot_frame.py` |
| Export | `game/art/models/lake.glb`: `Hut`, `HutLong`, `Rack`, `Pole`, `Punt`, `Basket`, `Fish` |
| Facing | Godot +Z, the origin of each on the ground under its middle |
| Triangles | 2,656 for all seven |
| Used by | `KitLake`, which says where each stands (`STANDS`, `PUNTS`) and draws the baskets and fish as many |

![from the front](front_preview.png)

The boats float while the lake is in and lie over on one side in the mud: `KitLake` does that, the model has one way up.
