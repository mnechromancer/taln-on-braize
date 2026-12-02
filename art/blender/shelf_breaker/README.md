# The Shelf's breaker (P3-03)

The Tier I breaker's model, standing at its site, (−80, 0, 80) in the slice. A unique architectural silhouette
(Art Direction, Silhouette language: 3.0+ × Taln): three legs 120° apart, each bowing out and then in over three
segments (nine in all) with seam collars at the two knuckles, holding a crown of three nine-sided drums that widen
upward, toothed with nine spikes and tilted 4°, with a spike hanging from it toward the middle.

Build: `tools/blendini/blendini.sh build art/blender/shelf_breaker` writes `game/art/models/shelf_breaker.glb`,
`shelf_breaker.blend`, `front_preview.png` and `game_angle_preview.png` (orthographic modelling pictures with a sun).

| | |
|---|---|
| Height | 12.4 m (6.2 × Taln's 2 m) |
| Footprint | feet 6.6 m from the centre; the site's 4.5 m trigger ring stays open, the spike's tip 3.4 m up |
| Triangles | 1,204 (budget 30,000) |
| Origin | on the floor at the site's centre |

**Nodes**: `ShelfBreaker` (the mesh); `Collider_Foot0`–`2` (empties: the builder stands a nine-sided CSG cylinder of
radius x scale and height y scale on each, inside the legs, so the feet block).

**Materials** (names are a contract):

- `Env_GroundBase`: the body. `EnvDressing` on the slice's `Breaker` node maps it to the pixel render's material.
- `Breaker_Seam`: the knuckle collars, the crown's two seams and the spike's two bands. Exported glowing in
  threat (the enemy's hue); in game `BreakerSite` gives these surfaces its state material (waiting, siege, fallen), shared with
  its ring and beacon.

No vertex-colour masks.
