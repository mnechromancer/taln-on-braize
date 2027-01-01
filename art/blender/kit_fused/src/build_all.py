# Blender 5.2. Builds the Fused of the four-kit run's Desolations on Roshar (P2-173) and exports
# game/art/models/kit_fused.glb: one object each, FusedSkater, FusedDiver and FusedLifter.
#
# Not empty like kit_foes and kit_trades: these have somebody's body, dark and whole, with plates grown over it and
# lines of light where one meets the other. Each is built for the one thing it does, so that he knows it by its
# outline from far off: a wedge on two blades, a plough with spades, a tall one that hangs in a ring of stones.
# Invented for this game: no kind of Fused from the books, neither look nor name (Art Direction, IP boundary).
#
# Origin on the floor under the mass, facing Godot +Z; COLOR_0 as in kit_foes. "gold" is only on elites and on these.
import os
exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "figures.py"), encoding="utf-8").read())  # noqa: F821
exec(open(os.path.join(SRC, "..", "..", "common", "empty.py"), encoding="utf-8").read())  # noqa: F821

# Heights and depths of hip, knee, shoulder, elbow, neck and cloth.
SKATER = [1.02, 0.14, 0.58, -0.22, 1.62, -0.34, 1.36, 0.06, 1.74, -0.50, 1.6, 0.0]
DIVER = [0.74, 0.06, 0.40, -0.08, 1.44, -0.06, 1.06, -0.24, 1.50, -0.34, 1.4, 0.2]
LIFTER = [1.36, 0.0, 0.84, 0.05, 2.20, -0.02, 1.80, -0.12, 2.38, -0.06, 2.0, 0.12]


def skater():
    """Bent low over two long blades, everything on it swept back."""
    f = Figure("FusedSkater", SKATER, 71)
    # A narrow face under a crest that goes back past its shoulders.
    visage(f, (0, 1.90, -0.66), 1.2, 0.9, 1.3)
    f.hull("hide", both(((0.10, 2.02, -0.62), (0.13, 1.86, -0.46), (0.05, 1.72, -0.50), (0.04, 2.06, -0.40))))
    for x, high, far in ((0.0, 2.30, 0.78), (-0.11, 2.16, 0.52), (0.11, 2.16, 0.52)):
        f.spike("gold" if x == 0 else "shell", (x, 2.03, -0.56), (x * 2.2, high, far), 0.075, (0, 0.12, 0.0))
    f.on("body")
    f.tube("hide", [(0, 1.70, -0.38, 0.20, 0.8), (0, 1.50, -0.24, 0.25, 0.8), (0, 1.22, 0.0, 0.17, 0.85), (0, 1.02, 0.14, 0.17, 0.9)], 7)
    # Plates down its back, one over the other, each with a lit edge.
    for i, (y, z, wide) in enumerate(((1.80, -0.12, 0.30), (1.60, 0.06, 0.28), (1.38, 0.20, 0.23), (1.18, 0.32, 0.17))):
        f.hull("shell" if i % 2 else "slab", both(((wide, y, z - 0.10), (wide * 0.8, y - 0.20, z + 0.04), (0.02, y + 0.10, z - 0.02),
                                                   (0.02, y - 0.16, z + 0.20), (wide * 0.5, y + 0.05, z + 0.05))))
        f.strip("ghost", [(-wide * 0.7, y - 0.17, z + 0.10), (0, y - 0.16, z + 0.22), (wide * 0.7, y - 0.17, z + 0.10)], 0.04, 0.02, (0, 0.2, 1))
    core(f, (0, 1.52, -0.46), 0.10, 1.4)
    f.strip("ghost", [(0, 1.66, -0.55), (0, 1.36, -0.30), (0, 1.10, 0.0)], 0.05, 0.02, (0, 0, -1))
    for k, side in SIDES:
        f.on("thigh" + side)
        f.limb("hide", (k * 0.14, 1.04, 0.12), (k * 0.25, 0.58, -0.22), 0.12, 0.085)
        f.hull("slab", mirrored(k, ((0.16, 1.04, -0.02), (0.31, 1.00, 0.06), (0.35, 0.62, -0.28), (0.20, 0.60, -0.34), (0.32, 0.78, -0.06))))
        f.on("shin" + side)
        f.limb("hide", (k * 0.25, 0.58, -0.22), (k * 0.27, 0.16, 0.10), 0.085, 0.06)
        # The blade: long, up in front, and lit along the ground.
        f.hull("shell", mirrored(k, ((0.23, 0.20, 0.10), (0.31, 0.20, 0.10), (0.24, 0.05, 0.80), (0.30, 0.05, 0.80), (0.24, 0.05, -0.66),
                                     (0.30, 0.05, -0.66), (0.24, 0.30, -0.98), (0.30, 0.30, -0.98), (0.27, 0.24, -0.5))), 0.002)
        f.strip("eye", [(k * 0.27, 0.035, 0.80), (k * 0.27, 0.02, 0.0), (k * 0.27, 0.035, -0.70)], 0.05, 0.05, (0, 1, 0))
        # Arms back, a fin along each.
        f.on("arm" + side)
        f.hull("shell", mirrored(k, ((0.20, 1.78, -0.36), (0.44, 1.74, -0.30), (0.42, 1.52, -0.26), (0.24, 1.56, -0.44), (0.40, 1.70, -0.06))))
        f.limb("hide", (k * 0.32, 1.62, -0.32), (k * 0.46, 1.36, 0.06), 0.075, 0.06)
        f.on("fore" + side)
        f.limb("hide", (k * 0.46, 1.36, 0.06), (k * 0.44, 1.22, 0.46), 0.06, 0.045)
        f.hull("shell", mirrored(k, ((0.46, 1.44, 0.02), (0.50, 1.36, 0.10), (0.46, 1.24, 0.56), (0.62, 1.40, 1.02), (0.50, 1.50, 0.40),
                                     (0.44, 1.30, 0.30))), 0.002)
        f.strip("ghost", [(k * 0.49, 1.46, 0.10), (k * 0.53, 1.46, 0.52), (k * 0.61, 1.41, 0.96)], 0.035, 0.03, (k, 0, 0))
    return f


def diver():
    """A plough for a head and spades for hands. It goes into the ground with all of it."""
    f = Figure("FusedDiver", DIVER, 72)
    f.on("head")
    # The plough: a beak out to the front, wide at its shoulders.
    f.hull("shell", both(((0.03, 1.42, -1.22), (0.20, 1.70, -0.62), (0.34, 1.62, -0.24), (0.30, 1.38, -0.36), (0.04, 1.84, -0.50),
                          (0.06, 1.74, -0.14), (0.05, 1.32, -0.72))), 0.003)
    f.hull("jaw", both(((0.03, 1.34, -1.06), (0.18, 1.30, -0.50), (0.05, 1.14, -0.62), (0.20, 1.24, -0.28))), 0.003)
    f.strip("gold", [(0, 1.45, -1.24), (0, 1.73, -0.80), (0, 1.88, -0.46), (0, 1.80, -0.12)], [0.03, 0.08, 0.10, 0.05], 0.05, (0, 1, -0.4))
    for k, _ in SIDES:
        f.block("eye", (k * 0.235, 1.60, -0.53), (0.05, 0.05, 0.20), (1, 1), (0, -k * 0.35, 0))
    f.on("body")
    f.tube("hide", [(0, 1.56, -0.10, 0.36, 0.85), (0, 1.30, -0.04, 0.48, 0.8), (0, 1.00, 0.04, 0.36, 0.85), (0, 0.72, 0.06, 0.27, 0.9)], 8)
    core(f, (0, 1.20, -0.42), 0.12, 1.2)
    # Overlapping plates like tiles, from the neck to where a tail would be.
    for i, (y, z, wide) in enumerate(((1.66, 0.16, 0.46), (1.42, 0.38, 0.48), (1.14, 0.46, 0.42), (0.86, 0.44, 0.32))):
        f.hull("slab" if i % 2 else "shell", both(((wide, y - 0.04, z - 0.26), (wide * 0.84, y - 0.28, z - 0.10), (0.03, y + 0.12, z - 0.12),
                                                   (0.03, y - 0.22, z + 0.16), (wide * 0.6, y + 0.06, z - 0.08))))
        f.strip("ghost", [(-wide * 0.72, y - 0.25, z + 0.0), (0, y - 0.21, z + 0.18), (wide * 0.72, y - 0.25, z + 0.0)], 0.05, 0.02, (0, 0.2, 1))
    for k, side in SIDES:
        f.on("thigh" + side)
        f.limb("hide", (k * 0.18, 0.74, 0.06), (k * 0.30, 0.40, -0.08), 0.15, 0.12)
        f.hull("shell", mirrored(k, ((0.20, 0.76, -0.10), (0.38, 0.72, 0.0), (0.42, 0.42, -0.14), (0.24, 0.40, -0.22), (0.40, 0.56, 0.12))))
        f.on("shin" + side)
        f.limb("hide", (k * 0.30, 0.40, -0.08), (k * 0.31, 0.10, 0.05), 0.12, 0.09)
        foot(f, (k * 0.31, 0, 0.02), 2.4)
        f.on("arm" + side)
        f.hull("slab", mirrored(k, ((0.38, 1.66, -0.10), (0.74, 1.56, -0.08), (0.72, 1.26, -0.16), (0.44, 1.28, -0.30), (0.52, 1.34, 0.20),
                                    (0.76, 1.40, 0.10))))
        f.limb("hide", (k * 0.54, 1.44, -0.06), (k * 0.70, 1.06, -0.24), 0.14, 0.12)
        f.on("fore" + side)
        f.limb("hide", (k * 0.70, 1.06, -0.24), (k * 0.62, 0.78, -0.56), 0.13, 0.11)
        # The spade: as wide as its chest is deep.
        f.hull("shell", mirrored(k, ((0.40, 0.86, -0.56), (0.86, 0.86, -0.52), (0.36, 0.52, -0.80), (0.90, 0.52, -0.76), (0.50, 0.20, -1.02),
                                     (0.76, 0.20, -1.00), (0.62, 0.72, -0.86), (0.62, 0.50, -0.62))), 0.003)
        f.strip("gold", [(k * 0.38, 0.54, -0.82), (k * 0.50, 0.20, -1.04), (k * 0.76, 0.20, -1.02), (k * 0.89, 0.54, -0.78)], 0.06, 0.04, (0, 0.3, -1))
        f.strip("ghost", [(k * 0.70, 1.20, -0.34), (k * 0.66, 0.92, -0.56), (k * 0.62, 0.74, -0.76)], 0.05, 0.03, (k * 0.3, 0.3, -1))
    return f


def lifter():
    """Nothing under its feet. The stones it hangs from go round it."""
    f = Figure("FusedLifter", LIFTER, 73)
    visage(f, (0, 2.56, -0.12), 1.25, 1.5, 0.8)
    f.hull("hide", both(((0.12, 2.66, -0.06), (0.13, 2.48, 0.06), (0.06, 2.38, 0.02), (0.04, 2.76, 0.06))))
    # Two horns up and in, nearly a ring.
    for k, _ in SIDES:
        f.tube("gold", [(k * 0.10, 2.70, 0.0, 0.05), (k * 0.36, 2.88, 0.06, 0.05), (k * 0.36, 3.12, 0.06, 0.04), (k * 0.10, 3.28, 0.02, 0.012)], 4)
    f.on("body")
    f.tube("hide", [(0, 2.32, -0.02, 0.17, 0.8), (0, 2.10, -0.02, 0.24, 0.7), (0, 1.74, 0.0, 0.14, 0.85), (0, 1.36, 0.0, 0.17, 0.85)], 7)
    core(f, (0, 2.04, -0.20), 0.11, 1.8)
    for k, _ in SIDES:
        f.hull("shell", mirrored(k, ((0.03, 2.28, -0.18), (0.26, 2.24, -0.10), (0.20, 1.86, -0.14), (0.05, 1.70, -0.17), (0.24, 2.05, 0.02))))
        f.hull("slab", mirrored(k, ((0.03, 2.30, 0.14), (0.26, 2.22, 0.08), (0.18, 1.70, 0.12), (0.03, 1.50, 0.16), (0.14, 2.0, 0.22))))
    # The ring it hangs in: seven stones, tilted, each lit underneath.
    for i in range(7):
        a = i * TAU / 7 + 0.2
        x, z = math.sin(a) * 0.92, math.cos(a) * 0.92
        y = 1.42 + math.cos(a) * 0.16
        f.block("slab" if i % 2 else "shell", (x, y, z), (0.40, 0.17, 0.24), (0.7, 0.7), (0, a, 0.12))
        f.block("eye", (x, y - 0.12, z), (0.22, 0.05, 0.12), (1, 1), (0, a, 0.12))
    f.on("cloth")
    for x, wide, low in ((-0.16, 0.20, 0.50), (0.0, 0.22, 0.22), (0.16, 0.20, 0.60)):
        f.strip("hide", [(x, 1.62, 0.12), (x * 1.5, 1.20, 0.22), (x * 1.9, 0.86, 0.26), (x * 2.1, low, 0.34)], [wide, wide, wide * 0.8, 0.03])
    for k, side in SIDES:
        f.on("thigh" + side)
        f.limb("hide", (k * 0.10, 1.38, 0.0), (k * 0.12, 0.84, 0.05), 0.10, 0.075)
        f.on("shin" + side)
        f.limb("hide", (k * 0.12, 0.84, 0.05), (k * 0.09, 0.36, 0.16), 0.075, 0.05)
        f.spike("shell", (k * 0.10, 0.66, 0.02), (k * 0.07, 0.06, 0.26), 0.085, (0, 0, -0.05))
        f.on("arm" + side)
        f.hull("shell", mirrored(k, ((0.20, 2.32, -0.10), (0.46, 2.28, -0.06), (0.42, 2.04, -0.12), (0.24, 2.08, 0.12), (0.52, 2.36, 0.08))))
        f.limb("hide", (k * 0.32, 2.20, -0.02), (k * 0.62, 1.80, -0.12), 0.065, 0.05)
        f.on("fore" + side)
        f.limb("hide", (k * 0.62, 1.80, -0.12), (k * 0.78, 1.52, -0.46), 0.05, 0.04)
        f.hull("shell", mirrored(k, ((0.58, 1.86, -0.10), (0.68, 1.78, -0.20), (0.80, 1.54, -0.44), (0.70, 1.52, -0.36), (0.74, 1.86, 0.02))), 0.002)
        claw(f, (k * 0.78, 1.52, -0.48), k, 1.5)
        f.strip("ghost", [(k * 0.60, 1.90, -0.16), (k * 0.70, 1.72, -0.30), (k * 0.79, 1.55, -0.48)], 0.04, 0.03, (0, 0.4, -1))
        # Cloth from the arm down.
        f.strip("hide", [(k * 0.46, 2.02, 0.02), (k * 0.56, 1.60, 0.10), (k * 0.60, 1.16, 0.20)], [0.24, 0.22, 0.04], 0.02, (0, 0, 1))
    return f


reset()
inks = {
    "shell": material("bone", shade=0.62),
    "jaw": material("bone", shade=0.78),
    "slab": material("bone", shade=0.48),
    "hide": material("ground_base"),
    "gold": material("stoneward_light"),
    "eye": (material("threat", glow=3.0), (1.0, 0.0, 0.0)),
    "ghost": (material("threat", glow=0.5, shade=0.85), (0.0, 1.0, 0.0)),
}
for figure in (skater(), diver(), lifter()):
    figure_object(figure, inks, faces_z=True)
save_and_export("kit_fused", budget=1500, each=True)
# Side by side for the picture only: in the file each stands on the origin.
for name, x, turn in (("FusedSkater", -2.6, 0.6), ("FusedDiver", 0.0, 0.35), ("FusedLifter", 2.5, 0.2)):
    bpy.data.objects[name].location.x = x
    bpy.data.objects[name].rotation_euler.z = turn
preview("kit_fused", "kit_fused_front", location=(0.0, -9.5, 2.8), target=(0.0, 0, 1.45), light_at=(1.0, -5.0, 4.5), lens=36)
