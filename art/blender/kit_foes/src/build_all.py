# Blender 5.2. Builds the four-kit run's enemies (P2-44) and exports game/art/models/kit_foes.glb: one object each,
# KitWalker, KitRunner, KitSlinger and KitBrute.
#
# Empty: a soul with no body. What it remembers of one hangs in the air as plates, held where they were by the light
# inside. The walker has forgotten most of itself, the runner has forgotten how to stand, the brute remembers nearly a
# whole suit. Invented for this game: no type of Fused from the books (Art Direction, IP boundary).
#
# For the swarm: origin on the floor under the mass, facing Godot +Z. COLOR_0 red marks the eyes and the core (full
# threat light), green the inner faces and threads (the same light, dimmer); its alpha is the body part (figures.py).
# figures.py works in the game's axes, Y up, facing -Z; figure_object turns them round.
import os
exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "figures.py"), encoding="utf-8").read())  # noqa: F821

# Heights and depths of hip, knee, shoulder, elbow, neck and cloth.
WALKER = [0.80, 0.04, 0.44, -0.06, 1.18, -0.05, 0.86, -0.10, 1.24, -0.12, 1.2, 0.12]
RUNNER = [0.56, 0.38, 0.30, 0.44, 0.58, -0.36, 0.32, -0.42, 0.62, -0.55, 0.6, 0.1]
SLINGER = [0.98, 0.03, 0.52, -0.05, 1.46, 0.0, 1.08, 0.03, 1.55, -0.03, 1.4, 0.12]
BRUTE = [0.92, 0.06, 0.46, -0.04, 1.55, -0.10, 1.0, -0.14, 1.62, -0.35, 1.5, 0.3]


def cup(f, rows, start, end, steps=5, thick=0.03):
    """A curved plate, lit on the inside."""
    f.shell("shell", rows, start, end, steps, thick, inside="ghost")


def core(f, at, r, tall=1.5):
    x, y, z = at
    f.hull("eye", [(x, y + r * tall, z), (x, y - r * tall, z)]
           + [(x + math.sin(a) * r, y, z + math.cos(a) * r) for a in (0, 1.57, 3.14, 4.71)])


def claw(f, at, k, size=1.0):
    """Three fingers and no palm."""
    x, y, z = at
    for c in (-1, 0, 1):
        f.spike("shell", (x + c * 0.045 * size, y, z),
                (x + c * 0.07 * size - k * 0.02 * size, y - (0.24 - 0.03 * abs(c)) * size, z - 0.12 * size),
                0.028 * size, (0, -0.01, -0.04 * size), 3)


def foot(f, at, size=1.0):
    x, _, z = at
    f.hull("shell", [(x + a * 0.06 * size, 0, z - 0.16 * size) for a in (-1, 1)]
           + [(x + a * 0.045 * size, 0, z + 0.07 * size) for a in (-1, 1)]
           + [(x + a * 0.035 * size, 0.10 * size, z + 0.03 * size) for a in (-1, 1)] + [(x, 0.05 * size, z - 0.12 * size)])


def visage(f, at, size=1.0, brow=1.0, jaw=1.0):
    """A face plate, bent back at the sides, with a lit slit under the brow."""
    def place(a, b, c):
        return (at[0] + a * size, at[1] + b * size, at[2] + c * size)
    f.on("head")
    for k, _ in SIDES:
        f.hull("shell", [place(k * a, b, c) for a, b, c in
                         ((0.0, 0.17 * brow, -0.07), (0.0, 0.045, -0.125), (0.105, 0.13 * brow, -0.03), (0.13, 0.06, 0.03),
                          (0.10, 0.03, -0.065), (0.0, 0.15 * brow, -0.02), (0.11, 0.12 * brow, 0.05))], 0.002)
        f.hull("jaw", [place(k * a, b, c) for a, b, c in
                       ((0.0, -0.005, -0.11), (0.0, -0.20 * jaw, -0.055), (0.085, -0.01, -0.055), (0.06, -0.13 * jaw, -0.02),
                        (0.0, -0.02, -0.05), (0.09, -0.02, 0.0))], 0.002)
        f.block("eye", place(k * 0.052, 0.018, -0.088), (0.085 * size, 0.030 * size, 0.03 * size), (1, 1),
                (0, -k * 0.55, k * 0.18))


def walker():
    f = Figure("KitWalker", WALKER, 41)
    visage(f, (0, 1.39, -0.13), 1.08)
    f.spike("shell", (-0.10, 1.50, -0.10), (-0.23, 1.80, 0.10), 0.045, (-0.06, -0.02, -0.02))
    f.spike("shell", (0.10, 1.50, -0.10), (0.17, 1.60, -0.02), 0.04, (0.02, 0, 0))
    f.on("body")
    cup(f, [(1.24, 0.20, 0.15, 0, -0.04), (1.10, 0.20, 0.17, 0, -0.05), (0.95, 0.12, 0.13, 0, -0.05)], -1.25, 1.05)
    cup(f, [(1.22, 0.17, 0.14, 0, -0.02), (1.08, 0.17, 0.15, 0, -0.01)], math.pi - 0.8, math.pi + 0.9, 4)
    core(f, (0, 1.09, -0.05), 0.075)
    f.thread("ghost", [(0, 1.30, -0.10), (0, 1.10, -0.04), (0.01, 0.88, 0.02), (0, 0.78, 0.03)], 0.022)
    f.hull("shell", both(((0.12, 0.84, -0.05), (0.05, 0.70, -0.08), (0.03, 0.84, -0.10))))
    # One shoulder is left.
    f.on("armL")
    f.hull("shell", ((-0.20, 1.33, -0.02), (-0.36, 1.28, -0.04), (-0.33, 1.12, -0.10), (-0.22, 1.20, -0.13),
                     (-0.24, 1.18, 0.08), (-0.37, 1.16, 0.03), (-0.28, 1.36, 0.02)))
    f.thread("ghost", [(-0.24, 1.20, -0.03), (-0.31, 0.92, -0.08)], 0.02)
    f.on("foreL")
    f.thread("ghost", [(-0.31, 0.92, -0.08), (-0.28, 0.62, -0.22)], 0.018)
    cup(f, [(0.88, 0.065, 0.065, -0.305, -0.11), (0.66, 0.045, 0.045, -0.285, -0.19)], -2.4, 1.3, 4, 0.02)
    claw(f, (-0.28, 0.58, -0.23), -1)
    f.on("armR")
    f.thread("ghost", [(0.16, 1.20, -0.03), (0.30, 0.94, -0.05)], 0.022)
    f.on("foreR")
    f.thread("ghost", [(0.30, 0.94, -0.05), (0.27, 0.60, -0.24)], 0.018)
    claw(f, (0.27, 0.62, -0.24), 1, 1.2)
    for k, side in SIDES:
        f.on("thigh" + side)
        f.thread("ghost", [(k * 0.07, 0.76, 0.02), (k * 0.14, 0.46, -0.07)], 0.022)
        f.on("shin" + side)
        f.thread("ghost", [(k * 0.14, 0.46, -0.07), (k * 0.14, 0.12, 0.05)], 0.018)
        cup(f, [(0.50, 0.075, 0.075, k * 0.14, -0.05), (0.34 if k < 0 else 0.22, 0.06, 0.06, k * 0.14, 0.0)], -1.5, 1.5, 4, 0.02)
        foot(f, (k * 0.15, 0, -0.02))
    return f


def runner():
    f = Figure("KitRunner", RUNNER, 42)
    visage(f, (0, 0.63, -0.66), 1.15)
    f.spike("shell", (-0.11, 0.76, -0.62), (-0.30, 0.96, -0.36), 0.045, (-0.05, -0.02, -0.03))
    f.spike("shell", (0.11, 0.76, -0.62), (0.30, 0.96, -0.36), 0.045, (0.05, -0.02, -0.03))
    f.on("body")
    core(f, (0, 0.56, -0.18), 0.075, 1.2)
    f.thread("ghost", [(0, 0.62, -0.56), (0, 0.60, -0.20), (0, 0.60, 0.20), (0, 0.52, 0.46), (0, 0.60, 0.84)], 0.024)
    # Three pairs of ribs, and the light under each.
    for z, wide, high in ((-0.32, 0.21, 0.25), (-0.02, 0.185, 0.24), (0.27, 0.14, 0.19)):
        for k, _ in SIDES:
            f.hull("shell", [(k * a * wide, 0.50 + b * high, z + c) for a, b, c in
                             ((0.06, 1.04, -0.10), (0.06, 1.16, 0.13), (0.62, 0.80, -0.10), (0.68, 0.86, 0.12),
                              (1.05, 0.05, -0.05), (1.0, 0.12, 0.10), (0.55, 0.62, 0.0))], 0.003)
        f.strip("ghost", [(-wide * 0.7, 0.50 + high * 0.45, z), (0, 0.50 + high * 0.72, z), (wide * 0.7, 0.50 + high * 0.45, z)],
                0.18, 0.02, (0, 1, 0))
    for k, side in SIDES:
        f.on("arm" + side)
        f.thread("ghost", [(k * 0.13, 0.58, -0.36), (k * 0.25, 0.36, -0.28)], 0.024)
        f.on("fore" + side)
        f.spike("shell", (k * 0.25, 0.44, -0.24), (k * 0.22, 0, -0.50), 0.05, (k * 0.02, 0, 0.05))
    for k, side in SIDES:
        f.on("thigh" + side)
        f.thread("ghost", [(k * 0.09, 0.54, 0.36), (k * 0.19, 0.32, 0.28)], 0.024)
        f.on("shin" + side)
        f.spike("shell", (k * 0.19, 0.38, 0.24), (k * 0.19, 0, 0.44), 0.045, (k * 0.02, 0, 0.06))
    return f


def slinger():
    f = Figure("KitSlinger", SLINGER, 43)
    visage(f, (0, 1.66, -0.09), 1.0, 1.1, 1.2)
    # A crown of splinters, one of them short.
    for i, a in enumerate((-1.1, -0.55, 0, 0.55, 1.1)):
        f.spike("shell", (math.sin(a) * 0.11, 1.83, -0.02 + 0.03 * abs(a)),
                (math.sin(a) * 0.24, 2.06 + 0.10 * math.cos(a * 1.5) - (0.09 if i == 3 else 0), 0.06), 0.03, (0, 0, -0.02), 3)
    f.on("body")
    cup(f, [(1.53, 0.19, 0.13, 0, 0), (1.38, 0.17, 0.14, 0, -0.02), (1.20, 0.10, 0.10, 0, -0.02)], -1.3, 1.3)
    cup(f, [(1.52, 0.17, 0.13, 0, 0), (1.34, 0.15, 0.13, 0, 0.01)], math.pi - 1, math.pi + 1, 4)
    core(f, (0, 1.38, -0.01), 0.06)
    f.thread("ghost", [(0, 1.60, -0.05), (0, 1.36, 0), (0, 1.05, 0.02)], 0.022)
    # Long plates for a robe.
    for i in range(7):
        a = (i - 3) * 0.80 + math.pi
        short = 0.10 if i % 2 else 0
        f.on("cloth" if abs(i - 3) < 2 else "body")
        f.hull("shell" if i % 2 else "jaw", [(math.sin(a + d) * r, y, 0.02 - math.cos(a + d) * r * 0.9) for d, r, y in
                                             ((-0.30, 0.13, 1.13 - short), (0.30, 0.13, 1.13 - short), (-0.34, 0.20, 0.72 - short),
                                              (0.34, 0.20, 0.72 - short), (0, 0.29, 0.16 + short * 1.6), (0, 0.24, 0.70),
                                              (0, 0.10, 1.10 - short))], 0.003)
    f.on("body")
    f.thread("ghost", [(0, 1.0, 0.02), (0, 0.30, 0.02)], 0.05)
    # What it throws, over its right hand.
    f.on("armR")
    f.thread("ghost", [(0.20, 1.46, 0), (0.38, 1.56, 0.02)], 0.022)
    f.hull("shell", ((0.19, 1.58, -0.07), (0.19, 1.58, 0.07), (0.36, 1.60, 0.0), (0.33, 1.46, -0.09), (0.33, 1.46, 0.08), (0.22, 1.42, 0)))
    f.on("foreR")
    f.thread("ghost", [(0.38, 1.56, 0.02), (0.42, 1.90, -0.02)], 0.02)
    cup(f, [(1.86, 0.055, 0.055, 0.415, -0.01), (1.64, 0.05, 0.05, 0.39, 0.01)], -2.2, 2.2, 4, 0.02)
    for i in range(4):
        a = i * 1.57 + 0.4
        f.spike("shell", (0.42 + math.cos(a) * 0.05, 1.95, -0.02 + math.sin(a) * 0.05),
                (0.42 + math.cos(a) * 0.10, 2.24, -0.02 + math.sin(a) * 0.10), 0.024, (math.cos(a) * 0.07, 0, math.sin(a) * 0.07), 3)
    core(f, (0.42, 2.13, -0.02), 0.095, 1.2)
    f.on("armL")
    f.hull("shell", ((-0.19, 1.58, -0.07), (-0.19, 1.58, 0.07), (-0.34, 1.54, 0.0), (-0.31, 1.40, -0.08), (-0.31, 1.40, 0.08), (-0.22, 1.40, 0)))
    f.thread("ghost", [(-0.22, 1.44, 0), (-0.30, 1.12, -0.02)], 0.022)
    f.on("foreL")
    f.thread("ghost", [(-0.30, 1.12, -0.02), (-0.27, 0.84, -0.20)], 0.018)
    cup(f, [(1.10, 0.055, 0.055, -0.30, -0.04), (0.92, 0.045, 0.045, -0.28, -0.14)], -2.4, 1.3, 4, 0.02)
    claw(f, (-0.27, 0.82, -0.21), -1)
    return f


def brute():
    f = Figure("KitBrute", BRUTE, 44)
    visage(f, (0, 1.84, -0.42), 1.55, 1.0, 1.05)
    for k, _ in SIDES:
        f.tube("shell", [(k * 0.15, 1.98, -0.36, 0.075), (k * 0.40, 2.10, -0.30, 0.068), (k * 0.56, 2.32, -0.36, 0.045),
                         (k * 0.54, 2.52, -0.50, 0.004)], 5)
    f.on("body")
    # Two breast plates that never closed, and the light between them.
    for k, _ in SIDES:
        f.hull("shell", mirrored(k, ((0.05, 1.62, -0.52), (0.52, 1.70, -0.34), (0.60, 1.42, -0.40), (0.34, 1.12, -0.48),
                                     (0.06, 1.16, -0.58), (0.30, 1.45, -0.62), (0.40, 1.60, -0.28))), 0.005)
        f.hull("shell", mirrored(k, ((0.05, 1.08, -0.50), (0.30, 1.05, -0.42), (0.27, 0.88, -0.34), (0.04, 0.86, -0.42),
                                     (0.16, 1.0, -0.52), (0.24, 1.02, -0.30))), 0.005)
        f.hull("shell", mirrored(k, ((0.05, 1.72, 0.12), (0.52, 1.72, 0.02), (0.50, 1.30, 0.14), (0.06, 1.24, 0.26),
                                     (0.30, 1.52, 0.28), (0.36, 1.60, 0.0))), 0.005)
    f.hull("ghost", both(((0.36, 1.58, -0.16), (0.30, 1.20, -0.18), (0.10, 1.66, -0.34), (0.10, 1.16, -0.36),
                          (0.18, 1.50, 0.04), (0.14, 1.0, -0.10))))
    core(f, (0, 1.40, -0.50), 0.10, 2.2)
    f.thread("ghost", [(0, 1.05, -0.16), (0, 0.84, 0.0)], 0.09)
    f.hull("shell", both(((0.30, 0.92, -0.02), (0.10, 0.66, -0.24), (0.06, 0.92, -0.28), (0.26, 0.82, 0.18), (0.08, 0.74, 0.20))))
    for k, side in SIDES:
        f.on("arm" + side)
        f.hull("shell", mirrored(k, ((0.56, 1.86, -0.10), (0.92, 1.74, -0.10), (1.02, 1.44, -0.14), (0.66, 1.46, -0.38),
                                     (0.70, 1.44, 0.16), (0.98, 1.50, 0.06), (0.62, 1.80, 0.10), (0.62, 1.80, -0.32))), 0.008)
        f.spike("shell", (k * 0.82, 1.78, -0.08), (k * 1.08, 2.12, 0.04), 0.085, (k * 0.07, -0.02, 0))
        f.thread("ghost", [(k * 0.66, 1.52, -0.12), (k * 0.82, 1.08, -0.14)], 0.075)
        f.hull("shell", mirrored(k, ((0.74, 1.38, -0.24), (0.96, 1.36, -0.14), (0.92, 1.16, -0.10), (0.74, 1.18, -0.26),
                                     (0.80, 1.30, 0.0))), 0.004)
        f.on("fore" + side)
        f.thread("ghost", [(k * 0.82, 1.08, -0.14), (k * 0.80, 0.60, -0.34)], 0.07)
        f.hull("shell", mirrored(k, ((0.68, 1.04, -0.02), (1.0, 1.06, -0.06), (1.04, 0.86, -0.22), (0.66, 0.92, -0.36),
                                     (0.98, 0.52, -0.26), (0.68, 0.50, -0.24), (0.70, 0.50, -0.50), (0.94, 0.50, -0.48))), 0.008)
        claw(f, (k * 0.82, 0.46, -0.40), k, 1.9)
        f.on("thigh" + side)
        f.thread("ghost", [(k * 0.24, 0.84, 0.04), (k * 0.34, 0.48, -0.08)], 0.075)
        f.hull("shell", mirrored(k, ((0.18, 0.82, -0.14), (0.42, 0.80, -0.10), (0.46, 0.62, -0.16), (0.22, 0.60, -0.22),
                                     (0.40, 0.76, 0.14), (0.24, 0.66, 0.12))), 0.005)
        f.on("shin" + side)
        f.thread("ghost", [(k * 0.34, 0.48, -0.08), (k * 0.35, 0.14, 0.06)], 0.06)
        f.hull("shell", mirrored(k, ((0.24, 0.52, -0.20), (0.46, 0.52, -0.18), (0.49, 0.36, -0.10), (0.26, 0.16, -0.06),
                                     (0.46, 0.16, -0.04), (0.24, 0.34, -0.14), (0.35, 0.40, -0.26), (0.44, 0.40, 0.10),
                                     (0.28, 0.40, 0.10))), 0.005)
        foot(f, (k * 0.36, 0, 0.0), 1.9)
    return f


reset()
inks = {
    "shell": material("bone", shade=0.68),
    "jaw": material("bone", shade=0.84),
    "eye": (material("threat", glow=3.0), (1.0, 0.0, 0.0)),    # the enemy's own light, nobody else's
    "ghost": (material("threat", glow=0.5, shade=0.85), (0.0, 1.0, 0.0)),
}
for make in (walker, runner, slinger, brute):
    figure_object(make(), inks, faces_z=True)
save_and_export("kit_foes", budget=1500, each=True)
# Side by side for the pictures only: in the file each stands on the origin.
for i, name in enumerate(("KitRunner", "KitWalker", "KitSlinger", "KitBrute")):
    bpy.data.objects[name].location.x = (-2.1, -0.9, 0.3, 2.1)[i]
preview("kit_foes", "kit_foes_front", location=(0.6, -6.6, 2.0), target=(0.1, 0, 1.05), light_at=(-1.0, -3.2, 3.0), lens=46)
preview("kit_foes", "kit_foes_side", location=(-4.6, -4.6, 2.4), target=(0.1, 0, 1.0), light_at=(-2.4, -3.2, 3.0), lens=44)
