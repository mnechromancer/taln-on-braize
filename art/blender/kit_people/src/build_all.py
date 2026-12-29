# Blender 5.2. Builds the people of Roshar on the four-kit run (P2-75) and exports game/art/models/kit_people.glb: one
# object each. PersonRobe and PersonCoat (a woman and a man), PersonOld with a stick, PersonChild, PersonLoad with all
# they have on the back, PersonFisher in a reed hat, PersonBasket (the same one with a basket of fish on the head) and
# PersonSpear, who goes beside them.
#
# Farmers and fishers: wrapped cloth, a sash, sleeves turned up, feet in sandals. No glyphs, no uniforms, nobody out of
# a book. What is Dye_A and Dye_B on them is given other colours by the game, so a crowd isn't eight people.
#
# Origin on the floor, facing Godot -Z like Taln; COLOR_0's alpha is the body part (figures.py).
import os
exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "figures.py"), encoding="utf-8").read())  # noqa: F821


def joints(h, bent=0.0):
    """Heights and depths of hip, knee, shoulder, elbow, neck and cloth for somebody this tall."""
    return [h * 0.52, 0.0, h * 0.28, 0.0, h * 0.80, -bent * 0.6, h * 0.63, -bent * 0.4, h * 0.85, -bent, h * 0.52, 0.0]


def legs(f, h, w, cloth, bare=0.0):
    """Trousers, wide at the knee and tied at the ankle; bare: how much of the shin shows."""
    for k, side in SIDES:
        x = k * w * 0.24
        f.on("thigh" + side).limb(cloth, (x, h * 0.53, 0), (x, h * 0.28, 0), w * 0.24, w * 0.21, 6)
        f.on("shin" + side)
        low = h * (0.06 + 0.14 * bare)
        if bare:
            f.limb("skin", (x, low, 0), (x, h * 0.05, 0), w * 0.10, w * 0.08, 5)
        f.limb(cloth, (x, h * 0.30, 0), (x, low, 0), w * 0.20, w * 0.14, 6)
        f.block("skin", (x, h * 0.022, -w * 0.10), (w * 0.20, h * 0.044, w * 0.50))


def skirt(f, h, w, cloth, hem, low=0.10):
    """A long robe in two halves, one on each thigh, so it opens when they stride. hem: a band of another colour."""
    for k, side in SIDES:
        x = k * w * 0.22
        f.on("shin" + side).limb("skin", (x, h * 0.26, 0), (x, h * 0.04, 0), w * 0.10, w * 0.08, 5)
        f.block("skin", (x, h * 0.022, -w * 0.10), (w * 0.20, h * 0.044, w * 0.46))
        f.on("thigh" + side)
        for ink, top, bottom, out in ((cloth, 0.56, low + 0.05, 0.0), (hem, low + 0.05, low, 0.012)):
            rows = []
            for y in (top, bottom):
                wide = w * (0.44 + 0.30 * (0.56 - y) / 0.46) + out
                deep = w * (0.32 + 0.26 * (0.56 - y) / 0.46) + out
                rows += [(-k * w * 0.05, h * y, -deep), (-k * w * 0.05, h * y, deep), (k * wide * 0.72, h * y, -deep * 0.72),
                         (k * wide * 0.72, h * y, deep * 0.72), (k * wide, h * y, 0)]
            f.hull(ink, rows, 0.003)


def trunk(f, h, w, cloth, sash, lean=0.0):
    """Chest and belly, with the sash round the middle and one end of it hanging down."""
    f.on("body")
    f.tube(cloth, [(0, h * 0.50, 0, w * 0.44, 0.70), (0, h * 0.62, -lean * 0.3, w * 0.42, 0.66), (0, h * 0.76, -lean * 0.7, w * 0.54, 0.62),
                   (0, h * 0.83, -lean, w * 0.30, 0.70)], 8)
    f.tube(sash, [(0, h * 0.545, -lean * 0.1, w * 0.47, 0.72), (0, h * 0.60, -lean * 0.2, w * 0.46, 0.72)], 8)
    f.on("cloth").strip(sash, [(w * 0.20, h * 0.56, w * 0.33), (w * 0.24, h * 0.42, w * 0.40), (w * 0.22, h * 0.32, w * 0.42)], [0.09, 0.10, 0.12], 0.03)


def arms(f, h, w, sleeve, lean=0.0, long=False):
    """A wide sleeve to the elbow, or nearly to the hand."""
    for k, side in SIDES:
        x = k * w * 0.56
        f.on("arm" + side).limb(sleeve, (k * w * 0.46, h * 0.80, -lean * 0.6), (x, h * 0.62, -lean * 0.4), w * 0.17, w * 0.18, 6)
        f.on("fore" + side)
        if long:
            f.limb(sleeve, (x, h * 0.64, -lean * 0.4), (x, h * 0.50, -lean * 0.4 - 0.01), w * 0.15, w * 0.21, 6)
        f.limb("skin", (x, h * 0.63, -lean * 0.4), (x, h * 0.45, -lean * 0.4 - 0.02), w * 0.09, w * 0.075, 5)
        f.block("skin", (x, h * 0.425, -lean * 0.4 - 0.03), (w * 0.12, h * 0.06, w * 0.20))


def head(f, h, size, lean=0.0):
    """A face with a brow, a nose and two dark eyes; what is on it comes after."""
    y, z = h * 0.93, -lean
    f.on("head")
    f.tube("skin", [(0, h * 0.82, z, size * 0.30), (0, h * 0.88, z, size * 0.28)], 6)
    f.tube("skin", [(0, y - size * 0.62, z - size * 0.16, size * 0.24), (0, y - size * 0.34, z - size * 0.08, size * 0.46),
                    (0, y + size * 0.18, z, size * 0.54), (0, y + size * 0.52, z + size * 0.04, size * 0.36)], 8)
    f.block("skin2", (0, y - size * 0.12, z - size * 0.56), (size * 0.20, size * 0.30, size * 0.18), (0.6, 0.4))
    for k, _ in SIDES:
        f.block("hair", (k * size * 0.24, y + size * 0.04, z - size * 0.50), (size * 0.20, size * 0.13, size * 0.08))
    return y, z


def hair(f, y, z, size, knot=False):
    f.on("head").hull("hair", [(k * size * a, y + size * b, z + size * c) for k in (-1, 1)
                               for a, b, c in ((0.50, 0.16, -0.22), (0.56, -0.20, 0.10), (0.44, -0.42, 0.42), (0.30, 0.66, 0.0), (0.40, 0.42, 0.46), (0.34, 0.44, -0.44))], 0.003)
    if knot:
        f.rock("hair", (0, y + size * 0.52, z + size * 0.52), (size * 0.62, size * 0.56, size * 0.60), 5, 8)


def robe():
    h, w = 1.66, 0.46
    f = Figure("PersonRobe", joints(h), 11)
    skirt(f, h, w, "a", "b")
    trunk(f, h, w, "a", "b")
    arms(f, h, w, "a", long=True)
    # One length of cloth over the left shoulder, across the chest and down the back.
    f.on("body")
    f.strip("b", [(w * 0.40, h * 0.57, -w * 0.26), (w * 0.08, h * 0.70, -w * 0.38), (-w * 0.28, h * 0.81, -w * 0.22), (-w * 0.34, h * 0.835, w * 0.04),
                  (-w * 0.20, h * 0.74, w * 0.36), (-w * 0.10, h * 0.58, w * 0.36)], 0.17, 0.05, (0, 0.5, -1))
    y, z = head(f, h, 0.215)
    hair(f, y, z, 0.215, True)
    return f


def coat():
    h, w = 1.76, 0.52
    f = Figure("PersonCoat", joints(h), 12)
    legs(f, h, w, "dark")
    # A coat to the knee, open down the front.
    for k, side in SIDES:
        f.on("thigh" + side).hull("a", [(k * w * 0.04, h * 0.55, -w * 0.32), (k * w * 0.10, h * 0.34, -w * 0.38), (k * w * 0.44, h * 0.55, -w * 0.20), (k * w * 0.54, h * 0.33, -w * 0.24),
                                        (k * w * 0.46, h * 0.55, w * 0.16), (k * w * 0.56, h * 0.33, w * 0.22), (-k * w * 0.02, h * 0.55, w * 0.32), (-k * w * 0.02, h * 0.33, w * 0.42)], 0.003)
    trunk(f, h, w, "a", "b")
    arms(f, h, w, "a")
    f.on("body").strip("dark", [(0, h * 0.60, -w * 0.32), (0, h * 0.70, -w * 0.37), (0, h * 0.80, -w * 0.30)], 0.05, 0.03, (0, 0, -1))
    y, z = head(f, h, 0.225)
    # A cloth wound round the head, its end down the back.
    f.on("head")
    f.tube("b", [(0, y + 0.02, z + 0.02, 0.145), (0, y + 0.10, z + 0.02, 0.165), (0, y + 0.17, z + 0.02, 0.11)], 8)
    f.strip("b", [(0.03, y + 0.06, z + 0.15), (0.05, y - 0.10, z + 0.20), (0.05, y - 0.26, z + 0.19)], [0.10, 0.09, 0.07], 0.03)
    f.hull("hair", [(k * 0.085, y - 0.06 + a, z - 0.07 + b) for k in (-1, 1) for a, b in ((0, 0), (-0.06, -0.03), (-0.10, 0.0), (-0.02, 0.10))] + [(0, y - 0.18, z - 0.10)])
    return f


def old():
    h, w, lean = 1.56, 0.48, 0.16
    f = Figure("PersonOld", joints(h, lean), 13)
    skirt(f, h, w, "b", "dark")
    trunk(f, h, w, "b", "a", lean)
    arms(f, h, w, "b", lean, True)
    f.on("body").shell("a", [(h * 0.86, 0.13, 0.12, 0, -lean), (h * 0.79, 0.29, 0.22, 0, -lean * 0.8), (h * 0.60, 0.33, 0.27, 0, -lean * 0.3)], math.pi * 0.16, math.pi * 1.84, 8, 0.04)
    y, z = head(f, h, 0.21, lean)
    f.on("head").shell("a", [(y + 0.16, 0.07, 0.08, 0, z + 0.03), (y + 0.09, 0.15, 0.16, 0, z + 0.03), (y - 0.08, 0.16, 0.17, 0, z + 0.03), (y - 0.19, 0.17, 0.16, 0, z + 0.03)],
                       math.pi * 0.22, math.pi * 1.78, 8, 0.035, "dark")
    f.on("foreR").tube("wood", [(w * 0.60, 0.0, -0.30, 0.022), (w * 0.60, h * 0.42, -0.10, 0.026), (w * 0.62, h * 0.66, 0.0, 0.03)], 5)
    return f


def child():
    h, w = 1.12, 0.36
    f = Figure("PersonChild", joints(h), 14)
    legs(f, h, w, "a", 0.8)
    for k, side in SIDES:
        f.on("thigh" + side).hull("b", [(k * w * a, h * b, w * c) for a, b, c in ((-0.04, 0.55, -0.32), (-0.04, 0.55, 0.32), (0.46, 0.55, 0.0), (-0.04, 0.38, -0.42), (-0.04, 0.38, 0.42), (0.60, 0.38, 0.0), (0.44, 0.38, -0.34), (0.44, 0.38, 0.34))])
    trunk(f, h, w, "b", "a")
    arms(f, h, w, "b")
    y, z = head(f, h, 0.20)
    hair(f, y, z, 0.20)
    f.on("head").spike("hair", (0.02, y + 0.12, z + 0.04), (0.06, y + 0.22, z + 0.10), 0.04)
    return f


def load():
    h, w, lean = 1.72, 0.54, 0.10
    f = Figure("PersonLoad", joints(h, lean), 15)
    legs(f, h, w, "b", 0.4)
    trunk(f, h, w, "a", "dark", lean)
    arms(f, h, w, "a", lean)
    f.on("body")
    # A roll of bedding on a sack on a frame, a pot at the side.
    f.rock("b", (0, h * 0.70, 0.36), (0.58, 0.62, 0.38), 21, 12)
    f.tube("a", [(-0.38, h * 0.95, 0.32, 0.12), (-0.36, h * 0.95, 0.32, 0.15), (0.36, h * 0.95, 0.32, 0.15), (0.38, h * 0.95, 0.32, 0.12)], 8)
    for x in (-0.20, 0.20):
        f.tube("wood", [(x, h * 0.48, 0.24, 0.02), (x, h * 1.04, 0.20, 0.02)], 4)
        f.strip("dark", [(x * 1.1, h * 0.84, 0.10), (x * 1.0, h * 0.84, -lean - 0.08), (x * 0.95, h * 0.72, -lean - 0.20), (x * 1.1, h * 0.60, -0.10), (x * 1.2, h * 0.58, 0.14)], 0.06, 0.035, (0, 1, 0.2))
    f.tube("dark", [(0.36, h * 0.52, 0.32, 0.07), (0.36, h * 0.57, 0.32, 0.11), (0.36, h * 0.63, 0.32, 0.09)], 7)
    y, z = head(f, h, 0.22, lean)
    hair(f, y, z, 0.22)
    f.on("head").tube("b", [(0, y + 0.05, z, 0.135), (0, y + 0.09, z + 0.005, 0.135)], 8)
    return f


def fisher(name="PersonFisher", carries=False):
    h, w = 1.68, 0.48
    f = Figure(name, joints(h), 16)
    legs(f, h, w, "b", 1.0)
    trunk(f, h, w, "a", "b")
    arms(f, h, w, "a")
    y, z = head(f, h, 0.215)
    hair(f, y, z, 0.215, not carries)
    f.on("head")
    if carries:
        f.tube("a", [(0, y + 0.13, z, 0.10), (0, y + 0.18, z, 0.12)], 7)
        f.tube("wood", [(0, y + 0.17, z, 0.20), (0, y + 0.40, z, 0.31)], 8)
        f.tube("reed", [(0, y + 0.37, z, 0.325), (0, y + 0.43, z, 0.325)], 8)
        for i in range(5):
            a = i * 1.26 + 0.4
            f.hull("fish", [(math.sin(a) * 0.17 + math.cos(a) * s * 0.17, y + 0.45 + e + 0.03 * (i % 2), z - math.cos(a) * 0.15 + math.sin(a) * s * 0.17) for s, e in ((-1, 0.0), (-0.3, 0.07), (-0.3, -0.03), (0.5, 0.05), (0.5, -0.02), (1.0, 0.06), (1.0, -0.03))], 0.012)
    else:
        f.tube("reed", [(0, y + 0.05, z, 0.33), (0, y + 0.075, z, 0.32), (0, y + 0.22, z, 0.06), (0, y + 0.25, z, 0.02)], 9)
    return f


def spear():
    h, w = 1.80, 0.54
    f = Figure("PersonSpear", joints(h), 18)
    legs(f, h, w, "dark")
    for k, side in SIDES:
        f.on("shin" + side).tube("hide", [(k * w * 0.24, h * 0.27, 0, w * 0.21), (k * w * 0.24, h * 0.09, 0, w * 0.17)], 6)
        f.on("thigh" + side).hull("a", [(k * w * a, h * b, w * c) for a, b, c in ((-0.04, 0.55, -0.32), (-0.04, 0.55, 0.32), (0.46, 0.55, 0.0), (-0.04, 0.38, -0.40), (-0.04, 0.38, 0.40), (0.56, 0.38, 0.0), (0.42, 0.38, -0.32), (0.42, 0.38, 0.32))])
    trunk(f, h, w, "a", "b")
    arms(f, h, w, "a")
    f.on("body").shell("hide", [(h * 0.82, 0.20, 0.19, 0, 0), (h * 0.74, 0.31, 0.22, 0, 0), (h * 0.60, 0.26, 0.21, 0, 0)], 0, math.tau * 0.999, 10, 0.03)
    # A round shield of hide on the left, the spear in the right hand.
    f.on("foreL").tube("hide", [(-w * 0.66, h * 0.50, -0.13, 0.30), (-w * 0.66, h * 0.50, -0.17, 0.30)], 10)
    f.tube("b", [(-w * 0.66, h * 0.50, -0.16, 0.13), (-w * 0.66, h * 0.50, -0.21, 0.09)], 8)
    f.on("foreR").tube("wood", [(w * 0.62, 0.06, -0.06, 0.022), (w * 0.62, h * 1.20, -0.02, 0.022)], 5)
    f.hull("iron", [(w * 0.62 + a, h * b, -0.02 + c) for a, b, c in ((-0.055, 1.22, 0), (0.055, 1.22, 0), (0, 1.19, -0.02), (0, 1.19, 0.02), (0, 1.36, 0))])
    y, z = head(f, h, 0.225)
    hair(f, y, z, 0.225)
    f.on("head").tube("hide", [(0, y + 0.03, z, 0.145), (0, y + 0.13, z, 0.135), (0, y + 0.19, z, 0.07)], 8)
    return f


reset()
inks = {"skin": material("skin"), "skin2": material("skin", shade=0.8), "hair": material("sky"), "dark": material("crem"), "wood": material("rock"), "reed": material("day_low"),
        "hide": material("rock", shade=0.8), "iron": material("bone"), "fish": material("water"),
        "a": material("cloth", name="Dye_A"), "b": material("rock_light", name="Dye_B")}
made = [robe(), coat(), old(), child(), load(), fisher(), fisher("PersonBasket", True), spear()]
for one in made:
    print(one.name, one.triangles(), "triangles")
    figure_object(one, inks)
save_and_export("kit_people", budget=1500, each=True)
# Side by side for the picture only: in the file each stands on the origin.
for i, one in enumerate(made):
    bpy.data.objects[one.name].location.x = 4.2 - i * 1.2
preview("kit_people", "kit_people_front", location=(0.0, 9.5, 2.2), target=(0.0, 0, 1.0), light_at=(1.4, 6.0, 5.2), lens=42)
