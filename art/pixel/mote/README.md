# mote

The Investiture mote, the pickup the swarm drops: a small faceted shard of Honor light that turns and glints.

| | |
| --- | --- |
| Sheet | `game/art/sprites/mote.png` (+ `mote.json`), built by `src/build.py` |
| Frame size | 8 × 8 |
| Frames | 4 |
| fps / loop | 7 / looping (a turn every ~0.57 s) |
| Kind | billboard, drawn at 1 sprite pixel = 1 internal pixel |
| Anchor | centre. The shard's centre column is x = 3 (it is 7 wide in an 8-wide frame, column 7 empty), so its true middle is half a pixel left of the frame's |
| Used by | the mote (MoteServer pickups), via the mote shader |

![preview](mote_preview.png)

## How it's drawn

A kite-shaped shard: a short crown on top and a long point below, so it reads as a crystal splinter rather than a round
gem. The outline is fixed in every frame; only the colours inside move (*sub-pixel animation*):

- frames 0–2: a two-pixel dark band rolls across the lower facets, left, centre crease, right: the shard turning;
- frame 3: the glint: no dark band, and the four outline tips flip to Honor for one frame, a small + sparkle.

The crown is always lit, so Honor is the colour you read at any frame.

## Colours

| Role | Why |
| --- | --- |
| `honor` | the signal: Investiture pickups are Honor hue (Art Direction, Palette) |
| `sky` | the outline, the same black the 3D render draws silhouettes in, so the mote sits in the same picture |
| `well_glow` | the shaded facet. Honor alone is one flat value and the shard reads as a flat blob; sky as the shade merges with the outline and the shard shrinks to half its size. well_glow is the cold mid value of Investiture itself (the Well's pooled light), so the dark facet stays in the same cold family and the shard reads faceted. It covers at most 4 of 16 inner pixels |
