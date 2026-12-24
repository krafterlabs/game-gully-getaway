"""Builds every 3D model. Run: python tools/make_models.py (needs the `bpy` package)."""
import math
import random
from pathlib import Path

import bpy

OUT = Path(__file__).resolve().parent.parent / "game" / "models"
MATERIALS = {}


def srgb(c):
    return ((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92


def mat(hexcode, rough=0.75, metal=0.0, glow=0.0, kind=None):
    if kind is None:
        kind = "glow" if glow else "metal" if metal >= 0.7 else "rubber" if rough >= 0.95 else "paint" if rough <= 0.45 else "plain"
    key = (hexcode, rough, metal, glow, kind)
    if key not in MATERIALS:
        m = bpy.data.materials.new(f"{kind}_{hexcode}_{len(MATERIALS)}")
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        rgb = [srgb(int(hexcode[i:i + 2], 16) / 255) for i in (0, 2, 4)]
        b.inputs["Base Color"].default_value = (*rgb, 1)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Metallic"].default_value = metal
        if glow:
            b.inputs["Emission Color"].default_value = (*rgb, 1)
            b.inputs["Emission Strength"].default_value = glow
        MATERIALS[key] = m
    return MATERIALS[key]


def finish(obj, material, bevel=0.0):
    obj.data.materials.append(material)
    if bevel:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
    return obj


def box(size, loc, material, bevel=0.03, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, material, bevel)


def cyl(radius, depth, loc, material, verts=20, rot=(0, 0, 0), top=None, bevel=0.0):
    if top is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=radius, radius2=top, depth=depth, location=loc, rotation=rot)
    return finish(bpy.context.object, material, bevel)


def ball(radius, loc, material, detail=2, scale=(1, 1, 1), jitter=0.0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=radius, location=loc)
    o = bpy.context.object
    for v in o.data.vertices:
        v.co *= 1 + random.uniform(-jitter, jitter)
    o.scale = scale
    return finish(o, material)


def ring(major, minor, loc, material, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, location=loc, rotation=rot)
    return finish(bpy.context.object, material)


def polygon(points, z, material):
    mesh = bpy.data.meshes.new("poly")
    mesh.from_pydata([(x, y, z) for x, y in points], [], [list(range(len(points)))])
    o = bpy.data.objects.new("poly", mesh)
    bpy.context.collection.objects.link(o)
    return finish(o, material)


def wheel(x, y, radius, width):
    side = (0, math.pi / 2, 0)
    cyl(radius, width, (x, y, radius), mat("15151a", 0.95), rot=side, bevel=0.07)
    cyl(radius * 0.58, width + 0.02, (x, y, radius), mat("c9ccd1", 0.3, 0.9), rot=side)
    cyl(radius * 0.18, width + 0.07, (x, y, radius), mat("3a3d44", 0.4, 0.7), rot=side)


# Blender is Z-up. A nose pointing to +Y becomes Godot's forward (-Z).
def rickshaw():
    green, yellow, black = mat("0f8a4b", 0.35, 0.15), mat("ffc21c", 0.35, 0.1), mat("1b1d22", 0.8)
    glass, chrome = mat("8fd3ff", 0.08, 0.4), mat("d8dbe0", 0.2, 1.0)
    box((1.34, 1.75, 0.5), (0, -0.12, 0.62), green, 0.16)
    box((0.86, 0.55, 0.62), (0, 0.9, 0.7), green, 0.22)
    box((1.36, 1.77, 0.09), (0, -0.12, 0.9), yellow, 0.03)
    box((1.3, 1.55, 0.16), (0, -0.14, 1.93), yellow, 0.08)
    box((1.12, 1.3, 0.1), (0, -0.14, 2.04), mat("e0a200", 0.6), 0.05)
    for x in (-0.62, 0.62):
        for y in (-0.85, 0.5):
            box((0.09, 0.09, 1.0), (x, y, 1.4), black, 0.02)
    box((1.24, 0.06, 1.0), (0, -0.9, 1.4), green, 0.03)
    box((0.74, 0.03, 0.34), (0, -0.94, 1.52), glass, 0.01)
    box((1.12, 0.04, 0.66), (0, 0.55, 1.45), glass, 0.01, (math.radians(-10), 0, 0))
    box((0.9, 0.45, 0.16), (0, -0.5, 0.98), mat("7a2f1d", 0.6), 0.06)
    ball(0.17, (0, 0.18, 1.55), mat("b9784f", 0.7))
    box((0.4, 0.24, 0.45), (0, 0.16, 1.18), mat("d9d2c3", 0.8), 0.08)
    for x in (-0.46, 0.46):
        box((0.22, 0.06, 0.14), (x, -1.01, 0.66), mat("ff3020", 0.3, 0.0, 1.6), 0.02)
        box((0.12, 0.05, 0.1), (x, -1.01, 0.82), mat("ff9d00", 0.3, 0.0, 1.0), 0.02)
    ball(0.13, (0, 1.19, 0.78), mat("fff3c0", 0.2, 0.0, 2.0))
    ring(0.15, 0.028, (0, 1.19, 0.78), chrome, (math.pi / 2, 0, 0))
    # roof rack with luggage
    for x in (-0.55, 0.55):
        box((0.05, 1.35, 0.05), (x, -0.14, 2.2), chrome, 0.01)
    for y in (-0.8, -0.14, 0.52):
        box((1.15, 0.05, 0.05), (0, y, 2.2), chrome, 0.01)
    box((0.55, 0.45, 0.24), (-0.22, -0.35, 2.34), mat("8a4b2a", 0.8), 0.07)
    box((0.4, 0.34, 0.3), (0.3, 0.12, 2.37), mat("2f5d9e", 0.6), 0.07)
    ring(0.2, 0.07, (0.02, -0.66, 2.28), mat("15151a", 0.95))
    # mirrors, wipers, louvres, mudflaps, tail trim
    for x in (-0.78, 0.78):
        box((0.22, 0.04, 0.04), (x * 0.92, 0.6, 1.4), black, 0.01)
        box((0.1, 0.05, 0.19), (x, 0.6, 1.45), chrome, 0.03)
        box((0.28, 0.04, 0.3), (x * 0.85, -0.93, 0.3), mat("15151a", 0.95), 0.01)
    box((0.02, 0.02, 0.38), (-0.2, 0.62, 1.36), black, 0.0, (0, math.radians(35), 0))
    for z in (0.56, 0.64, 0.72):
        box((0.5, 0.03, 0.025), (0, -1.0, z), black, 0.0)
    for i in range(7):
        box((0.09, 0.03, 0.09), (-0.54 + i * 0.18, -1.0, 0.89), mat("d62828" if i % 2 else "fff8e7", 0.4), 0.0, (0, math.radians(45), 0))
    for x in (-0.2, 0.2):
        box((0.09, 0.42, 0.09), (x, 0.36, 1.27), mat("d9d2c3", 0.8), 0.03, (math.radians(-12), 0, 0))
    box((0.55, 0.06, 0.06), (0, 0.55, 1.24), black, 0.02)
    ball(0.175, (0, 0.17, 1.6), mat("1d1410", 0.8), 2, (1, 1, 0.75))
    box((0.5, 0.03, 0.17), (0, -1.01, 0.44), mat("f4f4f4", 0.5), 0.0)
    box((1.3, 0.1, 0.12), (0, -0.98, 0.34), chrome, 0.04)
    for x in (-0.66, 0.66):
        wheel(x, -0.62, 0.34, 0.24)
        box((0.3, 0.8, 0.1), (x, -0.62, 0.74), black, 0.05)
    wheel(0, 0.95, 0.32, 0.2)


def barricade():
    steel, yellow, black = mat("7c828c", 0.45, 0.8), mat("ffcc00", 0.5), mat("17171a", 0.7)
    for x in (-0.72, 0.72):
        cyl(0.055, 1.2, (x, 0, 0.6), steel, 10)
        box((0.14, 0.7, 0.08), (x, 0, 0.04), steel, 0.02)
        ball(0.09, (x, 0, 1.27), mat("ff5a1f", 0.3, 0.0, 2.2))
    for z in (0.62, 1.04):
        box((1.62, 0.09, 0.27), (0, 0, z), yellow, 0.02)
        for i in range(5):
            box((0.13, 0.11, 0.3), (-0.64 + i * 0.32, 0, z), black, 0.0, (0, math.radians(35), 0))


def truck():
    red, cream, black = mat("c2371f", 0.4, 0.15), mat("ffe7b0", 0.6), mat("1b1d22", 0.8)
    box((1.64, 2.0, 1.45), (0, -0.55, 1.45), mat("2467a8", 0.55), 0.08)
    box((1.68, 2.04, 0.14), (0, -0.55, 2.2), cream, 0.03)
    box((1.68, 2.04, 0.14), (0, -0.55, 0.76), cream, 0.03)
    box((1.3, 0.05, 0.5), (0, -1.58, 1.55), cream, 0.02)
    for x in (-0.4, 0.0, 0.4):
        cyl(0.14, 0.04, (x, -1.62, 1.55), mat("e8407a", 0.5), 8, (math.pi / 2, 0, 0))
    box((1.56, 0.85, 1.05), (0, 0.95, 1.3), red, 0.18)
    box((1.36, 0.04, 0.42), (0, 1.39, 1.55), mat("8fd3ff", 0.08, 0.4), 0.01)
    box((1.6, 0.14, 0.22), (0, -1.55, 0.6), black, 0.04)
    for x in (-0.6, 0.6):
        box((0.22, 0.06, 0.16), (x, -1.63, 0.62), mat("ff3020", 0.3, 0.0, 1.6), 0.02)
        for y in (-1.05, 0.95):
            wheel(x * 1.28, y, 0.4, 0.3)


def pothole():
    random.seed(4)

    def outline(radius, rough):
        return [(math.cos(a) * radius * random.uniform(1 - rough, 1 + rough),
                 math.sin(a) * radius * random.uniform(1 - rough, 1 + rough))
                for a in (i * math.tau / 18 for i in range(18))]

    polygon(outline(0.92, 0.12), 0.012, mat("55463a", 0.95))
    polygon(outline(0.7, 0.14), 0.018, mat("2a211b", 0.95))
    polygon(outline(0.5, 0.18), 0.024, mat("3f5566", 0.04, 0.55))
    for _ in range(16):
        a, r = random.uniform(0, math.tau), random.uniform(0.72, 1.02)
        ball(random.uniform(0.035, 0.09), (math.cos(a) * r, math.sin(a) * r, 0.04),
             mat("34353b", 0.95), 1, (1, 1, 0.6), 0.25)


def coin():
    gold = mat("ffc629", 0.22, 0.9, 0.25)
    face = (math.pi / 2, 0, 0)
    cyl(0.36, 0.08, (0, 0, 0), gold, 24, face, bevel=0.015)
    ring(0.3, 0.035, (0, 0, 0), mat("e39a00", 0.3, 0.9), face)
    box((0.09, 0.12, 0.3), (0, 0, 0), mat("fff0a8", 0.2, 0.8, 0.5), 0.02)


def building(width, depth, floors, wall, trim, awning, seed):
    random.seed(seed)
    height = 1.3 + floors * 1.05
    box((depth, width, height), (0, 0, height / 2), mat(wall, 0.85, kind="plaster"), 0.04)
    box((depth + 0.16, width + 0.16, 0.18), (0, 0, height + 0.06), mat(trim, 0.7), 0.02)
    front = depth / 2
    box((0.06, width * 0.8, 0.86), (front, 0, 0.55), mat("26313d", 0.15, 0.5), 0.0)
    box((0.62, width * 0.92, 0.09), (front + 0.26, 0, 1.12), mat(awning, 0.6), 0.02, (0, math.radians(14), 0))
    box((0.09, width * 0.66, 0.3), (front, 0, 1.38), mat(trim, 0.6), 0.02)
    columns = max(2, int(width / 0.95))
    for floor in range(floors):
        z = 1.95 + floor * 1.05
        box((0.22, width + 0.04, 0.07), (front, 0, z - 0.47), mat(trim, 0.7), 0.0)
        for c in range(columns):
            y = -width / 2 + (c + 0.5) * width / columns
            lit = random.random() < 0.3
            box((0.05, 0.5, 0.58), (front, y, z), mat("ffd98a", 0.3, 0.0, 1.0) if lit else mat("52708f", 0.12, 0.6), 0.0)
            box((0.14, 0.62, 0.07), (front + 0.03, y, z - 0.34), mat(trim, 0.7), 0.0)
            box((0.07, 0.04, 0.58), (front + 0.02, y, z), mat(trim, 0.7), 0.0)
            box((0.09, 0.62, 0.07), (front + 0.02, y, z + 0.33), mat(trim, 0.7), 0.0)
            if (floor + c) % 3 == 1:
                box((0.42, 0.7, 0.06), (front + 0.2, y, z - 0.42), mat(trim, 0.7), 0.01)
                box((0.04, 0.7, 0.04), (front + 0.39, y, z - 0.08), mat("3a3f47", 0.4, 0.8), 0.0)
                for k in range(6):
                    box((0.03, 0.03, 0.34), (front + 0.39, y - 0.32 + k * 0.128, z - 0.25), mat("3a3f47", 0.4, 0.8), 0.0)
            elif random.random() < 0.28:
                box((0.2, 0.34, 0.24), (front + 0.11, y, z - 0.52), mat("d9dbd6", 0.5), 0.03)
                cyl(0.085, 0.02, (front + 0.22, y, z - 0.52), mat("555b63", 0.6), 12, (0, math.pi / 2, 0))
    tank_y = random.uniform(-width / 4, width / 4)
    cyl(0.32, 0.55, (-0.1, tank_y, height + 0.55), mat("2b2f36", 0.6), 14, bevel=0.05)
    cyl(0.14, 0.08, (-0.1, tank_y, height + 0.86), mat("2b2f36", 0.6), 14)
    for dy in (-0.22, 0.22):
        box((0.5, 0.06, 0.14), (-0.1, tank_y + dy, height + 0.21), mat("7a6a58", 0.9), 0.0)
    for y in (-width / 2 - 0.02, width / 2 + 0.02):
        box((depth, 0.1, 0.24), (0, y, height + 0.24), mat(wall, 0.85, kind="plaster"), 0.02)
    cyl(0.04, height, (front + 0.04, width / 2 - 0.08, height / 2), mat("8b9097", 0.4, 0.8), 8)
    # striped awning edge and a painted shop sign
    for i in range(int(width * 4)):
        box((0.04, 0.12, 0.12), (front + 0.56, -width * 0.46 + 0.06 + i * 0.23, 1.0), mat("fff8e7", 0.6), 0.0)
    for i in range(5):
        box((0.02, 0.14, 0.13), (front + 0.06, -width * 0.24 + i * width * 0.12, 1.38), mat("fff8e7", 0.6), 0.0)


def tree():
    random.seed(9)
    bark = mat("6b4428", 0.95, kind="bark")
    cyl(0.19, 1.5, (0, 0, 0.75), bark, 12, top=0.11)
    for dx, dy, dz in ((0.35, 0.1, 1.55), (-0.3, -0.15, 1.65), (0.05, 0.3, 1.7)):
        cyl(0.06, 0.8, (dx / 2, dy / 2, dz - 0.15), bark, 8, (-dy * 1.6, dx * 1.6, 0), top=0.03)
    shades = ("2f8f46", "3aa452", "277a3c", "4cbb5c")
    for i in range(38):
        a, z = random.uniform(0, math.tau), random.uniform(-0.55, 0.75)
        r = math.sqrt(max(0.05, 1 - z * z)) * random.uniform(0.5, 0.95)
        ball(random.uniform(0.24, 0.42), (math.cos(a) * r, math.sin(a) * r, 2.15 + z * 0.75),
             mat(shades[i % 4], 0.9, kind="leaf"), 2, jitter=0.16)


def cow():
    hide, patch, horn = mat("f1e9dc", 0.85), mat("7a4a2a", 0.85), mat("d8c9a3", 0.6)
    box((1.2, 0.62, 0.66), (0, 0, 0.92), hide, 0.24)
    for x, y, z, r in ((-0.3, -0.22, 1.02, 0.2), (0.22, 0.2, 1.06, 0.18), (0.05, -0.24, 0.85, 0.14)):
        ball(r, (x, y, z), patch, 2, (1.2, 0.55, 1))
    box((0.34, 0.34, 0.4), (0.7, 0, 1.25), hide, 0.13)
    box((0.22, 0.26, 0.2), (0.9, 0, 1.12), mat("e8b7a8", 0.8), 0.08)
    for y in (-0.11, 0.11):
        ball(0.035, (0.86, y * 1.3, 1.33), mat("15100d", 0.3))
        cyl(0.04, 0.24, (0.66, y * 1.6, 1.53), horn, 8, (-y * 4, 0, 0), top=0.005)
        box((0.08, 0.2, 0.1), (0.62, y * 2.2, 1.38), patch, 0.04)
    ball(0.24, (0.28, 0, 1.25), hide, 2, (1.1, 0.9, 0.7))
    for x in (-0.42, 0.42):
        for y in (-0.2, 0.2):
            cyl(0.085, 0.62, (x, y, 0.32), hide, 10, top=0.1)
            cyl(0.092, 0.1, (x, y, 0.05), mat("2a211b", 0.7), 10)
    cyl(0.028, 0.6, (-0.66, 0, 0.88), patch, 8, (0, math.radians(20), 0))
    ball(0.07, (-0.76, 0, 0.58), patch, 2, (1, 1, 1.7))


def stall():
    wood, cloth = mat("8a5a33", 0.9, kind="bark"), ("d62828", "fff8e7")
    box((0.8, 1.5, 0.85), (0, 0, 0.45), mat("1f7a8c", 0.6), 0.05)
    box((0.92, 1.62, 0.08), (0, 0, 0.91), wood, 0.02)
    for x in (-0.38, 0.38):
        for y in (-0.73, 0.73):
            cyl(0.04, 1.9, (x, y, 0.95), wood, 8)
    for i in range(8):
        box((1.15, 0.22, 0.06), (0.06, -0.77 + i * 0.22, 1.98), mat(cloth[i % 2], 0.8), 0.02, (0, math.radians(10), 0))
    cyl(0.17, 0.26, (0.05, -0.4, 1.08), mat("c9ccd1", 0.25, 1.0), 16, bevel=0.04)
    for i in range(4):
        cyl(0.055, 0.14, (0.2, 0.1 + i * 0.16, 1.02), mat("8fd3ff", 0.08, 0.4), 10, top=0.07)
    ball(0.16, (-0.2, 0.35, 1.45), mat("b9784f", 0.7))
    box((0.3, 0.4, 0.5), (-0.22, 0.35, 1.12), mat("3f6fb5", 0.8), 0.1)


def billboard():
    steel = mat("5b626d", 0.4, 0.8)
    for y in (-1.0, 1.0):
        cyl(0.07, 2.6, (0, y, 1.3), steel, 10)
    box((0.12, 3.0, 1.5), (0, 0, 3.1), mat("0b6e4f", 0.5), 0.03)
    box((0.14, 3.12, 0.08), (0, 0, 3.89), mat("fff8e7", 0.6), 0.02)
    box((0.14, 3.12, 0.08), (0, 0, 2.31), mat("fff8e7", 0.6), 0.02)


def milestone():
    box((0.3, 0.55, 0.55), (0, 0, 0.28), mat("f4f1e8", 0.8, kind="plaster"), 0.04)
    cyl(0.275, 0.3, (0, 0, 0.56), mat("ffc400", 0.6), 20, (0, math.pi / 2, 0), bevel=0.02)


def scooter():
    body, black = mat("2c7da0", 0.3, 0.2), mat("15151a", 0.9)
    wheel(0, 0.52, 0.22, 0.12)
    wheel(0, -0.5, 0.22, 0.12)
    box((0.36, 0.62, 0.34), (0, -0.35, 0.52), body, 0.14)
    box((0.3, 0.5, 0.08), (0, 0.05, 0.36), body, 0.03)
    box((0.3, 0.16, 0.68), (0, 0.42, 0.62), body, 0.07, (math.radians(14), 0, 0))
    box((0.26, 0.56, 0.11), (0, -0.3, 0.76), black, 0.05)
    box((0.62, 0.05, 0.05), (0, 0.33, 1.02), black, 0.02)
    ball(0.07, (0, 0.43, 0.98), mat("fff3c0", 0.2, 0.0, 1.5))


def palm():
    bark, leaf = mat("8a6440", 0.95), mat("2e9b4f", 0.8)
    for i in range(8):
        cyl(0.15 - i * 0.008, 0.45, (i * i * 0.008, 0, 0.22 + i * 0.4), bark, 9)
    top = (0.45, 0, 3.35)
    for i in range(8):
        a = i * math.tau / 8
        ball(0.75, (top[0] + math.cos(a) * 0.6, math.sin(a) * 0.6, top[2] - 0.12), leaf, 2, (1.0, 0.24, 0.07))
        bpy.context.object.rotation_euler = (0, math.radians(20), a)
    for dx in (-0.12, 0.12):
        ball(0.13, (top[0] + dx, 0, top[2] - 0.22), mat("7a5a22", 0.7))


def lamp():
    pole = mat("39414d", 0.4, 0.8)
    cyl(0.07, 3.6, (0, 0, 1.8), pole, 10, top=0.045)
    cyl(0.16, 0.25, (0, 0, 0.12), pole, 10)
    box((0.9, 0.07, 0.07), (0.42, 0, 3.6), pole, 0.02)
    box((0.34, 0.2, 0.12), (0.88, 0, 3.55), pole, 0.04)
    box((0.26, 0.15, 0.04), (0.88, 0, 3.47), mat("fff0c2", 0.2, 0.0, 3.0), 0.0)


MODELS = {
    "rickshaw": rickshaw, "barricade": barricade, "truck": truck, "pothole": pothole, "coin": coin,
    "tree": tree, "palm": palm, "lamp": lamp, "cow": cow, "stall": stall,
    "billboard": billboard, "milestone": milestone, "scooter": scooter,
    "building_a": lambda: building(3.6, 2.4, 3, "e8a15c", "fff1d6", "d9402f", 1),
    "building_b": lambda: building(2.8, 2.2, 2, "6fb7c9", "f5f0e6", "f0b429", 2),
    "building_c": lambda: building(4.2, 2.6, 4, "d96c75", "ffe3c2", "2c8c7c", 3),
    "building_d": lambda: building(3.0, 2.0, 1, "c9bf9a", "8c6a4a", "3f6fb5", 4),
}


def suv(colour, beacon=None, stripe=None):
    black, glass = mat("15151a", 0.9), mat("5d7f99", 0.08, 0.5)
    box((1.6, 2.6, 0.62), (0, 0, 0.72), mat(colour, 0.25, 0.3), 0.2)
    box((1.48, 1.55, 0.6), (0, -0.2, 1.3), mat(colour, 0.25, 0.3), 0.22)
    for y in (0.59, -0.99):
        box((1.3, 0.05, 0.38), (0, y, 1.34), glass, 0.01)
    for x in (-0.75, 0.75):
        box((0.05, 1.2, 0.34), (x, -0.2, 1.36), glass, 0.01)
        for y in (-0.85, 0.85):
            wheel(x * 1.05, y, 0.36, 0.26)
    if stripe:
        box((1.63, 2.4, 0.16), (0, 0, 0.74), mat(stripe, 0.4), 0.02)
    if beacon:
        for x, c in ((-0.28, "ff2418"), (0.28, "1f5bff")):
            box((0.42, 0.22, 0.15), (x, -0.1, 1.68), mat(c, 0.2, 0.0, 3.0), 0.05)
    for x in (-0.6, 0.6):
        box((0.26, 0.05, 0.16), (x, -1.31, 0.82), mat("ff3020", 0.3, 0.0, 1.6), 0.02)
        box((0.28, 0.05, 0.16), (x, 1.31, 0.82), mat("fff3c0", 0.2, 0.0, 1.5), 0.02)
    box((0.6, 0.03, 0.18), (0, -1.31, 0.6), mat("ffc400", 0.5), 0.0)


def taxi():
    suv("1b1d22", stripe="ffc400")
    box((0.5, 0.25, 0.16), (0, -0.1, 1.68), mat("ffc400", 0.3, 0.0, 1.2), 0.05)


def police():
    suv("f2f2ee", beacon=True, stripe="1f3a93")


def vip():
    suv("0d0e12", beacon=True)
    for x in (-0.7, 0.7):
        cyl(0.012, 0.45, (x, 1.1, 1.25), mat("c9ccd1", 0.3, 0.9), 6)
        box((0.02, 0.24, 0.16), (x, 1.0, 1.4), mat("ff7a00" if x < 0 else "138808", 0.6), 0.0)


def car():
    suv("d62828")


def erickshaw():
    body, roof, black = mat("1565c0", 0.35, 0.15), mat("eceff1", 0.4), mat("1b1d22", 0.8)
    glass = mat("8fd3ff", 0.08, 0.4)
    box((1.3, 1.9, 0.36), (0, -0.1, 0.55), body, 0.14)
    box((0.7, 0.5, 0.8), (0, 0.95, 0.85), body, 0.2)
    box((1.34, 1.9, 0.1), (0, -0.05, 2.02), roof, 0.05)
    for x in (-0.6, 0.6):
        for y in (-0.95, -0.1, 0.8):
            cyl(0.035, 1.3, (x, y, 1.36), mat("c9ccd1", 0.25, 1.0), 10)
        box((0.1, 0.62, 0.4), (x, -0.62, 0.85), body, 0.04)
        wheel(x * 1.08, -0.6, 0.3, 0.18)
    wheel(0, 0.98, 0.3, 0.14)
    box((1.0, 0.04, 0.6), (0, 0.72, 1.45), glass, 0.01)
    box((0.9, 0.34, 0.14), (0, -0.62, 0.9), mat("c62828", 0.7), 0.06)
    box((0.4, 0.24, 0.45), (0, 0.2, 1.1), mat("ff8f00", 0.8), 0.08)
    ball(0.17, (0, 0.2, 1.5), mat("b9784f", 0.7))
    box((0.5, 0.03, 0.17), (0, -1.07, 0.5), mat("2e7d32", 0.5), 0.0)
    for x in (-0.45, 0.45):
        box((0.2, 0.05, 0.12), (x, -1.07, 0.66), mat("ff3020", 0.3, 0.0, 1.6), 0.02)


def bike():
    red, black, chrome = mat("c8222c", 0.25, 0.25), mat("15151a", 0.9), mat("d8dbe0", 0.2, 1.0)
    wheel(0, 0.72, 0.34, 0.14)
    wheel(0, -0.68, 0.34, 0.18)
    box((0.3, 0.9, 0.24), (0, 0.02, 0.68), red, 0.1)
    box((0.26, 0.55, 0.12), (0, -0.45, 0.82), black, 0.05)
    box((0.22, 0.4, 0.28), (0, 0.06, 0.45), mat("5b626d", 0.3, 0.9), 0.05)
    cyl(0.06, 0.8, (0.16, -0.5, 0.36), chrome, 12, (math.radians(84), 0, 0))
    cyl(0.04, 0.75, (0, 0.62, 0.66), chrome, 10, (math.radians(24), 0, 0))
    box((0.72, 0.05, 0.05), (0, 0.45, 1.05), black, 0.02)
    ball(0.11, (0, 0.58, 0.94), mat("fff3c0", 0.2, 0.0, 2.0))
    box((0.2, 0.05, 0.1), (0, -0.9, 0.82), mat("ff3020", 0.3, 0.0, 2.0), 0.02)
    jacket, jeans = mat("14532d", 0.7), mat("2a4a78", 0.8)
    box((0.42, 0.34, 0.6), (0, -0.2, 1.3), jacket, 0.14, (math.radians(-16), 0, 0))
    ball(0.22, (0, -0.06, 1.8), mat("ffc400", 0.2, 0.2))
    box((0.3, 0.06, 0.1), (0, 0.14, 1.8), mat("1b2a3a", 0.08, 0.6), 0.02)
    for x in (-0.19, 0.19):
        box((0.14, 0.5, 0.15), (x, -0.12, 0.95), jeans, 0.05, (math.radians(14), 0, 0))
        box((0.13, 0.15, 0.45), (x, 0.14, 0.72), jeans, 0.05)
        box((0.1, 0.55, 0.1), (x * 1.5, 0.12, 1.35), jacket, 0.04, (math.radians(-18), 0, 0))


def dog():
    hide, dark = mat("c8a165", 0.9), mat("6b4428", 0.9)
    box((0.62, 0.28, 0.3), (0, 0, 0.45), hide, 0.11)
    box((0.26, 0.24, 0.26), (0.38, 0, 0.66), hide, 0.09)
    box((0.18, 0.14, 0.12), (0.54, 0, 0.6), dark, 0.04)
    for y in (-0.09, 0.09):
        box((0.07, 0.08, 0.15), (0.32, y * 1.3, 0.83), dark, 0.03)
        for x in (-0.22, 0.22):
            cyl(0.045, 0.34, (x, y, 0.18), hide, 8)
    cyl(0.03, 0.34, (-0.38, 0, 0.64), hide, 8, (0, math.radians(-40), 0))


def bouncer():
    cyl(0.62, 0.9, (0, 0, 0.62), mat("ff7a00", 0.4), 24, (0, math.pi / 2, 0), bevel=0.12)
    for x in (-0.24, 0.24):
        ring(0.63, 0.05, (x, 0, 0.62), mat("fff8e7", 0.4), (0, math.pi / 2, 0))


def cone():
    cyl(0.28, 0.75, (0, 0, 0.42), mat("ff6a00", 0.45), 16, top=0.04)
    ring(0.17, 0.03, (0, 0, 0.45), mat("fff8e7", 0.4))
    box((0.6, 0.6, 0.08), (0, 0, 0.04), mat("1b1d22", 0.9), 0.02)


def signal():
    steel = mat("39414d", 0.4, 0.8)
    for x in (-4.0, 4.0):
        cyl(0.09, 4.4, (x, 0, 2.2), steel, 10)
    box((8.1, 0.14, 0.14), (0, 0, 4.4), steel, 0.02)
    for x in (-2.2, 0, 2.2):
        box((0.36, 0.3, 0.9), (x, 0, 3.9), mat("15151a", 0.6), 0.06)


def pickup(colour, shape):
    glow = mat(colour, 0.2, 0.3, 1.4)
    ring(0.5, 0.05, (0, 0, 0), mat("fff8e7", 0.2, 0.0, 0.8), (math.pi / 2, 0, 0))
    shape(glow)


def magnet_shape(m):
    for x in (-0.18, 0.18):
        box((0.14, 0.14, 0.38), (x, 0, 0.04), m, 0.03)
        box((0.14, 0.15, 0.12), (x, 0, 0.27), mat("e9ecef", 0.2, 0.9), 0.02)
    box((0.5, 0.14, 0.14), (0, 0, -0.18), m, 0.05)


def shield_shape(m):
    cyl(0.3, 0.12, (0, 0, 0.04), m, 6, (math.pi / 2, 0, 0), bevel=0.04)


def bolt_shape(m):
    box((0.18, 0.12, 0.42), (0.07, 0, 0.14), m, 0.02, (0, math.radians(32), 0))
    box((0.18, 0.12, 0.42), (-0.07, 0, -0.14), m, 0.02, (0, math.radians(32), 0))


def double_shape(m):
    for x, z in ((-0.11, 0.08), (0.11, -0.08)):
        cyl(0.22, 0.09, (x, x * 0.3, z), m, 20, (math.pi / 2, 0, 0), bevel=0.02)


def hop_shape(m):
    for z in (-0.2, 0.0, 0.2):
        ring(0.2, 0.045, (0, 0, z), m)


def shack():
    random.seed(21)
    walls = ("3f88a8", "b5654a", "8f9a6a", "c9a15c")
    for i, y in enumerate((-0.8, 0.75)):
        h = random.uniform(1.4, 2.0)
        box((1.9, 1.45, h), (0, y, h / 2), mat(walls[i], 0.9, kind="plaster"), 0.03)
        box((2.2, 1.62, 0.07), (0.1, y, h + 0.08), mat("8b9097", 0.5, 0.75), 0.01, (0, math.radians(7), 0))
        box((0.05, 0.45, 0.9), (0.96, y - 0.3, 0.45), mat("26313d", 0.6), 0.0)
        box((0.05, 0.4, 0.36), (0.96, y + 0.35, 1.0), mat("ffd98a", 0.3, 0.0, 0.6), 0.0)
        box((0.5, 0.5, 0.3), (-0.2, y, h + 0.3), mat(walls[(i + 2) % 4], 0.8), 0.06)
    cyl(0.3, 0.5, (-0.5, -0.8, 2.45), mat("1f5bbf", 0.5), 12, bevel=0.04)
    box((0.03, 2.9, 0.02), (1.15, 0, 1.75), mat("1b1d22", 0.8), 0.0)
    for k in range(6):
        box((0.02, 0.26, 0.34), (1.15, -1.1 + k * 0.42, 1.56), mat(random.choice(("e8407a", "ffc400", "2a9d8f", "f4f1e8")), 0.8), 0.0)


def heritage():
    stone, pale = mat("b5573a", 0.85, kind="plaster"), mat("ecd9b8", 0.8, kind="plaster")
    box((2.2, 3.6, 3.2), (0, 0, 1.6), stone, 0.05)
    box((2.4, 3.8, 0.2), (0, 0, 3.28), pale, 0.03)
    for y in (-1.2, 0, 1.2):
        box((0.08, 0.7, 1.0), (1.12, y, 0.55), mat("3a2418", 0.8), 0.02)
        cyl(0.35, 0.08, (1.12, y, 1.05), mat("3a2418", 0.8), 20, (0, math.pi / 2, 0))
        box((0.08, 0.5, 0.7), (1.12, y, 2.3), mat("52708f", 0.12, 0.6), 0.02)
        ring(0.3, 0.05, (1.13, y, 2.62), pale, (0, math.pi / 2, 0))
    for y in (-1.45, 1.45):
        cyl(0.34, 0.6, (0, y, 3.65), pale, 10)
        ball(0.42, (0, y, 4.05), pale, 3, (1, 1, 0.9))
        cyl(0.04, 0.35, (0, y, 4.55), mat("c9a227", 0.3, 0.9), 8, top=0.0)


def tower():
    box((3.0, 3.0, 11.0), (0, 0, 5.5), mat("4d7ea8", 0.12, 0.7), 0.1)
    for i in range(12):
        box((3.08, 3.08, 0.12), (0, 0, 0.6 + i * 0.9), mat("dfe6ee", 0.5), 0.0)
    box((1.6, 1.6, 1.0), (0, 0, 11.5), mat("8b9097", 0.5, 0.75), 0.1)
    cyl(0.05, 2.0, (0, 0, 13.0), mat("c9ccd1", 0.3, 0.9), 8)


def arch():
    stone = mat("d8b98a", 0.85, kind="plaster")
    for x in (-3.0, 3.0):
        box((2.4, 2.4, 7.0), (x, 0, 3.5), stone, 0.08)
    box((8.4, 2.4, 2.0), (0, 0, 8.0), stone, 0.08)
    ring(1.8, 0.35, (0, 0, 6.6), stone, (math.pi / 2, 0, 0))
    box((9.0, 2.8, 0.35), (0, 0, 9.15), stone, 0.05)
    box((5.0, 2.0, 0.9), (0, 0, 9.75), stone, 0.08)


def export(name, build):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATERIALS.clear()
    build()
    # One mesh per model keeps draw calls low on phones.
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{name}.glb"))


MODELS.update({
    "taxi": taxi, "police": police, "vip": vip, "car": car, "erickshaw": erickshaw, "bike": bike, "dog": dog,
    "bouncer": bouncer, "cone": cone, "signal": signal, "shack": shack, "heritage": heritage, "tower": tower, "arch": arch,
    "magnet": lambda: pickup("e63946", magnet_shape), "shield": lambda: pickup("2a9dff", shield_shape),
    "nitro": lambda: pickup("ffd000", bolt_shape), "double": lambda: pickup("ffae00", double_shape),
    "autohop": lambda: pickup("3ddc84", hop_shape),
})


if __name__ == "__main__":
    for name, build in MODELS.items():
        export(name, build)
