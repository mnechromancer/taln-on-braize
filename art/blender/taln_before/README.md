# taln_before

Taln as he was on Roshar (P2-59), for the three runs of "Roshar, before" only. No scars and no bindings, one whole suit
of plate, a short beard, hair tied back and a short cloak in the colour the people there wear (`cloth`, palette group
`roshar`). Proposed 2026-12-29, not ruled; `before` in `kit_figure_tuning.tres` turns it off.

| | |
| --- | --- |
| Build | `src/build_all.py`, which reads the legs, the pot, the gem and the joints from `../taln/src/build_all.py` |
| Export | `game/art/models/taln_before.glb` |
| Size | as `taln`; the joints are the same, so `KitTalnCard`'s poses fit both |
| Triangles | 2,244 (budget 20,000) |
| Used by | `KitFigures` on the maps that aren't at the Well, for him and for the copies of him |

Where `taln` has cracks (the bright mask), the edges of the breastplate and of both shoulder plates light instead.

![front](taln_before_front_preview.png) ![back](taln_before_back_preview.png)
