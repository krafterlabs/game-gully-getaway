"""The vehicles. Blender is Z-up; a nose pointing to +Y becomes Godot's forward (-Z).

The camera looks from behind and above, so tails and roofs carry the most detail.
"""
import math

import modelkit as kit


def palette(mat):
    return {
        "tyre": mat("141418", 0.96), "rim": mat("c9ccd1", 0.28, 0.95), "hub": mat("8b9097", 0.35, 0.9),
        "black": mat("17181d", 0.7), "rubber": mat("101014", 0.95), "chrome": mat("e4e7ec", 0.16, 1.0),
        "glass": mat("2e4a5e", 0.04, 0.75), "tail": mat("e81405", 0.18, 0.0, 0.7), "amber": mat("ff9d00", 0.18, 0.0, 0.9),
        "head": mat("fff6d0", 0.1, 0.0, 1.6), "white": mat("f4f2ea", 0.45), "steel": mat("6d737d", 0.35, 0.85),
        "skin": mat("b9784f", 0.65), "hair": mat("1d1410", 0.8),
    }


def lamp(c, x, y, z, w, h, lens):
    """A lens in a chrome bezel, on a face looking backwards."""
    kit.shell([(y + 0.02, z - h / 2 - 0.02), (y + 0.02, z + h / 2 + 0.02), (y - 0.02, z + h / 2 + 0.02),
               (y - 0.02, z - h / 2 - 0.02)], w + 0.04, c["chrome"], 0.012).location.x = x
    kit.shell([(y - 0.015, z - h / 2), (y - 0.015, z + h / 2), (y - 0.05, z + h / 2 - 0.02),
               (y - 0.05, z - h / 2 + 0.02)], w, lens, 0.012).location.x = x


def plate(c, mat, y, z, words, colour="ffd21f", facing="back"):
    kit.panel([(-0.29, y, z - 0.085), (0.29, y, z - 0.085), (0.29, y, z + 0.085), (-0.29, y, z + 0.085)], mat(colour, 0.4))
    out = -0.016 if facing == "back" else 0.016
    kit.text(words, 0.078, (0, y + out, z), c["black"], *(() if facing == "back" else ("front",)))


def person(c, mat, x, y, z, shirt, trousers, cap=None):
    """Seated, facing forward: z is the seat."""
    body, legs = mat(shirt, 0.75), mat(trousers, 0.8)
    # torso and head are their own nodes, so the game can move the driver
    def torso():
        kit.shell([(y - 0.13, z), (y - 0.1, z + 0.44), (y - 0.02, z + 0.52), (y + 0.11, z + 0.46), (y + 0.12, z)], 0.36, body, 0.09).location.x = x
        kit.tube([(x, y + 0.01, z + 0.5), (x, y + 0.02, z + 0.62)], 0.055, c["skin"])
    kit.mark("torso", (x, y, z), torso)

    def head():
        kit.lathe([(0.001, -0.13), (0.075, -0.11), (0.122, -0.05), (0.132, 0.02), (0.108, 0.09), (0.001, 0.13)], (x, y + 0.02, z + 0.72), c["skin"], 24)
        kit.lathe([(0.001, -0.135), (0.09, -0.115), (0.14, -0.03), (0.136, 0.05), (0.001, 0.1)], (x, y - 0.012, z + 0.765), mat(cap, 0.6) if cap else c["hair"], 24)
        kit.tube([(x, y + 0.13, z + 0.72), (x, y + 0.175, z + 0.7)], 0.022, c["skin"])
        for side in (-0.045, 0.045):
            kit.tube([(x + side, y + 0.135, z + 0.755), (x + side, y + 0.155, z + 0.755)], 0.014, c["hair"])
    kit.mark("head", (x, y + 0.02, z + 0.66), head)
    for side in (-1, 1):
        kit.tube([(x + side * 0.17, y, z + 0.4), (x + side * 0.24, y + 0.16, z + 0.2), (x + side * 0.15, y + 0.34, z + 0.24)], 0.05, body, curved=True)
        kit.tube([(x + side * 0.1, y, z + 0.04), (x + side * 0.12, y + 0.34, z + 0.06), (x + side * 0.12, y + 0.4, z - 0.3)], 0.068, legs)


def rickshaw(mat):
    c = palette(mat)
    green, yellow, cream = mat("0c7a41", 0.28, 0.2), mat("ffbe0b", 0.3, 0.1), mat("fff1cf", 0.45)
    seat, wood = mat("7a2318", 0.55), mat("8a4b2a", 0.7)
    # lower tub with a rounded tail and the wheel arches cut into its silhouette
    tub = [(0.55, 0.3), (-0.2, 0.3), (-0.26, 0.55), (-0.4, 0.72), (-0.62, 0.77), (-0.84, 0.72), (-0.98, 0.55),
           (-1.06, 0.34), (-1.14, 0.36), (-1.15, 0.8), (-1.08, 0.95), (0.55, 0.95)]
    kit.shell(tub, 1.34, green, 0.07)
    # nose: scuttle curving down to the single front wheel
    nose = [(0.55, 0.32), (0.55, 1.0), (0.84, 1.02), (1.04, 0.92), (1.17, 0.72), (1.19, 0.55), (1.05, 0.5),
            (0.98, 0.66), (0.86, 0.7), (0.72, 0.62), (0.66, 0.32)]
    kit.shell(nose, 0.78, green, 0.11, lambda z: 1.0 - max(0.0, z - 0.6) * 0.25)
    # waist bands
    kit.shell([(-1.17, 0.9), (-1.11, 1.0), (0.56, 1.0), (0.56, 0.9)], 1.37, yellow, 0.025)
    kit.shell([(-1.172, 0.86), (-1.172, 0.9), (0.565, 0.9), (0.565, 0.86)], 1.365, cream, 0.008)
    # canvas hood: domed, overhanging, with stitched ribs
    hood = [(0.66, 1.93), (0.74, 1.98), (0.52, 2.1), (0.0, 2.16), (-0.7, 2.13), (-1.02, 2.02), (-1.16, 1.84),
            (-1.09, 1.81), (-0.96, 1.93)]
    kit.shell(hood, 1.36, yellow, 0.075, lambda z: 1.0 - max(0.0, z - 1.95) * 0.55)
    for y, z in ((0.3, 2.13), (-0.25, 2.165), (-0.75, 2.125)):
        kit.tube([(-0.6, y, z - 0.04), (-0.35, y, z), (0.35, y, z), (0.6, y, z - 0.04)], 0.012, mat("d99a00", 0.6), curved=True)
    # rear wall of the hood with a framed window
    kit.shell([(-1.04, 0.98), (-1.13, 1.86), (-1.06, 1.88), (-0.97, 0.98)], 1.28, green, 0.02)
    kit.panel([(-0.34, -1.088, 1.3), (0.34, -1.088, 1.3), (0.34, -1.127, 1.66), (-0.34, -1.127, 1.66)], c["glass"])
    kit.tube([(-0.36, -1.092, 1.28), (0.36, -1.092, 1.28), (0.36, -1.133, 1.68), (-0.36, -1.133, 1.68)], 0.022, c["rubber"], closed=True)
    kit.text("HORN OK PLEASE", 0.098, (0, -1.108, 1.155), cream)
    kit.text("★  ★  ★", 0.09, (0, -1.14, 1.77), yellow)
    # hood frame and doorway rails
    for x in (-0.62, 0.62):
        kit.tube([(x, 0.62, 0.95), (x, 0.56, 1.6), (x, 0.68, 1.95)], 0.028, c["black"], curved=True)
        kit.tube([(x, -0.28, 0.95), (x, -0.3, 1.94)], 0.026, c["black"])
        kit.tube([(x, -0.3, 1.25), (x, -1.0, 1.25)], 0.018, c["chrome"])
    # raked windscreen in a frame, with a wiper
    glass = [(-0.55, 0.78, 1.14), (0.55, 0.78, 1.14), (0.55, 0.66, 1.82), (-0.55, 0.66, 1.82)]
    kit.panel(glass, mat("5f8aa6", 0.03, 0.55))
    kit.tube(glass, 0.028, c["black"], closed=True)
    kit.tube([(-0.55, 0.78, 1.14), (-0.55, 0.62, 0.97)], 0.025, c["black"])
    kit.tube([(0.55, 0.78, 1.14), (0.55, 0.62, 0.97)], 0.025, c["black"])
    kit.tube([(-0.1, 0.792, 1.18), (0.2, 0.75, 1.42)], 0.008, c["black"])
    # cabin
    kit.shell([(-0.98, 0.98), (-0.98, 1.1), (-0.56, 1.1), (-0.56, 0.98)], 1.14, seat, 0.06)
    kit.shell([(-1.02, 1.1), (-1.0, 1.44), (-0.88, 1.44), (-0.86, 1.1)], 1.14, seat, 0.055)
    for x in (-0.38, 0.0, 0.38):
        kit.tube([(x, -0.855, 1.13), (x, -0.872, 1.42)], 0.008, mat("4a130c", 0.7))
    person(c, mat, 0.0, 0.08, 1.02, "c9c2ae", "3b4048")
    kit.tube([(-0.28, 0.5, 1.22), (-0.1, 0.55, 1.28), (0.1, 0.55, 1.28), (0.28, 0.5, 1.22)], 0.022, c["black"], curved=True)
    # engine bay hatch with louvres
    kit.shell([(-1.165, 0.42), (-1.17, 0.8), (-1.14, 0.8), (-1.135, 0.42)], 0.66, mat("0a6636", 0.3, 0.2), 0.02)
    for z in (0.5, 0.57, 0.64, 0.71):
        kit.tube([(-0.25, -1.176, z), (0.25, -1.176, z)], 0.011, c["black"])
    for x in (-0.53, 0.53):
        lamp(c, x, -1.16, 0.7, 0.17, 0.15, c["tail"])
        lamp(c, x, -1.16, 0.53, 0.14, 0.08, c["amber"])
        kit.panel([(x - 0.13, -1.1, 0.06), (x + 0.13, -1.1, 0.06), (x + 0.13, -1.1, 0.34), (x - 0.13, -1.1, 0.34)], c["rubber"])
        kit.lathe([(0.001, -0.004), (0.05, -0.004), (0.05, 0.004), (0.001, 0.004)], (x, -1.12, 0.22), c["tail"], 16)
    plate(c, mat, -1.185, 0.39, "GG 01 RUN 26")
    kit.tube([(-0.68, -1.1, 0.26), (-0.6, -1.21, 0.25), (0.6, -1.21, 0.25), (0.68, -1.1, 0.26)], 0.032, c["chrome"], curved=True)
    kit.tube([(0.36, -0.8, 0.27), (0.36, -1.24, 0.25)], 0.05, c["steel"])
    # nose furniture
    kit.tube([(-0.09, 1.16, 0.8), (-0.09, 1.2, 0.86)], 0.01, c["chrome"])
    kit.lathe([(0.001, -0.02), (0.1, -0.01), (0.12, 0.03), (0.001, 0.06)], (0.0, 1.17, 0.82), c["head"], 24)
    for x in (-0.3, 0.3):
        kit.lathe([(0.001, -0.03), (0.045, -0.02), (0.05, 0.02), (0.001, 0.04)], (x, 1.11, 0.78), c["amber"], 16)
    for x in (-1, 1):
        kit.tube([(x * 0.6, 0.66, 1.45), (x * 0.76, 0.72, 1.48), (x * 0.79, 0.72, 1.56)], 0.014, c["chrome"], curved=True)
        kit.shell([(0.69, 1.5), (0.69, 1.68), (0.74, 1.68), (0.74, 1.5)], 0.11, c["black"], 0.03).location.x = x * 0.8
        kit.panel([(x * 0.8 - 0.042, 0.685, 1.515), (x * 0.8 + 0.042, 0.685, 1.515), (x * 0.8 + 0.042, 0.685, 1.665), (x * 0.8 - 0.042, 0.685, 1.665)], c["chrome"])
        # fenders over the rear wheels
        kit.tube([(x * 0.69, -0.22, 0.45), (x * 0.69, -0.34, 0.69), (x * 0.69, -0.62, 0.79), (x * 0.69, -0.9, 0.69), (x * 0.69, -1.02, 0.46)], 0.045, c["black"], curved=True)
        kit.text("प्रीपेड  ★  CNG", 0.085, (x * 0.678, -0.66, 0.945), c["black"], "right" if x > 0 else "left")
    # roof rack with a suitcase, a trunk and a spare tyre
    for x in (-0.5, 0.5):
        kit.tube([(x, 0.34, 2.2), (x, -0.72, 2.2)], 0.018, c["chrome"])
        for y in (0.3, -0.68):
            kit.tube([(x, y, 2.08), (x, y, 2.2)], 0.015, c["chrome"])
    for y in (0.34, -0.19, -0.72):
        kit.tube([(-0.5, y, 2.2), (0.5, y, 2.2)], 0.015, c["chrome"])
    for x, y, w, d, h, colour in ((-0.22, -0.4, 0.5, 0.42, 0.2, "8a4b2a"), (0.26, -0.02, 0.38, 0.36, 0.25, "1f5b9e")):
        kit.shell([(y - d / 2, 2.22), (y - d / 2, 2.22 + h), (y + d / 2, 2.22 + h), (y + d / 2, 2.22)], w, mat(colour, 0.55), 0.06).location.x = x
        for dx in (-w * 0.28, w * 0.28):
            kit.tube([(x + dx, y - d / 2 - 0.008, 2.23), (x + dx, y - d / 2 - 0.008, 2.228 + h), (x + dx, y + d / 2 + 0.008, 2.228 + h), (x + dx, y + d / 2 + 0.008, 2.23)], 0.012, wood)
    for x in (-0.66, 0.66):
        kit.wheel(f"wheel_r{'l' if x < 0 else 'r'}", x, -0.62, 0.34, 0.23, c["tyre"], c["rim"], c["hub"])
    kit.wheel("wheel_f", 0.0, 0.93, 0.31, 0.17, c["tyre"], c["rim"], c["hub"])
    kit.tube([(-0.11, 0.93, 0.31), (-0.11, 0.86, 0.66)], 0.028, c["steel"])
    kit.tube([(0.11, 0.93, 0.31), (0.11, 0.86, 0.66)], 0.028, c["steel"])
    kit.tube([(-0.2, 0.72, 0.5), (-0.16, 0.92, 0.66), (0.0, 0.93, 0.68), (0.16, 0.92, 0.66), (0.2, 0.72, 0.5)], 0.04, green, curved=True)


def erickshaw(mat):
    c = palette(mat)
    blue, roof, seat = mat("1259c3", 0.24, 0.25), mat("e9eef2", 0.35), mat("b5231b", 0.55)
    deck = [(0.62, 0.3), (-0.22, 0.3), (-0.3, 0.55), (-0.45, 0.66), (-0.62, 0.69), (-0.8, 0.65), (-0.94, 0.52),
            (-1.0, 0.34), (-1.08, 0.34), (-1.1, 0.68), (-1.02, 0.78), (0.62, 0.78)]
    kit.shell(deck, 1.28, blue, 0.07)
    kit.shell([(-1.11, 0.72), (-1.07, 0.8), (0.63, 0.8), (0.63, 0.72)], 1.31, roof, 0.02)
    # open passenger sides: low doors and rails
    for x in (-0.62, 0.62):
        kit.shell([(-0.96, 0.78), (-0.96, 1.06), (-0.34, 1.06), (-0.24, 0.78)], 0.07, blue, 0.025).location.x = x
        for y in (-1.02, -0.22, 0.66):
            kit.tube([(x, y, 0.78), (x, y, 2.0)], 0.026, c["chrome"])
        kit.tube([(x, -1.02, 1.3), (x, -0.22, 1.3)], 0.018, c["chrome"])
        kit.tube([(x, -0.22, 1.14), (x, 0.66, 1.14)], 0.018, c["chrome"])
    canopy = [(0.78, 2.0), (0.8, 2.05), (0.55, 2.12), (-0.9, 2.12), (-1.14, 2.05), (-1.14, 1.99), (-0.9, 2.02), (0.55, 2.02)]
    kit.shell(canopy, 1.38, roof, 0.035, lambda z: 1.0 - max(0.0, z - 2.05) * 0.8)
    kit.shell([(-1.145, 1.93), (-1.145, 2.02), (-1.11, 2.02), (-1.11, 1.93)], 1.3, blue, 0.01)
    kit.text("⚡ E-RICKSHAW ⚡", 0.085, (0, -1.152, 1.975), c["white"])
    # nose, windscreen and handlebar
    kit.shell([(0.62, 0.34), (0.62, 1.04), (0.86, 1.06), (1.08, 0.9), (1.16, 0.64), (1.04, 0.56), (0.9, 0.7), (0.72, 0.6), (0.7, 0.34)],
              0.7, blue, 0.11, lambda z: 1.0 - max(0.0, z - 0.6) * 0.3)
    glass = [(-0.46, 0.8, 1.16), (0.46, 0.8, 1.16), (0.46, 0.7, 1.9), (-0.46, 0.7, 1.9)]
    kit.panel(glass, mat("5f8aa6", 0.03, 0.55))
    kit.tube(glass, 0.024, c["black"], closed=True)
    kit.tube([(-0.24, 0.55, 1.18), (-0.1, 0.6, 1.24), (0.1, 0.6, 1.24), (0.24, 0.55, 1.18)], 0.02, c["black"], curved=True)
    person(c, mat, 0.0, 0.16, 0.9, "ef7d00", "3b4048", cap="f4f2ea")
    # two benches, back to back with the driver
    kit.shell([(-0.96, 0.8), (-0.96, 0.94), (-0.56, 0.94), (-0.56, 0.8)], 1.06, seat, 0.05)
    kit.shell([(-1.0, 0.94), (-0.98, 1.34), (-0.88, 1.34), (-0.86, 0.94)], 1.06, seat, 0.045)
    kit.shell([(-0.08, 0.8), (-0.08, 0.9), (-0.22, 0.9), (-0.22, 0.8)], 1.06, seat, 0.03)
    # tail: battery box, lamps, plate and bumper
    kit.shell([(-1.12, 0.4), (-1.12, 0.66), (-1.08, 0.66), (-1.08, 0.4)], 0.6, mat("0e3f8a", 0.3, 0.3), 0.015)
    kit.text("ELECTRIC • ZERO SMOKE", 0.048, (0, -1.138, 0.6), c["white"])
    for x in (-0.5, 0.5):
        lamp(c, x, -1.11, 0.62, 0.15, 0.13, c["tail"])
        lamp(c, x, -1.11, 0.47, 0.13, 0.07, c["amber"])
    plate(c, mat, -1.14, 0.47, "GG 1E 4207", "2e9b4f")
    kit.tube([(-0.64, -1.04, 0.3), (-0.56, -1.16, 0.3), (0.56, -1.16, 0.3), (0.64, -1.04, 0.3)], 0.028, c["chrome"], curved=True)
    kit.lathe([(0.001, -0.02), (0.085, -0.01), (0.1, 0.03), (0.001, 0.05)], (0.0, 1.14, 0.78), c["head"], 24)
    for x in (-0.66, 0.66):
        kit.tube([(x * 0.99, -0.26, 0.42), (x * 0.99, -0.4, 0.62), (x * 0.99, -0.62, 0.7), (x * 0.99, -0.84, 0.62), (x * 0.99, -0.96, 0.42)], 0.035, c["black"], curved=True)
        kit.wheel(f"wheel_r{'l' if x < 0 else 'r'}", x, -0.62, 0.3, 0.17, c["tyre"], c["rim"], c["hub"], 8)
    kit.wheel("wheel_f", 0.0, 0.98, 0.3, 0.12, c["tyre"], c["rim"], c["hub"], 8)
    for x in (-0.09, 0.09):
        kit.tube([(x, 0.98, 0.3), (x, 0.88, 0.72)], 0.025, c["chrome"])


def hatch(mat, colour, number="GG 02 CD 7781", beacon=False, stripe=None, sign=None, flags=False):
    """Hatchback/SUV shared by the player's car and the taxi, police and VIP traffic."""
    c = palette(mat)
    paint = mat(colour, 0.16, 0.45, kind="paint")
    trim, dark_glass = c["black"], mat("1d3040", 0.03, 0.85)
    body = [(-1.3, 0.36), (-1.34, 0.62), (-1.31, 0.98), (-1.22, 1.07), (0.5, 1.02), (1.18, 0.9), (1.33, 0.72), (1.33, 0.4),
            (1.21, 0.34), (1.19, 0.52), (1.05, 0.72), (0.84, 0.8), (0.63, 0.72), (0.49, 0.52), (0.47, 0.3),
            (-0.47, 0.3), (-0.49, 0.52), (-0.63, 0.72), (-0.84, 0.8), (-1.05, 0.72), (-1.19, 0.52), (-1.21, 0.34)]
    kit.shell(body, 1.6, paint, 0.09, lambda z: 1.0 - max(0.0, z - 0.75) * 0.14)
    cabin = [(-1.23, 1.0), (-1.1, 1.58), (-0.96, 1.66), (0.02, 1.66), (0.2, 1.6), (0.7, 1.0)]
    kit.shell(cabin, 1.46, paint, 0.075, lambda z: 1.0 - max(0.0, z - 1.0) * 0.2)

    def width(z):
        return 0.73 * (1.0 - max(0.0, z - 1.0) * 0.2)

    # rear screen, windscreen and side windows sit just proud of the cabin
    kit.panel([(-0.58, -1.215, 1.14), (0.58, -1.215, 1.14), (0.54, -1.122, 1.53), (-0.54, -1.122, 1.53)], dark_glass, 0.03)
    kit.panel([(-0.62, 0.62, 1.12), (0.62, 0.62, 1.12), (0.56, 0.27, 1.54), (-0.56, 0.27, 1.54)], dark_glass, 0.05)
    for side in (-1, 1):
        for window in (((-1.02, 1.12), (-0.5, 1.12), (-0.5, 1.53), (-0.94, 1.53)),
                       ((-0.42, 1.12), (0.5, 1.12), (0.14, 1.53), (-0.42, 1.53))):
            kit.panel([(side * (width(z) + 0.004), y, z) for y, z in window], dark_glass, 0.012)
        x = side * 0.8
        kit.tube([(side * 0.765, -0.46, 0.95), (side * 0.79, -0.46, 0.45)], 0.006, trim)
        kit.tube([(side * 0.765, 0.45, 0.95), (side * 0.79, 0.45, 0.45)], 0.006, trim)
        kit.tube([(side * 0.79, -0.3, 0.86), (side * 0.79, -0.14, 0.86)], 0.018, c["chrome"])
        kit.tube([(x, -0.44, 0.36), (x, 0.44, 0.36)], 0.045, trim)
        kit.tube([(side * 0.72, 0.52, 1.08), (side * 0.9, 0.55, 1.12)], 0.02, trim)
        kit.shell([(0.5, 1.07), (0.5, 1.2), (0.6, 1.19), (0.62, 1.09)], 0.12, paint, 0.035).location.x = side * 0.93
        # arches
        for y in (-0.84, 0.84):
            kit.tube([(x, y - 0.4, 0.42), (x, y - 0.28, 0.73), (x, y, 0.84), (x, y + 0.28, 0.73), (x, y + 0.4, 0.42)], 0.042, trim, curved=True)
        # tail and head lamps wrap the corners
        kit.shell([(-1.36, 0.74), (-1.36, 0.97), (-1.27, 0.97), (-1.27, 0.74)], 0.24, c["tail"], 0.035).location.x = side * 0.6
        kit.shell([(-1.368, 0.68), (-1.368, 0.73), (-1.3, 0.73), (-1.3, 0.68)], 0.18, c["amber"], 0.015).location.x = side * 0.6
        kit.shell([(1.36, 0.68), (1.36, 0.82), (1.27, 0.84), (1.27, 0.68)], 0.32, c["head"], 0.04).location.x = side * 0.52
    kit.shell([(-1.38, 0.36), (-1.4, 0.56), (-1.26, 0.6), (-1.22, 0.36)], 1.56, trim, 0.05)
    kit.shell([(1.38, 0.34), (1.4, 0.54), (1.25, 0.58), (1.22, 0.34)], 1.56, trim, 0.05)
    kit.shell([(1.352, 0.58), (1.352, 0.72), (1.3, 0.72), (1.3, 0.58)], 0.55, trim, 0.015)
    for z in (0.62, 0.66):
        kit.tube([(-0.25, 1.36, z), (0.25, 1.36, z)], 0.008, c["chrome"])
    # the nose: traffic coming the other way is seen from here
    plate(c, mat, 1.415, 0.46, number, facing="front")
    for x in (-0.3, 0.16):
        kit.tube([(x, 0.64, 1.12), (x + 0.3, 0.5, 1.29)], 0.009, trim)
    for side in (-1, 1):
        kit.shell([(1.405, 0.4), (1.405, 0.48), (1.37, 0.48), (1.37, 0.4)], 0.14, c["head"], 0.015).location.x = side * 0.58
        kit.tube([(side * 0.72, 0.6, 1.035), (side * 0.6, 1.2, 0.905)], 0.007, trim)
    # tailgate details
    kit.tube([(-0.22, -1.335, 0.94), (0.22, -1.335, 0.94)], 0.014, c["chrome"])
    plate(c, mat, -1.375, 0.76, number)
    for x in (-0.55, 0.55):
        kit.lathe([(0.001, -0.004), (0.035, -0.004), (0.035, 0.004), (0.001, 0.004)], (x, -1.405, 0.46), c["tail"], 16)
    kit.tube([(0.45, -1.2, 0.3), (0.45, -1.42, 0.3)], 0.04, c["chrome"])
    kit.tube([(-0.12, -1.135, 1.19), (0.24, -1.155, 1.27)], 0.008, trim)
    kit.shell([(-1.18, 1.62), (-1.16, 1.68), (-0.95, 1.67), (-0.95, 1.63)], 0.8, paint, 0.012)
    kit.shell([(-1.195, 1.63), (-1.195, 1.66), (-1.17, 1.66), (-1.17, 1.63)], 0.3, c["tail"], 0.006)
    kit.tube([(-0.35, -0.7, 1.65), (-0.35, -0.82, 1.86)], 0.008, trim)
    for x in (-0.5, 0.5):
        kit.tube([(x, -0.85, 1.665), (x, -0.8, 1.73), (x, -0.05, 1.73), (x, 0.0, 1.665)], 0.018, c["chrome"])
    if stripe:
        for side in (-1, 1):
            kit.shell([(-1.2, 0.86), (-1.2, 0.95), (1.14, 0.84), (1.14, 0.75)], 0.012, mat(stripe, 0.3), 0.003).location.x = side * 0.79
    if beacon:
        kit.shell([(-0.35, 1.68), (-0.35, 1.73), (-0.12, 1.73), (-0.12, 1.68)], 0.9, trim, 0.015)
        for x, lens in ((-0.25, "ff2418"), (0.25, "1f5bff")):
            kit.shell([(-0.34, 1.73), (-0.32, 1.84), (-0.15, 1.84), (-0.13, 1.73)], 0.38, mat(lens, 0.15, 0.0, 2.4), 0.04).location.x = x
    if sign:
        kit.shell([(-0.36, 1.68), (-0.32, 1.86), (-0.12, 1.86), (-0.08, 1.68)], 0.5, mat("ffc400", 0.3, 0.0, 0.8), 0.03)
        kit.text(sign, 0.11, (0, -0.362, 1.775), c["black"])
    if flags:
        for x, cloth in ((-0.62, "ff7a00"), (0.62, "138808")):
            kit.tube([(x, 1.1, 0.95), (x, 1.1, 1.45)], 0.01, c["chrome"])
            kit.panel([(x, 0.86, 1.28), (x, 1.1, 1.28), (x, 1.1, 1.45), (x, 0.86, 1.45)], mat(cloth, 0.6))
    for x, side in ((-0.76, "l"), (0.76, "r")):
        kit.wheel(f"wheel_r{side}", x, -0.84, 0.36, 0.25, c["tyre"], c["rim"], c["hub"], 5)
        kit.wheel(f"wheel_f{side}", x, 0.84, 0.36, 0.25, c["tyre"], c["rim"], c["hub"], 5)


def car(mat):
    hatch(mat, "c4121f")


def taxi(mat):
    hatch(mat, "17181c", "GG 01 AT 9090", stripe="ffc400", sign="TAXI")


def police(mat):
    hatch(mat, "eef0ee", "GG 01 PA 0100", beacon=True, stripe="1f3a93")


def vip(mat):
    hatch(mat, "0a0b0f", "GG 2C VIP 1", beacon=True, flags=True)


def bike(mat):
    c = palette(mat)
    red = mat("c4121f", 0.16, 0.4, kind="paint")
    jacket, jeans, boot = mat("14532d", 0.65), mat("2a4a78", 0.8), mat("22160f", 0.6)
    helmet = mat("ffb800", 0.14, 0.3, kind="paint")
    kit.wheel("wheel_f", 0.0, 0.74, 0.34, 0.13, c["tyre"], c["rim"], c["hub"], 7)
    kit.wheel("wheel_r", 0.0, -0.68, 0.34, 0.19, c["tyre"], c["rim"], c["hub"], 7)
    # tank, side panels, tail cowl and seat
    kit.shell([(-0.08, 0.66), (-0.1, 0.86), (0.08, 0.97), (0.34, 0.95), (0.46, 0.8), (0.36, 0.62)], 0.32, red, 0.1)
    kit.shell([(-0.5, 0.56), (-0.56, 0.74), (-0.06, 0.74), (0.04, 0.56)], 0.27, red, 0.06)
    kit.shell([(-0.98, 0.8), (-0.9, 0.9), (-0.55, 0.86), (-0.5, 0.74), (-0.86, 0.74)], 0.22, red, 0.045)
    kit.shell([(-0.74, 0.78), (-0.72, 0.9), (-0.1, 0.89), (-0.06, 0.76)], 0.26, c["black"], 0.055)
    # engine, frame, exhaust, forks
    kit.shell([(-0.14, 0.3), (-0.18, 0.56), (0.24, 0.58), (0.34, 0.34)], 0.24, c["steel"], 0.05)
    for z in (0.38, 0.43, 0.48, 0.53):
        kit.tube([(-0.135, 0.3, z), (0.135, 0.3, z)], 0.012, c["chrome"])
    for x in (-0.14, 0.14):
        kit.tube([(x, -0.68, 0.34), (x * 0.8, -0.2, 0.46), (x * 0.5, 0.3, 0.7), (0.0, 0.46, 0.92)], 0.022, c["black"])
        kit.tube([(x, -0.68, 0.34), (x, -0.72, 0.8)], 0.02, c["chrome"])
        kit.tube([(x * 0.8, 0.74, 0.34), (x * 0.8, 0.46, 1.02)], 0.028, c["chrome"])
    kit.tube([(0.14, 0.28, 0.4), (0.19, 0.0, 0.3), (0.19, -0.35, 0.33)], 0.035, c["chrome"], curved=True)
    kit.tube([(0.19, -0.35, 0.33), (0.2, -0.98, 0.42)], 0.062, c["chrome"])
    kit.tube([(0.2, -0.96, 0.417), (0.2, -1.0, 0.421)], 0.045, c["black"])
    kit.tube([(-0.38, 0.4, 1.08), (-0.14, 0.46, 1.05), (0.14, 0.46, 1.05), (0.38, 0.4, 1.08)], 0.022, c["black"], curved=True)
    for x in (-1, 1):
        kit.tube([(x * 0.38, 0.4, 1.08), (x * 0.45, 0.38, 1.08)], 0.034, c["rubber"])
        kit.tube([(x * 0.3, 0.43, 1.07), (x * 0.4, 0.44, 1.22)], 0.01, c["chrome"])
        kit.shell([(0.43, 1.19), (0.43, 1.29), (0.46, 1.29), (0.46, 1.19)], 0.13, c["black"], 0.025).location.x = x * 0.42
        lamp(c, x * 0.17, -0.94, 0.72, 0.08, 0.05, c["amber"])
    kit.tube([(0.0, 0.56, 0.9), (0.0, 0.68, 0.9)], 0.11, c["black"])
    kit.lathe([(0.001, -0.02), (0.075, -0.01), (0.09, 0.02), (0.001, 0.04)], (0.0, 0.7, 0.9), c["head"], 24)
    # mudguards
    kit.tube([(0, 1.02, 0.5), (0, 0.92, 0.68), (0, 0.72, 0.73), (0, 0.5, 0.66)], 0.055, red, curved=True)
    kit.tube([(0, -0.78, 0.75), (0, -0.96, 0.66), (0, -1.05, 0.5)], 0.05, c["black"], curved=True)
    lamp(c, 0.0, -0.98, 0.82, 0.15, 0.07, c["tail"])
    plate(c, mat, -1.075, 0.62, "GG 05 MJ 11", "f4f2ea")
    # rider
    def torso():
        kit.shell([(-0.42, 0.93), (-0.3, 1.36), (-0.14, 1.55), (0.06, 1.52), (0.0, 1.25), (-0.16, 0.92)], 0.44, jacket, 0.12)
        kit.tube([(0.0, -0.06, 1.48), (0.0, -0.01, 1.66)], 0.065, c["skin"])
        kit.text("GULLY GETAWAY", 0.046, (0, -0.375, 1.3), c["white"])
    kit.mark("torso", (0.0, -0.28, 0.93), torso)
    kit.shell([(-0.46, 0.88), (-0.46, 1.02), (-0.14, 1.04), (-0.12, 0.89)], 0.36, jeans, 0.06)
    def head():
        kit.lathe([(0.001, -0.18), (0.11, -0.15), (0.172, -0.06), (0.18, 0.03), (0.145, 0.12), (0.001, 0.175)], (0.0, 0.0, 1.77), helmet, 32)
        kit.tube([(-0.165, 0.06, 1.76), (-0.1, 0.165, 1.765), (0.1, 0.165, 1.765), (0.165, 0.06, 1.76)], 0.05, mat("12202e", 0.04, 0.8), curved=True)
        kit.tube([(0, -0.165, 1.66), (0, -0.19, 1.77), (0, -0.12, 1.9), (0, 0.0, 1.945), (0, 0.12, 1.9)], 0.022, c["white"], curved=True)
    kit.mark("head", (0.0, 0.0, 1.62), head)
    for x in (-1, 1):
        kit.tube([(x * 0.22, -0.08, 1.45), (x * 0.33, 0.14, 1.24), (x * 0.36, 0.38, 1.1)], 0.066, jacket, curved=True)
        kit.tube([(x * 0.36, 0.37, 1.1), (x * 0.38, 0.42, 1.08)], 0.05, c["black"])
        kit.tube([(x * 0.13, -0.34, 0.95), (x * 0.23, 0.1, 0.9), (x * 0.22, 0.2, 0.46)], 0.085, jeans)
        kit.shell([(0.12, 0.36), (0.12, 0.5), (0.26, 0.5), (0.38, 0.42), (0.38, 0.36)], 0.13, boot, 0.04).location.x = x * 0.22


def truck(mat):
    c = palette(mat)
    red, blue = mat("c2371f", 0.3, 0.25), mat("1d5fa8", 0.45)
    cream, yellow, green, pink = mat("ffe7b0", 0.6), mat("ffbe0b", 0.5), mat("12855a", 0.5), mat("e8407a", 0.5)
    # cargo body with plank ribs, painted tailboard and crown
    kit.shell([(-1.58, 0.82), (-1.58, 2.14), (0.42, 2.14), (0.42, 0.82)], 1.66, blue, 0.05)
    for z in (0.82, 2.14):
        kit.shell([(-1.62, z - 0.06), (-1.62, z + 0.06), (0.46, z + 0.06), (0.46, z - 0.06)], 1.72, yellow, 0.02)
    for x in (-0.84, 0.84):
        for y in (-1.45, -1.05, -0.65, -0.25, 0.15):
            kit.tube([(x, y, 0.9), (x, y, 2.06)], 0.022, cream)
        kit.text("भारत महान", 0.19, (x * 1.02, -0.56, 1.62), yellow, "right" if x > 0 else "left")
    for x in (-0.78, -0.26, 0.26, 0.78):
        kit.tube([(x, -1.6, 0.9), (x, -1.6, 2.06)], 0.022, cream)
    for x, colour in ((-0.52, green), (0.0, red), (0.52, green)):
        kit.shell([(-1.61, 0.95), (-1.61, 1.2), (-1.59, 1.2), (-1.59, 0.95)], 0.44, colour, 0.008).location.x = x
        kit.lathe([(0.001, -0.004), (0.085, -0.004), (0.085, 0.004), (0.001, 0.004)], (x, -1.62, 1.07), pink, 8)
    kit.shell([(-1.64, 1.32), (-1.64, 1.98), (-1.62, 1.98), (-1.62, 1.32)], 1.4, cream, 0.008)
    kit.text("HORN OK PLEASE", 0.15, (0, -1.656, 1.8), red)
    kit.text("बुरी नज़र वाले\nतेरा मुँह काला", 0.115, (0, -1.656, 1.53), blue)
    kit.tube([(-0.83, -1.6, 2.2), (-0.4, -1.62, 2.34), (0, -1.62, 2.42), (0.4, -1.62, 2.34), (0.83, -1.6, 2.2)], 0.035, yellow, curved=True)
    # cab
    cab = [(0.52, 0.62), (0.52, 1.95), (0.74, 2.02), (1.2, 1.96), (1.42, 1.35), (1.45, 0.62)]
    kit.shell(cab, 1.58, red, 0.11, lambda z: 1.0 - max(0.0, z - 1.3) * 0.08)
    kit.panel([(-0.66, 1.43, 1.38), (0.66, 1.43, 1.38), (0.64, 1.25, 1.86), (-0.64, 1.25, 1.86)], mat("5f8aa6", 0.03, 0.6), 0.04)
    for x in (-1, 1):
        kit.panel([(x * 0.79, 0.68, 1.38), (x * 0.79, 1.2, 1.38), (x * 0.76, 1.13, 1.8), (x * 0.76, 0.68, 1.8)], mat("5f8aa6", 0.03, 0.6))
        lamp(c, x * 0.62, -1.62, 0.7, 0.2, 0.14, c["tail"])
        kit.panel([(x * 0.85 - 0.16, -1.5, 0.12), (x * 0.85 + 0.16, -1.5, 0.12), (x * 0.85 + 0.16, -1.5, 0.66), (x * 0.85 - 0.16, -1.5, 0.66)], c["rubber"])
        kit.text("★", 0.2, (x * 0.85, -1.516, 0.42), c["white"])
        kit.shell([(1.45, 0.82), (1.45, 1.0), (1.48, 1.0), (1.48, 0.82)], 0.22, c["head"], 0.02).location.x = x * 0.55
    kit.shell([(-1.62, 0.52), (-1.62, 0.64), (-1.5, 0.64), (-1.5, 0.52)], 1.64, c["black"], 0.025)
    kit.shell([(-1.5, 0.5), (-1.5, 0.76), (1.4, 0.76), (1.4, 0.5)], 0.7, c["black"], 0.03)
    plate(c, mat, -1.635, 0.58, "RJ 14 GA 5050")
    # the face: chrome bumper and grille, wipers, mirrors, sun shade and marker lamps
    kit.shell([(1.44, 0.56), (1.44, 0.74), (1.53, 0.72), (1.53, 0.58)], 1.66, c["chrome"], 0.03)
    kit.shell([(1.45, 0.86), (1.45, 1.3), (1.465, 1.3), (1.465, 0.86)], 0.72, c["black"], 0.008)
    for i in range(5):
        z = 0.92 + i * 0.085
        kit.tube([(-0.34, 1.475, z), (0.34, 1.475, z)], 0.014, c["chrome"])
    for x in (-0.45, 0.12):
        kit.tube([(x, 1.44, 1.42), (x + 0.3, 1.36, 1.66)], 0.012, c["black"])
    for x in (-1, 1):
        kit.tube([(x * 0.79, 1.22, 1.45), (x * 1.02, 1.36, 1.5), (x * 1.02, 1.36, 1.72)], 0.022, c["black"])
        kit.shell([(1.33, 1.44), (1.33, 1.76), (1.39, 1.76), (1.39, 1.44)], 0.14, c["black"], 0.02).location.x = x * 1.02
    kit.shell([(1.16, 1.93), (1.14, 2.0), (1.42, 1.9), (1.4, 1.85)], 1.5, yellow, 0.015)
    for x in (-0.5, 0.0, 0.5):
        kit.shell([(1.0, 2.0), (1.0, 2.06), (1.08, 2.05), (1.08, 1.99)], 0.12, c["amber"], 0.012).location.x = x
    for x, side in ((-0.76, "l"), (0.76, "r")):
        kit.wheel(f"wheel_r{side}", x, -1.0, 0.42, 0.34, c["tyre"], c["steel"], c["hub"], 8)
        kit.wheel(f"wheel_f{side}", x, 0.98, 0.42, 0.28, c["tyre"], c["steel"], c["hub"], 8)


def schoolbus(mat):
    c = palette(mat)
    paint = mat("f5b301", 0.2, 0.3, kind="paint")
    trim, glass = c["black"], mat("1d3040", 0.03, 0.85)
    kit.shell([(-1.55, 0.45), (-1.55, 1.98), (-1.4, 2.1), (0.95, 2.1), (1.12, 1.95), (1.18, 1.3),
               (1.55, 1.15), (1.55, 0.45)], 1.7, paint, 0.09)
    # windows down both sides, a rear door and the windscreen
    for side in (-1, 1):
        x = side * 0.853
        for i in range(4):
            y = -1.35 + i * 0.58
            kit.panel([(x, y, 1.3), (x, y + 0.45, 1.3), (x, y + 0.45, 1.78), (x, y, 1.78)], glass, 0.012)
        kit.shell([(-1.5, 1.06), (-1.5, 1.16), (1.45, 1.06), (1.45, 0.96)], 0.012, trim, 0.003).location.x = x
        kit.shell([(-1.58, 0.72), (-1.58, 0.94), (-1.52, 0.94), (-1.52, 0.72)], 0.18, c["tail"], 0.02).location.x = side * 0.66
        kit.shell([(1.57, 0.72), (1.57, 0.9), (1.52, 0.9), (1.52, 0.72)], 0.24, c["head"], 0.02).location.x = side * 0.56
    kit.panel([(-0.36, -1.565, 1.25), (0.36, -1.565, 1.25), (0.36, -1.565, 1.78), (-0.36, -1.565, 1.78)], glass, 0.014)
    kit.panel([(-0.72, 1.185, 1.34), (0.72, 1.185, 1.34), (0.72, 1.13, 1.88), (-0.72, 1.13, 1.88)], glass, 0.03)
    kit.text("SCHOOL BUS", 0.17, (0, -1.575, 1.94), trim)
    kit.text("SCHOOL BUS", 0.17, (0, 1.16, 1.99), trim, facing="front")
    kit.shell([(-1.6, 0.38), (-1.6, 0.56), (-1.45, 0.56), (-1.45, 0.38)], 1.74, trim, 0.04)
    kit.shell([(1.6, 0.38), (1.6, 0.56), (1.45, 0.56), (1.45, 0.38)], 1.74, trim, 0.04)
    plate(c, mat, -1.575, 0.78, "GG 03 SB 1010")
    plate(c, mat, 1.565, 0.62, "GG 03 SB 1010", facing="front")
    for x, side in ((-0.8, "l"), (0.8, "r")):
        kit.wheel(f"wheel_r{side}", x, -0.95, 0.38, 0.26, c["tyre"], c["steel"], c["hub"], 8)
        kit.wheel(f"wheel_f{side}", x, 0.98, 0.38, 0.26, c["tyre"], c["steel"], c["hub"], 8)


def carrier(mat):
    """A car carrier with its ramp down toward the player. Ramp and deck match Rules.RAMP_LENGTH and DECK_HEIGHT."""
    c = palette(mat)
    deck, edge = mat("4a515c", 0.55, 0.6), mat("ffbe0b", 0.4, 0.2)
    cab, arrow = mat("1d5fa8", 0.3, 0.25), mat("35e07a", 0.3, 0.0, 1.6)
    length, height = 4.0, 1.6
    # the ramp climbs from the road at the near end, the deck is flat behind it
    kit.shell([(-4.5, 0.0), (-4.5 + length, height), (-4.5 + length, height - 0.14), (-4.3, 0.0)], 1.8, deck, 0.0)
    kit.shell([(-0.5, height - 0.14), (-0.5, height), (3.2, height), (3.2, height - 0.14)], 1.8, deck, 0.02)
    for x in (-0.9, 0.9):
        kit.tube([(x, -4.5, 0.04), (x, -0.5, height + 0.04), (x, 3.2, height + 0.04)], 0.055, edge)
        for y in (0.2, 1.4, 2.6):
            kit.tube([(x * 0.95, y, height - 0.1), (x * 0.95, y, 0.55)], 0.05, c["steel"])
        kit.tube([(x * 0.95, -0.5, height - 0.1), (x * 0.95, 1.4, 0.55), (x * 0.95, 2.6, height - 0.1)], 0.04, c["steel"])
        kit.shell([(-0.7, 0.45), (-0.7, 0.62), (3.3, 0.62), (3.3, 0.45)], 0.12, c["black"], 0.02).location.x = x * 0.86
    # arrows up the ramp say "drive on me"
    for i in range(3):
        y = -3.7 + i * 1.05
        z = (y + 4.5) * height / length + 0.012
        kit.tube([(-0.45, y, z), (0.0, y + 0.45, z + 0.45 * height / length), (0.45, y, z)], 0.065, arrow)
    for i in range(7):
        x = -0.78 + i * 0.26
        kit.shell([(-0.56, height - 0.02), (-0.56, height + 0.004), (-0.42, height + 0.004), (-0.42, height - 0.02)], 0.13, edge if i % 2 else c["black"], 0.0).location.x = x
    # cab, kept below the deck so nothing on top can hit it
    kit.shell([(3.25, 0.55), (3.25, 1.52), (4.1, 1.52), (4.45, 1.1), (4.5, 0.55)], 1.75, cab, 0.09)
    kit.panel([(-0.7, 4.14, 1.46), (0.7, 4.14, 1.46), (0.7, 4.4, 1.14), (-0.7, 4.4, 1.14)], mat("5f8aa6", 0.03, 0.6), 0.03)
    plate(c, mat, -0.72, 0.62, "GG 05 RR 2026")
    for x in (-0.68, 0.68):
        lamp(c, x, -0.7, 0.62, 0.16, 0.12, c["tail"])
    for x, side in ((-0.82, "l"), (0.82, "r")):
        for y, tag in ((-0.2, "r"), (0.75, "m"), (3.75, "f")):
            kit.wheel(f"wheel_{tag}{side}", x, y, 0.42, 0.28, c["tyre"], c["steel"], c["hub"], 8)
