# Blender 5.2. Builds the ash walker, the Fused swarm's basic walker (P3-04), and exports game/art/models/ash_walker.glb.
#
# Spindly and hunched, reaching limbs (Art Direction, Silhouette language: swarm, 0.5-0.9 x Taln). About 1.3 m tall
# against Taln's ~1.85 m, the spine bent forward, the head low and pushed out, the arms long enough to reach past the
# knees. Thin limbs, but none under ~8 cm (two internal pixels) so they survive the pixel render.
#
# Laid out for shaders/swarm_enemy.gdshader and the SwarmServer MultiMesh:
#   origin on the floor at the centre of the ground it covers, feet to claws (it leans 0.28 m forward of its feet, so
#   the feet sit behind the origin and the SwarmServer's separation circle sits under its mass), base_offset 0 in its
#   material, so the shader's vertex bob lifts the whole body; it faces -Y (Godot +Z, the swarm's forward), the side
#   the shader puts the eyes on.
#   COLOR_0 red = the eye mask: 1 on the two eye faces, 0 elsewhere. The eyes also sit inside the shader's default
#   eye band (1.0-1.1 m up, 0.03-0.11 m off centre, in front) so either way of finding them agrees.
# One object, "AshWalker". The game draws it with the swarm's shared shader material, not the material here.
import os
exec(open(os.path.join(SRC, "..", "..", "common", "helpers.py"), encoding="utf-8").read())  # noqa: F821

reset()
hide = material("ground_mid")              # its body: environment-dark, it reads as texture in a crowd
eye = material("threat", glow=3.0)         # its eyes: the enemy's threat hue, nobody else's
EYE = (1.0, 0.0, 0.0, 1.0)


def limb(m, mat, a, b, r0, r1, sides=5):
    """A tapered column from point a to point b (a prism laid along the line between them)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    turn = Vector((0.0, 0.0, 1.0)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    return m.prism(mat, r0, d.length, sides=sides, at=a, radius_top=r1, turn=turn)


w = Mesh("AshWalker")

# Legs: bent backwards at the knee like a hound's, feet splayed.
for side in (-1, 1):
    hip = (0.10 * side, 0.06, 0.62)
    knee = (0.16 * side, -0.10, 0.36)
    ankle = (0.15 * side, 0.08, 0.10)
    toe = (0.17 * side, -0.14, 0.0)
    limb(w, hide, hip, knee, 0.065, 0.05)
    limb(w, hide, knee, ankle, 0.05, 0.04)
    limb(w, hide, ankle, toe, 0.045, 0.02, sides=4)

# Pelvis and a spine bent forward: the hunch.
w.cube(hide, (0.24, 0.16, 0.12), at=(0.0, 0.06, 0.64))
limb(w, hide, (0.0, 0.06, 0.62), (0.0, -0.10, 0.92), 0.09, 0.13, sides=6)
limb(w, hide, (0.0, -0.10, 0.92), (0.0, -0.30, 1.10), 0.13, 0.11, sides=6)
# Carapace ridges along the back: three plates, a little off-true.
for i, (y, z) in enumerate(((0.02, 0.86), (-0.10, 1.02), (-0.22, 1.16))):
    w.prism(hide, 0.06, 0.14, sides=4, at=(0.01 * (i - 1), y + 0.06, z), radius_top=0.0,
            turn=Matrix.Rotation(math.radians(-35), 4, "X"))

# Head: low and pushed forward of the shoulders, a narrow wedge.
w.cube(hide, (0.18, 0.24, 0.14), at=(0.0, -0.42, 1.06), turn=Matrix.Rotation(math.radians(8), 4, "X"))
w.cube(hide, (0.12, 0.10, 0.08), at=(0.0, -0.56, 1.00))  # jaw, jutting
# The eyes: two small faces proud of the head's front, inside the shader's eye band.
for side in (-1, 1):
    w.cube(eye, (0.06, 0.03, 0.05), at=(0.065 * side, -0.545, 1.065), mask=EYE)

# Arms: long and reaching, one further forward than the other (asymmetry).
for side, reach in ((-1, 1.0), (1, 0.8)):
    shoulder = (0.17 * side, -0.24, 1.08)
    elbow = (0.28 * side, -0.48, 0.80)
    wrist = (0.22 * side, -0.60 * reach - 0.06, 0.40 + 0.12 * (1 - reach))
    limb(w, hide, shoulder, elbow, 0.055, 0.045)
    limb(w, hide, elbow, wrist, 0.045, 0.04)
    # Three claws, splayed down and forward.
    for c in (-1, 0, 1):
        tip = (wrist[0] + 0.05 * c, wrist[1] - 0.10, wrist[2] - 0.16 + 0.03 * abs(c))
        limb(w, hide, wrist, tip, 0.025, 0.005, sides=3)

w.drift(0.006, seed=11)
walker = w.finish()
walker.data.transform(Matrix.Translation((0.0, 0.28, 0.0)))  # centre the reach over the origin

save_and_export("ash_walker", budget=1500)
preview("ash_walker", "ash_walker_side", location=(4.2, -1.6, 1.4), target=(0, -0.15, 0.7), light_at=(2.0, -1.5, 2.0))
preview("ash_walker", "ash_walker_front", location=(1.2, -4.4, 1.6), target=(0, -0.15, 0.7), light_at=(1.0, -2.0, 2.0))
