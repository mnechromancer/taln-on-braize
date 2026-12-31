# kit_fused

The three Fused of the four-kit run's cycle of Desolations (P2-173): **Empty** like [kit_foes](../kit_foes/README.md), built for
one movement each. Invented for this game; no canon Fused type (Art Direction, IP boundary).

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/kit_fused`), with `common/helpers.py`, `common/figures.py` and `common/empty.py` |
| Export | `game/art/models/kit_fused.glb` |
| Facing | Godot +Z in the file; the node's extras say so |
| Used by | `KitFigures._read_fused` (pictures, gaits and poses), only where a run has some (`KitRun.has_fused`); `SwarmType.figure` in `game/data/swarm/kits/fused_*.tres` names them |

![front](kit_fused_front_preview.png)

| Node | Figure | Known by |
| --- | --- | --- |
| `FusedSkater` | `fused_skater` | long legs on two runners, bent forward, blades along its arms |
| `FusedDiver` | `fused_diver` | low and wide, two scoops for hands, plates over its back |
| `FusedLifter` | `fused_lifter` | hangs in the air, no use for its legs, wide open arms |
