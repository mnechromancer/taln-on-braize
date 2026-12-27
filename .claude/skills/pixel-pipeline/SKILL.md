---
name: pixel-pipeline
description: How Unbroken's 2D pixel art is built, checked and shipped - the sprite layout, the Pillow build scripts and their helpers (art/pixel/common/pixel.py), the palette rules, running them in the art workshop container, how the game imports sheets, and a starter pixel-art glossary. Preloaded into the pixini agent; useful to any agent touching art/pixel/ or game/art/sprites/.
---

# The pixel art pipeline

## Where things live

```
art/palette.json                  the only colours (Art Direction)
art/pixel/common/pixel.py         Frame (put, rect, disc, ring, polygon_ring, line, outline), write_sheet, preview
art/pixel/<asset>/
  src/build.py                    draws the frames, writes the sheet
  README.md                       frame size, frames, fps, where the game uses it
  <asset>_preview.png             a blown-up strip
game/art/sprites/<asset>.png      the sheet
game/art/sprites/<asset>.json     {"frame_size": [w, h], "frames": [[x, y, w, h], ...], "fps": 8, "loop": true}
```

A `build.py`:

```python
# Pixini. Builds game/art/sprites/mote.png: the Investiture mote, 4 frames of 8x8 at 8 fps.
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "common"))
from pixel import Frame, write_sheet, preview

frames = []
for i in range(4):
    f = Frame(8, 8)
    f.disc(4, 4, 2 + (i % 2) * 0.6, "honor")
    frames.append(f)
write_sheet("mote", frames, fps=8)
preview("mote", frames)
```

Run it: `tools/blendini/blendini.sh py art/pixel/mote/src/build.py` (Git Bash) or
`tools\blendini\blendini.ps1 py art/pixel/mote/src/build.py` (PowerShell). Docker Desktop must be running
(`D:\Docker\app\Docker Desktop.exe`). The `»` line is the command that ran.

## Rules the game and checks rely on

- Palette roles only (`honor`, `threat`, `ground_mid`, ...), each pixel fully opaque or fully transparent.
  `write_sheet` refuses anything else; the P3 checks read every sheet again.
- Environment roles for environment marks (Well pools, wear); signal roles only for what the player must read.
  Threat magenta-red is the enemy's alone; Agony and Stoneward warmth are Taln's alone. On the four-kit run the enemy's
  are the `void_*` roles, with `rayse_gold` for elites (Art Direction v1.4).
- Draw at 1×: one sprite pixel = one pixel of the low-resolution render. At the default framing Taln is about 30 pixels
  tall and a swarm walker about 18, so a pickup is 6–8 pixels and a ground decal for a 4.5 m ring is about 70 across.
- Telegraphs and stains are ground decals seen from above; the game projects them onto the ground.
- Every frame of a sheet is the same size. Timing lives in the JSON, not in code.
- Godot imports sheets with nearest filtering and no mipmaps (the project default for the sprites folder); never
  pre-scale a sheet.

## Glossary starter (grow `docs/art/pixel-glossary.md`)

- **1× / native scale**: the sprite at its real size, one image pixel per game pixel; judge readability here.
- **cluster**: a group of same-coloured pixels that reads as one shape; stray single pixels read as noise.
- **dithering**: alternating two colours in a pattern (a checker) to suggest a third or a soft edge, without new colours.
- **jaggies**: stair-steps along a line; even steps read clean, uneven ones read as wobble.
- **flipbook / sprite sheet**: an animation stored as frames side by side in one image, played by stepping through them.
- **palette lock**: drawing only with a fixed set of colours, so everything on screen agrees.
- **sub-pixel animation**: suggesting movement smaller than a pixel by shifting colours rather than position.
