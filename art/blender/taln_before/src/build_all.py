# Blender 5.2. Builds Taln as he was on Roshar (P2-59) and exports game/art/models/taln_before.glb.
#
# For the three runs on Roshar only. The same man, legs, pot and gem as art/blender/taln, which this file reads its
# shapes from. What differs is what Braize did to him: no scars, no bindings, no arm that broke. His plate is one suit
# and whole, his hair is tied back, his beard is short, and he has a short cloak in the colour the people there wear.
# Where the other one has cracks, the edges of his plate light instead, so his speed still shows.
import os
TALN = os.path.join(SRC, "..", "..", "taln", "src", "build_all.py")  # noqa: F821
shapes = open(TALN, encoding="utf-8").read()
exec(shapes[:shapes.index("reset()\ntaln = Figure")])  # legs, vessel, gem, JOINTS, the helpers


def whole_torso(f):
    f.on("body")
    f.tube("skin", [(0, 0.92, 0.01, 0.185, 0.78), (0, 1.08, 0.0, 0.205, 0.76), (0, 1.27, 0.0, 0.262, 0.68),
                    (0, 1.41, 0.01, 0.285, 0.66), (0, 1.50, 0.015, 0.225, 0.62), (0, 1.56, 0.01, 0.10, 0.9)], 9)
    for k, _ in SIDES:
        f.hull("shirt", mirrored(k, ((0.02, 1.43, 0.165), (0.02, 1.24, 0.175), (0.23, 1.45, 0.14), (0.27, 1.33, 0.12),
                                     (0.18, 1.15, 0.13), (0.12, 1.36, 0.215))))
        f.hull("shirt", mirrored(k, ((0.05, 1.60, 0.01), (0.05, 1.52, 0.10), (0.27, 1.51, 0.04), (0.10, 1.50, -0.06))))
        # A whole breastplate, a ridge down the middle.
        f.hull("plate", mirrored(k, ((-0.01, 1.47, -0.17), (0.25, 1.47, -0.12), (0.29, 1.29, -0.13), (0.20, 1.13, -0.16),
                                     (-0.01, 1.10, -0.20), (0.11, 1.37, -0.235), (-0.01, 1.32, -0.255))))
        f.strip("crack", [(k * 0.02, 1.095, -0.212), (k * 0.20, 1.125, -0.172), (k * 0.285, 1.275, -0.138)],
                [0.022, 0.02, 0.012], 0.014, (0, -0.4, -1))
    f.tube("seam", [(0, 1.545, 0.01, 0.118, 0.92), (0, 1.572, 0.008, 0.102, 0.92)], 9)
    # The belt, its plate, and a skirt of whole cloth to the knee with a leather edge.
    f.tube("strap", [(0, 0.90, 0.01, 0.235, 0.82), (0, 1.0, 0.005, 0.222, 0.8)], 9)
    f.tube("seam", [(0, 1.0, 0.005, 0.216, 0.8), (0, 1.028, 0.004, 0.212, 0.8)], 9)
    f.shell("plate2", [(1.02, 0.235, 0.19, 0, 0.005), (0.89, 0.262, 0.215, 0, 0.005)], -0.55, 0.55, 4, 0.02)
    for i in range(8):
        a = (i + 0.5) / 8 * math.tau
        f.shell("shirt" if i % 2 else "shirt2",
                [(0.94, 0.235, 0.195, 0, 0.01), (0.72, 0.285, 0.25, 0, 0.012), (0.53, 0.315, 0.29, 0, 0.02)],
                a - 0.41, a + 0.41, 2, 0.016)
        f.shell("strap", [(0.545, 0.316, 0.291, 0, 0.02), (0.505, 0.322, 0.297, 0, 0.02)], a - 0.41, a + 0.41, 2, 0.02)
    for k, _ in SIDES:
        f.hull("plate2", mirrored(k, ((0.17, 0.95, -0.14), (0.17, 0.95, 0.14), (0.27, 0.93, -0.10), (0.27, 0.93, 0.12),
                                      (0.33, 0.70, -0.09), (0.33, 0.70, 0.11), (0.30, 0.66, 0.01), (0.31, 0.92, 0.0))))
    # The cloak: from the shoulders to the thigh, in three widths, and the fold it hangs from.
    f.on("cloth")
    for i, (a, b, fall) in enumerate(((-1.12, -0.36, 0.70), (-0.40, 0.40, 0.64), (0.36, 1.12, 0.71))):
        f.shell("cloak2" if i == 1 else "cloak",
                [(1.53, 0.21, 0.15, 0, 0.03), (1.42, 0.315, 0.235, 0, 0.035), (1.08, 0.335, 0.285, 0, 0.05), (fall, 0.375, 0.345, 0, 0.06)],
                math.pi + a, math.pi + b, 3, 0.02)
        f.shell("strap", [(fall + 0.03, 0.374, 0.343, 0, 0.06), (fall - 0.012, 0.38, 0.35, 0, 0.06)], math.pi + a, math.pi + b, 3, 0.024)
    f.on("body")
    f.tube("cloak2", [(0, 1.50, 0.02, 0.215, 0.78), (0, 1.555, 0.02, 0.17, 0.8), (0, 1.60, 0.03, 0.125, 0.9)], 9)


def young_head(f):
    f.on("head")
    f.tube("skin", [(0, 1.53, 0.01, 0.085), (0, 1.60, -0.005, 0.082)], 7)
    f.hull("skin", both(((0.082, 1.80, -0.07), (0.09, 1.72, -0.07), (0.078, 1.64, -0.075), (0.05, 1.60, -0.10),
                         (0.075, 1.85, 0.0), (0.09, 1.72, 0.07), (0.035, 1.70, -0.128), (0.04, 1.80, -0.115))))
    f.hull("skin", ((-0.018, 1.76, -0.115), (0.018, 1.76, -0.115), (-0.022, 1.692, -0.125), (0.022, 1.692, -0.125),
                    (0, 1.698, -0.162)))
    f.block("hair", (0, 1.772, -0.118), (0.15, 0.022, 0.03))
    for k, _ in SIDES:
        f.block("eyes", (k * 0.04, 1.747, -0.121), (0.028, 0.014, 0.012))
    # A short beard, and hair drawn back tight.
    f.hull("hair", both(((0.086, 1.69, -0.05), (0.04, 1.678, -0.132), (0.074, 1.615, -0.08), (0.04, 1.58, -0.122),
                         (0.05, 1.62, -0.02))))
    f.hull("hair", both(((0.093, 1.80, -0.075), (0.05, 1.875, -0.05), (0.10, 1.73, 0.01), (0.103, 1.80, 0.05),
                         (0.055, 1.868, 0.06), (0.075, 1.67, 0.08), (0.045, 1.70, 0.115), (0.045, 1.80, 0.118))))
    f.tube("strap", [(0, 1.735, 0.115, 0.034), (0, 1.722, 0.15, 0.036)], 6)
    f.on("cloth")
    f.tube("hair", [(0, 1.725, 0.14, 0.032), (0, 1.66, 0.20, 0.046), (0.01, 1.55, 0.235, 0.040), (0.0, 1.43, 0.25, 0.008)], 6)


def whole_arms(f):
    for k, side in SIDES:
        f.on("arm" + side)
        f.tube("shirt", [(k * 0.29, 1.45, 0.01, 0.115), (k * 0.36, 1.36, 0.015, 0.118), (k * 0.405, 1.24, 0.03, 0.098),
                         (k * 0.42, 1.13, 0.045, 0.074)], 7)
        f.tube("seam", [(k * 0.416, 1.175, 0.04, 0.088), (k * 0.419, 1.145, 0.043, 0.082)], 7)
        # Both shoulders alike: two plates, the edge of the lower one lights.
        for i in range(2):
            x, y, z = k * (0.335 + 0.06 * i), 1.525 - 0.10 * i, 0.015
            f.hull(("plate", "plate2")[i], [(x + k * a, y + b, z + c) for a, b, c in
                   ((-0.13, 0.075, -0.16), (-0.13, 0.075, 0.16), (0.06, 0.06, -0.155), (0.06, 0.06, 0.155),
                    (0.13, -0.055, -0.16), (0.13, -0.055, 0.16), (-0.02, -0.02, -0.18), (-0.02, -0.02, 0.18))])
        f.strip("crack", [(k * 0.528, 1.368, -0.13), (k * 0.534, 1.362, 0.015), (k * 0.528, 1.368, 0.16)], [0.02, 0.026, 0.02],
                0.014, (k, 0.2, 0))
        f.on("fore" + side)
        f.tube("plate", [(k * 0.42, 1.17, 0.035, 0.092), (k * 0.44, 1.03, -0.02, 0.106), (k * 0.455, 0.86, -0.07, 0.078)], 7)
        f.tube("strap", [(k * 0.437, 1.045, -0.012, 0.110), (k * 0.440, 1.005, -0.026, 0.109)], 7)
        r = 0.064
        f.block("skin", (k * 0.462, 0.785, -0.09), (r * 1.55, r * 2.1, r * 2.0), (0.9, 0.9))


reset()
taln = Figure("Taln", JOINTS, seed=5)
legs(taln)
whole_torso(taln)
young_head(taln)
whole_arms(taln)
vessel(taln, (-0.345, 0.86, 0.10))
gem(taln)

leather = material("stoneward_dark", shade=0.9)
inks = {
    "skin": material("skin"),
    "hair": material("ground_base", shade=0.82),
    "eyes": (material("sky"), NEVER),
    "plate": material("bone"),
    "plate2": material("bone", shade=0.88),                # one suit: nearly one colour
    "strap": leather,
    "boot": material("stoneward_dark", shade=0.65),
    "shirt": material("crem"),
    "shirt2": material("crem", shade=0.84),
    "cloak": material("cloth"),
    "cloak2": material("cloth", shade=0.86),
    "seam": (material("ground_base"), JOINT),
    "crack": (material("stoneward_light", name="Env_Edge"), BRIGHT),
    "vessel": (material("bone", name="Env_BoneVessel"), NEVER),
    "seep": (material("ashynite", glow=1.2), NEVER),
    "stopper": (leather, NEVER),
    "gem": material("stoneward_light", glow=0.6),
}
figure_object(taln, inks, name="Taln", leave=("gem",))
figure_object(taln, inks, name="Gem", only=("gem",), origin=GEM_AT)

save_and_export("taln_before", budget=20000)
preview("taln_before", "taln_before_front", location=(-2.0, 4.6, 1.9), target=(0, 0, 0.95), light_at=(-1.6, 2.6, 2.4), lens=42)
preview("taln_before", "taln_before_back", location=(1.6, -4.6, 2.3), target=(0, 0, 0.95), light_at=(1.6, -2.6, 2.6), lens=42)
