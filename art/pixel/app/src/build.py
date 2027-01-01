# Pixini. What the game shows before it runs: game/art/sprites/app_icon.png, the picture of the program (Taln before what
# burns behind him, 32x32 made big), and game/art/sprites/splash.png, the first picture in the window while the engine starts
# (320x180, the game's own letters). project.godot names both; the Mac and Windows apps take the icon from there.
#     python3 art/pixel/app/src/build.py
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "common"))
from pixel import SPRITES, check_image, rgb  # noqa: E402
from PIL import Image, ImageDraw, ImageFont  # noqa: E402

FACE = (0, 160, 24, 184)
BIG = 32
sheet = Image.open(os.path.join(SPRITES, "icons.png")).convert("RGBA")
face = sheet.crop(FACE)


def disc(image, at, radius, color):
    for y in range(image.height):
        for x in range(image.width):
            if (x + 0.5 - at[0]) ** 2 + (y + 0.5 - at[1]) ** 2 <= radius ** 2:
                image.putpixel((x, y), (*rgb(color), 255))


icon = Image.new("RGBA", (32, 32), (*rgb("sky"), 255))
disc(icon, (16, 15), 14, "agony_dark")
disc(icon, (16, 15), 12, "agony_light")
icon.alpha_composite(face, (4, 8))
picture = icon.copy()
# Corners like steps, so it stands beside other programs' pictures.
for corner in ((4, 0), (2, 1), (1, 2), (1, 3)):
    for i in range(corner[0]):
        for x in (i, 31 - i):
            for y in (corner[1], 31 - corner[1]):
                icon.putpixel((x, y), (0, 0, 0, 0))
icon.save(os.path.join(os.path.dirname(__file__), "..", "icon_preview.png"))
icon.resize((32 * BIG, 32 * BIG), Image.NEAREST).save(os.path.join(SPRITES, "app_icon.png"))

splash = Image.new("RGBA", (320, 180), (*rgb("sky"), 255))
letters = Image.new("L", splash.size, 0)
font = ImageFont.truetype(os.path.join(SPRITES, "../fonts/slab.ttf"), 24)
draw = ImageDraw.Draw(letters)
draw.fontmode = "1"
wide = draw.textlength("Taln", font=font)
draw.text(((320 - wide) // 2, 96), "Taln", fill=255, font=font)
splash.paste(Image.new("RGBA", splash.size, (*rgb("honor"), 255)), mask=letters.point(lambda v: 255 if v > 127 else 0))
splash.alpha_composite(picture, (144, 58))
splash.save(os.path.join(SPRITES, "splash.png"))
for name in ("app_icon.png", "splash.png"):
    image = Image.open(os.path.join(SPRITES, name))
    check_image(image)
    print(name, image.size)
