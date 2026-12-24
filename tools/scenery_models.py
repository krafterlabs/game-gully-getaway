"""Street scenery. A building's shop front faces +X, toward the road."""
import math
import random

import bpy
from mathutils import Vector

import modelkit as kit


def box(x0, x1, y0, y1, z0, z1, material, bevel=0.0):
    """Sharp by default: a building has hundreds of boxes and bevels would triple its triangles."""
    obj = kit.shell([(y0, z0), (y0, z1), (y1, z1), (y1, z0)], x1 - x0, material, bevel)
    obj.location.x = (x0 + x1) / 2
    return obj


def building(mat, width, depth, floors, wall, trim, awning, seed, shop):
    rng = random.Random(seed)
    plaster = mat(wall, 0.85, kind="plaster")
    frame, stone = mat(trim, 0.6), mat("8d8478", 0.85, kind="plaster")
    iron, glass = mat("2f343c", 0.45, 0.8), mat("3c5a74", 0.06, 0.8)
    lit, wood = mat("ffd98a", 0.3, 0.0, 0.9), mat("5a3420", 0.6)
    height = 1.45 + floors * 1.05
    half, front = width / 2, depth / 2
    box(-front, front - 0.1, -half, half, 0, height, plaster, 0.03)
    # corner pilasters, plinth, floor cornices and a stepped parapet
    for y in (-half, half):
        box(front - 0.14, front + 0.03, y - 0.09, y + 0.09, 0, height, frame)
    box(front - 0.12, front + 0.06, -half - 0.04, half + 0.04, 0, 0.16, stone)
    for floor in range(floors + 1):
        z = 1.45 + floor * 1.05
        box(front - 0.14, front + 0.07, -half - 0.06, half + 0.06, z - 0.05, z + 0.03, frame)
        box(front - 0.12, front + 0.04, -half - 0.03, half + 0.03, z - 0.1, z - 0.05, stone, 0.008)
    box(front - 0.2, front - 0.04, -half, half, height, height + 0.3, plaster, 0.02)
    box(front - 0.24, front, -half - 0.02, half + 0.02, height + 0.3, height + 0.37, frame)
    for y in (-half + 0.04, half - 0.04):
        box(-front, front - 0.2, y - 0.04, y + 0.04, height, height + 0.24, plaster)
    greens = [mat(c, 0.75, kind="leaf") for c in ("2f8f46", "6fc243")]
    for k in range(int(width / 0.7)):
        y = -half + 0.35 + k * 0.7
        if rng.random() < 0.6:
            box(front - 0.16, front - 0.02, y - 0.09, y + 0.09, height + 0.37, height + 0.5, mat("b4532a", 0.8))
            quads = [leaf(rng, (front - 0.09 + rng.uniform(-0.1, 0.1), y + rng.uniform(-0.12, 0.12), height + rng.uniform(0.52, 0.74)), 0.07, None) for _ in range(28)]
            kit.add_mesh("plant", [p for q in quads for p in q], [[i * 4 + j for j in range(4)] for i in range(len(quads))], greens[k % 2])
    # ground floor shop: recess, rolling shutter, counter, goods, awning, painted board
    box(front - 0.1, front - 0.09, -half + 0.14, half - 0.14, 0.16, 1.02, mat("241a14", 0.9), 0.0)
    split = -half + width * 0.42
    for i in range(9):
        z = 0.18 + i * 0.092
        box(front - 0.09, front - 0.055, split, half - 0.16, z, z + 0.08, mat("9aa3ad", 0.4, 0.7), 0.01)
    box(front - 0.09, front + 0.04, -half + 0.18, split - 0.08, 0.16, 0.5, wood)
    for i in range(int((width * 0.42 - 0.3) / 0.14)):
        y = -half + 0.26 + i * 0.14
        kit.tube([(front - 0.02, y, 0.5), (front - 0.02, y, 0.62)], 0.045, mat(rng.choice(("e8407a", "ffbe0b", "2a9d8f", "e76f51")), 0.25, 0.3))
        box(front - 0.09, front - 0.02, y - 0.05, y + 0.05, 0.74, rng.uniform(0.84, 0.96), mat(rng.choice(("d62828", "1d5fa8", "f4f1e8", "588157")), 0.6))
    for y in (-half + 0.14, split - 0.04, half - 0.12):
        box(front - 0.12, front + 0.05, y - 0.04, y + 0.04, 0.16, 1.05, frame)
    stripes = max(6, int(width / 0.22))
    step = (width - 0.2) / stripes
    for i in range(stripes):
        y = -half + 0.1 + i * step
        cloth = mat(awning if i % 2 else "f4efe2", 0.7)
        kit.panel([(front + 0.02, y, 1.16), (front + 0.55, y, 0.98), (front + 0.55, y + step, 0.98), (front + 0.02, y + step, 1.16)], cloth, 0.018, 0.0)
        kit.panel([(front + 0.55, y + 0.015, 0.98), (front + 0.57, y + 0.015, 0.88), (front + 0.57, y + step - 0.015, 0.88), (front + 0.55, y + step - 0.015, 0.98)], cloth, 0.012, 0.0)
    box(front - 0.02, front + 0.08, -half * 0.82, half * 0.82, 1.16, 1.42, mat("11314f", 0.35), 0.02)
    kit.text(shop, 0.17, (front + 0.092, 0, 1.29), mat("ffe9a8", 0.3, 0.0, 0.5), "right")
    # upper floors: deep windows with frames, sills, shades; balconies, AC units, washing
    columns = max(2, int(width / 0.95))
    cell = width / columns
    for floor in range(floors):
        z = 2.0 + floor * 1.05
        for c in range(columns):
            y = -half + (c + 0.5) * cell
            w = min(0.27, cell * 0.33)
            box(front - 0.1, front - 0.085, y - w, y + w, z - 0.3, z + 0.3, lit if rng.random() < 0.22 else glass, 0.0)
            for dy in (-w, 0.0, w):
                box(front - 0.09, front - 0.045, y + dy - 0.018, y + dy + 0.018, z - 0.3, z + 0.3, frame, 0.006)
            box(front - 0.09, front - 0.045, y - w, y + w, z + 0.06, z + 0.095, frame, 0.006)
            for dz in (-0.33, 0.3):
                box(front - 0.1, front + 0.07, y - w - 0.06, y + w + 0.06, z + dz, z + dz + 0.05, frame, 0.01)
            box(front - 0.1, front + 0.14, y - w - 0.09, y + w + 0.09, z + 0.38, z + 0.42, stone, 0.008)
            roll = rng.random()
            if (floor + c) % 3 == 1:
                box(front - 0.08, front + 0.36, y - w - 0.11, y + w + 0.11, z - 0.45, z - 0.38, stone)
                rail = [(front, y - w - 0.08, z - 0.06), (front + 0.33, y - w - 0.08, z - 0.06), (front + 0.33, y + w + 0.08, z - 0.06), (front, y + w + 0.08, z - 0.06)]
                kit.tube(rail, 0.018, iron)
                for k in range(7):
                    by = y - w - 0.08 + k * (w + 0.08) / 3
                    kit.tube([(front + 0.33, by, z - 0.38), (front + 0.33, by, z - 0.06)], 0.009, iron)
                if rng.random() < 0.6:
                    for k in range(3):
                        colour = mat(rng.choice(("e8407a", "ffbe0b", "2a9d8f", "f4f1e8", "5a67d8")), 0.85)
                        by = y - w + k * w * 0.75
                        box(front + 0.34, front + 0.36, by, by + w * 0.6, z - 0.34, z - 0.07, colour, 0.004)
            elif roll < 0.3:
                box(front - 0.08, front + 0.16, y - 0.18, y + 0.18, z - 0.6, z - 0.37, mat("e6e8e4", 0.45), 0.03)
                kit.tube([(front + 0.165, y + math.cos(a) * 0.08, z - 0.485 + math.sin(a) * 0.08) for a in (i * math.tau / 14 for i in range(14))], 0.008, iron, closed=True)
            elif roll < 0.55:
                for k in range(5):
                    by = y - w + k * w / 2
                    kit.tube([(front - 0.02, by, z - 0.3), (front - 0.02, by, z + 0.3)], 0.007, iron)
    # roof: water tank on a stand, dish, stair room; drain pipes and a sagging cable
    ty = rng.uniform(-half * 0.5, half * 0.5)
    for dy in (-0.2, 0.2):
        box(-0.35, 0.15, ty + dy - 0.04, ty + dy + 0.04, height, height + 0.22, stone)
    kit.tube([(-0.1, ty, height + 0.22), (-0.1, ty, height + 0.75)], 0.3, mat("23262d", 0.35))
    for z in (0.34, 0.5, 0.64):
        kit.tube([(-0.1 + math.cos(a) * 0.305, ty + math.sin(a) * 0.305, height + z) for a in (i * math.tau / 18 for i in range(18))], 0.014, mat("3a3f49", 0.4), closed=True)
    kit.tube([(-0.1, ty, height + 0.75), (-0.1, ty, height + 0.82)], 0.12, mat("23262d", 0.35))
    box(-front + 0.05, -front + 0.75, half - 0.85, half - 0.1, height, height + 0.6, plaster, 0.02)
    kit.tube([(0.3, -half * 0.7, height), (0.3, -half * 0.7, height + 0.45)], 0.012, iron)
    kit.lathe([(0.001, -0.02), (0.16, 0.0), (0.19, 0.04), (0.001, 0.02)], (0.34, -half * 0.7, height + 0.45), mat("d5d8dc", 0.3, 0.6), 18)
    for y in (half - 0.16, -half + 0.16):
        kit.tube([(front + 0.02, y, 0.05), (front + 0.02, y, height + 0.1)], 0.028, mat("7d838c", 0.45, 0.7))
    kit.tube([(front + 0.12, -half, height - 0.2), (front + 0.2, 0, height - 0.5), (front + 0.12, half, height - 0.25)], 0.007, iron, curved=True)


def leaf(rng, centre, size, material):
    d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.4, 1))).normalized()
    side = d.orthogonal().normalized() * size * 0.5
    tip = d.cross(side).normalized() * size
    c = Vector(centre)
    return [tuple(c - tip), tuple(c + side), tuple(c + tip), tuple(c - side)]


def broadleaf(mat, seed, colours, spread):
    """A spreading street tree: flared trunk, forked limbs and clumps of leaves, darker underneath."""
    rng = random.Random(seed)
    bark = mat("6b4428", 0.95, kind="bark")
    kit.tube([(0, 0, 0), (0.03, -0.02, 0.7), (-0.02, 0.01, 1.4), (0.05, 0.03, 1.95)], 0.13, bark, curved=True)
    for k in range(5):
        a = k * math.tau / 5
        kit.tube([(math.cos(a) * 0.3, math.sin(a) * 0.3, 0.0), (math.cos(a) * 0.08, math.sin(a) * 0.08, 0.35)], 0.05, bark, curved=True)
    tips = [(0.0, 0.05, 2.85)]
    for k in range(9):
        a = k * math.tau / 9 + rng.uniform(-0.2, 0.2)
        r = spread * rng.uniform(0.55, 1.0)
        tips.append((math.cos(a) * r, math.sin(a) * r, rng.uniform(2.05, 2.6)))
    for tip in tips:
        kit.tube([(0, 0, 1.25), (tip[0] * 0.55, tip[1] * 0.55, tip[2] - 0.35), tip], 0.042, bark, curved=True)
    shades = [mat(c, 0.75, kind="leaf") for c in colours]
    quads = [[], [], [], []]
    for tip in tips:
        for _ in range(170):
            v = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 0.7))).normalized() * rng.uniform(0.15, 0.55)
            shade = 3 if v.z > 0.22 else (2 if v.z < -0.14 else rng.randrange(2))
            quads[shade].append(leaf(rng, Vector(tip) + v, rng.uniform(0.08, 0.14), shades[shade]))
    for shade, group in zip(shades, quads):
        kit.add_mesh("leaves", [p for quad in group for p in quad], [[i * 4 + k for k in range(4)] for i in range(len(group))], shade)


def tree(mat):
    broadleaf(mat, 9, ("2f8f46", "43a84f", "1f6b34", "6fc243"), 0.75)


def gulmohar(mat):
    """The flame tree of Indian streets, in bloom."""
    broadleaf(mat, 17, ("e8502a", "f4742b", "2f7d3a", "ffa12e"), 0.95)


def palm(mat):
    bark, green, dry = mat("8a6440", 0.95, kind="bark"), mat("2e9b4f", 0.65, kind="leaf"), mat("9a8b3a", 0.75, kind="leaf")
    def trunk(t):
        return Vector((0.55 * t * t, 0, 3.4 * t))
    for i in range(14):
        a, b = trunk(i / 14), trunk((i + 1) / 14)
        kit.tube([tuple(a), tuple(b + (b - a) * 0.1)], 0.145 - i * 0.005, bark)
    top = trunk(1)
    for i in range(15):
        a = i * math.tau / 15
        out = Vector((math.cos(a), math.sin(a), 0))
        lift = 0.75 if i % 2 else 0.35
        spine = [top + out * r + Vector((0, 0, z)) for r, z in ((0, 0), (0.5, lift * 0.7), (1.05, lift * 0.6), (1.6, -0.15), (1.95, -0.75))]
        kit.tube([tuple(p) for p in spine], 0.018, green, curved=True)
        side = Vector((-out.y, out.x, 0))
        verts, faces = [], []
        for s in range(len(spine) - 1):
            for k in range(5):
                p = spine[s].lerp(spine[s + 1], k / 5)
                long = 0.42 * (1.0 - (s + k / 5) / 5)
                for hand in (-1, 1):
                    n = len(verts)
                    end = p + side * hand * long + out * 0.22 - Vector((0, 0, long * 0.55))
                    verts += [tuple(p - out * 0.04), tuple(p + out * 0.05), tuple(end)]
                    faces.append([n, n + 1, n + 2])
        kit.add_mesh("frond", verts, faces, green if i % 4 else dry)
    for dx, dy in ((-0.14, 0.0), (0.12, 0.1), (0.05, -0.14)):
        kit.lathe([(0.001, -0.14), (0.1, -0.08), (0.12, 0.02), (0.08, 0.1), (0.001, 0.13)], tuple(top + Vector((dx, dy, -0.18))), mat("7a5a22", 0.55), 16)


def cylinder(radius, z0, z1, material, sides=20, x=0.0, y=0.0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=radius, depth=z1 - z0, location=(x, y, (z0 + z1) / 2))
    bpy.context.object.data.materials.append(material)


def lit_windows(mat, faces, half, z0, z1, seed, count):
    """A scatter of bright panes just proud of the walls."""
    rng = random.Random(seed)
    glow = mat("ffd98a", 0.4, 0.0, 0.8)
    for _ in range(count):
        side = rng.randrange(faces)
        t, z = rng.uniform(-half + 0.3, half - 0.3), rng.uniform(z0, z1)
        d = half + 0.01
        x0, x1, y0, y1 = [(t - 0.2, t + 0.2, -d, -d + 0.02), (t - 0.2, t + 0.2, d - 0.02, d),
                          (-d, -d + 0.02, t - 0.2, t + 0.2), (d - 0.02, d, t - 0.2, t + 0.2)][side]
        box(x0, x1, y0, y1, z, z + 0.45, glow)


def slab_tower(mat):
    """A blue glass office tower with floor bands, fins and a stepped crown."""
    glass, band = mat("2f6f9e", 0.08, 0.85), mat("e3ebf2", 0.35, 0.4)
    box(-2.8, 2.8, -2.8, 2.8, 0, 22, glass)
    for i in range(1, 20):
        z = i * 1.1
        box(-2.86, 2.86, -2.86, 2.86, z, z + 0.13, band)
    for t in (-1.9, -0.95, 0.0, 0.95, 1.9):
        for x0, x1, y0, y1 in ((t - 0.04, t + 0.04, -2.92, -2.86), (t - 0.04, t + 0.04, 2.86, 2.92),
                               (-2.92, -2.86, t - 0.04, t + 0.04), (2.86, 2.92, t - 0.04, t + 0.04)):
            box(x0, x1, y0, y1, 0, 22, band)
    lit_windows(mat, 4, 2.82, 1.5, 21, 3, 90)
    box(-2.2, 2.2, -2.2, 2.2, 22, 24.5, glass)
    box(-2.3, 2.3, -2.3, 2.3, 24.5, 24.8, band)
    box(-1.2, 1.2, -1.2, 1.2, 24.8, 26.4, mat("8b97a6", 0.4, 0.7))
    cylinder(0.09, 26.4, 31, band, 8)


def round_tower(mat):
    """A teal cylinder with a ring at every floor, a dome and a mast."""
    glass, band = mat("1f8a8c", 0.08, 0.85), mat("f1efe6", 0.4, 0.2)
    cylinder(2.5, 0, 26, glass)
    for i in range(1, 22):
        cylinder(2.6, i * 1.2, i * 1.2 + 0.16, band)
    rng = random.Random(5)
    glow = mat("ffd98a", 0.4, 0.0, 0.8)
    for _ in range(80):
        a, z = rng.uniform(0, math.tau), rng.uniform(1.5, 24)
        x, y = math.cos(a) * 2.5, math.sin(a) * 2.5
        box(x - 0.14, x + 0.14, y - 0.14, y + 0.14, z, z + 0.45, glow)
    cylinder(2.0, 26, 27.4, glass)
    cylinder(2.15, 27.4, 27.7, band)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=10, radius=1.6, location=(0, 0, 27.6))
    bpy.context.object.data.materials.append(glass)
    cylinder(0.07, 29.0, 33, band, 8)


def stepped_tower(mat):
    """Sandstone setbacks with window strips and a gold finial."""
    stone, glass = mat("e2b98a", 0.8, kind="plaster"), mat("2c4a63", 0.08, 0.8)
    trim = mat("f7ead2", 0.6)
    z = 0.0
    for half, height in ((3.0, 11.0), (2.3, 7.0), (1.6, 5.0)):
        box(-half, half, -half, half, z, z + height, stone)
        steps = int(half * 2 / 1.1)
        for k in range(steps):
            t = -half + (k + 0.5) * (half * 2 / steps)
            for x0, x1, y0, y1 in ((t - 0.22, t + 0.22, -half - 0.03, -half), (t - 0.22, t + 0.22, half, half + 0.03),
                                   (-half - 0.03, -half, t - 0.22, t + 0.22), (half, half + 0.03, t - 0.22, t + 0.22)):
                box(x0, x1, y0, y1, z + 0.6, z + height - 0.6, glass)
        for i in range(1, int(height / 1.4) + 1):
            box(-half - 0.06, half + 0.06, -half - 0.06, half + 0.06, z + i * 1.4 - 0.1, z + i * 1.4, trim)
        z += height
        box(-half - 0.15, half + 0.15, -half - 0.15, half + 0.15, z, z + 0.25, trim)
    cylinder(0.9, z + 0.25, z + 1.4, stone, 12)
    cylinder(0.08, z + 1.4, z + 4.0, mat("c9a227", 0.3, 0.9), 8)
