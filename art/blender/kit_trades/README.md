# kit_trades

The four-kit run's enemies with a trade, and its elites (P2-49): **Empty**, like [kit_foes](../kit_foes/README.md), and each
carries what it needs for its trade. Invented for Braize; no canon Fused type (Art Direction, IP boundary).

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/kit_trades`), with `common/helpers.py`, `common/figures.py` and `common/empty.py` |
| Export | `game/art/models/kit_trades.glb` |
| Facing | Godot +Z in the file; the node's extras say so |
| Used by | `KitFigures._read_trades` (their pictures, gaits and poses); `SwarmType.figure` in `game/data/swarm/kits/` names them |

![front](kit_trades_front_preview.png)

| Node | Figure | Known by |
| --- | --- | --- |
| `KitShield` | `kit_bearer` | a slab as wide as it is, a crack of light across it |
| `KitShieldBare` | `kit_bearer_bare` | the same without its slab, arms free |
| `KitLamp` | `kit_lamp` | too much light for one shell, plates apart round it |
| `KitDuelist` | `kit_duelist` | two long blades with a gold edge, a crest |
| `KitStudent` | `kit_student`, `kit_student_<kit>` | rows of scales, a gold feather in its crown |
| `KitPorter` | `kit_porter` | four legs, a roof of plates, gold horns, its light hanging underneath |

All within the 1,500 triangles of a swarm enemy. `Env_Bone_62` and `Env_Bone_74` are only on the Student's scales: the game
makes four more figures of it by giving those two a kit's color. `stoneward_light` (gold) is only on elites.
