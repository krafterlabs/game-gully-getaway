# Lights, sky, road and roadside scenery. scroll() moves it all toward the camera.
extends Node3D

const Pbr := preload("res://scripts/pbr.gd")
const FONT := preload("res://fonts/display.tres")
const ROAD_WIDTH := 7.2
const LENGTH := 160.0
const SEGMENT := 7.0
const SEGMENTS := 18
const BUILDINGS: Array[PackedScene] = [
	preload("res://models/building_a.glb"), preload("res://models/building_b.glb"),
	preload("res://models/building_c.glb"), preload("res://models/building_d.glb")]
const TREES: Array[PackedScene] = [preload("res://models/tree.glb"), preload("res://models/palm.glb")]
const LAMP := preload("res://models/lamp.glb")
const STALL := preload("res://models/stall.glb")
const SCOOTER := preload("res://models/scooter.glb")
const BILLBOARD := preload("res://models/billboard.glb")
const MILESTONE := preload("res://models/milestone.glb")
const SIGNS: Array[String] = ["HORN OK\nPLEASE", "गरम चाय\nआगे", "SPEED\nTHRILLS", "गड्ढे\nसावधान"]

var _moving: Array[Node3D] = []
# ground material -> metres covered by one texture tile
var _ground := {}
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 11
	for scene in BUILDINGS + TREES + [LAMP, STALL, SCOOTER, BILLBOARD, MILESTONE]:
		Pbr.apply(scene)
	_sky_and_light()
	_build_ground()
	_skyline()
	for i in SEGMENTS:
		_segment(-i * SEGMENT + SEGMENT * 2, i)

func _sky_and_light() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("2f6fd0")
	sky_material.sky_horizon_color = Color("f6cf9c")
	sky_material.ground_horizon_color = Color("f6cf9c")
	sky_material.ground_bottom_color = Color("8a6f55")
	sky_material.sun_angle_max = 12.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e8d9cc")
	env.ambient_light_energy = 0.75
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.tonemap_white = 4.0
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("eecaa0")
	env.fog_depth_begin = 35.0
	env.fog_depth_end = 125.0
	env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -20, 0)
	sun.light_color = Color("ffe2b8")
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.shadow_blur = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)

func _material(color: Color, rough := 0.9) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	return material

func _surface(name: String, width: float, x: float, y: float, tile: float) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_texture = load("res://art/%s_albedo.png" % name)
	material.normal_enabled = true
	material.normal_texture = load("res://art/%s_normal.png" % name)
	material.roughness_texture = load("res://art/%s_rough.png" % name)
	material.uv1_scale = Vector3(width / tile, LENGTH / tile, 1)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_ground[material] = tile
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(width, LENGTH)
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = Vector3(x, y, -LENGTH / 2 + 25)
	add_child(node)

func _box(size: Vector3, at: Vector3, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node

func _build_ground() -> void:
	_surface("asphalt", ROAD_WIDTH, 0, 0, 3.6)
	for side in [-1.0, 1.0]:
		_surface("paver", 2.8, side * (ROAD_WIDTH / 2 + 1.4), 0.1, 2.4)
		_surface("verge", 24, side * 18.4, 0.02, 6.0)
		_box(Vector3(0.14, 0.012, LENGTH), Vector3(side * (ROAD_WIDTH / 2 - 0.25), 0.008, -55), _material(Color("e8b31c"), 0.55))

func _skyline() -> void:
	var shades := [_material(Color("8d8fae")), _material(Color("a5919c")), _material(Color("7f93a8"))]
	for i in 34:
		var height := _rng.randf_range(5, 17)
		var x := (i - 17) * 3.4 + _rng.randf()
		if absf(x) > 7.0:
			_box(Vector3(_rng.randf_range(2, 4), height, 2), Vector3(x, height / 2, -105 - _rng.randf() * 10), shades[i % 3])

func _prop(scene: PackedScene, at: Vector3, turn: float, parent: Node3D) -> Node3D:
	var node: Node3D = scene.instantiate()
	node.position = at
	node.rotation.y = turn
	parent.add_child(node)
	return node

# One slice of road: lane dashes, painted kerb, and things beside it.
func _segment(z: float, index: int) -> void:
	var slice := Node3D.new()
	slice.position.z = z
	add_child(slice)
	_moving.append(slice)
	var white := _material(Color("e9e6dc"), 0.55)
	var dark := _material(Color("222328"), 0.7)
	for side in [-1.0, 1.0]:
		var facing := 0.0 if side < 0 else PI
		_box(Vector3(0.12, 0.012, 2.4), Vector3(side * 1.1, 0.008, 0), white, slice)
		for k in 4:
			_box(Vector3(0.3, 0.3, SEGMENT / 4), Vector3(side * (ROAD_WIDTH / 2 + 0.15), 0.06, -SEGMENT / 2 + (k + 0.5) * SEGMENT / 4),
				white if k % 2 == 0 else dark, slice)
		_prop(BUILDINGS[_rng.randi_range(0, BUILDINGS.size() - 1)],
			Vector3(side * _rng.randf_range(8.6, 9.6), 0, _rng.randf_range(-0.8, 0.8)), facing, slice)
		match (index + (1 if side > 0 else 0)) % 6:
			0, 3:
				_prop(TREES[_rng.randi_range(0, 1)], Vector3(side * 5.6, 0.1, 2.6), _rng.randf() * TAU, slice)
			1:
				_prop(LAMP, Vector3(side * 4.4, 0.1, 0), facing, slice)
			2:
				_prop(STALL, Vector3(side * 5.5, 0.1, 0), facing, slice)
				_prop(SCOOTER, Vector3(side * 4.5, 0.1, 2.2), _rng.randf_range(-0.4, 0.4), slice)
			4:
				_prop(LAMP, Vector3(side * 4.4, 0.1, 0), facing, slice)
				_prop(MILESTONE, Vector3(side * 4.3, 0.1, 2.4), 0, slice)
			5:
				_sign(Vector3(side * 6.0, 0.1, 0), SIGNS[_rng.randi_range(0, SIGNS.size() - 1)], slice)

func _sign(at: Vector3, text: String, parent: Node3D) -> void:
	var board := _prop(BILLBOARD, at, -PI / 2, parent)
	var label := Label3D.new()
	label.text = text
	label.font = FONT
	label.font_size = 96
	label.pixel_size = 0.0055
	label.modulate = Color("fff8e7")
	label.outline_size = 0
	label.line_spacing = -40
	label.rotation.y = PI / 2
	label.position = Vector3(0.09, 3.1, 0)
	board.add_child(label)

func scroll(step: float) -> void:
	for material: StandardMaterial3D in _ground:
		material.uv1_offset.y = fposmod(material.uv1_offset.y - step / _ground[material], 1.0)
	for node in _moving:
		node.position.z += step
		if node.position.z > 3 * SEGMENT:
			node.position.z -= SEGMENT * SEGMENTS
