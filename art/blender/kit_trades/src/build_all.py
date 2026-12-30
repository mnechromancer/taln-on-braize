# Blender 5.2. Builds the four-kit run's enemies with a trade (P2-49) and exports game/art/models/kit_trades.glb: one
# object each, KitShield (and KitShieldBare, once its slab is gone), KitLamp, KitDuelist, KitStudent and KitPorter,
# and the duelist and the student with one of Taln's plates tied on (KitDuelistPlate, KitStudentPlate; P2-163).
#
# Empty like kit_foes: a soul with no body, plates held in the air by the light inside. These remember a trade as well,
# and carry what they need for it. Invented for this game: no type of Fused from the books (Art Direction, IP boundary).
#
# Origin on the floor under the mass, facing Godot +Z; COLOR_0 as in kit_foes. "gold" is only on elites, so that one can
# be told from the crowd at any size. The student's scales have materials of their own (Env_Bone_62, Env_Bone_74): the
# game colours them by the kit it has shut itself to (KitFigures).
import os
exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "figures.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "empty.py"), encoding="utf-8").read())  # noqa: F821

# Heights and depths of hip, knee, shoulder, elbow, neck and cloth.
SHIELD = [0.80, 0.04, 0.44, -0.06, 1.22, -0.05, 0.90, -0.20, 1.36, -0.10, 1.2, 0.12]
LAMP = [0.52, 0.0, 0.30, -0.05, 1.20, 0.0, 0.95, -0.10, 1.42, -0.12, 1.2, 0.10]
DUELIST = [1.22, 0.04, 0.66, -0.12, 1.78, -0.04, 1.38, -0.14, 1.94, -0.08, 1.8, 0.14]
STUDENT = [1.08, 0.04, 0.60, -0.08, 1.86, -0.05, 1.40, -0.12, 2.02, -0.10, 1.8, 0.14]
PORTER = [1.95, 0.0, 1.05, -0.10, 2.5, -0.30, 1.4, -0.50, 2.6, -1.20, 3.0, 0.90]


def leg(f, k, side, hip, knee, ankle, radius, size):
    f.on("thigh" + side)
    f.thread("ghost", [(k * hip[0], hip[1], hip[2]), (k * knee[0], knee[1], knee[2])], radius)
    f.on("shin" + side)
    f.thread("ghost", [(k * knee[0], knee[1], knee[2]), (k * ankle[0], ankle[1], ankle[2])], radius * 0.85)
    cup(f, [(knee[1] + 0.05 * size, 0.075 * size, 0.075 * size, k * knee[0], knee[2] + 0.02),
            (ankle[1] + 0.12 * size, 0.06 * size, 0.06 * size, k * ankle[0], ankle[2] - 0.03)], -1.6, 1.6, 4, 0.02)
    foot(f, (k * (ankle[0] + 0.01), 0, ankle[2] - 0.05), size)


def arm(f, k, side, shoulder, elbow, hand, radius, size, fingers=True):
    f.on("arm" + side)
    f.thread("ghost", [(k * shoulder[0], shoulder[1], shoulder[2]), (k * elbow[0], elbow[1], elbow[2])], radius)
    f.on("fore" + side)
    f.thread("ghost", [(k * elbow[0], elbow[1], elbow[2]), (k * hand[0], hand[1], hand[2])], radius * 0.85)
    if fingers:
        claw(f, (k * hand[0], hand[1], hand[2]), k, size)


def shield(slab=True):
    """Head down behind a slab it took off a wall."""
    f = Figure("KitShield" if slab else "KitShieldBare", SHIELD, 61)
    visage(f, (0, 1.56, -0.10), 1.15, 0.9)
    f.hull("shell", both(((0.10, 1.72, -0.06), (0.20, 1.60, 0.02), (0.12, 1.52, 0.16), (0.03, 1.80, 0.02))))
    f.on("body")
    cup(f, [(1.40, 0.27, 0.19, 0, 0), (1.18, 0.27, 0.21, 0, -0.02), (0.92, 0.17, 0.16, 0, 0)], math.pi - 1.5, math.pi + 1.5, 6)
    core(f, (0, 1.18, -0.03), 0.09)
    f.thread("ghost", [(0, 1.42, -0.04), (0, 1.1, 0), (0, 0.80, 0.03)], 0.03)
    for k, side in SIDES:
        leg(f, k, side, (0.10, 0.80, 0.02), (0.19, 0.44, -0.10), (0.21, 0.12, 0.06), 0.028, 1.25)
        f.on("arm" + side)
        f.hull("shell", mirrored(k, ((0.24, 1.44, -0.04), (0.42, 1.36, -0.02), (0.40, 1.16, -0.08), (0.25, 1.22, -0.16),
                                     (0.30, 1.24, 0.12))))
        arm(f, k, side, (0.30, 1.26, -0.05), (0.38, 0.98, -0.22), (0.26, 0.92, -0.46), 0.028, 1.0, not slab)
    if slab:
        # On the body, so that it stays between it and him while the arms swing.
        f.on("body")
        edge = [(-0.62, 0.16), (0.60, 0.10), (0.68, 0.80), (0.56, 1.34), (0.10, 1.42), (-0.50, 1.30), (-0.70, 0.74)]
        f.hull("slab", [(x, y, -0.56 - 0.05 * (1 - abs(x))) for x, y in edge]
               + [(x * 0.93, y * 0.97 + 0.02, -0.70 - 0.09 * (1 - abs(x))) for x, y in edge])
        f.strip("ghost", [(-0.50, 1.05, -0.80), (-0.12, 0.86, -0.84), (0.10, 0.98, -0.84), (0.48, 0.70, -0.80)], 0.045, 0.02,
                (0, 0, -1))
        f.strip("hide", [(-0.10, 0.84, -0.84), (-0.20, 0.40, -0.81), (-0.05, 0.18, -0.78)], 0.04, 0.02, (0, 0, -1))
    return f


def lamp():
    """Too much light for one shell. The plates have come apart round it."""
    f = Figure("KitLamp", LAMP, 64)
    f.on("body")
    f.tube("eye", [(0, 0.52, 0, 0.20), (0, 0.72, 0, 0.36), (0, 0.95, 0, 0.42), (0, 1.16, 0, 0.34), (0, 1.32, 0, 0.16)], 8)
    for i in range(6):
        a = i * TAU / 6 + 0.26
        out = 0.04 * (i % 3)
        w = 0.40
        f.hull("shell" if i % 2 else "slab",
               [(math.sin(a + d) * r, y, -math.cos(a + d) * r) for d, r, y in
                ((-w, 0.26 + out, 0.54), (w, 0.26 + out, 0.54), (-w * 0.9, 0.46 + out, 0.84), (w * 0.9, 0.46 + out, 0.84),
                 (-w * 0.7, 0.44 + out, 1.10), (w * 0.7, 0.44 + out, 1.10), (0, 0.27 + out, 1.36), (0, 0.53 + out, 0.92))], 0.003)
    visage(f, (0, 1.46, -0.20), 0.95, 0.9)
    for k, side in SIDES:
        f.on("head")
        f.spike("shell", (k * 0.07, 1.56, -0.16), (k * 0.24, 1.74, 0.06), 0.04, (k * 0.04, 0.02, 0))
        leg(f, k, side, (0.16, 0.54, 0), (0.24, 0.32, -0.08), (0.24, 0.10, 0.04), 0.035, 1.15)
        arm(f, k, side, (0.40, 1.16, -0.04), (0.60, 0.92, -0.12), (0.52, 0.66, -0.34), 0.022, 1.1)
    return f


def his(f, y, z, wide, side, at, size):
    """One of Taln's plates on it, tied on with his leather, and still warm in the cracks (P2-163): the breast at that
    height and that far out, and one over a shoulder, big enough to be told from behind."""
    f.on("body")
    f.hull("his", [(a * wide, y + b * wide, z + c * wide) for a, b, c in
                   ((-0.95, 0.62, 0.25), (0.55, 0.70, 0.10), (0.80, 0.10, 0.12), (0.10, -0.62, -0.05), (-0.80, -0.35, 0.18),
                    (-0.20, 0.40, -0.32), (0.10, -0.10, -0.38))], 0.003)
    f.strip("hislight", [(-0.50 * wide, y + 0.48 * wide, z - 0.22 * wide), (-0.08 * wide, y + 0.16 * wide, z - 0.44 * wide),
                         (0.04 * wide, y - 0.12 * wide, z - 0.46 * wide), (0.36 * wide, y - 0.24 * wide, z - 0.22 * wide)],
            0.05 * size, 0.03, (0, 0, -1))
    # Over the shoulder, down the back and round under the other arm.
    f.strip("hisstrap", [(-0.62 * wide, y + 0.5 * wide, z), (-0.80 * wide, y + 0.95 * wide, z * 0.2), (-0.35 * wide, y + 0.55 * wide, -z * 1.05),
                         (0.55 * wide, y - 0.25 * wide, -z * 1.05), (0.98 * wide, y - 0.35 * wide, z * 0.2), (0.62 * wide, y - 0.1 * wide, z)],
            0.085 * size, 0.03, (0, 0, -1))
    x, h, d = at
    f.on("arm" + side)
    f.hull("his", [(x + a * size, h + b * size, d + c * size) for a, b, c in
                   ((0.10, 0.20, -0.16), (0.10, 0.20, 0.16), (-0.16, 0.16, -0.19), (-0.16, 0.16, 0.19), (-0.27, -0.10, -0.15),
                    (-0.27, -0.10, 0.15), (-0.22, -0.25, 0.0), (-0.04, 0.27, 0.0))], 0.003)
    f.strip("hislight", [(x - 0.06 * size, h + 0.25 * size, d + 0.13 * size), (x - 0.21 * size, h + 0.12 * size, d + 0.04 * size),
                         (x - 0.29 * size, h - 0.04 * size, d + 0.09 * size)], 0.05 * size, 0.03, (-1, 0.4, 0))
    f.strip("hislight", [(x - 0.06 * size, h + 0.25 * size, d - 0.10 * size), (x - 0.22 * size, h + 0.10 * size, d - 0.13 * size),
                         (x - 0.27 * size, h - 0.12 * size, d - 0.06 * size)], 0.05 * size, 0.03, (-1, 0.4, 0))


def duelist(plate=False):
    """Everything it had went into two blades and the legs to bring them."""
    f = Figure("KitDuelistPlate" if plate else "KitDuelist", DUELIST, 65)
    visage(f, (0, 2.08, -0.10), 1.25, 1.2, 1.5)
    # The one that has been through something: half of its crest is gone.
    if plate:
        f.tube("shell", [(0, 2.24, -0.08, 0.075), (0, 2.42, 0.02, 0.062), (0.01, 2.50, 0.08, 0.05)], 4)
    else:
        f.spike("shell", (0, 2.24, -0.08), (0, 2.62, 0.36), 0.075, (0, 0.14, -0.02))
    f.on("body")
    front = [(1.92, 0.30, 0.17, 0, -0.02), (1.66, 0.25, 0.20, 0, -0.05), (1.44, 0.12, 0.13, 0, -0.02)]
    cup(f, front, -1.1, -0.12, 3)
    cup(f, front, 0.12, 1.1, 3)
    cup(f, [(1.90, 0.27, 0.17, 0, 0), (1.60, 0.20, 0.17, 0, 0.02)], math.pi - 1, math.pi + 1)
    core(f, (0, 1.68, -0.08), 0.12, 1.7)
    f.thread("ghost", [(0, 1.98, -0.05), (0, 1.62, 0), (0, 1.20, 0.03)], 0.045)
    f.hull("shell", both(((0.20, 1.30, -0.02), (0.09, 1.02, -0.16), (0.04, 1.32, -0.14), (0.17, 1.16, 0.14))))
    f.on("cloth")
    for x, wide, low in ((-0.20, 0.22, 0.52), (0.0, 0.26, 0.34), (0.20, 0.22, 0.60)):
        f.strip("hide", [(x, 1.84, 0.16), (x * 1.2, 1.44, 0.28), (x * 1.4, 1.0, 0.38), (x * 1.5, low, 0.52)],
                [wide, wide, wide * 0.9, 0.04])
    for k, side in SIDES:
        leg(f, k, side, (0.12, 1.22, 0.02), (0.22, 0.68, -0.16), (0.20, 0.18, 0.12), 0.034, 1.45)
        f.on("arm" + side)
        f.hull("shell", mirrored(k, ((0.24, 1.98, -0.04), (0.54, 1.96, -0.02), (0.48, 1.66, -0.12), (0.27, 1.70, -0.16),
                                     (0.34, 1.72, 0.14), (0.60, 2.10, 0.06))))
        f.thread("ghost", [(k * 0.34, 1.80, -0.04), (k * 0.52, 1.40, -0.12)], 0.036)
        f.on("fore" + side)
        f.thread("ghost", [(k * 0.52, 1.40, -0.12), (k * 0.46, 1.14, -0.40)], 0.032)
        cup(f, [(1.42, 0.09, 0.09, k * 0.52, -0.12), (1.16, 0.07, 0.07, k * 0.47, -0.36)], -2.2, 2.2, 4, 0.02)
        f.hull("jaw", mirrored(k, ((0.43, 1.24, -0.32), (0.51, 1.24, -0.32), (0.47, 1.02, -0.44), (0.47, 1.30, -0.52),
                                   (0.46, 0.92, -0.98), (0.47, 1.16, -0.92), (0.44, 0.92, -1.64))), 0.002)
        f.strip("gold", [(k * 0.47, 1.20, -0.46), (k * 0.465, 1.05, -1.0), (k * 0.445, 0.94, -1.5)], [0.03, 0.03, 0.01], 0.09,
                (k, 0, 0))
    if plate:
        his(f, 1.72, -0.24, 0.30, "L", (-0.42, 1.95, -0.02), 1.15)
    return f


def student(plate=False):
    """It watches how he does it. Its scales shut in the colour of whatever struck it most."""
    f = Figure("KitStudentPlate" if plate else "KitStudent", STUDENT, 66)
    visage(f, (0, 2.22, -0.16), 1.6)
    for i in range(5):
        a = (i - 2) * 0.52
        if plate and i == 3:
            continue
        f.hull("gold" if i == 2 else "shell",
               [(math.sin(a + d) * r, y, 0.12 - math.cos(a + d) * r * 0.35) for d, r, y in
                ((-0.16, 0.22, 2.34), (0.16, 0.22, 2.34), (-0.14, 0.42, 2.62), (0.14, 0.42, 2.62),
                 (0, 0.50, 2.78 - abs(a) * 0.18), (0, 0.30, 2.46))])
    f.on("body")
    core(f, (0, 1.74, -0.10), 0.15)
    f.thread("ghost", [(0, 2.06, -0.08), (0, 1.70, 0), (0, 1.06, 0.03)], 0.07)
    # Scales that can shut.
    for y, r, count, high, first in ((1.94, 0.44, 7, 0.30, 0), (1.60, 0.50, 7, 0.32, 0.4), (1.24, 0.46, 6, 0.34, 0.1),
                                     (0.92, 0.44, 6, 0.34, 0.5)):
        w = 2.2 / count
        for i in range(count):
            a = i * TAU / count + first
            f.hull("scale" if (i + count) % 2 else "scale2",
                   [(math.sin(a + d) * q, up, -math.cos(a + d) * q * 0.74) for d, q, up in
                    ((-w, r * 0.82, y + high * 0.5), (w, r * 0.82, y + high * 0.5), (-w * 1.05, r * 1.05, y - high * 0.2),
                     (w * 1.05, r * 1.05, y - high * 0.2), (0, r * 1.16, y - high * 0.62), (0, r * 1.12, y))])
    for k, side in SIDES:
        leg(f, k, side, (0.18, 1.06, 0.02), (0.28, 0.60, -0.12), (0.27, 0.16, 0.10), 0.055, 1.9)
        f.on("arm" + side)
        f.hull("scale", mirrored(k, ((0.36, 2.14, -0.04), (0.74, 2.04, -0.04), (0.70, 1.68, -0.14), (0.42, 1.74, -0.24),
                                     (0.48, 1.74, 0.18), (0.76, 1.80, 0.06))))
        f.thread("ghost", [(k * 0.52, 1.84, -0.05), (k * 0.68, 1.40, -0.12)], 0.055)
        f.on("fore" + side)
        f.thread("ghost", [(k * 0.68, 1.40, -0.12), (k * 0.60, 0.98, -0.40)], 0.05)
        f.hull("scale2", mirrored(k, ((0.56, 1.42, -0.02), (0.82, 1.40, -0.08), (0.82, 1.10, -0.30), (0.52, 1.12, -0.36),
                                      (0.66, 0.96, -0.46), (0.72, 1.30, -0.36))))
        claw(f, (k * 0.61, 0.96, -0.42), k, 1.6)
    if plate:
        his(f, 1.72, -0.44, 0.42, "L", (-0.58, 2.10, -0.02), 1.5)
    return f


def porter():
    """It carries the others. What moves it hangs underneath."""
    f = Figure("KitPorter", PORTER, 69)
    f.on("body")
    f.hull("hide", [(x, 2.15, z) for x in (-1.15, 1.15) for z in (-1.3, 1.4)]
           + [(x, 2.45, z) for x in (-1.35, 1.35) for z in (-1.5, 1.6)], 0.01)
    # Four rows of plates, like tiles.
    for i in range(4):
        z = -1.35 + i * 0.78
        y = 3.95 - 0.10 * abs(i - 1.3)
        for k, _ in SIDES:
            f.hull("shell" if (i + (k > 0)) % 2 else "slab",
                   mirrored(k, ((0.04, y, z), (0.04, y + 0.16, z + 0.80), (1.12, y - 0.55, z - 0.02), (1.22, y - 0.44, z + 0.82),
                                (1.42, 2.36, z + 0.02), (1.50, 2.36, z + 0.80), (0.7, y - 0.10, z + 0.4))), 0.01)
            f.strip("ghost", [(k * 0.10, y + 0.02, z + 0.02), (k * 1.12, y - 0.52, z - 0.02), (k * 1.42, 2.45, z)], 0.07, 0.03,
                    (k * 0.4, 0.4, -1))
    # The door they climb out of, and its face over it.
    f.hull("hide", [(x, y, z) for x in (-0.55, 0.55) for y in (2.45, 3.35) for z in (-1.52, -1.40)])
    visage(f, (0, 3.02, -1.52), 2.6, 1.0, 0.9)
    for k, _ in SIDES:
        f.tube("gold", [(k * 0.40, 3.40, -1.40, 0.13), (k * 0.95, 3.86, -1.36, 0.12), (k * 1.15, 4.35, -1.66, 0.01)], 5)
    f.on("body")
    core(f, (0, 1.72, 0), 0.40, 1.15)
    f.tube("ghost", [(0, 2.2, 0, 0.34), (0, 1.75, 0, 0.14)])
    # Four legs: the hind ones step with the front ones across from them.
    for k, side in SIDES:
        for z, own in ((-0.95, side), (1.05, "R" if side == "L" else "L")):
            f.on("thigh" + own)
            f.limb("hide", (k * 1.05, 2.20, z), (k * 1.45, 1.10, z - 0.12), 0.17, 0.12)
            f.hull("shell", [(k * x, y, z + b) for x, y, b in ((1.0, 2.3, -0.22), (1.0, 2.3, 0.22), (1.52, 1.9, -0.24), (1.52, 1.9, 0.22),
                                                               (1.62, 1.25, -0.26), (1.56, 1.25, 0.10), (1.3, 1.35, -0.30))], 0.01)
            f.on("shin" + own)
            f.limb("hide", (k * 1.45, 1.12, z - 0.12), (k * 1.38, 0.16, z + 0.05), 0.12, 0.09)
            f.hull("shell", [(k * x, y, z + b) for x, y, b in ((1.26, 1.05, -0.34), (1.66, 1.05, -0.32), (1.30, 0.35, -0.16),
                                                               (1.58, 0.35, -0.14), (1.46, 0.85, -0.44), (1.60, 0.80, 0.10))], 0.01)
            foot(f, (k * 1.38, 0, z + 0.05), 3.4)
    return f


reset()
inks = {
    "shell": material("bone", shade=0.68),
    "jaw": material("bone", shade=0.84),
    "slab": material("bone", shade=0.56),
    "scale": material("bone", shade=0.62),
    "scale2": material("bone", shade=0.74),
    "hide": material("ground_base"),
    "gold": material("stoneward_light"),
    "eye": (material("threat", glow=3.0), (1.0, 0.0, 0.0)),
    # Names of their own: the game shows these in his colours and not in theirs (KitFigures).
    "his": material("bone", name="Env_HisPlate"),
    "hisstrap": material("stoneward_dark", name="Sig_HisStrap"),
    "hislight": (material("agony_light", glow=3.0, name="Sig_HisLight"), (1.0, 0.0, 0.0)),
    "ghost": (material("threat", glow=0.5, shade=0.85), (0.0, 1.0, 0.0)),
}
for figure in (shield(), shield(False), lamp(), duelist(), duelist(True), student(), student(True), porter()):
    figure_object(figure, inks, faces_z=True)
save_and_export("kit_trades", budget=1500, each=True)
# Side by side for the picture only: in the file each stands on the origin.
for name, x in (("KitLamp", -3.4), ("KitShield", -2.2), ("KitShieldBare", -0.9), ("KitDuelist", 0.5), ("KitDuelistPlate", 1.9), ("KitStudent", 3.4), ("KitStudentPlate", 5.1), ("KitPorter", 7.9)):
    bpy.data.objects[name].location.x = x
preview("kit_trades", "kit_trades_front", location=(2.2, -15.5, 3.2), target=(2.4, 0, 1.6), light_at=(2.2, -6.0, 5.0), lens=36)
