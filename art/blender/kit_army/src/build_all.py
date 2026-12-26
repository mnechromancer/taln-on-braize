# Blender 5.2. Builds whoever fights beside Taln on the four-kit run (P2-44) and exports game/art/models/kit_army.glb:
# one object each, KitShield, KitHound, KitSling, KitBull, KitLantern, KitGiant (the Summoner's), KitGuard (the Well's)
# and KitWarden (a wall that got up).
#
# Field stones stacked on each other, no two alike, with a line of light in every joint. The stones are the kit's own
# colour, darker; the light is its full colour (Voidlight's rim for the army, Honor for the Well's guards, Stoneward
# for wardens), so whose side one is on shows from across the map.
#
# Origin on the floor, facing Godot -Z like Taln. COLOR_0 red marks the light; its alpha is the body part (figures.py).
import os
exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "figures.py"), encoding="utf-8").read())  # noqa: F821

# Heights and depths of hip, knee, shoulder, elbow, neck and cloth.
MAN = [0.70, 0.0, 0.36, 0.0, 1.10, 0.0, 0.80, 0.0, 1.2, 0.0, 1.0, 0.1]
HOUND = [0.52, 0.30, 0.28, 0.34, 0.54, -0.30, 0.28, -0.32, 0.72, -0.46, 0.6, 0.1]
BULL = [0.82, 0.62, 0.42, 0.68, 0.84, -0.60, 0.42, -0.62, 1.1, -1.1, 1.0, 0.1]
GIANT = [1.75, 0.05, 0.9, 0.0, 3.0, 0.0, 2.0, 0.0, 3.2, -0.1, 3.0, 0.1]


def pile(f, part, stones, seed, glow=0.40):
    """Stones on each other, (x, y, z, wide, high, deep) from the bottom or the top; the light sits in each joint."""
    f.on(part)
    for i, (x, y, z, wide, high, deep) in enumerate(stones):
        f.rock("stone" if (i + seed) % 3 else "stone2", (x, y, z), (wide, high * 1.16, deep), seed + i)
        if i:
            px, py, pz, pwide = stones[i - 1][:4]
            f.tube("light", [(px + (x - px) * q, py + (y - py) * q, pz + (z - pz) * q, min(wide, pwide) * glow)
                             for q in (0.15, 0.85)], 6)


def man(f, h, w, seed, with_arms=True):
    for k, side in SIDES:
        pile(f, "thigh" + side, [(k * w * 0.25, h * 0.42, 0, w * 0.46, h * 0.18, w * 0.48),
                                 (k * w * 0.28, h * 0.265, 0, w * 0.42, h * 0.21, w * 0.46)], seed + k)
        pile(f, "shin" + side, [(k * w * 0.30, h * 0.16, 0, w * 0.36, h * 0.13, w * 0.40),
                                (k * w * 0.31, h * 0.075, -0.02 * h, w * 0.50, h * 0.15, w * 0.64)], seed + 3 + k)
    pile(f, "body", [(0, h * 0.50, 0, w * 0.86, h * 0.17, w * 0.62), (0, h * 0.68, 0, w * 1.12, h * 0.25, w * 0.74)], seed + 5)
    f.on("head")
    f.tube("light", [(0, h * 0.76, 0, w * 0.16), (0, h * 0.88, -w * 0.05, w * 0.16)], 6)
    f.rock("stone2", (0, h * 0.90, -w * 0.08), (w * 0.46, h * 0.19, w * 0.48), seed + 9)
    f.block("light", (0, h * 0.90, -w * 0.31), (w * 0.24, h * 0.022, 0.05))
    if not with_arms:
        return
    for k, side in SIDES:
        pile(f, "arm" + side, [(k * w * 0.60, h * 0.75, 0, w * 0.46, h * 0.18, w * 0.46),
                               (k * w * 0.68, h * 0.60, -0.01, w * 0.34, h * 0.20, w * 0.36)], seed + 12 + k)
        pile(f, "fore" + side, [(k * w * 0.70, h * 0.51, -w * 0.04, w * 0.30, h * 0.12, w * 0.32),
                                (k * w * 0.72, h * 0.40, -w * 0.10, w * 0.42, h * 0.19, w * 0.46)], seed + 15 + k)


def beast(f, long, h, w, seed, head):
    pile(f, "body", [(0, h * 0.66, long * 0.34, w * 0.86, h * 0.44, long * 0.38), (0, h * 0.70, 0, w * 0.92, h * 0.46, long * 0.40),
                     (0, h * 0.76, -long * 0.32, w * 1.10, h * 0.56, long * 0.40)], seed, 0.30)
    hy, hz, size = head
    f.on("head")
    f.rock("stone2", (0, hy, hz), (size * 0.9, size * 0.85, size * 1.35), seed + 7)
    f.tube("light", [(0, h * 0.80, -long * 0.46, size * 0.34), (0, hy, hz + size * 0.35, size * 0.34)], 6)
    for k, _ in SIDES:
        f.block("light", (k * size * 0.24, hy + size * 0.10, hz - size * 0.52), (size * 0.18, size * 0.10, 0.05))
    for k, side in SIDES:
        pile(f, "thigh" + side, [(k * w * 0.34, h * 0.58, long * 0.34, w * 0.40, h * 0.34, long * 0.24),
                                 (k * w * 0.36, h * 0.36, long * 0.37, w * 0.34, h * 0.26, long * 0.18)], seed + k)
        pile(f, "shin" + side, [(k * w * 0.36, h * 0.24, long * 0.38, w * 0.26, h * 0.16, long * 0.13),
                                (k * w * 0.36, h * 0.10, long * 0.37, w * 0.32, h * 0.20, long * 0.17)], seed + 2 + k)
        pile(f, "arm" + side, [(k * w * 0.42, h * 0.60, -long * 0.32, w * 0.42, h * 0.36, long * 0.24),
                               (k * w * 0.42, h * 0.37, -long * 0.35, w * 0.36, h * 0.27, long * 0.18)], seed + 4 + k)
        pile(f, "fore" + side, [(k * w * 0.42, h * 0.24, -long * 0.36, w * 0.28, h * 0.16, long * 0.13),
                                (k * w * 0.42, h * 0.10, -long * 0.37, w * 0.34, h * 0.20, long * 0.17)], seed + 6 + k)


def shield():
    f = Figure("KitShield", MAN, 41)
    man(f, 1.65, 0.62, 41)
    # Four slabs for a wall in front of it.
    f.on("body")
    for i, (x, y, wide, high) in enumerate(((-0.36, 0.52, 0.80, 1.0), (0.40, 0.44, 0.76, 0.84), (0.22, 1.18, 1.12, 0.80), (-0.52, 1.24, 0.52, 0.58))):
        f.rock("stone" if i % 2 else "stone2", (x, y, -0.64 + 0.03 * (i % 2)), (wide, high, 0.26), 60 + i, 12)
    f.strip("light", [(0.03, 0.10, -0.62), (0.0, 0.55, -0.64), (-0.08, 0.86, -0.64)], [0.05, 0.09, 0.09], 0.12, (0, 0, -1))
    f.strip("light", [(-0.08, 0.86, -0.64), (0.30, 0.84, -0.64), (0.62, 0.80, -0.62)], [0.09, 0.08, 0.05], 0.12, (0, 0, -1))
    f.strip("light", [(-0.08, 0.86, -0.64), (-0.30, 1.08, -0.62), (-0.34, 1.36, -0.61)], [0.09, 0.08, 0.05], 0.12, (0, 0, -1))
    return f


def hound():
    f = Figure("KitHound", HOUND, 43)
    beast(f, 1.05, 0.92, 0.44, 43, (0.86, -0.68, 0.34))
    f.on("body")
    f.spike("stone", (0, 0.72, 0.50), (0, 0.98, 0.86), 0.06, (0, -0.03, 0.04))
    return f


def bull():
    f = Figure("KitBull", BULL, 44)
    beast(f, 2.2, 1.62, 1.12, 44, (1.16, -1.36, 0.72))
    f.on("head")
    for k, _ in SIDES:
        f.spike("light", (k * 0.274, 1.290, -1.432), (k * 0.518, 1.678, -2.188), 0.108, (k * 0.158, -0.036, 0), 5)
    return f


def sling():
    f = Figure("KitSling", MAN, 45)
    man(f, 1.75, 0.52, 45, with_arms=False)
    f.on("body")
    f.tube("stone2", [(0.10, 1.25, 0.10, 0.07), (0.24, 1.62, 0.36, 0.06), (0.30, 1.86, 0.74, 0.05)], 5)
    f.hull("stone", [(0.30 + a, 1.86 + b, 0.80 + c) for a in (-0.17, 0.17) for b, c in ((-0.05, -0.14), (-0.02, 0.2), (0.08, -0.16), (0.12, 0.22))])
    f.tube("light", [(0.30, 1.90, 0.80, 0.06), (0.30, 2.0, 0.80, 0.16), (0.30, 2.1, 0.80, 0.16), (0.30, 2.2, 0.80, 0.06)], 7)
    f.rock("stone", (-0.26, 1.0, 0.24), (0.30, 0.44, 0.26), 47)
    for k, side in SIDES:
        pile(f, "arm" + side, [(k * 0.31, 1.32, 0, 0.26, 0.30, 0.26), (k * 0.35, 1.08, -0.01, 0.20, 0.30, 0.22)], 46 + k)
        pile(f, "fore" + side, [(k * 0.36, 0.88, -0.04, 0.18, 0.22, 0.19), (k * 0.37, 0.70, -0.07, 0.24, 0.30, 0.26)], 48 + k)
    return f


def lantern():
    f = Figure("KitLantern", MAN, 49)
    man(f, 1.35, 0.46, 49)
    f.on("body")
    for i in range(3):
        a = i * 2.09 + 0.5
        f.tube("stone2", [(math.cos(a) * 0.16, 1.18, math.sin(a) * 0.16, 0.05), (math.cos(a) * 0.36, 1.62, math.sin(a) * 0.36, 0.06),
                          (math.cos(a) * 0.14, 2.16, math.sin(a) * 0.14, 0.03)], 5)
    f.hull("light", [(0, 1.40, 0), (0, 2.02, 0)] + [(math.sin(a) * 0.19, 1.68, math.cos(a) * 0.19) for a in (0, 1.05, 2.1, 3.14, 4.2, 5.2)])
    return f


def giant():
    f = Figure("KitGiant", GIANT, 50)
    man(f, 4.0, 1.75, 50)
    f.on("body")
    for k, _ in SIDES:
        f.rock("stone2", (k * 0.88, 3.36, 0.12), (1.0, 0.72, 1.0), 70 + k, 11)
    f.hull("light", ((-0.26, 2.72, -0.66), (0.26, 2.72, -0.66), (0, 3.05, -0.62), (0, 2.36, -0.66), (0, 2.72, -0.78), (0, 2.72, -0.4)))
    return f


def guard():
    """The Well's own: narrow, with a tall stone in front of one arm."""
    f = Figure("KitGuard", MAN, 61)
    man(f, 1.6, 0.52, 61)
    f.on("foreL")
    f.rock("stone2", (-0.40, 0.74, -0.24), (0.42, 1.02, 0.16), 64, 11)
    f.block("light", (-0.40, 0.78, -0.335), (0.05, 0.52, 0.04))
    return f


def warden():
    """What is left of a wall: short, and nearly as wide as it is high."""
    f = Figure("KitWarden", MAN, 66)
    man(f, 1.45, 0.78, 66)
    f.on("body")
    for k, _ in SIDES:
        f.rock("stone", (k * 0.40, 1.20, 0.04), (0.44, 0.34, 0.50), 68 + k, 10)
    return f


reset()
LIGHT = (1.0, 0.0, 0.0)
army = {"stone": material("voidlight_rim", shade=0.60), "stone2": material("voidlight_rim", shade=0.50),
        "light": (material("voidlight_rim", glow=1.5), LIGHT)}
well = {"stone": material("honor", shade=0.50), "stone2": material("honor", shade=0.42), "light": (material("honor", glow=1.5), LIGHT)}
wall = {"stone": material("stoneward_light", shade=0.54), "stone2": material("stoneward_light", shade=0.45),
        "light": (material("stoneward_light", glow=1.5), LIGHT)}
for make in (shield, hound, sling, bull, lantern, giant):
    figure_object(make(), army)
figure_object(guard(), well)
figure_object(warden(), wall)
save_and_export("kit_army", budget=3000, each=True)
# Side by side for the picture only: in the file each stands on the origin.
for i, name in enumerate(("KitHound", "KitShield", "KitSling", "KitLantern", "KitGuard", "KitWarden", "KitBull", "KitGiant")):
    bpy.data.objects[name].location.x = (5.6, 4.2, 2.7, 1.5, 0.4, -0.9, -2.7, -5.4)[i]
preview("kit_army", "kit_army_front", location=(-1.0, 12.5, 3.4), target=(0.0, 0, 1.7), light_at=(1.4, 6.0, 5.2), lens=42)
