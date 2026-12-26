# Blender 5.2. Builds Taln (P2-44; the plated Taln before him was P3-04) and exports game/art/models/taln.glb.
#
# Bareheaded, ruled 2026-12-26: hair to the shoulder blades, a beard, half a breastplate, one good shoulder plate and
# one arm of bindings. Everything he wears has been repaired, and nothing matches. His back is scars that light. Still
# the planted triangle: wide at the foot, square at the shoulder, about 1.9 m tall.
#
# Two objects:
#   Taln  the body, one mesh, flat palette materials. COLOR_0 is the Ember mask agony_body.gd reads (see README):
#         (1,0,0) joint seams, lit from 25%; (0,1,0) the scars, from 50%; (0,0,1) bright cracks, from 75%;
#         (0,0,0) all the rest of him, from 100% (the full-body glow); (1,1,1) never (vessel, eyes). Its alpha is the
#         body part (figures.py, PARTS), for whatever makes him walk.
#   Gem   the peakspren gem on his breastplate, origin at its centre, driven by toauma_gem.gd.
# figures.py works in the game's axes: Y up, he faces -Z, his own left is -X.
import os
exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "figures.py"), encoding="utf-8").read())  # noqa: F821

JOINT, SCAR, BRIGHT, NEVER = (1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0), (1.0, 1.0, 1.0)
GEM_AT = (-0.115, 1.365, -0.255)
# Heights and depths of hip, knee, shoulder, elbow, neck and cloth.
JOINTS = [0.92, 0.02, 0.50, -0.02, 1.46, 0.02, 1.14, 0.05, 1.56, 0.0, 1.42, 0.2]


def legs(f):
    for k, side in SIDES:
        f.on("thigh" + side)
        f.tube("skin", [(k * 0.13, 0.95, 0.0, 0.125), (k * 0.155, 0.74, -0.015, 0.125), (k * 0.17, 0.50, -0.02, 0.092)], 7)
        f.on("shin" + side)
        f.tube("skin", [(k * 0.17, 0.52, -0.02, 0.088), (k * 0.18, 0.36, 0.02, 0.098), (k * 0.19, 0.12, 0.015, 0.066)], 7)
        f.tube("plate2", [(k * 0.18, 0.45, -0.012, 0.102), (k * 0.186, 0.32, 0.004, 0.122), (k * 0.19, 0.13, 0.005, 0.094)], 7)
        f.hull("plate", [(k * 0.17 + a * 0.075, 0.50 + b * 0.07, -0.11) for a in (-1, 1) for b in (-1, 1)]
               + [(k * 0.17, 0.52, -0.165), (k * 0.17, 0.61, -0.09)])
        f.hull("boot", [(k * 0.19 + a * 0.085, y, z) for a in (-1, 1)
                        for y, z in ((0, 0.10), (0, -0.21), (0.055, -0.22), (0.13, -0.06), (0.14, 0.09))])
        # Where the greave meets the knee, and a crack down its side.
        f.tube("seam", [(k * 0.17, 0.485, -0.015, 0.098), (k * 0.172, 0.455, -0.012, 0.104)], 7)
        f.strip("crack", [(k * 0.292, 0.38, -0.03), (k * 0.306, 0.30, 0.01), (k * 0.288, 0.20, -0.01)], [0.03, 0.022, 0.01],
                0.014, (k, 0, 0))


def torso(f):
    f.on("body")
    f.tube("skin", [(0, 0.92, 0.01, 0.185, 0.78), (0, 1.08, 0.0, 0.205, 0.76), (0, 1.27, 0.0, 0.262, 0.68),
                    (0, 1.41, 0.01, 0.285, 0.66), (0, 1.50, 0.015, 0.225, 0.62), (0, 1.56, 0.01, 0.10, 0.9)], 9)
    # Back and chest muscle in big planes, and the slope of the neck.
    for k, _ in SIDES:
        f.hull("skin", mirrored(k, ((0.02, 1.43, 0.165), (0.02, 1.24, 0.175), (0.23, 1.45, 0.14), (0.27, 1.33, 0.12),
                                    (0.18, 1.15, 0.13), (0.12, 1.36, 0.215))))
        f.hull("skin", mirrored(k, ((0.02, 1.44, -0.15), (0.02, 1.29, -0.18), (0.22, 1.45, -0.12), (0.25, 1.33, -0.13),
                                    (0.12, 1.27, -0.19), (0.12, 1.40, -0.205))))
        f.hull("skin", mirrored(k, ((0.05, 1.62, 0.01), (0.05, 1.52, 0.10), (0.27, 1.51, 0.04), (0.10, 1.50, -0.06))))
    # Half a breastplate, strapped on over the shoulder and round the ribs.
    f.hull("plate", ((-0.27, 1.46, -0.13), (0.05, 1.46, -0.19), (-0.29, 1.28, -0.14), (0.10, 1.26, -0.215),
                     (-0.20, 1.14, -0.17), (0.03, 1.12, -0.20), (-0.12, 1.36, -0.245)))
    f.strip("strap", [(-0.26, 1.49, -0.12), (-0.18, 1.57, 0.0), (-0.02, 1.44, 0.205), (0.16, 1.22, 0.19), (0.25, 1.08, 0.10)],
            0.06, 0.02, (0, 0.4, 1))
    f.strip("strap", [(-0.02, 1.44, -0.21), (0.17, 1.24, -0.20), (0.25, 1.08, -0.06)], 0.05, 0.016, (0, 0, -1))
    # The seam at his neck.
    f.tube("seam", [(0, 1.545, 0.01, 0.118, 0.92), (0, 1.572, 0.008, 0.102, 0.92)], 9)
    # A war belt, its plate, the seam under it, and cloth to the knee, torn.
    f.tube("strap", [(0, 0.90, 0.01, 0.235, 0.82), (0, 1.0, 0.005, 0.222, 0.8)], 9)
    f.tube("seam", [(0, 1.0, 0.005, 0.216, 0.8), (0, 1.028, 0.004, 0.212, 0.8)], 9)
    f.shell("plate2", [(1.02, 0.235, 0.19, 0, 0.005), (0.89, 0.262, 0.215, 0, 0.005)], -0.55, 0.55, 4, 0.02)
    for i in range(9):
        a = i / 9 * math.tau + 0.2
        fall = 0.40 + 0.09 * ((i * 4) % 5) / 4
        f.shell("cloth" if i % 3 else "cloth2",
                [(0.94, 0.235, 0.195, 0, 0.01), (0.94 - fall * 0.5, 0.285, 0.25, 0, 0.012), (0.94 - fall, 0.315, 0.29, 0, 0.02)],
                a - 0.33, a + 0.33, 2, 0.016)
    for k, side in SIDES:
        f.hull("plate" if k < 0 else "plate2",
               mirrored(k, ((0.17, 0.95, -0.14), (0.17, 0.95, 0.14), (0.27, 0.93, -0.10), (0.27, 0.93, 0.12),
                            (0.33, 0.70, -0.09), (0.33, 0.70, 0.11), (0.30, 0.66, 0.01), (0.31, 0.92, 0.0))))
    # The scars, two long ones and two short, down his back.
    for a, b, wide in (((0.05, 1.40, 0.222), (0.115, 1.27, 0.20), 0.032), ((0.115, 1.27, 0.198), (0.09, 1.14, 0.17), 0.024),
                       ((-0.13, 1.30, 0.20), (-0.07, 1.17, 0.18), 0.026), ((0.19, 1.40, 0.18), (0.135, 1.36, 0.218), 0.02),
                       ((0.16, 1.40, -0.178), (0.21, 1.31, -0.165), 0.02)):
        f.strip("scar", [a, b], [wide, wide * 0.4], 0.012, (0, 0, 1) if a[2] > 0 else (0, 0, -1))
    f.strip("crack", [(-0.24, 1.40, -0.175), (-0.17, 1.30, -0.222), (-0.20, 1.21, -0.195)], [0.03, 0.02, 0.01], 0.014, (0, 0, -1))


def head(f):
    f.on("head")
    f.tube("skin", [(0, 1.53, 0.01, 0.085), (0, 1.60, -0.005, 0.082)], 7)
    f.hull("skin", both(((0.082, 1.80, -0.07), (0.09, 1.72, -0.07), (0.078, 1.64, -0.075), (0.05, 1.60, -0.10),
                         (0.075, 1.85, 0.0), (0.09, 1.72, 0.07), (0.035, 1.70, -0.128), (0.04, 1.80, -0.115))))
    f.hull("skin", ((-0.018, 1.76, -0.115), (0.018, 1.76, -0.115), (-0.022, 1.692, -0.125), (0.022, 1.692, -0.125),
                    (0, 1.698, -0.162)))
    f.block("hair", (0, 1.772, -0.118), (0.15, 0.022, 0.03))
    for k, _ in SIDES:
        f.block("eyes", (k * 0.04, 1.747, -0.121), (0.028, 0.014, 0.012))
    f.hull("hair", both(((0.088, 1.70, -0.05), (0.04, 1.682, -0.135), (0.082, 1.60, -0.08), (0.045, 1.53, -0.145),
                         (0.02, 1.475, -0.13), (0.05, 1.60, -0.02))))
    f.hull("hair", both(((0.095, 1.80, -0.085), (0.055, 1.89, -0.05), (0.105, 1.72, 0.0), (0.115, 1.80, 0.06),
                         (0.06, 1.885, 0.07), (0.11, 1.62, 0.09), (0.05, 1.60, 0.13), (0.05, 1.80, 0.135))))
    # Heavy locks, on the cloth part: they lag behind him.
    f.on("cloth")
    for x, fall, z in ((-0.115, 0.30, 0.05), (-0.085, 0.42, 0.105), (-0.03, 0.50, 0.13), (0.03, 0.46, 0.135),
                       (0.085, 0.39, 0.11), (0.12, 0.27, 0.055)):
        f.tube("hair", [(x * 0.7, 1.80, z * 0.8, 0.045), (x * 1.1, 1.66, z + 0.03, 0.056),
                        (x * 1.45, 1.66 - fall * 0.6, z + 0.085, 0.045), (x * 1.6, 1.66 - fall, z + 0.07, 0.008)], 5)


def arms(f):
    for k, side in SIDES:
        f.on("arm" + side)
        f.tube("skin", [(k * 0.29, 1.45, 0.01, 0.115), (k * 0.36, 1.36, 0.015, 0.118), (k * 0.405, 1.24, 0.03, 0.098),
                        (k * 0.42, 1.13, 0.045, 0.074)], 7)
        f.tube("seam", [(k * 0.416, 1.175, 0.04, 0.088), (k * 0.419, 1.145, 0.043, 0.082)], 7)
        if k < 0:
            # The good shoulder: three plates, one over the next.
            for i in range(3):
                x, y, z = k * (0.33 + 0.05 * i), 1.53 - 0.085 * i, 0.015
                f.hull(("plate", "plate2", "plate")[i],
                       [(x + k * a, y + b, z + c) for a, b, c in
                        ((-0.13, 0.07, -0.17), (-0.13, 0.07, 0.17), (0.06, 0.055, -0.165), (0.06, 0.055, 0.165),
                         (0.13, -0.055, -0.17), (0.13, -0.055, 0.17), (-0.02, -0.02, -0.185), (-0.02, -0.02, 0.185))])
            f.strip("crack", [(-0.30, 1.612, -0.09), (-0.38, 1.594, -0.02), (-0.36, 1.598, 0.07)], [0.03, 0.022, 0.01], 0.014, (0, 1, 0))
        else:
            f.hull("strap", mirrored(k, ((0.25, 1.555, -0.09), (0.25, 1.555, 0.11), (0.40, 1.49, -0.09), (0.40, 1.49, 0.11),
                                         (0.455, 1.36, -0.08), (0.455, 1.36, 0.10), (0.33, 1.56, 0.01))))
        f.on("fore" + side)
        if k < 0:
            f.tube("plate3", [(k * 0.42, 1.18, 0.035, 0.098), (k * 0.44, 1.03, -0.02, 0.112), (k * 0.455, 0.86, -0.07, 0.082)], 7)
            f.tube("strap", [(k * 0.437, 1.045, -0.012, 0.115), (k * 0.440, 1.005, -0.026, 0.114)], 7)
            f.strip("crack", [(k * 0.545, 0.99, -0.05), (k * 0.552, 0.93, -0.03), (k * 0.535, 0.88, -0.07)], [0.03, 0.02, 0.01],
                    0.014, (k, 0, 0))
        else:
            # Bindings from the wrist up, over an arm that has broken more than once.
            f.tube("skin", [(k * 0.42, 1.15, 0.04, 0.076), (k * 0.435, 1.05, -0.01, 0.088), (k * 0.455, 0.86, -0.07, 0.058)], 7)
            for i in range(4):
                t = 1.09 - 0.062 * i
                f.tube("binding", [(k * (0.43 + 0.006 * i), t + 0.021, 0.012 - 0.024 * i, 0.094 - 0.005 * i),
                                   (k * (0.432 + 0.006 * i), t - 0.02, -0.004 - 0.024 * i, 0.093 - 0.005 * i)], 7)
        r = 0.064
        f.block("skin" if k > 0 else "plate3", (k * 0.462, 0.785, -0.09), (r * 1.55, r * 2.1, r * 2.0), (0.9, 0.9))


def vessel(f, at):
    """His grandmother's: round and finished, green at the seams, strapped to his left hip."""
    x, y, z = at
    f.on("body")
    f.tube("vessel", [(x, y - 0.13, z, 0.05), (x, y - 0.09, z, 0.092), (x, y - 0.012, z, 0.108)], 9)
    f.tube("seep", [(x, y - 0.012, z, 0.111), (x, y + 0.012, z, 0.111)], 9)
    f.tube("vessel", [(x, y + 0.012, z, 0.108), (x, y + 0.08, z, 0.082), (x, y + 0.105, z, 0.045)], 9)
    f.tube("seep", [(x, y + 0.105, z, 0.047), (x, y + 0.12, z, 0.047)], 9)
    f.tube("stopper", [(x, y + 0.12, z, 0.056), (x, y + 0.155, z, 0.05)], 7)
    f.strip("strap", [(x + 0.02, y - 0.12, z - 0.10), (x - 0.02, y, z - 0.122), (x + 0.04, y + 0.15, z - 0.09)], 0.035, 0.015,
            (0, 0, -1))


def gem(f):
    x, y, z = GEM_AT
    f.on("body")
    f.hull("gem", ((x, y + 0.075, z), (x, y - 0.075, z), (x - 0.052, y, z), (x + 0.052, y, z), (x, y, z - 0.05),
                   (x, y, z + 0.03)), 0.0)


reset()
taln = Figure("Taln", JOINTS, seed=5)
legs(taln)
torso(taln)
head(taln)
arms(taln)
vessel(taln, (-0.345, 0.86, 0.10))
gem(taln)

leather = material("stoneward_dark", shade=0.9)
inks = {
    "skin": material("skin"),                              # nobody else's
    "hair": material("ground_base", shade=0.82),
    "eyes": (material("sky"), NEVER),
    "plate": material("bone"),                             # the brightest environment value, so he reads first
    "plate2": material("bone", shade=0.74),                # plates from other suits
    "plate3": material("ground_mid"),
    "binding": material("bone", shade=0.86),
    "strap": leather,                                      # leather: warmth belongs to Taln
    "boot": material("stoneward_dark", shade=0.65),
    "cloth": material("stoneward_dark", shade=0.62),
    "cloth2": material("stoneward_dark", shade=0.48),
    "seam": (material("ground_base"), JOINT),
    "scar": (material("stoneward_dark", shade=0.4), SCAR),
    "crack": (material("sky", name="Env_SkyCrack"), BRIGHT),
    "vessel": (material("bone", name="Env_BoneVessel"), NEVER),  # its glazed ceramic, its own slot so it can change
    "seep": (material("ashynite", glow=1.2), NEVER),
    "stopper": (leather, NEVER),
    "gem": material("stoneward_light", glow=0.6),
}
figure_object(taln, inks, name="Taln", leave=("gem",))
figure_object(taln, inks, name="Gem", only=("gem",), origin=GEM_AT)

save_and_export("taln", budget=20000)
preview("taln", "taln_front", location=(-2.0, 4.6, 1.9), target=(0, 0, 0.95), light_at=(-1.6, 2.6, 2.4), lens=42)
preview("taln", "taln_back", location=(1.6, -4.6, 2.3), target=(0, 0, 0.95), light_at=(1.6, -2.6, 2.6), lens=42)
