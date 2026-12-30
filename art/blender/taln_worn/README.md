# taln_worn

Taln as blows leave him (P2-134): the same man as `taln`, twice, with less on him each time, and what came off. The Art
Direction has it that "scars and armor wear accumulate as he survives and all reset on death", so he is whole again when
he comes back.

| | |
| --- | --- |
| Build | `src/build_all.py`, which reads all his shapes and colours from `../taln/src/build_all.py` and leaves some out |
| Export | `game/art/models/taln_worn.glb`: `Worn1` with `Gem1`, `Worn2` with `Gem2`, and `Off1a` to `Off2e` |
| Size | as `taln`; the joints are the same, so `KitTalnCard`'s poses fit all three |
| Triangles | 4,226 for all of it (budget 20,000 each) |
| Used by | `KitFigures` (the two bodies), `KitTalnCard` (which one he has, and what falls off him) |

1. The lower two plates of his shoulder, the plate on his right thigh and a corner of his breastplate are gone.
2. A shard of the breastplate is left where the gem sits. Both shoulders are bare, so is one shin, and there are eleven
   more scars, which light like his old ones.

The pot has nothing happen to it. Build this one again after changing `taln`.

![once, front](taln_worn1_front_preview.png) ![once, back](taln_worn1_back_preview.png)
![twice, front](taln_worn2_front_preview.png) ![twice, back](taln_worn2_back_preview.png)
