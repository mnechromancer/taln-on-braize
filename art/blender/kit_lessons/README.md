# kit_lessons

What stands at a place on Roshar for each lesson people know there, in the four-kit run's five Desolations (P2-174).

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/kit_lessons`), with `common/helpers.py`, `common/godot_frame.py` and `common/stones.py` |
| Export | `game/art/models/kit_lessons.glb` |
| Facing | Godot +Z in the file; `KitTaught` turns each to where they come from |
| Used by | `KitTaught` (which piece for which lesson, where it stands). `Les_Coal` and `Les_Flame` glow there, everything else is a stone's shader in the material's own color |

![front](kit_lessons_front_preview.png)

| Node | Lesson | What it is |
| --- | --- | --- |
| `Forge`, `Rack` | bronze | a hearth with a block to beat on and three blades; six spears and two shields |
| `Awning`, `Cot` | surgeons | a cloth over a bed and a bowl; one more bed (not used yet) |
| `Cellar` | cellars | a hatch in the ground, one half open |
| `Tablets`, `Tablets2` | letters | slabs they write on, leaning on poles. Wider than high and with square corners: rounded ones looked like graves |
| `Fire`, `Flame` | signal fires | a basket of wood on three poles; what burns in it once it is lit |
