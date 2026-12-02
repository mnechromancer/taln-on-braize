# Blender 5.2. Builds Taln (P3-04) and exports game/art/models/taln.glb.
#
# Heavy, patched infantry: a wide planted triangle (wide stance, flared plate skirt, squared shoulders, the head sunk
# low between them). Mismatched plates and bindings, asymmetric. At ~360 internal lines he is ~30-40 pixels tall, so
# every part is a big plane: nothing here is thinner than ~6 cm (about one internal pixel).
#
# Two objects:
#   Taln  the body, one mesh, flat palette materials. COLOR_0 is the Ember mask agony_body.gd reads (see README):
#         (1,0,0) joint seams, lit from 25%; (0,1,0) spreading cracks, from 50%; (0,0,1) bright cracks, from 75%;
#         (0,0,0) every other armour face, from 100% (the full-body glow); (1,1,1) never (vessel, visor).
#   Gem   the peakspren gem on the chest plate, origin at its centre, driven by toauma_gem.gd.
# Blender is Z-up. He is built facing -Y (his left is +X), then turned half round at the end: Taln is a Godot character
# and moves facing Godot -Z (taln.gd), which is Blender +Y after the export's Y-up swap.
import os
exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821

reset()

plate = material("bone")              # his main plates: the brightest environment value, so he reads first
patch = material("ground_mid")        # mismatched, replaced plates
under = material("ground_base")       # mail and padding between plates; the cracks at rest
binding = material("stoneward_dark")  # leather bindings and straps: warmth belongs to Taln
slit = material("sky")                # the visor slit
seep = material("ashynite", glow=1.2) # the vessel's green seep at its seams
vessel = material("bone", name="Env_BoneVessel")  # the vessel's glazed ceramic, its own slot so it can change later
gem_mat = material("stoneward_light", glow=0.6)   # the gem at rest: molten facets, warm and dim

JOINT = (1.0, 0.0, 0.0, 1.0)
SPREAD = (0.0, 1.0, 0.0, 1.0)
BRIGHT = (0.0, 0.0, 1.0, 1.0)
NEVER = (1.0, 1.0, 1.0, 1.0)


def rx(deg):
    return Matrix.Rotation(math.radians(deg), 4, "X")


def ry(deg):
    return Matrix.Rotation(math.radians(deg), 4, "Y")


def rz(deg):
    return Matrix.Rotation(math.radians(deg), 4, "Z")


body = Mesh("Taln")

# --- Legs: wide stance, the feet turned out a little. ---------------------------------------------------------------
for side in (-1, 1):
    x = 0.30 * side
    body.cube(patch if side < 0 else plate, (0.26, 0.40, 0.16), at=(x * 1.06, -0.05, 0.08), turn=rz(8 * side))  # boots
    body.prism(plate, 0.15, 0.36, sides=6, at=(x, 0.0, 0.14), radius_top=0.12)          # greaves
    body.prism(under, 0.11, 0.30, sides=6, at=(x * 0.95, 0.0, 0.48))                     # thighs (mail)
    body.cube(patch, (0.20, 0.10, 0.16), at=(x, -0.14, 0.50), turn=rx(-10))               # knee plates
    body.cube(under, (0.14, 0.07, 0.07), at=(x, -0.20, 0.50), mask=JOINT)                 # knee seams
    body.cube(under, (0.07, 0.07, 0.22), at=(x + 0.06 * side, -0.13, 0.26), mask=BRIGHT)  # greave cracks

# A binding wrapped round the right thigh (his right is -X), over an old break.
body.prism(binding, 0.13, 0.07, sides=6, at=(-0.29, 0.0, 0.58))

# --- The plate skirt (tassets): a flared nine-sided skirt, the base of the triangle. --------------------------------
body.prism(plate, 0.58, 0.34, sides=9, at=(0.0, 0.0, 0.56), radius_top=0.40, spin=math.radians(10))
# One tasset replaced with a mismatched plate, hung a little crooked.
body.cube(patch, (0.30, 0.08, 0.30), at=(0.30, -0.42, 0.70), turn=rz(-38) @ rx(-14))
body.cube(under, (0.62, 0.50, 0.08), at=(0.0, 0.0, 0.92), mask=JOINT)                    # the waist seam
body.prism(binding, 0.42, 0.07, sides=9, at=(0.0, 0.0, 0.94))                            # belt

# --- Torso: a barrel of plate, the chest plate bolted on the front. -------------------------------------------------
body.prism(plate, 0.40, 0.48, sides=8, at=(0.0, 0.02, 0.98), radius_top=0.46, spin=math.radians(22.5))
body.cube(plate, (0.64, 0.14, 0.44), at=(0.0, -0.36, 1.24), turn=rx(8))                 # chest plate
body.cube(patch, (0.20, 0.05, 0.16), at=(-0.18, -0.44, 1.12), turn=rx(8))                # a riveted patch on it
# Cracks across the chest and back that open at 50%.
for (cx, cz, ang) in ((0.16, 1.32, 35), (0.24, 1.20, -20), (-0.08, 1.06, 50)):
    body.cube(under, (0.18, 0.05, 0.06), at=(cx, -0.44, cz), turn=rx(8) @ ry(ang), mask=SPREAD)
for (cx, cz, ang) in ((-0.12, 1.30, -30), (0.10, 1.12, 25)):
    body.cube(under, (0.20, 0.05, 0.06), at=(cx, 0.44, cz), turn=ry(ang), mask=SPREAD)
# Straps over the shoulders, front to back.
for side in (-1, 1):
    body.cube(binding, (0.08, 0.92, 0.07), at=(0.22 * side, 0.0, 1.46))

# --- Shoulders: squared, mismatched. The right pauldron is two plates stacked; the left one plainer. ---------------
body.cube(patch, (0.40, 0.48, 0.20), at=(-0.50, 0.0, 1.40), turn=ry(-14))
body.cube(plate, (0.34, 0.44, 0.12), at=(-0.52, 0.0, 1.30), turn=ry(-24))
body.cube(plate, (0.34, 0.42, 0.18), at=(0.48, 0.0, 1.40), turn=ry(12))
body.cube(under, (0.07, 0.30, 0.06), at=(-0.62, -0.05, 1.36), turn=ry(-14), mask=BRIGHT)  # pauldron cracks
body.cube(under, (0.06, 0.28, 0.06), at=(0.56, 0.05, 1.40), turn=ry(12), mask=BRIGHT)
for side in (-1, 1):
    body.cube(under, (0.08, 0.16, 0.10), at=(0.40 * side, 0.0, 1.26), mask=JOINT)        # shoulder joint seams
    # ...and where each pauldron meets the collar, on top, so the 25% seams show from the overhead camera too.
    body.cube(under, (0.07, 0.34, 0.06), at=(0.31 * side, 0.0, 1.50), mask=JOINT)

# --- Arms: hanging a little forward and out, the braced ready stance. Fists low. ------------------------------------
for side in (-1, 1):
    x = 0.56 * side
    body.prism(under, 0.09, 0.30, sides=6, at=(x, -0.02, 0.98), turn=ry(-6 * side))      # upper arm (mail)
    body.cube(under, (0.14, 0.12, 0.08), at=(x + 0.02 * side, -0.06, 0.96), mask=JOINT)   # elbow seam
    body.cube(plate if side > 0 else patch, (0.20, 0.24, 0.30), at=(x + 0.04 * side, -0.12, 0.78),
              turn=rx(-18))                                                                # gauntlet
    body.cube(patch, (0.18, 0.18, 0.16), at=(x + 0.05 * side, -0.20, 0.60), turn=rx(-18))  # fist
    body.cube(under, (0.06, 0.06, 0.20), at=(x + 0.10 * side, -0.14, 0.80), turn=rx(-18), mask=BRIGHT)
# Bindings round the left forearm (+X): a field repair.
body.cube(binding, (0.24, 0.28, 0.06), at=(0.60, -0.12, 0.84), turn=rx(-18))
body.cube(binding, (0.24, 0.28, 0.06), at=(0.60, -0.13, 0.74), turn=rx(-18))

# --- Head: a squat helm sunk low between the shoulders, a gorget under it. ------------------------------------------
body.prism(under, 0.20, 0.10, sides=9, at=(0.0, 0.0, 1.46), mask=JOINT)                  # gorget seam
body.prism(patch, 0.24, 0.08, sides=9, at=(0.0, 0.0, 1.50), radius_top=0.20)              # gorget
body.prism(under, 0.215, 0.03, sides=9, at=(0.0, 0.0, 1.575), mask=JOINT)                # the neck seam, seen from above
body.prism(plate, 0.18, 0.28, sides=8, at=(0.0, 0.02, 1.56), radius_top=0.15, spin=math.radians(22.5))  # helm
body.cube(slit, (0.22, 0.06, 0.05), at=(0.0, -0.17, 1.70), mask=NEVER)                   # visor slit
body.cube(patch, (0.08, 0.36, 0.08), at=(0.04, 0.02, 1.85))                               # a crest plate, off-centre
body.cube(under, (0.05, 0.05, 0.14), at=(-0.10, -0.15, 1.62), turn=rz(20), mask=BRIGHT)   # a crack in the helm

# --- His grandmother's Ashynite vessel, strapped on his left hip (+X). ----------------------------------------------
# Rounded and finished like nothing else on him: a lathe (a profile turned round an axis) with twelve sides.
VX, VY, VZ = 0.50, 0.10, 0.70
hold = Matrix.Translation((VX, VY, VZ)) @ ry(12)
body.lathe(vessel, [(0.0, 0.0), (0.07, 0.01), (0.11, 0.06), (0.11, 0.15), (0.08, 0.21), (0.045, 0.23),
                    (0.045, 0.27), (0.0, 0.27)], segments=12, matrix=hold, mask=NEVER)
# The green seep: a thin seam band round its middle and its stopper.
body.lathe(seep, [(0.0, 0.0), (0.118, 0.0), (0.118, 0.045), (0.0, 0.045)], segments=12,
           matrix=hold @ Matrix.Translation((0, 0, 0.09)), mask=NEVER)
body.lathe(seep, [(0.0, 0.0), (0.055, 0.0), (0.055, 0.03), (0.0, 0.03)], segments=12,
           matrix=hold @ Matrix.Translation((0, 0, 0.245)), mask=NEVER)
body.cube(binding, (0.06, 0.06, 0.40), at=(VX - 0.02, VY - 0.02, VZ + 0.20), turn=ry(12))  # its strap

body.drift(0.008, seed=27)  # a hand-made, many-times-repaired look: nothing exactly square
taln = body.finish()
taln.data.transform(rz(180))  # face Blender +Y = Godot -Z, his walking direction

# --- The peakspren gem: its own object so the game can drive it. ---------------------------------------------------
GEM_AT = (0.0, -0.45, 1.30)
gem = Mesh("Gem")
gem.ball(gem_mat, 0.075, subdivisions=1, squash=(1.0, 0.55, 1.25))
gem.finish(origin=(0.0, 0.0, 0.0))
gem_obj = bpy.data.objects["Gem"]
gem_obj.location = rz(180) @ Vector(GEM_AT)

save_and_export("taln", budget=20000)
preview("taln", "taln_front", location=(-2.2, 5.2, 2.6), target=(0, 0, 0.95), light_at=(-1.2, 2.2, 2.2), lens=55)
preview("taln", "taln_back", location=(2.6, -4.8, 2.4), target=(0, 0, 0.95), light_at=(1.2, -2.2, 2.2), lens=55)
preview("taln", "taln_game", location=(0.0, 7.7, 6.4), target=(0, 0, 0.9), light_at=(-0.8, 2.0, 2.6), lens=70,
        size=(320, 360))
