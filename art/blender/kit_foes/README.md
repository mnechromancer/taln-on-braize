# kit_foes

The four enemies of the four-kit run (P2-44): **Empty**. Carapace plates held in the air by a red light, and nobody inside.
Jamison picked them from three families on 2026-12-26. They are invented for Braize; no canon Fused type (Art Direction,
IP boundary).

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/kit_foes`), with `common/helpers.py`, `common/figures.py` and `common/empty.py` |
| Export | `game/art/models/kit_foes.glb` |
| Facing | Godot −Z. The swarm turns by +Z, so `SwarmServer` adds half a turn |
| Used by | `KitFigures` (their pictures, their gaits and what they do); `SwarmType.figure` in `game/data/swarm/kits/` names them |

![front](kit_foes_front_preview.png) ![side](kit_foes_side_preview.png)

| Node | Figure | Height | Triangles (budget 1,500) | Known by |
| --- | --- | --- | --- | --- |
| `KitWalker` | `kit_walker` | 1.8 m | 566 | one horn, one shoulder plate, gaps where the rest of a body was |
| `KitRunner` | `kit_runner` | 1.0 m | 380 | horned, on all fours, low and long |
| `KitSlinger` | `kit_slinger` | 2.1 m | 586 | a crown of spikes, a red shard held over its head |
| `KitBrute` | `kit_brute` | 2.5 m | 584 | horns, a chest split by light, one huge arm |

| Material | Role | On |
| --- | --- | --- |
| `Env_Bone_84`, `Env_Bone_68` | `bone` | the carapace, outside |
| `Sig_Threat_85` | `threat` | the inside of the plates and the threads between them |
| `Sig_Threat` | `threat` | eyes and cores |

The run shows none of these colours as they are (P2-48): `KitLook.worn` turns `bone` into the enemy's stone and `threat`
into its light, red where it is brightest (`kit_sides_tuning.tres`). `COLOR_0`'s
alpha is the body part and the node's extras hold the joints, as in [taln](../taln/README.md).

The others of a kind (P2-137) have the same joints, height and light and have kept another part of what they were. The
swarm's come out in all of a kind's bodies, by `KitFigures.dress` and `others` in `kit_figure_tuning.tres`.

![others](kit_foes_others_preview.png)

| Node | Figure | Triangles | What it has kept |
| --- | --- | --- | --- |
| `KitWalkerB` | `kit_walker_1` | 620 | one tall horn, its back with three spines, its right side |
| `KitWalkerC` | `kit_walker_2` | 556 | a long face, both shoulders, a belt, its shins; nothing where its chest was |
| `KitRunnerB` | `kit_runner_1` | 418 | a ridge down its back, a tail with a plate at the end |
| `KitBruteB` | `kit_brute_1` | 636 | one horn and one arm, twice what it needs of both |

## What you learned

- **A crowd needs few bodies.** Three walkers are enough that nobody sees the same one twice at a glance. What makes them
  differ is the outline: a horn, a shoulder, a gap you can see through. A different plate on the chest does nothing at
  40 pixels.
- **Two colours can make a hollow thing.** Each plate is pale outside and red inside. Nothing says "empty" but that the
  red shows through the gaps, and it still shows at 20 pixels tall.
