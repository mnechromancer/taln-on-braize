# ash_walker

The ash walker, the Fused swarm's basic walker (P3-04). It is spindly and hunched, with a bent spine, a head held low
and forward, digitigrade legs and arms that reach past its knees. Carapace spikes run along its back.

| | |
| --- | --- |
| Build | `src/build_all.py` (`tools/blendini/blendini.sh build art/blender/ash_walker`) |
| Export | `game/art/models/ash_walker.glb`; Godot saves its mesh as `game/art/models/ash_walker_mesh.res` (set in `ash_walker.glb.import`) |
| Size | 1.28 m tall, 0.68 × Taln (Art Direction: swarm 0.5 to 0.9 × Taln) |
| Triangles | 318 (budget 1,500): hundreds share the screen |
| Facing | Godot +Z, the swarm's forward (SwarmServer turns each one by `atan2(x, z)`). Built facing Blender −Y |
| Origin | on the floor under its mass. It leans 0.28 m ahead of its feet, so the SwarmServer's separation circle sits under its body |
| Used by | `game/data/swarm/ash_walker.tres` (mesh) with `ash_walker_material.tres`. The commander and hunter keep their placeholders |

![front](ash_walker_front_preview.png) ![side](ash_walker_side_preview.png)

## One object, `AshWalker`

The game draws it in the SwarmServer's MultiMesh with `shaders/swarm_enemy.gdshader`, not with the materials in the
file. Those materials (`Env_GroundMid` body, `Sig_Threat` eyes) are for the previews and the checks.

The shader contract is kept:

- `base_offset = 0` in its material, so the shader's vertex bob lifts the whole body from the floor.
- The MultiMesh custom data stays phase, flash, age, rooted. The shader reads them as before.
- The eyes: COLOR_0 red is 1 on the two eye faces and 0 elsewhere. `eye_from_mask = true` in its material makes the
  shader take the eyes from the mask. They also sit inside the shader's default eye band (1.0 to 1.1 m up, 0.03 to
  0.11 m off centre, in front), so the band and the mask agree.

## What you learned

- **Budgets for crowds.** 318 triangles × 400 walkers is about 127,000 triangles on screen. Taln alone may have more,
  because there is only one of him.
- **A MultiMesh** draws one mesh many times in one call. Each copy has its own transform plus four numbers of custom
  data (here: phase, flash, age, rooted) that the shader reads per copy.
- **Origin placement is gameplay.** The C++ treats the origin as the walker's foot circle, so the origin goes under the
  mass, not under the feet.
- **A mask over a band.** The eye band finds eyes by position and breaks when the model changes. A COLOR_0 mask goes
  with the faces wherever they are.
