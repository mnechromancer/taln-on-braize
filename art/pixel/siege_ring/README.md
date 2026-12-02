# siege_ring

The breaker site's ground ring: a nine-sided ring on the ground around the site, in one of three states.

| | |
| --- | --- |
| Sheet | `game/art/sprites/siege_ring.png` (+ `siege_ring.json`), built by `src/build.py` |
| Frame size | 180 × 180 (0.05 m a texel: the corners sit at 4.475 m, the trigger ring's 4.5 m) |
| Frames | 3: 0 waiting, 1 siege, 2 fallen |
| fps / loop | 0 / no: the frames are states, not an animation. Show the frame for the site's state |
| Kind | top-down ground decal, centred on the site |
| Used by | the breaker site (`breaker_site.gd`), as a projected Decal |

![preview](siege_ring_preview.png)

## How it's drawn

A nonagon (the Nine) with one corner pointing up the texture, 4 texels thick (0.2 m), inside transparent. The
breaker is the enemy's, so its ring is the enemy's hue (spec v1.11): the two lit states share `threat`, and each state
has its own shape, so they read apart without colour (the colourblind rule):

| Frame | State | Shape | Colours |
| --- | --- | --- | --- |
| 0 | waiting | the ring, and nine diamonds held just inside it, one per corner | `threat` ring and diamonds; `sky` in each diamond's heart |
| 1 | siege | the ring with a dark crack down its middle, and nine teeth from the corners pointing at the centre, closing in | `threat` ring and teeth; `sky` crack and tooth centre lines |
| 2 | fallen | the ring broken at its corners into nine separate sides, no marks | `sky` only |

The thin lines are drawn with Bresenham lines corner to corner so their steps are even.

## Notes for the game

- The fallen ring is a dark scar (`sky`) on the ash, so it stays findable on unlit ground.
- One corner points up the texture (towards the image's top edge); turn the decal if a corner should face a
  particular way in the world.
