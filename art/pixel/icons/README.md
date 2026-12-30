# icons

The four-kit run's icons and faces: kits, abilities, enemies, memories, stations, menu rows, and who is talking.

| | |
| --- | --- |
| Sheet | `game/art/sprites/icons.png` (+ `icons.json`), built by `src/build.py` |
| Size | icons 16 x 16, faces 24 x 24 |
| Count | 144 icons, 5 faces |
| Kind | screen only, drawn at 1, 2 or 3 times its size, never between |
| Used by | `KitIcons` (by name), `KitIcon` (on a screen), `StoryPath` |

![preview](icons_preview.png)

## How they are drawn

Each icon is a map of letters in one of the `.txt` files in `src/`: `@ name`, then 14 rows of 14 (22 of 22 for a face).
A letter is a color of `art/palette.json`; `KEY` in `build.py` says which. The script puts a one-pixel outline of `sky`
round it, so an icon can be made out on any ground.

- `kits.txt`: a kit has its own color, and so do its abilities.
- `things.txt`: what the HUD counts, and the enemies. Theirs is violet and red, elites have gold.
- `story.txt`: his memories, and what is different at each station.
- `menus.txt`: rows of the menus.
- `roshar.txt`: the Desolations before Braize, in the colors only they have.
- `faces.txt`: Taln, Taln with 3 and with 6 memories gone, Toa'uma, and whoever else has Toa'uma's voice.

## A new one

Add its map to a `.txt`, run `python3 art/pixel/icons/src/build.py`, let the editor import it, and ask for it by name.
Look at it at 32 pixels beside its neighbours: the outline shape has to tell it apart before the colors do.

## Does it say what it means?

Put some twenty on one picture with numbers, their meanings in plain words on a list in another order, and have somebody
who has never seen them match the two (2026-12-30: small models, one a sheet). What is taken for something else twice is
drawn anew. What helped: a sign everybody knows (a broken heart, a road to a flag) before a scene, one thing before two,
and the UI's own words again: the moon is a quiet spell, so the moon struck out is none.
