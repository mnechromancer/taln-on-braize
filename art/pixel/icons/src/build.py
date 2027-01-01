# Pixini. Builds game/art/sprites/icons.png: every icon the four-kit run's screens use, 16x16 each, with a one-pixel
# outline of sky black, and icons.json, which says where each is. An icon is a map of letters in the .txt files beside
# this one: "@ name", then fourteen rows of fourteen (the outline goes round them); faces are 24x24, in faces.txt.
# KitIcons draws them at whole multiples only.
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "common"))
from pixel import PALETTE, ROOT, SPRITES, Frame, check_image, rgb  # noqa: E402
from PIL import Image  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
SIZE = 16
FACE = 24
COLUMNS = 16
KEY = {
    ".": None, "k": "sky", "G": "ground_base", "M": "ground_mid", "B": "bone", "W": "well_glow", "H": "honor",
    "e": "stoneward_dark", "E": "stoneward_light", "v": "void_dark", "V": "void_light", "C": "voidlight_rim",
    "A": "ashynite", "o": "agony_dark", "O": "agony_light", "T": "threat", "R": "void_crack", "Y": "rayse_gold",
    "S": "skin", "d": "day_low", "D": "day_high", "r": "rock", "L": "rock_light", "c": "crem", "g": "grass", "s": "storm",
    "w": "water", "h": "cloth",
}


def read(path, size=SIZE):
    icons, name = {}, None
    for number, line in enumerate(open(path, encoding="utf-8"), 1):
        line = line.rstrip("\n")
        if line.startswith("@ "):
            name = line[2:].strip()
            if name in icons:
                raise ValueError(f"{path}:{number}: a second {name}")
            icons[name] = []
        elif line:
            if len(line) != size - 2 or any(c not in KEY for c in line):
                raise ValueError(f"{os.path.basename(path)}:{number}: '{line}' in {name}, {len(line)} wide")
            icons[name].append(line)
    for name, rows in icons.items():
        if len(rows) != size - 2:
            raise ValueError(f"{name} has {len(rows)} rows")
    return icons


def frame(rows):
    f = Frame(len(rows) + 2, len(rows) + 2)
    for y, row in enumerate(rows):
        for x, letter in enumerate(row):
            f.put(x + 1, y + 1, KEY[letter])
    f.outline("sky")
    return f


icons = {}
for name in ("kits", "things", "story", "menus", "roshar", "cycle", "modes", "pairs"):
    icons.update(read(os.path.join(HERE, name + ".txt")))
faces = read(os.path.join(HERE, "faces.txt"), FACE)
rows = -(-len(icons) // COLUMNS)
sheet = Image.new("RGBA", (COLUMNS * SIZE, rows * SIZE + FACE), (0, 0, 0, 0))
at = {}
for i, (name, drawn) in enumerate(icons.items()):
    at[name] = [i % COLUMNS * SIZE, i // COLUMNS * SIZE]
    sheet.paste(frame(drawn).image(), tuple(at[name]))
faces_at = {}
for i, (name, drawn) in enumerate(faces.items()):
    faces_at[name] = [i * FACE, rows * SIZE]
    sheet.paste(frame(drawn).image(), tuple(faces_at[name]))
check_image(sheet)
sheet.save(os.path.join(SPRITES, "icons.png"))
with open(os.path.join(SPRITES, "icons.json"), "w", encoding="utf-8", newline="\n") as f:
    json.dump({"size": SIZE, "icons": at, "face_size": FACE, "faces": faces_at}, f, indent=1)
    f.write("\n")
view = Image.new("RGBA", sheet.size, (*rgb("ground_base"), 255))
view.alpha_composite(sheet)
view.resize((view.width * 5, view.height * 5), Image.NEAREST).save(os.path.join(ROOT, "art", "pixel", "icons", "icons_preview.png"))
print(len(icons), "icons,", len(faces), "faces")
