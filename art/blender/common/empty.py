# What the Empty are made of (kit_foes, kit_trades): plates held in the air, the light inside them, and the few things all
# of them have left. A build_all.py runs this with exec after figures.py. Inks: "shell" and "jaw" are the plates, "eye"
# and "ghost" the light.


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
