# The hill road behind the portal: snow peaks, pines, rocks, a meadow and a lake at golden hour.
extends Node3D

const Look := preload("res://scripts/look.gd")
const WATER := preload("res://shaders/water.gdshader")
const PINE := preload("res://models/pine.glb")
const ROCK := preload("res://models/rock.glb")
# how far the scrolling scenery reaches, and where it wraps to
const SPAN := 144.0
const BEHIND := 14.0

var _rng := RandomNumberGenerator.new()
var _sets: Array[MultiMeshInstance3D] = []
var _places: Array[Array] = []

func _ready() -> void:
	_rng.seed = 7
	for scene: PackedScene in [PINE, ROCK]:
		Look.apply(scene, false)
	_scatter(_mesh_of(PINE), 90, [Vector2(-26, -6)], Vector2(0.8, 1.6))
	_scatter(_mesh_of(ROCK), 26, [Vector2(-10, -5.4), Vector2(5.3, 5.8)], Vector2(0.4, 1.0))
	_scatter(_tuft(Color("4f8f3a"), Color("a9c956")), 420, [Vector2(-12, -5.2), Vector2(-9, -5.2), Vector2(5.0, 5.9)], Vector2(0.7, 1.4))
	_scatter(_tuft(Color("4f8f3a"), Color("ff86b5"), 0.6), 90, [Vector2(-9, -5.2), Vector2(5.0, 5.9)], Vector2(0.6, 1.0))
	_scatter(_tuft(Color("4f8f3a"), Color("ffd84a"), 0.6), 90, [Vector2(-9, -5.2), Vector2(5.0, 5.9)], Vector2(0.6, 1.0))
	_build_lake()
	_build_mountains()

func _mesh_of(scene: PackedScene) -> Mesh:
	var model := scene.instantiate()
	var mesh := (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	model.free()
	return mesh

# A tuft of blades, the tips a second colour: grass, or flowers that stay bright as if lit through.
func _tuft(base: Color, tip: Color, glow := 0.0) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for part: Array in [[base, 0.0, 0.0, 0.3, 0.09], [tip, glow, 0.22 if glow else 0.2, 0.42, 0.11 if glow else 0.05]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 5:
			var turn := Basis(Vector3.UP, i * TAU / 5)
			var root := turn * Vector3(0.09, part[2], 0)
			var side := turn * Vector3(0, 0, part[4] / 2)
			tool.set_normal(Vector3.UP)
			for point: Vector3 in [root - side, root + side, turn * Vector3(0.2, part[3], 0)]:
				tool.set_uv(Vector2.ZERO)
				tool.add_vertex(point)
		tool.index()
		tool.commit(mesh)
		var paint := StandardMaterial3D.new()
		paint.resource_name = "leaf"
		paint.albedo_color = part[0]
		paint.roughness = 0.9
		if part[1]:
			paint.emission_enabled = true
			paint.emission = part[0]
			paint.emission_energy_multiplier = part[1]
		mesh.surface_set_material(mesh.get_surface_count() - 1, paint)
	Look.merge(mesh)
	return mesh

# One draw call for each kind. bands are the x ranges beside the road it may stand in.
func _scatter(mesh: Mesh, amount: int, bands: Array, scales: Vector2) -> void:
	var places := []
	for i in amount:
		var band: Vector2 = bands[_rng.randi_range(0, bands.size() - 1)]
		var size := _rng.randf_range(scales.x, scales.y)
		var at := Vector3(_rng.randf_range(band.x, band.y), 0, BEHIND - _rng.randf() * SPAN)
		places.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled_local(Vector3.ONE * size), at))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = amount
	for i in amount:
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-60, -1, -SPAN - 20), Vector3(120, 20, SPAN + 60))
	add_child(node)
	_sets.append(node)
	_places.append(places)

func _build_lake() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(60, 180)
	sheet.subdivide_depth = 60
	var water := ShaderMaterial.new()
	water.shader = WATER
	sheet.material = water
	var lake := MeshInstance3D.new()
	lake.mesh = sheet
	lake.position = Vector3(36.0, 0.06, -65)
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lake.extra_cull_margin = 24.0
	add_child(lake)

# Ridges of displaced noise: grass low down, bare rock where steep, snow up high.
# They are too far off to scroll, so they are built once and stand still.
func _build_mountains() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var height := func(x: float, z: float) -> float:
		var rough := 0.0
		for octave in 4:
			var f := 0.045 * pow(2.1, octave)
			rough += (1.0 - absf(_value(x * f, z * f) * 2.0 - 1.0)) * pow(0.5, octave)
		# flat by the road, rising to the sides and ahead
		var rise := maxf(smoothstep(30.0, 75.0, absf(x)), smoothstep(125.0, 165.0, -z))
		return pow(rough / 1.875, 2.2) * 46.0 * rise
	var step := 5.0
	for i in 48:
		for k in 34:
			var x := -120.0 + i * step
			var z := -200.0 + k * step
			var quad := [Vector3(x, 0, z), Vector3(x + step, 0, z), Vector3(x + step, 0, z + step), Vector3(x, 0, z + step)]
			for n in 4:
				quad[n].y = height.call(quad[n].x, quad[n].z)
			for triangle: Array in [[0, 1, 2], [0, 2, 3]]:
				var a: Vector3 = quad[triangle[0]]
				var b: Vector3 = quad[triangle[1]]
				var c: Vector3 = quad[triangle[2]]
				if maxf(a.y, maxf(b.y, c.y)) < 0.4:
					continue
				var normal := (c - a).cross(b - a).normalized()
				var high := (a.y + b.y + c.y) / 3.0
				var colour := Color("3f6b3a")
				if normal.y < 0.72:
					colour = Color("6f6660")
				if high > 17.0 + _value(x * 0.2, z * 0.2) * 8.0:
					colour = Color("eef1f8")
				tool.set_normal(normal)
				tool.set_color(colour)
				for point: Vector3 in [a, b, c]:
					tool.add_vertex(point)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 1.0
	tool.set_material(paint)
	var peaks := MeshInstance3D.new()
	peaks.mesh = tool.commit()
	peaks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(peaks)

# smooth value noise in 0..1; the trimmed engine has no noise module
static func _value(x: float, y: float) -> float:
	var i := floorf(x)
	var j := floorf(y)
	var u := smoothstep(0.0, 1.0, x - i)
	var v := smoothstep(0.0, 1.0, y - j)
	var at := func(a: float, b: float) -> float:
		return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)
	return lerpf(lerpf(at.call(i, j), at.call(i + 1, j), u), lerpf(at.call(i, j + 1), at.call(i + 1, j + 1), u), v)

# One of everything, for the warm-up at load.
func warm_up(into: Node3D) -> void:
	for child: GeometryInstance3D in get_children():
		into.add_child(child.duplicate())

func scroll(step: float) -> void:
	if not visible:
		return
	for k in _sets.size():
		var node := _sets[k]
		for i in _places[k].size():
			var at: Transform3D = _places[k][i]
			at.origin.z += step
			if at.origin.z > BEHIND:
				at.origin.z -= SPAN
			_places[k][i] = at
			node.multimesh.set_instance_transform(i, at)
