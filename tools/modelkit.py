"""Modelling helpers: rounded shells, tubes, lathed tyres, smooth shading and path-traced AO baking."""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector


def smooth(obj, angle=40):
    mesh = obj.data
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.set_sharp_from_angle(angle=math.radians(angle))
    return obj


def add_mesh(name, verts, faces, material, bevel=0.0, segments=2):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(material)
    if bevel:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.limit_method = "ANGLE"
        mod.harden_normals = False
    return obj


def round_off(profile, radius):
    """Turns each corner of a closed outline into a short curve, never using more than half an edge."""
    out = []
    for i, (y, z) in enumerate(profile):
        ends = []
        for oy, oz in (profile[i - 1], profile[(i + 1) % len(profile)]):
            length = math.hypot(oy - y, oz - z)
            cut = min(radius, length * 0.45) / length
            ends.append((y + (oy - y) * cut, z + (oz - z) * cut))
        (ay, az), (by, bz) = ends
        out += [(ay, az), ((ay + 2 * y + by) / 4, (az + 2 * z + bz) / 4), (by, bz)]
    return out


def shell(profile, width, material, bevel=0.06, taper=None):
    """A side silhouette [(y, z), ...] extruded across X. taper(z) scales the width, for tumblehome."""
    # big body panels get rounded silhouettes too; trim stays crisp and cheap
    soft = bevel >= 0.045
    if soft:
        profile = round_off(profile, bevel * 2.0)
    n = len(profile)
    verts = []
    for side in (-0.5, 0.5):
        for y, z in profile:
            verts.append((side * width * (taper(z) if taper else 1.0), y, z))
    faces = [list(range(n)), list(range(2 * n - 1, n - 1, -1))]
    faces += [[i, (i + 1) % n, (i + 1) % n + n, i + n] for i in range(n)]
    return add_mesh("shell", verts, faces, material, bevel, 3 if soft else 2)


def panel(corners, material, thickness=0.02, bevel=0.008):
    """A thin plate through four 3D corners, e.g. a sloped window."""
    a, b, c, d = (Vector(p) for p in corners)
    normal = (b - a).cross(d - a).normalized() * thickness / 2
    verts = [tuple(p + normal) for p in (a, b, c, d)] + [tuple(p - normal) for p in (a, b, c, d)]
    faces = [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]]
    return add_mesh("panel", verts, faces, material, bevel, 2)


def tube(points, radius, material, closed=False, curved=False):
    """A round bar through points: frames, rails, handlebars, rubber beading."""
    curve = bpy.data.curves.new("tube", "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = radius
    curve.bevel_resolution = 1
    curve.resolution_u = 5
    curve.use_fill_caps = True
    spline = curve.splines.new("BEZIER" if curved else "POLY")
    if curved:
        spline.bezier_points.add(len(points) - 1)
        for point, co in zip(spline.bezier_points, points):
            point.co = co
            point.handle_left_type = point.handle_right_type = "AUTO"
    else:
        spline.points.add(len(points) - 1)
        for point, co in zip(spline.points, points):
            point.co = (*co, 1)
    spline.use_cyclic_u = closed
    obj = bpy.data.objects.new("tube", curve)
    bpy.context.collection.objects.link(obj)
    curve.materials.append(material)
    return obj


def lathe(profile, centre, material, segments=24):
    """Spins [(radius, x), ...] around the axle (X) through centre."""
    n = len(profile)
    cx, cy, cz = centre
    verts = [(cx + x, cy + r * math.cos(a), cz + r * math.sin(a))
             for a in (math.tau * s / segments for s in range(segments))
             for r, x in profile]
    faces = [[s * n + i, s * n + (i + 1) % n, (s + 1) % segments * n + (i + 1) % n, (s + 1) % segments * n + i]
             for s in range(segments) for i in range(n)]
    return add_mesh("lathe", verts, faces, material)


def text(words, size, loc, material, facing="back"):
    curve = bpy.data.curves.new("text", "FONT")
    curve.body = words
    curve.size = size
    curve.align_x = "CENTER"
    curve.align_y = "CENTER"
    curve.extrude = 0.004
    curve.resolution_u = 3
    obj = bpy.data.objects.new("text", curve)
    obj.location = loc
    # "back" faces -Y, the side the camera sees
    obj.rotation_euler = (math.pi / 2, 0, {"back": 0, "front": math.pi, "right": math.pi / 2, "left": -math.pi / 2}[facing])
    bpy.context.collection.objects.link(obj)
    curve.materials.append(material)
    return obj


def mark(part, centre, build):
    """Everything build() makes becomes one separate node called `part`, pivoting at centre."""
    before = set(bpy.context.scene.objects)
    build()
    for obj in set(bpy.context.scene.objects) - before:
        obj["part"] = part
        obj["pivot"] = centre


def wheel(part, x, y, radius, width, tyre, rim, hub, spokes=6):
    def build():
        r, w = radius, width / 2
        lathe([(r * 0.62, -w * 0.8), (r * 0.9, -w), (r, -w * 0.62), (r * 0.975, -w * 0.3), (r, 0.0),
               (r * 0.975, w * 0.3), (r, w * 0.62), (r * 0.9, w), (r * 0.62, w * 0.8)], (x, y, radius), tyre)
        lathe([(r * 0.63, -w * 0.82), (r * 0.66, -w * 0.9), (r * 0.56, -w * 0.62), (r * 0.5, 0.0),
               (r * 0.56, w * 0.62), (r * 0.66, w * 0.9), (r * 0.63, w * 0.82)], (x, y, radius), rim, 24)
        for side in (-1, 1):
            face = x + side * w * 0.55
            for k in range(spokes):
                a = math.tau * k / spokes
                tube([(face, y, radius), (face, y + r * 0.55 * math.cos(a), radius + r * 0.55 * math.sin(a))], r * 0.055, rim)
            lathe([(0.001, side * w * 0.55), (r * 0.19, side * w * 0.55), (r * 0.15, side * w * 0.95),
                   (0.001, side * w * 1.02)], (x, y, radius), hub, 20)
    mark(part, (x, y, radius), build)


def _select(objects):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]


def assemble():
    """Applies modifiers and joins: one mesh for the body, one for each marked part."""
    objects = list(bpy.context.scene.objects)
    _select(objects)
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.make_single_user(object=True, obdata=True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    groups = {}
    for obj in bpy.context.scene.objects:
        groups.setdefault(obj.get("part", "body"), []).append(obj)
    parts = []
    for name, group in groups.items():
        pivot = Vector(group[0].get("pivot", (0, 0, 0)))
        _select(group)
        if len(group) > 1:
            bpy.ops.object.join()
        obj = bpy.context.view_layer.objects.active
        obj.name = obj.data.name = name
        obj.data.transform(Matrix.Translation(-pivot))
        obj.location = pivot
        smooth(obj)
        parts.append(obj)
    return parts


def bake_ao(parts, path, size, samples=48):
    """Path-traces ambient occlusion with Cycles into one texture shared by all parts."""
    _select(parts)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")
    image = bpy.data.images.new("ao", size, size)
    image.generated_color = (1, 1, 1, 1)
    for obj in parts:
        for material in obj.data.materials:
            node = material.node_tree.nodes.get("bake") or material.node_tree.nodes.new("ShaderNodeTexImage")
            node.name, node.image = "bake", image
            material.node_tree.nodes.active = node
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.world = scene.world or bpy.data.worlds.new("w")
    scene.world.light_settings.distance = 0.6
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, -0.01))
    ground = bpy.context.object
    for i, obj in enumerate(parts):
        # wheels are baked alone, so their shading does not turn with them
        for other in parts:
            other.hide_render = other is not obj and (other.name != "body" or obj.name != "body")
        ground.hide_render = obj.name != "body"
        _select([obj])
        bpy.ops.object.bake(type="AO", margin=6, use_clear=False)
    bpy.data.objects.remove(ground)
    for obj in parts:
        obj.hide_render = False
        for material in obj.data.materials:
            node = material.node_tree.nodes.get("bake")
            if node:
                material.node_tree.nodes.remove(node)
    image.filepath_raw = str(path)
    image.file_format = "PNG"
    image.save()
