# Art sources

Everything the game shows is built here by scripts, then exported into `game/art/`. The scripts are the source of
truth: never hand-edit a file a script makes. Run every script through the workshop (`tools/blendini/blendini.sh`),
never a host Blender.

```
art/
  palette.json               the Art Direction palette by role: the only colours any script may use
  blender/                   3D models (Blendini)
    common/helpers.py        palette materials, the mesh builder, vertex-colour masks, export, preview renders
    common/figures.py        shapes, body parts and joints for figures that walk (Taln, kit_foes, kit_trades, kit_army, kit_people)
    common/empty.py          plates, eyes, claws and feet of the Empty (kit_foes, kit_trades)
    <asset>/
      src/build_all.py       builds the model and exports it
      <asset>.blend          its Blender file, written by the build
      README.md              what it is, its size, triangle count, node and material names
      *_preview.png          pictures
  pixel/                     2D pixel art (Pixini)
    common/pixel.py          palette, canvas, shapes, sheet packing, PNG + JSON export
    <asset>/
      src/build.py           draws the frames and writes the sheet
      README.md              what it is, frame size, frames, timing, where the game uses it
    font/                    the game's own letters: src/letters.txt, src/build.py (needs fonttools)
  sound/                     sounds, made by arithmetic (Node, no packages)
    <place>/
      src/synth.js           every take of every sound
      src/build.mjs          writes the picked takes
      picks.json             which take of each the game plays
      README.md              what each is, when it plays, how to swap one
    kits/                    the four-kit run's: src/sounds.js (made with lane's synth.js), src/build.mjs
    music/                   its music: src/music.js (made with both of the others), src/build.mjs
game/art/
  models/<asset>.glb         what the game loads
  fonts/slab.ttf             the game's own letters
  sprites/<asset>.png        sprite sheets, with <asset>.json beside them: frame rects and timing
  sounds/<place>/<key>.wav   sounds, one file for each thing that happens
```

## Contracts the game relies on

- **Colour**: models and sprites use only `palette.json`'s colours. Environment roles never carry a signal hue, and
  signal hues appear only on things the player must read (Art Direction, Palette system).
- **Models**: metres; Blender is Z-up and exports use `export_yup=True`, so Blender (x, y, z) becomes Godot (x, z, −y).
  Props face −Y in Blender (+Z in Godot). Origin on the floor at the model's footprint centre. Flat named materials
  (`Env_GroundBase`, `Sig_Honor`, ...), no textures, no UVs. Vertex colour `COLOR_0` carries masks where a shader needs
  one (Taln's ember cracks, the swarm's eye band); each asset's README says which channel means what. On a figure from
  `figures.py`, `COLOR_0`'s alpha is the body part, and the node's extras hold `joints` and `front`.
- **Triangle budgets** (Art Direction, Technical art constraints): swarm enemy ≤ 1,500; Taln ≤ 20,000; miniboss
  ≤ 10,000; breaker ≤ 30,000; kit pieces ≤ 2,000.
- **Names are a contract**: node and material names that game code or checks look up are never renamed.
- **Sprites**: hard pixel edges, no anti-aliasing, no partial alpha (a pixel is on or off), drawn at the internal pixel
  scale (one sprite pixel = one screen pixel of the low-resolution render). Godot imports them with nearest filtering
  and no mipmaps.
