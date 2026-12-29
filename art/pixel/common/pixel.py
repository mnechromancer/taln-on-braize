"""Shared by every art/pixel/<asset>/src/build.py: the palette, a frame canvas, hard-edged shapes, and sheet export.

A build script does:

    import os, sys
    sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "..", "common"))
    from pixel import *

    frames = []
    for i in range(4):
        f = Frame(16, 16)
        f.disc(8, 8, 3 + i, "honor")
        frames.append(f)
    write_sheet("mote", frames, fps=8)

Every pixel is either a palette colour or fully transparent: no anti-aliasing, no partial alpha, no colour that is not in
art/palette.json. write_sheet refuses anything else.
"""
import json
import math
import os

from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
SPRITES = os.path.join(ROOT, "game", "art", "sprites")

with open(os.path.join(ROOT, "art", "palette.json"), encoding="utf-8") as _f:
    _PALETTE = json.load(_f)
PALETTE = {**_PALETTE["environment"], **_PALETTE["signal"], **_PALETTE["taln"], **_PALETTE["roshar"]}
ENVIRONMENT_ROLES = set(_PALETTE["environment"])
SIGNAL_ROLES = set(_PALETTE["signal"])


def rgb(role):
    h = PALETTE[role].lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


class Frame:
    """One frame: a grid of palette roles (None = transparent)."""

    def __init__(self, width, height):
        self.width, self.height = width, height
        self.cells = [[None] * width for _ in range(height)]

    def put(self, x, y, role):
        if role is not None and role not in PALETTE:
            raise ValueError(f"'{role}' is not a palette role")
        if 0 <= x < self.width and 0 <= y < self.height:
            self.cells[y][x] = role

    def get(self, x, y):
        return self.cells[y][x] if 0 <= x < self.width and 0 <= y < self.height else None

    def rect(self, x0, y0, w, h, role):
        for y in range(y0, y0 + h):
            for x in range(x0, x0 + w):
                self.put(x, y, role)

    def disc(self, cx, cy, r, role):
        """A filled circle, pixel centres inside the radius (no smoothing)."""
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                    self.put(x, y, role)

    def ring(self, cx, cy, r, thickness, role):
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
                if r - thickness <= d <= r:
                    self.put(x, y, role)

    def polygon_ring(self, cx, cy, r, sides, thickness, role, spin=0.0):
        """An n-sided outline (nine sides: the Nine), drawn by distance to its edges."""
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                px, py = x + 0.5 - cx, y + 0.5 - cy
                a = (math.atan2(py, px) - spin) % (math.tau / sides) - math.pi / sides
                d = math.hypot(px, py) * math.cos(a) / math.cos(math.pi / sides)
                if r - thickness <= d <= r:
                    self.put(x, y, role)

    def line(self, x0, y0, x1, y1, role):
        """Bresenham: one pixel per step, no smoothing."""
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.put(x0, y0, role)
            if x0 == x1 and y0 == y1:
                return
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def outline(self, role, around=None):
        """Draws `role` on every empty pixel touching a filled one (or touching one of `around`'s roles)."""
        hits = []
        for y in range(self.height):
            for x in range(self.width):
                if self.cells[y][x] is not None:
                    continue
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    n = self.get(nx, ny)
                    if n is not None and (around is None or n in around):
                        hits.append((x, y))
                        break
        for x, y in hits:
            self.put(x, y, role)

    def image(self):
        img = Image.new("RGBA", (self.width, self.height), (0, 0, 0, 0))
        px = img.load()
        for y in range(self.height):
            for x in range(self.width):
                role = self.cells[y][x]
                if role is not None:
                    px[x, y] = (*rgb(role), 255)
        return img


def check_image(img):
    """Refuses any pixel that isn't fully transparent or exactly a palette colour."""
    allowed = {rgb(r) for r in PALETTE}
    for (r, g, b, a) in img.getdata():
        if a == 0:
            continue
        if a != 255 or (r, g, b) not in allowed:
            raise ValueError(f"pixel ({r}, {g}, {b}, {a}) is not a palette colour at full alpha")


def write_sheet(asset, frames, fps=8.0, loop=True, columns=None):
    """Packs frames left to right (wrapping after `columns`) into game/art/sprites/<asset>.png, plus <asset>.json with
    each frame's rect and the timing. Returns the sheet path."""
    if not frames:
        raise ValueError("no frames")
    w, h = frames[0].width, frames[0].height
    if any(f.width != w or f.height != h for f in frames):
        raise ValueError("every frame must be the same size")
    cols = columns or len(frames)
    rows = math.ceil(len(frames) / cols)
    sheet = Image.new("RGBA", (w * cols, h * rows), (0, 0, 0, 0))
    rects = []
    for i, frame in enumerate(frames):
        x, y = (i % cols) * w, (i // cols) * h
        sheet.paste(frame.image(), (x, y))
        rects.append([x, y, w, h])
    check_image(sheet)
    os.makedirs(SPRITES, exist_ok=True)
    path = os.path.join(SPRITES, f"{asset}.png")
    sheet.save(path)
    with open(os.path.join(SPRITES, f"{asset}.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump({"frame_size": [w, h], "frames": rects, "fps": fps, "loop": loop}, f, indent=2)
        f.write("\n")
    print(f"{asset}: {len(frames)} frames of {w}x{h} -> {path}")
    return path


def preview(asset, frames, scale=8, background="sky"):
    """A blown-up strip of the frames on a palette background, beside the sources, for looking at."""
    w, h = frames[0].width, frames[0].height
    strip = Image.new("RGBA", (w * len(frames), h), (*rgb(background), 255))
    for i, frame in enumerate(frames):
        strip.alpha_composite(frame.image(), (i * w, 0))
    strip = strip.resize((strip.width * scale, strip.height * scale), Image.NEAREST)
    path = os.path.join(ROOT, "art", "pixel", asset, f"{asset}_preview.png")
    strip.save(path)
    print(f"preview -> {path}")
    return path
