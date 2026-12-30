# font

The game's own letters: titles, the names of places, what he has to do now, warnings and numbers on the four-kit
run (spec v2.22). What has to be read at length stays in the engine's own font.

| | |
|---|---|
| Font | `game/art/fonts/slab.ttf`, built by `src/build.py` out of `src/letters.txt` |
| Size | a capital is 9 pixels high, a small letter 7, an em 12 |
| Count | 80 letters, digits and signs |

![preview](letters_preview.png)

Every pixel of a letter is a square of the font's outline, so it is sharp in every window. Ask for whole multiples:
`MenuLook.title(text, 2, color)` is two pixels of the canvas to each of theirs, `MenuLook.in_slab(label)` turns a
label that is there already.

## A new letter

Add its rows to `letters.txt`, run `python3 art/pixel/font/src/build.py` (it needs `pip install fonttools`) and let
the editor import it. `p2_108` says which sign of the run's words has none.
