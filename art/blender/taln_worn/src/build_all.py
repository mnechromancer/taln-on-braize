# Blender 5.2. Builds Taln as blows leave him (P2-134) and exports game/art/models/taln_worn.glb.
#
# The Art Direction: "scars and armor wear accumulate as he survives and all reset on death". So this is the same man as
# art/blender/taln, whose shapes this file reads, with less and less on him. What comes off him is in the file too, to
# lie on the ground for a while.
#
#   Worn1, Gem1   the lower two plates of his shoulder, the plate on his right thigh and a corner of his breastplate gone
#   Worn2, Gem2   one shard of the breastplate left where the gem sits, both shoulders bare, one greave, rags, scars
#   Off1a ...     what came off for the first, Off2a ... for the second, each about its own middle
#
# The pot stays whole. It is the one thing nothing happens to.
import os
TALN = os.path.join(SRC, "..", "..", "taln", "src", "build_all.py")  # noqa: F821
text = open(TALN, encoding="utf-8").read()
exec(text[:text.index("reset()\ntaln = Figure")])  # legs, torso, head, arms, vessel, gem, JOINTS, the helpers


def middle(lump):
    points = [p for face in lump[2] for p in (face[1] if isinstance(face, tuple) else face)]
    return tuple(sum(p[i] for p in points) / len(points) for i in range(3))


def without(figure, gone):
    """Takes the lumps out of which gone(ink, part, middle) says so."""
    figure.lumps = [lump for lump in figure.lumps if not gone(lump[0], lump[1], middle(lump))]


def scars(f, part, marks):
    f.on(part)
    for a, b, wide, out in marks:
        f.strip("scar", [a, b], [wide, wide * 0.4], 0.012, out)


def skirt(f, falls):
    """What is left of the cloth: one width for each number, 0 where there is none."""
    f.on("body")
    for i, fall in enumerate(falls):
        if fall <= 0.0:
            continue
        a = i / len(falls) * math.tau + 0.2
        f.shell("cloth" if i % 3 else "cloth2",
                [(0.94, 0.235, 0.195, 0, 0.01), (0.94 - fall * 0.5, 0.285, 0.25, 0, 0.012), (0.94 - fall, 0.315, 0.29, 0, 0.02)],
                a - 0.31, a + 0.31, 2, 0.016)


def base(name):
    f = Figure(name, JOINTS, seed=5)
    legs(f)
    torso(f)
    head(f)
    arms(f)
    return f


def worn_once():
    f = base("Worn1")
    without(f, lambda ink, part, at: (part == "armL" and ink in ("plate", "plate2") and at[1] < 1.49)
            or (part == "body" and ink == "plate2" and at[0] > 0.15)
            or (part == "body" and ink in ("cloth", "cloth2"))
            or (part == "body" and ink == "plate" and abs(at[0]) < 0.2 and at[1] > 1.1)
            or (part == "body" and ink == "crack")
            or (part == "shinR" and ink == "plate"))
    f.on("body")
    # The breastplate without its lower corner, and what goes through the rest of it.
    f.hull("plate", ((-0.27, 1.46, -0.13), (0.05, 1.46, -0.19), (-0.29, 1.28, -0.14), (-0.02, 1.27, -0.225),
                     (-0.25, 1.20, -0.155), (-0.12, 1.36, -0.245)))
    f.strip("crack", [(-0.255, 1.43, -0.165), (-0.20, 1.35, -0.215), (-0.215, 1.27, -0.195), (-0.16, 1.225, -0.20)],
            [0.034, 0.03, 0.026, 0.012], 0.014, (0, 0, -1))
    f.strip("crack", [(-0.03, 1.45, -0.205), (-0.045, 1.38, -0.238), (0.0, 1.31, -0.228)], [0.026, 0.022, 0.01], 0.014, (0, 0, -1))
    skirt(f, (0.40, 0.47, 0.0, 0.44, 0.49, 0.36, 0.46, 0.30, 0.42))
    scars(f, "body", (((0.02, 1.25, -0.19), (0.13, 1.15, -0.165), 0.028, (0, 0, -1)),
                      ((-0.16, 1.44, 0.185), (-0.04, 1.33, 0.215), 0.03, (0, 0, 1))))
    scars(f, "armL", (((-0.455, 1.40, -0.06), (-0.50, 1.27, -0.02), 0.026, (-1, 0, 0)),))
    vessel(f, (-0.345, 0.86, 0.10))
    gem(f)
    return f


def worn_twice():
    f = base("Worn2")
    without(f, lambda ink, part, at: (part == "armL" and ink in ("plate", "plate2", "crack"))
            or part == "foreL"
            or (part == "body" and ink in ("plate", "plate2", "cloth", "cloth2", "crack"))
            or (part in ("shinL", "shinR") and ink == "plate")
            or (part == "shinL" and ink in ("plate2", "crack", "seam"))
            or (part == "armR" and ink == "strap")
            or (part == "foreR" and ink == "binding" and at[1] > 1.02))
    f.on("body")
    # One shard, where the gem sits, and the strap it hangs on.
    f.hull("plate", ((-0.26, 1.45, -0.13), (-0.04, 1.46, -0.19), (-0.235, 1.33, -0.165), (-0.05, 1.29, -0.225), (-0.12, 1.36, -0.245)))
    f.strip("crack", [(-0.235, 1.42, -0.165), (-0.17, 1.36, -0.225), (-0.18, 1.315, -0.205)], [0.03, 0.026, 0.012], 0.014, (0, 0, -1))
    skirt(f, (0.0, 0.40, 0.0, 0.30, 0.44, 0.0, 0.42, 0.22, 0.33))
    # His forearm and hand, wound with what was left of the other one's bindings.
    f.on("foreL")
    f.tube("skin", [(-0.42, 1.15, 0.04, 0.076), (-0.435, 1.05, -0.01, 0.088), (-0.455, 0.86, -0.07, 0.058)], 7)
    f.tube("binding", [(-0.440, 1.02, -0.025, 0.092), (-0.444, 0.98, -0.037, 0.089)], 7)
    f.block("skin", (-0.462, 0.785, -0.09), (0.099, 0.134, 0.128), (0.9, 0.9))
    f.on("shinL")
    f.tube("binding", [(-0.183, 0.34, 0.02, 0.103), (-0.185, 0.29, 0.02, 0.099)], 7)
    f.on("cloth")
    f.thread("binding", [(0.50, 0.95, -0.03), (0.53, 0.82, -0.01), (0.51, 0.70, 0.02)], 0.016)
    f.thread("strap", [(0.24, 1.02, 0.11), (0.30, 0.84, 0.17), (0.28, 0.66, 0.20)], 0.018)
    scars(f, "body", (((0.03, 1.42, -0.20), (0.18, 1.27, -0.18), 0.036, (0, 0, -1)),
                      ((0.12, 1.20, -0.17), (-0.06, 1.10, -0.165), 0.032, (0, 0, -1)),
                      ((-0.20, 1.24, -0.165), (-0.12, 1.14, -0.165), 0.026, (0, 0, -1)),
                      ((-0.19, 1.45, 0.175), (-0.03, 1.31, 0.215), 0.036, (0, 0, 1)),
                      ((-0.02, 1.24, 0.185), (-0.15, 1.10, 0.15), 0.03, (0, 0, 1)),
                      ((0.20, 1.30, 0.165), (0.17, 1.14, 0.14), 0.026, (0, 0, 1))))
    scars(f, "armL", (((-0.455, 1.42, -0.06), (-0.505, 1.25, -0.01), 0.034, (-1, 0, 0)),
                      ((-0.36, 1.37, 0.135), (-0.41, 1.25, 0.13), 0.026, (0, 0, 1))))
    scars(f, "armR", (((0.46, 1.40, -0.05), (0.50, 1.26, 0.03), 0.03, (1, 0, 0)),
                      ((0.36, 1.38, 0.135), (0.40, 1.27, 0.13), 0.026, (0, 0, 1))))
    scars(f, "foreL", (((-0.525, 1.10, -0.01), (-0.51, 0.93, -0.05), 0.024, (-1, 0, 0)),))
    scars(f, "thighR", (((0.15, 0.80, -0.14), (0.20, 0.62, -0.125), 0.03, (0, 0, -1)),))
    scars(f, "shinL", (((-0.28, 0.42, -0.01), (-0.285, 0.36, 0.01), 0.022, (-1, 0, 0)),))
    vessel(f, (-0.345, 0.86, 0.10))
    gem(f)
    return f


def pieces():
    """What comes off him, shape by shape, about its own middle."""
    whole = base("Off")
    found = {
        "Off1a": lambda ink, part, at: part == "armL" and ink == "plate2",
        "Off1b": lambda ink, part, at: part == "armL" and ink == "plate" and at[1] < 1.43,
        "Off1c": lambda ink, part, at: part == "body" and ink == "plate2" and at[0] > 0.15,
        "Off2a": lambda ink, part, at: part == "armL" and ink == "plate" and at[1] > 1.45,
        "Off2b": lambda ink, part, at: part == "body" and ink == "plate" and at[0] < -0.2 and at[1] < 1.0,
        "Off2c": lambda ink, part, at: part == "shinL" and ink == "plate2",
        "Off2d": lambda ink, part, at: part == "foreL" and ink == "plate3" and at[1] > 0.9,
    }
    out = []
    for name, is_it in found.items():
        f = Figure(name, JOINTS)
        f.lumps = [(ink, "body", faces) for ink, part, faces in whole.lumps if is_it(ink, part, middle((ink, part, faces)))]
        assert len(f.lumps) == 1, (name, len(f.lumps))
        out.append((f, middle(f.lumps[0])))
    # The halves of the breastplate: a corner first, then the rest but for the shard.
    f = Figure("Off1d", JOINTS)
    f.hull("plate", ((0.05, 1.27, -0.215), (0.10, 1.26, -0.215), (-0.18, 1.18, -0.17), (0.03, 1.12, -0.20), (-0.02, 1.27, -0.24)))
    out.append((f, middle(f.lumps[0])))
    f = Figure("Off2e", JOINTS)
    f.hull("plate", ((0.04, 1.45, -0.19), (-0.03, 1.45, -0.195), (-0.04, 1.29, -0.225), (-0.22, 1.32, -0.165), (-0.29, 1.28, -0.14),
                     (-0.02, 1.27, -0.225), (-0.25, 1.20, -0.155)))
    out.append((f, middle(f.lumps[0])))
    return out


reset()
leather = material("stoneward_dark", shade=0.9)
start = text.index("inks = {")
exec(text[start:text.index("}\n", start) + 2])  # the same colours as his
for made, number in ((worn_once(), 1), (worn_twice(), 2)):
    figure_object(made, inks, name=f"Worn{number}", leave=("gem",))
    figure_object(made, inks, name=f"Gem{number}", only=("gem",), origin=GEM_AT)
for piece, at in pieces():
    figure_object(piece, inks, name=piece.name, origin=at)

# Everybody but the one looked at out of the way for his picture.
save_and_export("taln_worn", budget=20000, each=True)
for number in (1, 2):
    for obj in bpy.data.objects:
        if obj.type == "MESH":
            obj.hide_render = obj.name not in (f"Worn{number}", f"Gem{number}")
    preview("taln_worn", f"taln_worn{number}_front", location=(-2.0, 4.6, 1.9), target=(0, 0, 0.95), light_at=(-1.6, 2.6, 2.4), lens=42)
    preview("taln_worn", f"taln_worn{number}_back", location=(1.6, -4.6, 2.3), target=(0, 0, 0.95), light_at=(1.6, -2.6, 2.6), lens=42)
