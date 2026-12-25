"""Renders the logo hero: the game's auto rickshaw, seen low and from the front, lit like a chase.

python tools/make_logo.py, then python tools/make_media.py to compose the icons and splash.
"""
import math
from pathlib import Path

import bpy
from mathutils import Vector

import make_models as models
import vehicle_models

OUT = Path(__file__).resolve().parent / "art_src" / "hero.png"


def light(kind, at, energy, colour, size=1.0):
    data = bpy.data.lights.new(kind, kind)
    data.energy, data.color = energy, colour
    if kind == "AREA":
        data.size = size
    obj = bpy.data.objects.new(kind, data)
    bpy.context.collection.objects.link(obj)
    obj.location = at
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = (-Vector(at) + Vector((0, 0, 0.9))).to_track_quat("-Z", "Y")


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    models.MATERIALS.clear()
    vehicle_models.rickshaw(models.mat)
    scene = bpy.context.scene
    camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.data.lens = 62
    target = Vector((0, 0, 1.0))
    # models face +Y; a low three-quarter view from the front makes it loom
    camera.location = target + Vector((3.6, 5.6, 0.5))
    camera.rotation_mode = "QUATERNION"
    camera.rotation_quaternion = (target - camera.location).to_track_quat("-Z", "Y")
    light("AREA", (3, 5, 4), 380, (1.0, 0.95, 0.85), 3.0)
    light("AREA", (-4, -1, 2.5), 500, (0.15, 0.35, 1.0), 2.0)
    light("AREA", (4, -3, 2.0), 450, (1.0, 0.12, 0.08), 2.0)
    scene.world = bpy.data.worlds.new("world")
    scene.world.color = (0.25, 0.25, 0.3)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 96
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = 1024
    scene.view_settings.view_transform = "Standard"
    scene.render.filepath = str(OUT)
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
