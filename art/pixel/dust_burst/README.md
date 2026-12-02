# dust_burst

Stoneward's ground-slam dust, played once when Settle lands: a low crown of angular dust shoved outward from the slam,
a few ochre stone chips thrown up and falling, then the dust settling back into the floor.

| | |
| --- | --- |
| Sheet | `game/art/sprites/dust_burst.png` (+ `dust_burst.json`), built by `src/build.py` |
| Frame size | 48 × 32 |
| Frames | 8 |
| fps / loop | 14 / played once (~0.57 s); hide it after the last frame |
| Kind | billboard flipbook, drawn at 1 sprite pixel = 1 internal pixel |
| Anchor | bottom centre, on the ground: the bottom row is the ground line. The slam's centre is the boundary between columns 23 and 24, so the frame's centre |
| Used by | Settle's cast (Stoneward), through PixelFlipbook |

![preview](dust_burst_preview.png)

## How it's drawn

Stoneward is slam, crack, settle: angular, faceted, grid-aligned, always touching the ground. So no round puffs. Each
plume is a straight-edged spike built row by row from the ground up, leaning away from the slam, and shaded like a
small pyramid lit by Taln at the centre: the long face turned to him lit, the short face turned away in shade.

| Frame | Beat |
| --- | --- |
| 0 | impact: a low wedge hugging the ground |
| 1–2 | burst and peak: the crown shoots out and up (18 px at its tallest), chips leave |
| 3 | hang: the tops shear flat, still lit |
| 4–5 | slump: lower, wider, the bone light gone |
| 6–7 | settle: ledges in the floor's own colour, the chips landed and fading into the floor |

The settle is slower than the burst: the last four frames change little, so the ease-out happens through spacing,
not extra frames. The light leaves in steps (bone, then ground_mid, then ground_base, the colour of the ash floor),
so the dust sinks into the ground instead of popping out.

## Colours

| Role | Why |
| --- | --- |
| `ground_mid` | the dust's face lit by Taln |
| `bone` | the edge of each spike facing Taln, and a freshly sheared top: the brightest environment value, only where his light reaches |
| `ground_base` | the shaded faces, and all the dust once it settles (it is the floor's colour, so it disappears into ash) |
| `stoneward_light` | the facet of a flying chip that catches the light, one corner, jumping each frame so the chip tumbles |
| `stoneward_dark` | the chip's shaded facets, and the whole chip for two frames after it lands |

The warm ochre is allowed only because this is Taln's own tree (warmth belongs to Taln).
