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

A nonagon (the Nine) with one corner pointing up the texture, 4 texels thick (0.2 m), inside transparent. Each state
has its own shape as well as its own colour, so it reads without colour too (the colourblind rule):

| Frame | State | Shape | Colours |
| --- | --- | --- | --- |
| 0 | waiting | the ring, and nine diamonds held just inside it, one per corner | `voidlight_core` ring and diamonds; `voidlight_rim` on the ring's inner edge near each corner and in each diamond's heart |
| 1 | siege | the ring with an ember crack down its middle, and nine teeth from the corners pointing at the centre, closing in | `agony_dark` ring and teeth; `agony_light` crack and tooth centre lines |
| 2 | fallen | the ring broken at its corners into nine separate sides, no marks | `ground_base` only |

The two lit states use their materials' opposite glows (Art Direction, Palette): Voidlight is an *inverted glow*,
dark core and bright rim, so its teal sits on the edges; Agony is ember glowing from inside a crack, so its bright
line runs down the middle. The thin lines are drawn with Bresenham lines corner to corner so their steps are even.

## Notes for the game

- The fallen ring is the ash floor's own colour: on unlit ash it vanishes; it shows only where the ground is lit
  (ground_mid faces). That is the brief (the site goes quiet). If it should stay findable, `sky` is the darker choice.
- The waiting state uses Taln's Voidlight (violet core, teal rim). If the waiting site is meant to read as the
  breaker's (enemy) light rather than Taln's, the palette rule says enemy Voidlight is threat hue, not violet/teal.
- One corner points up the texture (towards the image's top edge); turn the decal if a corner should face a
  particular way in the world.
