# well_pool

A Well pool: Investiture pooled faintly in the seams of a fractured pit, the base light layer of Braize, cold and dim
and lit from below.

| | |
| --- | --- |
| Sheet | `game/art/sprites/well_pool.png` (+ `well_pool.json`), built by `src/build.py` |
| Frame size | 120 × 120 (0.05 m a texel: 3 m radius) |
| Frames | 1 |
| fps / loop | 0 / no |
| Kind | top-down ground decal, centred on the pool |
| Used by | the Well pools (`well_pool.gd`), as a projected Decal |

![preview](well_pool_preview.png)

## How it's drawn

A small nonagonal pit in the middle holds the pooled light, brightest at its bottom: a bone heart in a well_glow pool
behind a one-pixel black lip. Nine cracks fan out from its corners (the Nine), of slightly different lengths, with
a short branch off most of them and a few cross-cracks part way round. Between them it is transparent: the ground shows.

Stone splits in straight runs with sudden kinks, so every piece of a crack turns away from the crack's own line (never
from the previous piece, which would add up into a curve). Smooth curving branching veins are Ashynite's language;
these stay angular so the pool reads as fractured stone, not growth.

The light falls off along each crack in hard steps, as the render's light does:

| From the centre | Crack |
| --- | --- |
| under 20 texels | two pixels of well_glow |
| 20–33 | one pixel of well_glow with a sky lip beside it |
| 33–45 | an unlit sky seam |
| beyond | a ground_base tip, which only shows on lit ground |

## Colours

Environment roles only: the Well is never a signal.

| Role | Why |
| --- | --- |
| `well_glow` | the pooled Investiture in the pit and the seams |
| `sky` | the pit's lip and the cracks' shadow sides and unlit stretches: depth |
| `bone` | 14 pixels: the bottom of the pit, the brightest point, where light comes from below |
| `ground_base` | the cracks' tips, fading into the floor |

## Notes for the game

The decal should stay dim: the Well is the quietest light on Braize (environment value range). If it gets its own
glow, keep it small so the seams don't outshine signals.
