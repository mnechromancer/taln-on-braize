"""The game's own letters as a font: game/art/fonts/slab.ttf out of letters.txt.

    pip install fonttools
    python3 art/pixel/font/src/build.py

Every pixel of a letter is a square of the outline, so it is crisp at any size and
whole at a multiple of twelve: 12 is one pixel a square, 24 two, 36 three.
A picture of all of them is written beside this folder (letters_preview.png).
"""
import os

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../../../game/art/fonts/slab.ttf")
PIXEL = 100
# An em is twelve pixels: a capital, two under it, one over it.
HIGH, UNDER, CAPITAL = 12, 2, 9
SPACE, APART = 4, 1


def read(path):
    letters, name = {}, None
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if line.startswith("; ") or not line:
            continue
        if line.startswith("@ "):
            word = line[2:]
            name = chr(int(word[2:], 16)) if word.startswith("U+") else word
            letters[name] = [0, []]
        elif line.startswith("top "):
            letters[name][0] = int(line[4:])
        else:
            letters[name][1].append(line)
    for name, (_, rows) in letters.items():
        if len({len(row) for row in rows}) != 1:
            raise ValueError(f"{name}: its rows aren't equally wide")
    return letters


def draw(top, rows):
    pen = TTGlyphPen(None)
    for i, row in enumerate(rows):
        high = (CAPITAL - top - i) * PIXEL
        at = 0
        while at < len(row):
            if row[at] != "#":
                at += 1
                continue
            end = at
            while end < len(row) and row[end] == "#":
                end += 1
            pen.moveTo((at * PIXEL, high - PIXEL))
            for to in ((at * PIXEL, high), (end * PIXEL, high), (end * PIXEL, high - PIXEL)):
                pen.lineTo(to)
            pen.closePath()
            at = end
    return pen.glyph()


def main():
    letters = read(os.path.join(HERE, "letters.txt"))
    names = {one: "u%04X" % ord(one) for one in letters}
    glyphs = {".notdef": TTGlyphPen(None).glyph(), "space": TTGlyphPen(None).glyph()}
    wide = {".notdef": (SPACE * PIXEL, 0), "space": (SPACE * PIXEL, 0)}
    for one, (top, rows) in letters.items():
        glyphs[names[one]] = draw(top, rows)
        wide[names[one]] = ((len(rows[0]) + APART) * PIXEL, 0)
    font = FontBuilder(HIGH * PIXEL, isTTF=True)
    font.setupGlyphOrder(list(glyphs))
    font.setupCharacterMap({ord(" "): "space", 0xA0: "space", **{ord(one): name for one, name in names.items()}})
    font.setupGlyf(glyphs)
    font.setupHorizontalMetrics(wide)
    font.setupHorizontalHeader(ascent=(HIGH - UNDER) * PIXEL, descent=-UNDER * PIXEL)
    font.setupNameTable({"familyName": "Slab", "styleName": "Regular"})
    font.setupOS2(sTypoAscender=(HIGH - UNDER) * PIXEL, sTypoDescender=-UNDER * PIXEL, usWinAscent=(HIGH - UNDER) * PIXEL, usWinDescent=UNDER * PIXEL)
    font.setupPost()
    # The same file every time, whenever it is built.
    font.font.recalcTimestamp = False
    font.font["head"].created = font.font["head"].modified = 0
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    font.save(OUT)

    shown = ImageFont.truetype(OUT, 24)
    lines = ["ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz", "0123456789 .,:;!?'\"-+/%()\u2026\u00d7", "The Well stands", "Where He Kept the Count",
             "Taln  3:48  194  97%  36 m/s"]
    picture = Image.new("RGB", (560, 32 * len(lines) + 16), "#0b0b0e")
    pen = ImageDraw.Draw(picture)
    pen.fontmode = "1"
    for i, line in enumerate(lines):
        pen.text((12, 8 + 32 * i), line, font=shown, fill="#cfe8ff")
    picture.save(os.path.join(HERE, "../letters_preview.png"))
    print(len(letters), "letters")


if __name__ == "__main__":
    main()
